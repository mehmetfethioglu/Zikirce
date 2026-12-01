"""Generate a warm editorial HTML player to audition voices and hard Ottoman words."""

from __future__ import annotations

import html
from pathlib import Path
from typing import Any


def _esc(value: Any) -> str:
    return html.escape(str(value), quote=True)


def _render_audition_card(item: dict[str, Any]) -> str:
    m4a_rel = _esc(item["m4a_rel"])
    wav_rel = _esc(item["wav_rel"])
    kb = item["m4a_bytes"] / 1024.0
    return (
        '<article class="card">\n'
        '  <div class="card-head">\n'
        f'    <h3>{_esc(item["voice"])}</h3>\n'
        f'    <span class="badge">{_esc(item["gender"])} · {_esc(item["timbre_tr"])}</span>\n'
        "  </div>\n"
        f'  <p class="note">{_esc(item["fit_note_tr"])}</p>\n'
        '  <audio controls preload="metadata">\n'
        f'    <source src="{m4a_rel}" type="audio/mp4">\n'
        f'    <source src="{wav_rel}" type="audio/wav">\n'
        "  </audio>\n"
        f'  <div class="meta">{item["duration_sec"]:.2f} sn · {kb:.1f} KB (.m4a)</div>\n'
        "</article>"
    )


def _render_word_card(item: dict[str, Any]) -> str:
    m4a_rel = _esc(item["m4a_rel"])
    wav_rel = _esc(item["wav_rel"])
    kb = item["m4a_bytes"] / 1024.0
    return (
        '<article class="card">\n'
        '  <div class="card-head">\n'
        f'    <h3>{_esc(item["display"])}</h3>\n'
        f'    <span class="badge">{_esc(item["category_tr"])}</span>\n'
        "  </div>\n"
        f'  <p class="note">{_esc(item["clean_meaning"])}</p>\n'
        '  <audio controls preload="metadata">\n'
        f'    <source src="{m4a_rel}" type="audio/mp4">\n'
        f'    <source src="{wav_rel}" type="audio/wav">\n'
        "  </audio>\n"
        f'  <div class="meta">{_esc(item["voice"])} · {item["duration_sec"]:.2f} sn · {kb:.1f} KB</div>\n'
        "</article>"
    )


def write_audition_html(
    out_dir: Path,
    audition_items: list[dict[str, Any]],
    word_items: list[dict[str, Any]],
    model: str,
) -> Path:
    """Write a self-contained editorial audition player at out_dir/index.html."""
    out_dir.mkdir(parents=True, exist_ok=True)
    audition_html = (
        "\n".join(_render_audition_card(it) for it in audition_items)
        if audition_items
        else '<p class="empty">Henüz ses seçimi örneği üretilmedi (--mode audition).</p>'
    )
    words_html = (
        "\n".join(_render_word_card(it) for it in word_items)
        if word_items
        else '<p class="empty">Henüz zor kelime pilotu üretilmedi (--mode hardest --voice &lt;SES&gt;).</p>'
    )

    page = f"""<!doctype html>
<html lang="tr">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Cühela · Ses Seçimi ve Telaffuz Pilotu</title>
  <style>
    :root {{ --bg:#FAF6F0; --card:#FFFFFF; --ink:#1E2A24; --muted:#5D6A62; --accent:#2A6B5C; --border:#E5DDD0; }}
    * {{ box-sizing:border-box; }}
    body {{ margin:0; font-family:system-ui,-apple-system,sans-serif; background:var(--bg); color:var(--ink); line-height:1.5; }}
    main {{ max-width:1040px; margin:0 auto; padding:32px 20px 64px; }}
    h1, h2, h3 {{ font-family:Georgia,'Times New Roman',serif; margin:0 0 8px; }}
    h1 {{ font-size:2rem; color:var(--accent); }}
    h2 {{ font-size:1.35rem; margin:32px 0 14px; border-bottom:1px solid var(--border); padding-bottom:6px; }}
    .sub {{ color:var(--muted); margin:0 0 24px; font-size:0.95rem; }}
    .grid {{ display:grid; grid-template-columns:repeat(auto-fill,minmax(300px,1fr)); gap:16px; }}
    .card {{ background:var(--card); border:1px solid var(--border); border-radius:14px; padding:16px; box-shadow:0 2px 8px rgba(30,42,36,0.04); }}
    .card-head {{ display:flex; justify-content:space-between; align-items:flex-start; gap:8px; margin-bottom:6px; }}
    .badge {{ background:#E9F1EE; color:var(--accent); font-size:0.75rem; font-weight:600; padding:3px 8px; border-radius:999px; white-space:nowrap; }}
    .note {{ color:var(--muted); font-size:0.9rem; margin:0 0 12px; min-height:2.4em; }}
    audio {{ width:100%; height:36px; }}
    .meta {{ margin-top:8px; font-size:0.78rem; color:var(--muted); }}
    .empty {{ color:var(--muted); font-style:italic; }}
  </style>
</head>
<body>
  <main>
    <h1>Cühela — Ses Seçimi ve Telaffuz Pilotu</h1>
    <p class="sub">Model: <code>{_esc(model)}</code> · AAC Mono 24 kHz (-16 LUFS)</p>
    <h2>1. Ses Seçimi (6 Finalist)</h2>
    <section class="grid">{audition_html}</section>
    <h2>2. En Zor 15 Osmanlıca Kelime &amp; Anlamı</h2>
    <section class="grid">{words_html}</section>
  </main>
</body>
</html>
"""
    index_path = out_dir / "index.html"
    index_path.write_text(page, encoding="utf-8")
    return index_path
