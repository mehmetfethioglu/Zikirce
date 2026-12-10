#!/usr/bin/env python3
"""Builds the 3-way A/B/C Ottoman-Turkish TTS comparison player at tools/tts_ab_compare/index.html."""

from __future__ import annotations

import html
import json
from pathlib import Path
import shutil
import subprocess
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tts.audio_postprocess import probe_wav_duration  # noqa: E402
from tts.cuhela_tts_config import HARDEST_WORDS, sanitize_meaning_for_tts  # noqa: E402

STEMS = (
    "01_zulcelal", "02_rahimane", "03_telakki", "04_munakkas", "05_fevkalade",
    "06_kainat", "07_tecelli", "08_murassa", "09_musanna", "10_hodgamlik",
    "11_taklidi", "12_munafi", "13_hissiyat", "14_hukumet", "15_tagaddi",
)

PROVIDERS = (
    ("v2", "A · ElevenLabs v2", "elevenlabs_v2", "Mert Can · Multilingual v2"),
    ("v4", "B · ElevenLabs v4", "elevenlabs_v4", "Mert Can · Eleven v4"),
    ("g38", "C · Gemini 3.8", "gemini38", "Charon · gemini-3.8-flash-tts"),
)


def _probe_duration(path: Path) -> float:
    if path.suffix.lower() == ".wav":
        return probe_wav_duration(path)
    ffprobe = shutil.which("ffprobe")
    if ffprobe:
        res = subprocess.run(
            [ffprobe, "-v", "error", "-show_entries", "format=duration", "-of", "csv=p=0", str(path)],
            capture_output=True, text=True, check=False,
        )
        if res.returncode == 0 and res.stdout.strip():
            return float(res.stdout.strip())
    return 0.0


def _find_clip(root: Path, subdir: str, stem: str) -> dict | None:
    folder = root / subdir
    for ext in (".mp3", ".wav", ".m4a"):
        p = folder / f"{stem}{ext}"
        if p.exists() and p.stat().st_size > 0:
            mime = {".mp3": "audio/mpeg", ".wav": "audio/wav", ".m4a": "audio/mp4"}[ext]
            return {
                "rel": f"{subdir}/{p.name}",
                "mime": mime,
                "kb": round(p.stat().st_size / 1024.0, 1),
                "dur": round(_probe_duration(p), 2),
            }
    return None


def _render_slot(word_idx: int, pid: str, label: str, sub: str, clip: dict | None) -> str:
    if not clip:
        return (
            f'<div class="slot empty"><strong>{html.escape(label)}</strong>'
            f'<div class="meta">{html.escape(sub)}</div>'
            '<div class="missing">Henüz üretilmedi — Gemini API anahtarı tanımlanınca otomatik eklenir.</div></div>'
        )
    rel = html.escape(clip["rel"], quote=True)
    return (
        f'<div class="slot">'
        f'<div class="slot-head"><strong>{html.escape(label)}</strong>'
        f'<span class="meta">{clip["dur"]:.2f} sn · {clip["kb"]:.1f} KB</span></div>'
        f'<audio controls preload="metadata" data-word="{word_idx}" data-prov="{pid}">'
        f'<source src="{rel}" type="{clip["mime"]}"></audio></div>'
    )


def build_comparison_html(out_dir: Path | None = None) -> Path:
    """Scan clip folders and write tools/tts_ab_compare/index.html."""
    root = out_dir or (Path(__file__).resolve().parents[1] / "tts_ab_compare")
    root.mkdir(parents=True, exist_ok=True)
    counts = {p[0]: 0 for p in PROVIDERS}
    dur_sums = {p[0]: 0.0 for p in PROVIDERS}
    cards: list[str] = []

    for idx, (word, stem) in enumerate(zip(HARDEST_WORDS, STEMS), 1):
        slots = []
        for pid, label, subdir, sub in PROVIDERS:
            clip = _find_clip(root, subdir, stem)
            if clip:
                counts[pid] += 1
                dur_sums[pid] += clip["dur"]
            slots.append(_render_slot(idx, pid, label, sub, clip))
        clean_meaning = html.escape(sanitize_meaning_for_tts(word.raw_meaning))
        votes = "".join(
            f'<button type="button" class="vbtn" data-w="{idx}" data-v="{v}">{lbl}</button>'
            for v, lbl in (("v2", "v2 İyi"), ("v4", "v4 İyi"), ("g38", "Gemini 3.8 İyi"), ("tie", "Eşit"))
        )
        cards.append(
            f'<article class="card" id="w{idx}">'
            f'<div class="card-top"><div><h3>{idx:02d}. {html.escape(word.display)}</h3>'
            f'<p class="meaning">{clean_meaning}</p></div>'
            f'<div class="actions"><span class="badge">{html.escape(word.category_tr)}</span>'
            f'<button type="button" class="seq-btn" onclick="playSeq({idx})">Sırayla Çal</button></div></div>'
            f'<div class="slots">{"".join(slots)}</div>'
            f'<div class="vote-row">{votes}</div></article>'
        )

    stats_chips = " · ".join(
        f"<strong>{lbl}</strong>: {counts[pid]}/15 klip (ort. {(dur_sums[pid]/max(1, counts[pid])):.2f} sn)"
        for pid, lbl, _, _ in PROVIDERS
    )
    page = f"""<!doctype html>
<html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Cühela · 15 Osmanlıca Kelime TTS Mukayesesi</title>
<style>
  :root{{--bg:#FAF6F0;--card:#FFF;--ink:#1E2A24;--muted:#5D6A62;--acc:#2A6B5C;--bd:#E5DDD0}}
  *{{box-sizing:border-box}}body{{margin:0;font-family:system-ui,-apple-system,sans-serif;background:var(--bg);color:var(--ink)}}
  main{{max-width:1120px;margin:0 auto;padding:28px 18px 64px}}
  h1,h3{{font-family:Georgia,serif;margin:0 0 6px}}h1{{color:var(--acc);font-size:1.75rem}}
  .summary,.card{{background:var(--card);border:1px solid var(--bd);border-radius:14px;padding:16px;margin-bottom:16px}}
  .score{{display:flex;flex-wrap:wrap;gap:10px;margin-top:10px;font-size:.92rem}}
  .pill{{background:#EFE9DF;border-radius:999px;padding:5px 12px;font-weight:600}}
  .card-top{{display:flex;justify-content:space-between;align-items:flex-start;gap:12px;flex-wrap:wrap}}
  .meaning{{margin:0;color:var(--muted);font-size:.92rem}}
  .actions{{display:flex;gap:8px;align-items:center}}
  .badge{{background:#E6F0EC;color:var(--acc);padding:4px 10px;border-radius:999px;font-size:.82rem;font-weight:600}}
  .seq-btn,.vbtn{{border:1px solid var(--bd);background:#F5F0E7;border-radius:8px;padding:6px 11px;cursor:pointer;font-weight:600}}
  .seq-btn{{background:var(--acc);color:#fff;border-color:var(--acc)}}
  .slots{{display:grid;grid-template-columns:repeat(auto-fit,minmax(260px,1fr));gap:12px;margin:12px 0}}
  .slot{{background:#FCFBF8;border:1px solid var(--bd);border-radius:10px;padding:10px}}
  .slot-head{{display:flex;justify-content:space-between;align-items:center;margin-bottom:6px;font-size:.9rem}}
  .meta,.missing{{color:var(--muted);font-size:.8rem}}
  audio{{width:100%;height:38px}}
  .vote-row{{display:flex;gap:8px;flex-wrap:wrap}}
  .vbtn.active{{background:var(--acc);color:#fff;border-color:var(--acc)}}
</style></head><body><main>
  <h1>Cühela · 15 Osmanlıca Kelime TTS Mukayesesi</h1>
  <div class="summary">
    <div>{stats_chips}</div>
    <div class="score" id="scoreboard"></div>
  </div>
  {"".join(cards)}
</main><script>
const KEY='cuhela_tts_ab_votes_v1';
const votes=JSON.parse(localStorage.getItem(KEY)||'{{}}');
function renderScore(){{
  const c={{v2:0,v4:0,g38:0,tie:0}};
  Object.values(votes).forEach(v=>{{if(c[v]!==undefined)c[v]++;}});
  document.getElementById('scoreboard').innerHTML=
    '<span class="pill">Skor → ElevenLabs v2: '+c.v2+'</span>'+
    '<span class="pill">ElevenLabs v4: '+c.v4+'</span>'+
    '<span class="pill">Gemini 3.8: '+c.g38+'</span>'+
    '<span class="pill">Eşit: '+c.tie+'</span>';
  document.querySelectorAll('.vbtn').forEach(b=>b.classList.toggle('active',votes[b.dataset.w]===b.dataset.v));
}}
document.addEventListener('click',e=>{{
  const b=e.target.closest('.vbtn'); if(!b)return;
  votes[b.dataset.w]=b.dataset.v; localStorage.setItem(KEY,JSON.stringify(votes)); renderScore();
}});
async function playSeq(w){{
  document.querySelectorAll('audio').forEach(a=>{{a.pause();a.currentTime=0;}});
  const list=[...document.querySelectorAll('audio[data-word="'+w+'"]')];
  for(const a of list){{
    a.currentTime=0; await a.play().catch(()=>{{}});
    await new Promise(r=>{{a.onended=()=>setTimeout(r,350);}});
  }}
}}
renderScore();
</script></body></html>"""
    out_html = root / "index.html"
    out_html.write_text(page, encoding="utf-8")
    print(f"BUILT_HTML: {out_html} | counts={json.dumps(counts)}")
    return out_html


if __name__ == "__main__":
    build_comparison_html()
