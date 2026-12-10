"""Official 29 Turkish alphabet entries, gâ overrides, and M4A post-processing."""

from __future__ import annotations

from dataclasses import dataclass
import html
import json
from pathlib import Path
import subprocess
import tempfile

from tts.audio_postprocess import require_ffmpeg


@dataclass(frozen=True)
class TurkishLetterEntry:
    """Single Turkish alphabet letter clip spec for Cühela clue narration."""

    letter: str
    slug: str
    spoken_text: str


TURKISH_LETTERS: tuple[TurkishLetterEntry, ...] = (
    TurkishLetterEntry("A", "a", "A."),
    TurkishLetterEntry("B", "b", "Be."),
    TurkishLetterEntry("C", "c", "Ce."),
    TurkishLetterEntry("Ç", "ch", "Çe."),
    TurkishLetterEntry("D", "d", "De."),
    TurkishLetterEntry("E", "e", "E."),
    TurkishLetterEntry("F", "f", "Fe."),
    TurkishLetterEntry("G", "g", "Ge."),
    TurkishLetterEntry("Ğ", "gh", "Yumuşak ge."),
    TurkishLetterEntry("H", "h", "He."),
    TurkishLetterEntry("I", "ih", "I."),
    TurkishLetterEntry("İ", "i", "İ."),
    TurkishLetterEntry("J", "j", "Je."),
    TurkishLetterEntry("K", "k", "Ke."),
    TurkishLetterEntry("L", "l", "Le."),
    TurkishLetterEntry("M", "m", "Me."),
    TurkishLetterEntry("N", "n", "Ne."),
    TurkishLetterEntry("O", "o", "O."),
    TurkishLetterEntry("Ö", "oe", "Ö."),
    TurkishLetterEntry("P", "p", "Pe."),
    TurkishLetterEntry("R", "r", "Re."),
    TurkishLetterEntry("S", "s", "Se."),
    TurkishLetterEntry("Ş", "sh", "Şe."),
    TurkishLetterEntry("T", "t", "Te."),
    TurkishLetterEntry("U", "u", "U."),
    TurkishLetterEntry("Ü", "ue", "Ü."),
    TurkishLetterEntry("V", "v", "Ve."),
    TurkishLetterEntry("Y", "y", "Ye."),
    TurkishLetterEntry("Z", "z", "Ze."),
)


def load_elevenlabs_overrides(path: Path | None = None) -> dict[str, str]:
    target = path or (Path(__file__).resolve().parent / "elevenlabs_pronunciation_overrides.json")
    if not target.exists():
        return {}
    return {str(k).upper(): str(v) for k, v in json.loads(target.read_text(encoding="utf-8")).items()}


def _strip_ga_circumflex(text: str) -> str:
    return text.replace("gâ", "ga").replace("Gâ", "Ga").replace("GÂ", "GA")


def format_word_for_v4(key: str, display: str, overrides: dict[str, str]) -> str:
    """Return explicit override if configured, else Turkish word with gâ->ga fix."""
    override = overrides.get(key.upper())
    if override:
        return override
    txt = _strip_ga_circumflex(display.strip())
    return txt if txt.endswith((".", "!", "?")) else f"{txt}."


def format_meaning_for_v4(meaning: str) -> str:
    """Clean meaning clue with gâ->ga fix and terminal punctuation."""
    txt = _strip_ga_circumflex(meaning.strip())
    if txt and not txt.endswith((".", "!", "?")):
        return f"{txt}."
    return txt


def encode_raw_audio_to_m4a(
    raw_bytes: bytes,
    src_ext: str,
    m4a_path: Path,
    bitrate: str = "48k",
) -> tuple[float, int]:
    """Trim silence, normalize -16 LUFS, encode 24 kHz mono AAC .m4a, return (dur, bytes)."""
    ffmpeg_bin = require_ffmpeg()
    ffprobe_bin = ffmpeg_bin.replace("ffmpeg", "ffprobe")
    m4a_path.parent.mkdir(parents=True, exist_ok=True)
    filter_chain = (
        "silenceremove=start_periods=1:start_silence=0.02:start_threshold=-42dB,"
        "areverse,"
        "silenceremove=start_periods=1:start_silence=0.02:start_threshold=-42dB,"
        "areverse,"
        "loudnorm=I=-16:TP=-1.5:LRA=11"
    )
    with tempfile.NamedTemporaryFile(suffix=src_ext, delete=False) as tmp:
        tmp.write(raw_bytes)
        tmp_path = Path(tmp.name)
    try:
        res = subprocess.run(
            [
                ffmpeg_bin, "-y", "-hide_banner", "-loglevel", "error", "-i", str(tmp_path),
                "-af", filter_chain, "-ac", "1", "-ar", "24000", "-c:a", "aac",
                "-b:a", bitrate, "-movflags", "+faststart", str(m4a_path),
            ],
            capture_output=True, text=True, check=False,
        )
        if res.returncode != 0 or not m4a_path.exists() or m4a_path.stat().st_size == 0:
            raise RuntimeError(f"ffmpeg kodlama hatası ({m4a_path.name}): {res.stderr.strip()}")
    finally:
        tmp_path.unlink(missing_ok=True)

    pr = subprocess.run(
        [ffprobe_bin, "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(m4a_path)],
        capture_output=True, text=True, check=False,
    )
    dur = float(pr.stdout.strip()) if pr.returncode == 0 and pr.stdout.strip() else 0.0
    return round(dur, 2), m4a_path.stat().st_size


def write_pilot_letters_html(out_html: Path, letter_items: list[dict], ga_items: list[dict]) -> Path:
    """Write a clean browser audition page for the 29 Turkish letters + gâ pilot words."""
    l_cards = "".join(
        f'<div class="lcard"><strong>{html.escape(it["letter"])}</strong> '
        f'<span class="m">({html.escape(it["spoken"])} · {it["dur"]:.2f}s)</span>'
        f'<audio controls preload="metadata" src="{html.escape(it["rel"], quote=True)}"></audio></div>'
        for it in letter_items
    )
    g_cards = "".join(
        f'<div class="card"><strong>{html.escape(it["display"])}</strong> '
        f'<code>{html.escape(it["sent"])}</code> <span class="m">({it["dur"]:.2f}s)</span>'
        f'<audio controls preload="metadata" src="{html.escape(it["rel"], quote=True)}"></audio></div>'
        for it in ga_items
    )
    out_html.write_text(
        f"""<!doctype html><html lang="tr"><head><meta charset="utf-8">
<title>Cühela · 29 Harf & gâ Telaffuz Pilotu</title>
<style>body{{font-family:system-ui,sans-serif;background:#FAF6F0;color:#1E2A24;max-width:1040px;margin:24px auto;padding:0 16px}}
h1,h2{{color:#2A6B5C;font-family:Georgia,serif}}.grid{{display:grid;grid-template-columns:repeat(auto-fill,minmax(210px,1fr));gap:10px}}
.lcard,.card{{background:#fff;border:1px solid #E5DDD0;border-radius:10px;padding:10px}}audio{{width:100%;height:34px;margin-top:6px}}.m{{color:#5D6A62;font-size:.82rem}}</style>
</head><body><h1>Cühela · 29 Harf &amp; gâ Telaffuz Pilotu (Eleven v4 · Mert Can)</h1>
<h2>gâ IPA Düzeltme Testi (5 Kelime)</h2><div class="grid">{g_cards}</div>
<h2>29 Türk Alfabesi Harfleri (A–Z)</h2><div class="grid">{l_cards}</div></body></html>""",
        encoding="utf-8",
    )
    return out_html
