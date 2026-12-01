"""Generate an editorial HTML preview page with separate meaning & word audio players."""

from __future__ import annotations

import html
from pathlib import Path
from typing import Any


def _esc(value: Any) -> str:
    return html.escape(str(value), quote=True)


def _render_pair_card(item: dict[str, Any]) -> str:
    m_rel = _esc(item["meaning_rel"])
    w_rel = _esc(item["word_rel"])
    total_kb = (item.get("meaning_bytes", 0) + item.get("word_bytes", 0)) / 1024.0
    return (
        '<article class="card">\n'
        '  <div class="card-head">\n'
        f'    <h3>{_esc(item["display"])}</h3>\n'
        f'    <span class="badge">{total_kb:.1f} KB</span>\n'
        "  </div>\n"
        f'  <p class="note">{_esc(item["tts_meaning"])}</p>\n'
        '  <div class="slot"><span class="lbl">1. Anlam (Oturum Sorusu)</span>\n'
        f'    <audio controls preload="metadata"><source src="{m_rel}" type="audio/mp4"></audio>\n'
        "  </div>\n"
        '  <div class="slot"><span class="lbl">2. Kelime (Doğru Cevap)</span>\n'
        f'    <audio controls preload="metadata"><source src="{w_rel}" type="audio/mp4"></audio>\n'
        "  </div>\n"
        f'  <div class="meta">id: <code>{_esc(item["audio_id"])}</code></div>\n'
        "</article>"
    )


def write_corpus_preview_html(
    out_dir: Path,
    entries: list[dict[str, Any]],
    voice: str,
    max_items: int = 30,
) -> Path:
    """Write out_dir/preview.html with separate players for meaning and word clips."""
    out_dir.mkdir(parents=True, exist_ok=True)
    subset = entries[:max_items]
    cards_html = (
        "\n".join(_render_pair_card(item) for item in subset)
        if subset
        else '<p class="empty">Henüz üretilmiş kelime/anlam çifti yok.</p>'
    )
    page = f"""<!doctype html>
<html lang="tr">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Cühela · Ayrı Kelime &amp; Anlam Ses Önizlemesi</title>
  <style>
    :root {{ --bg:#FAF6F0; --card:#FFFFFF; --ink:#1E2A24; --muted:#5D6A62; --accent:#2A6B5C; --border:#E5DDD0; }}
    * {{ box-sizing:border-box; }}
    body {{ margin:0; font-family:system-ui,-apple-system,sans-serif; background:var(--bg); color:var(--ink); line-height:1.45; }}
    main {{ max-width:1080px; margin:0 auto; padding:28px 20px 60px; }}
    h1, h3 {{ font-family:Georgia,'Times New Roman',serif; margin:0 0 6px; }}
    h1 {{ font-size:1.85rem; color:var(--accent); }}
    .sub {{ color:var(--muted); margin:0 0 22px; font-size:0.92rem; }}
    .grid {{ display:grid; grid-template-columns:repeat(auto-fill,minmax(310px,1fr)); gap:16px; }}
    .card {{ background:var(--card); border:1px solid var(--border); border-radius:14px; padding:16px; box-shadow:0 2px 8px rgba(30,42,36,0.04); }}
    .card-head {{ display:flex; justify-content:space-between; align-items:center; gap:8px; }}
    .badge {{ background:#E9F1EE; color:var(--accent); font-size:0.75rem; font-weight:600; padding:3px 8px; border-radius:999px; }}
    .note {{ color:var(--muted); font-size:0.88rem; margin:6px 0 12px; }}
    .slot {{ margin-top:8px; }}
    .lbl {{ display:block; font-size:0.76rem; font-weight:600; color:var(--accent); margin-bottom:3px; }}
    audio {{ width:100%; height:34px; }}
    .meta {{ margin-top:8px; font-size:0.74rem; color:var(--muted); }}
    .empty {{ color:var(--muted); font-style:italic; }}
  </style>
</head>
<body>
  <main>
    <h1>Cühela — Ayrı Kelime &amp; Anlam Ses Önizlemesi</h1>
    <p class="sub">Ses: <strong>{_esc(voice)}</strong> · Gösterilen: {len(subset)} / {len(entries)} kelime · Her öğede anlam ve kelime ayrı dosyadır.</p>
    <section class="grid">{cards_html}</section>
  </main>
</body>
</html>
"""
    preview_path = out_dir / "preview.html"
    preview_path.write_text(page, encoding="utf-8")
    return preview_path
