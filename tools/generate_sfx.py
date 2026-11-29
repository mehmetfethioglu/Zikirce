"""Synthesizes subtle, warm tactile WAV sound effects and adaptive BGM loops."""

from __future__ import annotations

import math
import struct
import wave
from pathlib import Path
from typing import List, Tuple

OUT_DIR = Path(__file__).resolve().parent.parent / "assets" / "audio"
SAMPLE_RATE = 22050
BGM_SAMPLE_RATE = 22050


def write_wav(path: Path, samples: List[float], rate: int = SAMPLE_RATE) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    with wave.open(str(path), "wb") as wf:
        wf.setnchannels(1)
        wf.setsampwidth(2)
        wf.setframerate(rate)
        frames = bytearray()
        for s in samples:
            clamped = max(-0.95, min(0.95, s))
            frames.extend(struct.pack("<h", int(clamped * 32767)))
        wf.writeframes(bytes(frames))


def synth_note(
    freq: float,
    duration_s: float,
    volume: float = 0.28,
    attack_s: float = 0.008,
    harmonic: float = 0.2,
    rate: int = SAMPLE_RATE,
) -> List[float]:
    n = int(rate * duration_s)
    atk = max(1, int(rate * attack_s))
    out: List[float] = []
    for i in range(n):
        t = i / rate
        env = min(1.0, i / atk) * math.exp(-5.0 * (i / max(1, n)))
        val = math.sin(2 * math.pi * freq * t) + harmonic * math.sin(
            4 * math.pi * freq * t
        )
        out.append(val * env * volume)
    return out


def concat_notes(
    notes: List[Tuple[float, float, float]],
    overlap_s: float = 0.03,
) -> List[float]:
    if not notes:
        return []
    overlap = int(SAMPLE_RATE * overlap_s)
    total_len = sum(int(SAMPLE_RATE * d) for _, d, _ in notes) + SAMPLE_RATE // 10
    buf = [0.0] * total_len
    cursor = 0
    for freq, dur, vol in notes:
        seg = synth_note(freq, dur, volume=vol)
        for idx, val in enumerate(seg):
            pos = cursor + idx
            if pos < total_len:
                buf[pos] += val
        cursor += max(1, len(seg) - overlap)
    end = len(buf)
    while end > 1 and abs(buf[end - 1]) < 1e-4:
        end -= 1
    return buf[:end]


def synth_calm_bgm(duration_s: float = 6.0) -> List[float]:
    """Warm meditative looping pad in D Dorian/Huseyni intervals."""
    n = int(BGM_SAMPLE_RATE * duration_s)
    # Integer cycle counts keep loop boundaries click-free
    f_root = round(146.83 * duration_s) / duration_s
    f_fifth = round(220.00 * duration_s) / duration_s
    f_third = round(329.63 * duration_s) / duration_s
    out: List[float] = []
    for i in range(n):
        t = i / BGM_SAMPLE_RATE
        swell = 0.7 + 0.3 * math.sin(2 * math.pi * t / duration_s - math.pi / 2)
        wave_val = (
            0.52 * math.sin(2 * math.pi * f_root * t)
            + 0.30 * math.sin(2 * math.pi * f_fifth * t)
            + 0.14 * math.sin(2 * math.pi * f_third * t)
        )
        out.append(wave_val * swell * 0.14)
    return out


def _add_soft_thump(
    buf: List[float],
    start: int,
    dur_s: float,
    f_start: float,
    f_end: float,
    amp: float,
) -> None:
    thump_n = int(BGM_SAMPLE_RATE * dur_s)
    n = len(buf)
    atk = max(1, int(BGM_SAMPLE_RATE * 0.014))
    phase = 0.0
    for k in range(thump_n):
        pos = (start + k) % n
        progress = k / max(1, thump_n)
        freq = f_start + (f_end - f_start) * progress
        phase += 2 * math.pi * freq / BGM_SAMPLE_RATE
        env = min(1.0, k / atk) * math.exp(-5.8 * progress)
        tail = min(1.0, (thump_n - k) / max(1, int(BGM_SAMPLE_RATE * 0.015)))
        buf[pos] += math.sin(phase) * env * tail * amp


def _add_muted_wood(
    buf: List[float],
    start: int,
    freq: float,
    amp: float,
) -> None:
    wood_n = int(BGM_SAMPLE_RATE * 0.055)
    n = len(buf)
    atk = max(1, int(BGM_SAMPLE_RATE * 0.004))
    for k in range(wood_n):
        pos = (start + k) % n
        t = k / BGM_SAMPLE_RATE
        progress = k / max(1, wood_n)
        env = min(1.0, k / atk) * math.exp(-9.5 * progress)
        body = math.sin(2 * math.pi * freq * t) + 0.14 * math.sin(
            4 * math.pi * freq * t
        ) * math.exp(-18.0 * progress)
        buf[pos] += body * env * amp


def synth_tension_bgm(duration_s: float = 4.0) -> List[float]:
    """Warm cinematic heartbeat + D-minor/Hicaz bass pulse + muted wood clock."""
    n = int(BGM_SAMPLE_RATE * duration_s)
    buf = [0.0] * n

    # Integer cycle counts keep loop seams completely click-free
    f_d2 = round(73.42 * duration_s) / duration_s
    f_eb2 = round(77.78 * duration_s) / duration_s
    f_a2 = round(110.00 * duration_s) / duration_s

    for i in range(n):
        t = i / BGM_SAMPLE_RATE
        lfo = 0.72 + 0.28 * math.sin(2 * math.pi * (2.0 * t / duration_s) - math.pi / 2)
        eb_swell = 0.5 + 0.5 * math.sin(2 * math.pi * t / duration_s)
        pad = (
            0.48 * math.sin(2 * math.pi * f_d2 * t)
            + 0.14 * math.sin(4 * math.pi * f_d2 * t)
            + 0.22 * eb_swell * math.sin(2 * math.pi * f_eb2 * t)
            + 0.24 * math.sin(2 * math.pi * f_a2 * t)
        )
        buf[i] += pad * lfo * 0.16

    # Double heartbeat ("lub-dub") every 1.0s + soft muted wood pulse every 0.5s
    for sec in range(int(duration_s)):
        beat_start = int(sec * BGM_SAMPLE_RATE)
        _add_soft_thump(buf, beat_start, 0.21, 62.0, 42.0, 0.28)
        _add_soft_thump(
            buf,
            beat_start + int(0.24 * BGM_SAMPLE_RATE),
            0.17,
            54.0,
            38.0,
            0.17,
        )
        _add_muted_wood(buf, beat_start, 260.0, 0.085)
        _add_muted_wood(
            buf,
            beat_start + int(0.50 * BGM_SAMPLE_RATE),
            320.0,
            0.065,
        )

    fade_n = int(BGM_SAMPLE_RATE * 0.015)
    for k in range(fade_n):
        w = k / max(1, fade_n)
        buf[k] *= w
        buf[n - 1 - k] *= w

    peak = max((abs(s) for s in buf), default=1.0)
    if peak > 0.65:
        scale = 0.65 / peak
        buf = [s * scale for s in buf]
    return buf


def synth_warm_tick() -> List[float]:
    """Warm wooden marimba/clock tick (replaces shrill 880Hz sine beep)."""
    duration_s = 0.045
    n = int(SAMPLE_RATE * duration_s)
    atk = max(1, int(SAMPLE_RATE * 0.002))
    trans_n = max(1, int(SAMPLE_RATE * 0.012))
    out: List[float] = []
    for i in range(n):
        t = i / SAMPLE_RATE
        env = min(1.0, i / atk) * math.exp(-7.5 * (i / max(1, n)))
        trans_env = math.exp(-5.0 * (i / trans_n)) if i < trans_n * 2 else 0.0
        val = (
            math.sin(2 * math.pi * 310.0 * t)
            + 0.15 * trans_env * math.sin(2 * math.pi * 620.0 * t)
        )
        out.append(val * env * 0.22)
    return out


def main() -> None:
    write_wav(
        OUT_DIR / "tap.wav",
        synth_note(440.0, 0.055, volume=0.20, attack_s=0.002, harmonic=0.1),
    )
    write_wav(
        OUT_DIR / "found.wav",
        concat_notes([(523.25, 0.11, 0.24), (659.25, 0.12, 0.24), (783.99, 0.18, 0.26)]),
    )
    write_wav(
        OUT_DIR / "bonus.wav",
        concat_notes([(659.25, 0.09, 0.20), (987.77, 0.16, 0.22)]),
    )
    write_wav(
        OUT_DIR / "invalid.wav",
        concat_notes([(220.0, 0.08, 0.22), (175.0, 0.11, 0.18)], overlap_s=0.01),
    )
    write_wav(
        OUT_DIR / "tick.wav",
        synth_warm_tick(),
    )
    write_wav(
        OUT_DIR / "victory.wav",
        concat_notes([
            (523.25, 0.12, 0.25),
            (659.25, 0.12, 0.25),
            (783.99, 0.14, 0.26),
            (1046.50, 0.34, 0.30),
        ], overlap_s=0.04),
    )
    write_wav(OUT_DIR / "bgm_calm.wav", synth_calm_bgm(), rate=BGM_SAMPLE_RATE)
    write_wav(OUT_DIR / "bgm_tension.wav", synth_tension_bgm(), rate=BGM_SAMPLE_RATE)
    total_kb = sum(f.stat().st_size for f in OUT_DIR.glob("*.wav")) / 1024.0
    for f in sorted(OUT_DIR.glob("*.wav")):
        print(f"Generated {f.name}: {f.stat().st_size} bytes")
    print(f"Total audio size: {total_kb:.1f} KB")


if __name__ == "__main__":
    main()
