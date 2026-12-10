#!/usr/bin/env python3
"""Builds the ElevenLabs v4 vs v4 Turbo comparison page at tools/tts_ab_compare/v4_vs_turbo.html."""

from __future__ import annotations

import html
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tts.ab_compare_html import _probe_duration  # noqa: E402

ITEMS = (
    ("01_zulcelal", "01. Zülcelâl", "Tek Kelime · İnceltme (lâ)"),
    ("02_rahimane", "02. Rahîmâne", "Tek Kelime · Çift şapka (î + â)"),
    ("03_telakki", "03. Telâkkî", "Tek Kelime · Şedde + çift şapka"),
    ("04_munakkas", "04. Münakkâş", "Tek Kelime · Şedde + kâ inceltme"),
    ("05_meaning_zulcelal", "05. Zülcelâl (Anlam Cümlesi)", "Sonsuz haşmet ve yücelik sahibi Allah."),
    ("06_meaning_munakkas", "06. Münakkâş (Anlam Cümlesi)", "Nakışlı, süslü, nakşedilmiş, işlemeli, resimli."),
)


def _slot(label: str, path: Path, rel: str, idx: int, kind: str) -> str:
    dur = _probe_duration(path)
    kb = path.stat().st_size / 1024.0
    return (
        f'<div class="slot"><div class="slot-head"><strong>{html.escape(label)}</strong>'
        f'<span class="meta">{dur:.2f} sn · {kb:.1f} KB</span></div>'
        f'<audio controls preload="metadata" data-w="{idx}" data-k="{kind}">'
        f'<source src="{html.escape(rel, quote=True)}" type="audio/mpeg"></audio></div>'
    )


def build_v4_vs_turbo_html(root: Path | None = None) -> Path:
    base = (root or (Path(__file__).resolve().parents[1] / "tts_ab_compare")) / "v4_vs_turbo"
    cards = []
    v4_durs, tb_durs = [], []
    for idx, (stem, title, note) in enumerate(ITEMS, 1):
        p_v4 = base / "v4" / f"{stem}.mp3"
        p_tb = base / "v4_turbo" / f"{stem}.mp3"
        v4_durs.append(_probe_duration(p_v4))
        tb_durs.append(_probe_duration(p_tb))
        s_v4 = _slot("A · Eleven v4 (1,0× kredi)", p_v4, f"v4_vs_turbo/v4/{stem}.mp3", idx, "v4")
        s_tb = _slot("B · Eleven v4 Turbo (1,0× kredi!)", p_tb, f"v4_vs_turbo/v4_turbo/{stem}.mp3", idx, "tb")
        cards.append(
            f'<article class="card"><div class="card-top"><div><h3>{html.escape(title)}</h3>'
            f'<p class="note">{html.escape(note)}</p></div>'
            f'<button type="button" class="seq-btn" onclick="playSeq({idx})">Sırayla Çal</button></div>'
            f'<div class="slots">{s_v4}{s_tb}</div></article>'
        )

    out_html = base.parent / "v4_vs_turbo.html"
    page = f"""<!doctype html>
<html lang="tr"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>Cühela · Eleven v4 vs Eleven v4 Turbo (Mert Can)</title>
<style>
  :root{{--bg:#FAF6F0;--card:#FFF;--ink:#1E2A24;--muted:#5D6A62;--acc:#2A6B5C;--bd:#E5DDD0}}
  *{{box-sizing:border-box}}body{{margin:0;font-family:system-ui,-apple-system,sans-serif;background:var(--bg);color:var(--ink)}}
  main{{max-width:960px;margin:0 auto;padding:28px 18px 64px}}
  h1,h3{{font-family:Georgia,serif;margin:0 0 6px}}h1{{color:var(--acc);font-size:1.7rem}}
  .summary,.card{{background:var(--card);border:1px solid var(--bd);border-radius:14px;padding:16px;margin-bottom:16px}}
  .card-top{{display:flex;justify-content:space-between;align-items:flex-start;gap:12px}}
  .note,.meta{{margin:0;color:var(--muted);font-size:.88rem}}
  .seq-btn{{border:none;background:var(--acc);color:#fff;border-radius:8px;padding:7px 12px;cursor:pointer;font-weight:600}}
  .slots{{display:grid;grid-template-columns:repeat(auto-fit,minmax(280px,1fr));gap:12px;margin-top:12px}}
  .slot{{background:#FCFBF8;border:1px solid var(--bd);border-radius:10px;padding:10px}}
  .slot-head{{display:flex;justify-content:space-between;align-items:center;margin-bottom:6px}}
  audio{{width:100%;height:38px}} a{{color:var(--acc);font-weight:600}}
</style></head><body><main>
  <h1>Eleven v4 vs Eleven v4 Turbo · Mert Can</h1>
  <div class="summary">
    <div><strong>Canlı Kredi Ölçümü:</strong> Eleven v4 <code>85 krk → 85 kredi (1,0×)</code> · Eleven v4 Turbo <code>120 krk → 120 kredi (1,0×)</code> · Kalan: <strong>190.878</strong></div>
    <div class="note" style="margin-top:6px">Ortalama süre → <strong>v4</strong>: {sum(v4_durs)/len(v4_durs):.2f} sn · <strong>v4 Turbo</strong>: {sum(tb_durs)/len(tb_durs):.2f} sn · <a href="index.html">15 Kelime Ana Tablosuna Dön →</a></div>
  </div>
  {"".join(cards)}
</main><script>
async function playSeq(w){{
  document.querySelectorAll('audio').forEach(a=>{{a.pause();a.currentTime=0;}});
  for(const a of document.querySelectorAll('audio[data-w="'+w+'"]')){{
    a.currentTime=0; await a.play().catch(()=>{{}});
    await new Promise(r=>{{a.onended=()=>setTimeout(r,350);}});
  }}
}}
</script></body></html>"""
    out_html.write_text(page, encoding="utf-8")
    print(f"BUILT: {out_html}")
    return out_html


if __name__ == "__main__":
    build_v4_vs_turbo_html()
