"""PCM to WAV and normalized AAC (.m4a) audio post-processing helpers."""

from __future__ import annotations

from array import array
from dataclasses import dataclass
import math
from pathlib import Path
import shutil
import subprocess
import wave


@dataclass(frozen=True)
class AudioArtifact:
    """Metadata for a generated and post-processed audio clip."""

    wav_path: Path
    m4a_path: Path
    duration_sec: float
    m4a_bytes: int


def require_ffmpeg() -> str:
    """Return the resolved ffmpeg binary path or raise a clear error."""
    ffmpeg_path = shutil.which("ffmpeg")
    if not ffmpeg_path:
        raise RuntimeError(
            "ffmpeg bulunamadı. Lütfen ffmpeg kurup PATH'e ekleyin (örn. winget install Gyan.FFmpeg)."
        )
    return ffmpeg_path


def pcm_to_wav(
    pcm_bytes: bytes,
    wav_path: Path,
    sample_rate: int = 24000,
    channels: int = 1,
    sample_width: int = 2,
) -> float:
    """Write raw signed 16-bit PCM bytes to a WAV file and return duration in seconds."""
    if not pcm_bytes:
        raise ValueError("Boş PCM ses verisi WAV dosyasına yazılamaz.")
    wav_path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(wav_path), "wb") as wf:
        wf.setnchannels(channels)
        wf.setsampwidth(sample_width)
        wf.setframerate(sample_rate)
        wf.writeframes(pcm_bytes)
    frame_size = channels * sample_width
    return len(pcm_bytes) / float(sample_rate * frame_size)


def probe_wav_duration(wav_path: Path) -> float:
    """Read exact WAV duration in seconds."""
    with wave.open(str(wav_path), "rb") as wf:
        frames = wf.getnframes()
        rate = wf.getframerate()
    return frames / float(rate) if rate else 0.0


def check_pcm_not_silent(pcm_bytes: bytes, min_rms: float = 80.0) -> bool:
    """Verify signed 16-bit PCM buffer contains audible speech above min_rms."""
    usable = len(pcm_bytes) - (len(pcm_bytes) % 2)
    if usable <= 0:
        return False
    samples = array("h")
    samples.frombytes(pcm_bytes[:usable])
    mean_sq = sum(s * s for s in samples) / float(len(samples))
    return math.sqrt(mean_sq) >= min_rms


def validate_clip_duration(duration_sec: float, kind: str, text: str) -> str | None:
    """Return an error reason if clip duration is truncated or hallucinated, else None."""
    if kind == "word":
        if duration_sec < 0.25 or duration_sec > 3.8:
            return f"Kelime süresi sınır dışı ({duration_sec:.2f} sn; beklenen 0.25–3.80 sn)."
        return None
    if kind == "meaning":
        max_sec = max(14.0, len(text) * 0.22 + 3.5)
        if duration_sec < 0.45 or duration_sec > max_sec:
            return f"Anlam süresi sınır dışı ({duration_sec:.2f} sn; beklenen 0.45–{max_sec:.1f} sn)."
        return None
    raise ValueError(f"Bilinmeyen klip türü: {kind}")


def encode_m4a(
    wav_path: Path,
    m4a_path: Path,
    bitrate: str = "48k",
    remove_wav: bool = False,
) -> AudioArtifact:
    """Trim leading silence, normalize to -16 LUFS, and encode mono 24 kHz AAC (.m4a)."""
    ffmpeg_bin = require_ffmpeg()
    m4a_path.parent.mkdir(parents=True, exist_ok=True)
    filter_chain = (
        "silenceremove=start_periods=1:start_silence=0.02:start_threshold=-42dB,"
        "areverse,"
        "silenceremove=start_periods=1:start_silence=0.02:start_threshold=-42dB,"
        "areverse,"
        "loudnorm=I=-16:TP=-1.5:LRA=11"
    )
    cmd = [
        ffmpeg_bin,
        "-y",
        "-hide_banner",
        "-loglevel",
        "error",
        "-i",
        str(wav_path),
        "-af",
        filter_chain,
        "-ac",
        "1",
        "-ar",
        "24000",
        "-c:a",
        "aac",
        "-b:a",
        bitrate,
        "-movflags",
        "+faststart",
        str(m4a_path),
    ]
    res = subprocess.run(cmd, capture_output=True, text=True)
    if res.returncode != 0:
        err = res.stderr.strip() or f"exit code {res.returncode}"
        raise RuntimeError(f"ffmpeg M4A kodlama hatası ({wav_path.name}): {err}")
    if not m4a_path.exists() or m4a_path.stat().st_size == 0:
        raise RuntimeError(f"ffmpeg çıktı dosyası oluşturulamadı: {m4a_path}")

    duration_sec = probe_wav_duration(wav_path)
    m4a_bytes = m4a_path.stat().st_size
    if remove_wav and wav_path.exists():
        wav_path.unlink()
    return AudioArtifact(
        wav_path=wav_path,
        m4a_path=m4a_path,
        duration_sec=round(duration_sec, 2),
        m4a_bytes=m4a_bytes,
    )
