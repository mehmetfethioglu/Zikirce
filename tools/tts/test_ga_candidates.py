#!/usr/bin/env python3
"""Test 4 candidate formats fixing ElevenLabs v4 gâ pronunciation (~35 credits)."""

from __future__ import annotations

import html
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tts.elevenlabs_client import CreditGuard, ElevenLabsClient  # noqa: E402
from tts.turkish_letters_catalog import encode_raw_audio_to_m4a  # noqa: E402

TESTS = (
    ("01_hodgamlik", "Hodgâmlık", ("Hodgamlık.", "/hodɡaːmˈɫɯk/", "/hodɡʲaːmˈɫɯk/", "Hodgâmlık.")),
    ("02_tezgah", "Tezgâh", ("Tezgah.", "/tezˈɡaːh/", "/tezˈɡʲaːh/", "Tezgâh.")),
    ("03_gafil", "Gâfil", ("Gafil.", "/ɡaːˈfil/", "/ɡʲaːˈfil/", "Gâfil.")),
    ("04_yegane", "Yegâne", ("Yegane.", "/jeɡaːˈne/", "/jeɡʲaːˈne/", "Yegâne.")),
    ("05_rengarenk", "Rengârenk", ("Rengarenk.", "/ɾeŋɡaːˈɾeŋk/", "/ɾeŋɡʲaːˈɾeŋk/", "Rengârenk.")),
)

LABELS = (
    ("a", "A · Şapkasız (ga)"),
    ("b", "B · Düz IPA (/ɡaː/)"),
    ("c", "C · Yumuşak IPA (/ɡʲaː/)"),
    ("d", "D · Orijinal (gâ)"),
)


def main() -> int:
    client = ElevenLabsClient()
    guard = CreditGuard(client, min_reserve=2000, max_spend=200)
    voice_id, vname = client.resolve_voice_id("Mert Can")
    base = Path("tools/tts_ab_compare/ga_fix")
    base.mkdir(parents=True, exist_ok=True)
    cards = []

    for idx, (stem, title, variants) in enumerate(TESTS, 1):
        slots = []
        for (cid, clabel), txt in zip(LABELS, variants):
            out = base / f"{stem}_{cid}.m4a"
            guard.check_before(len(txt))
            raw, cost = client.synthesize(txt, voice_id, "eleven_v4")
            guard.record_spend(cost)
            dur, sz = encode_raw_audio_to_m4a(raw, ".mp3", out, bitrate="48k")
            slots.append(
                f'<div class="slot"><div class="sh"><strong>{html.escape(clabel)}</strong>'
                f' <code>{html.escape(txt)}</code> <span class="m">{dur:.2f}s · {cost} kr</span></div>'
                f'<audio controls preload="metadata" data-w="{idx}" src="ga_fix/{out.name}"></audio></div>'
            )
        cards.append(
            f'<article class="card"><div class="top"><h3>{idx:02d}. {html.escape(title)}</h3>'
            f'<button type="button" class="seq" onclick="playSeq({idx})">Sırayla A→D Çal</button></div>'
            f'<div class="grid">{"".join(slots)}</div></article>'
        )

    rem = guard.sync_balance()
    out_html = Path("tools/tts_ab_compare/ga_fix_test.html")
    out_html.write_text(
        f"""<!doctype html><html lang="tr"><head><meta charset="utf-8"><title>Cühela · gâ Telaffuz Çözüm Testi</title>
<style>body{{font-family:system-ui,sans-serif;background:#FAF6F0;color:#1E2A24;max-width:1060px;margin:24px auto;padding:0 16px}}
h1,h3{{color:#2A6B5C;font-family:Georgia,serif}}.card,.bar{{background:#fff;border:1px solid #E5DDD0;border-radius:12px;padding:14px;margin-bottom:14px}}
.top{{display:flex;justify-content:space-between;align-items:center}}.grid{{display:grid;grid-template-columns:repeat(auto-fit,minmax(220px,1fr));gap:10px;margin-top:10px}}
.slot{{background:#FCFBF8;border:1px solid #E5DDD0;border-radius:8px;padding:8px}}.sh{{font-size:.82rem;margin-bottom:6px}}.m{{color:#5D6A62}}
audio{{width:100%;height:34px}}.seq{{background:#2A6B5C;color:#fff;border:none;border-radius:8px;padding:6px 12px;cursor:pointer;font-weight:600}}</style>
</head><body><h1>Eleven v4 · gâ Telaffuz Çözüm Testi ({html.escape(vname)})</h1>
<div class="bar">Harcanan: <strong>{guard.spent_credits}</strong> kredi · Kalan: <strong>{rem:,}</strong> · <a href="pilot_letters_ga.html">← 29 Harf Pilotuna Dön</a></div>
{"".join(cards)}
<script>async function playSeq(w){{document.querySelectorAll('audio').forEach(a=>{{a.pause();a.currentTime=0}});
for(const a of document.querySelectorAll('audio[data-w="'+w+'"]')){{a.currentTime=0;await a.play().catch(()=>{{}});await new Promise(r=>a.onended=()=>setTimeout(r,350));}}}}</script>
</body></html>""",
        encoding="utf-8",
    )
    print(f"GA_TEST_OK | spent={guard.spent_credits} | remaining={rem:,} | html={out_html}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
