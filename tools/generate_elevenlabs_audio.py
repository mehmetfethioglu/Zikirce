#!/usr/bin/env python3
"""Credit-safe resumable ElevenLabs (v4 words/letters + v4_turbo meanings) audio generator."""

from __future__ import annotations

import argparse
from concurrent.futures import ThreadPoolExecutor, as_completed
import json
from pathlib import Path
import shutil
import sys
import threading

sys.path.insert(0, str(Path(__file__).resolve().parent))
from tts.audio_postprocess import validate_clip_duration  # noqa: E402
from tts.dictionary_priority_catalog import load_corpus_plus_priority_dictionary  # noqa: E402
from tts.elevenlabs_client import (  # noqa: E402
    CreditBudgetExhaustedError,
    CreditGuard,
    CreditRateMismatchError,
    ElevenLabsClient,
    estimate_credit_cost,
)
from tts.frequency_expansion_queue import load_frequency_expansion_queue  # noqa: E402
from tts.turkish_letters_catalog import (  # noqa: E402
    TURKISH_LETTERS,
    encode_raw_audio_to_m4a,
    format_meaning_for_v4,
    format_word_for_v4,
    load_elevenlabs_overrides,
    write_pilot_letters_html,
)

PILOT_GA_KEYS = ("HODGAMLIK", "TEZGAH", "GAFİL", "YEGANE", "RENGARENK")


def _load_manifest(path: Path) -> tuple[dict[str, dict], dict[str, dict]]:
    if path.exists():
        try:
            raw = json.loads(path.read_text(encoding="utf-8"))
            by_id = {str(x["audio_id"]): x for x in raw.get("entries", []) if isinstance(x, dict) and "audio_id" in x}
            return dict(raw.get("letters", {})), by_id
        except json.JSONDecodeError:
            pass
    return {}, {}


def _save_manifest(path: Path, letters: dict[str, dict], by_id: dict[str, dict], stats: dict) -> None:
    path.parent.mkdir(parents=True, exist_ok=True)
    tmp = path.with_suffix(".json.tmp")
    payload = {"letters": letters, "entries": list(by_id.values()), "stats": stats}
    tmp.write_text(json.dumps(payload, ensure_ascii=False, indent=2), encoding="utf-8")
    tmp.replace(path)


def _run_dry(args: argparse.Namespace, entries: list, overrides: dict[str, str], q_summary: dict | None = None) -> int:
    w_chars = sum(len(format_word_for_v4(e.key, e.display, overrides)) for e in entries)
    m_chars = sum(len(format_meaning_for_v4(e.tts_meaning)) for e in entries)
    l_chars = sum(len(lt.spoken_text) for lt in TURKISH_LETTERS)
    ga_hits = [e.display for e in entries if "gâ" in e.display.lower()]
    est_total = l_chars + w_chars + (m_chars + 1) // 2
    print(f"[DRY-RUN] queue={args.queue} | word_model={args.word_model} (1.0x) | meaning_model={args.meaning_model} (0.5x) | workers={args.workers} | batch={args.batch_size}")
    print(f"  Kredi Kilidi  : max_credits={args.max_credits:,} | min_reserve={args.min_reserve:,}")
    if q_summary:
        emp_words = int(args.max_credits / 10.18) if args.max_credits > 0 else len(entries)
        print(
            f"  Kuyruk Özeti  : mevcut={q_summary['existing_count']:,} | kalan_toplam={q_summary['total_remaining']:,} | "
            f"kuyruk={q_summary['queued_count']:,} | ~10.18 kredi/çift tahmini≈{emp_words:,} kelime"
        )
        print(
            f"  Bant Dağılımı : Band0(Risale)={q_summary['band_0_risale']:,} | "
            f"Band1(Hadis)={q_summary['band_1_hadith']:,} | "
            f"Band2(Tier1 f=0)={q_summary['band_2_tier1_freq0']:,} | "
            f"Band3(Tier2 f=0)={q_summary['band_3_tier2_freq0']:,} | "
            f"Band4(gürültü/stop)={q_summary['band_4_noise']:,}"
        )
        print("  İlk 20 Kelime (en sık -> en az sık):")
        for idx, item in enumerate(q_summary.get("top_preview", []), 1):
            print(
                f"    {idx:2d}. {item['display']} ({item['key']}) | "
                f"risale={item['risale_freq']} hadis={item['hadith_freq']} kitap={item['book_spread']} tier={item['tier']} band={item['band']}"
            )
    print(f"  Harfler       : {len(TURKISH_LETTERS)} klip | {l_chars} krk -> ~{l_chars} kredi")
    print(f"  Kelimeler (w/): {len(entries)} klip | {w_chars:,} krk -> ~{w_chars:,} kredi")
    print(f"  Anlamlar  (m/): {len(entries)} klip | {m_chars:,} krk -> ~{(m_chars + 1)//2:,} kredi (0.5x)")
    print(f"  TAM KUYRUK    : {len(TURKISH_LETTERS) + 2*len(entries):,} klip -> ~{est_total:,} kredi")
    print(f"  gâ->ga kuralı : {len(ga_hits)} kelime -> {', '.join(ga_hits[:10])} ...")
    return 0


def _synth_clip(
    client: ElevenLabsClient, guard: CreditGuard, text: str, voice_id: str, model_id: str, out_m4a: Path, kind: str, bitrate: str
) -> tuple[float, int, int]:
    guard.check_before(estimate_credit_cost(text, model_id))
    raw, cost = client.synthesize(text, voice_id, model_id)
    guard.record_spend(cost)
    dur, sz = encode_raw_audio_to_m4a(raw, ".mp3", out_m4a, bitrate=bitrate)
    if kind in ("word", "meaning"):
        err = validate_clip_duration(dur, kind, text)
        if err:
            print(f"  WARN {out_m4a.name}: {err}", flush=True)
    return dur, sz, cost


def _ensure_letters(
    args: argparse.Namespace, client: ElevenLabsClient, guard: CreditGuard, voice_id: str, out_root: Path, letters: dict[str, dict]
) -> None:
    for lt in TURKISH_LETTERS:
        rel = f"letters/{lt.slug}.m4a"
        p = out_root / rel
        if args.overwrite or lt.letter not in letters or not p.exists():
            dur, sz, _ = _synth_clip(client, guard, lt.spoken_text, voice_id, args.word_model, p, "letter", args.bitrate)
            letters[lt.letter] = {"slug": lt.slug, "spoken": lt.spoken_text, "rel": rel, "dur": dur, "bytes": sz}


def _run_pilot(args: argparse.Namespace, entries: list, overrides: dict[str, str], client: ElevenLabsClient, guard: CreditGuard, voice_id: str, out_root: Path, letters: dict[str, dict], by_id: dict[str, dict]) -> int:
    w_txt, m_txt = "Zülcelâl.", "Sonsuz haşmet ve yücelik sahibi Allah."
    guard.check_before(len(w_txt) + len(m_txt))
    _, w_cost = client.synthesize(w_txt, voice_id, args.word_model)
    guard.record_spend(w_cost)
    _, m_cost = client.synthesize(m_txt, voice_id, args.meaning_model)
    rem = guard.record_spend(m_cost)
    ratio = m_cost / float(len(m_txt))
    print(f"RATE_LOCK: v4({len(w_txt)})->{w_cost} kredi | {args.meaning_model}({len(m_txt)})->{m_cost} kredi ({ratio:.2f}x) | kalan~{rem:,}")
    if ratio > 0.55:
        raise CreditRateMismatchError(f"{args.meaning_model} API'de {ratio:.2f}x ücretlendirdi; 0.5x bekleniyordu.")

    _ensure_letters(args, client, guard, voice_id, out_root, letters)
    preview_dir = Path("tools/tts_ab_compare/pilot_preview")
    preview_dir.mkdir(parents=True, exist_ok=True)
    letter_items = []
    for lt in TURKISH_LETTERS:
        it = letters[lt.letter]
        dst = preview_dir / f"letter_{lt.slug}.m4a"
        shutil.copy2(out_root / it["rel"], dst)
        letter_items.append({"letter": lt.letter, "spoken": lt.spoken_text, "rel": f"pilot_preview/{dst.name}", "dur": it["dur"]})

    by_key, ga_items = {e.key: e for e in entries}, []
    for k in PILOT_GA_KEYS:
        e = by_key[k]
        sent = format_word_for_v4(e.key, e.display, overrides)
        src = out_root / f"pilot_ga/{e.audio_id}.m4a"
        dur, _, _ = _synth_clip(client, guard, sent, voice_id, args.word_model, src, "word", args.bitrate)
        dst = preview_dir / f"ga_{e.audio_id}.m4a"
        shutil.copy2(src, dst)
        ga_items.append({"display": e.display, "sent": sent, "rel": f"pilot_preview/{dst.name}", "dur": dur})

    html_path = write_pilot_letters_html(Path("tools/tts_ab_compare/pilot_letters_ga.html"), letter_items, ga_items)
    _save_manifest(out_root / "audio_manifest.json", letters, by_id, {"spent": guard.spent_credits, "remaining": guard.sync_balance()})
    print(f"PILOT_OK | kalan_kredi={guard.est_remaining:,} | harcanan={guard.spent_credits:,} | html={html_path}")
    return 0


def _process_entry(
    args: argparse.Namespace, e: object, existing: dict | None, overrides: dict[str, str], client: ElevenLabsClient, guard: CreditGuard, voice_id: str, out_root: Path, stop_ev: threading.Event
) -> dict | None:
    if stop_ev.is_set():
        return None
    rec = dict(existing or {"key": e.key, "audio_id": e.audio_id, "display": e.display})
    w_rel, m_rel = f"w/{e.audio_id}.m4a", f"m/{e.audio_id}.m4a"
    if args.overwrite or not (out_root / w_rel).exists() or "word_rel" not in rec:
        dur, sz, _ = _synth_clip(client, guard, format_word_for_v4(e.key, e.display, overrides), voice_id, args.word_model, out_root / w_rel, "word", args.bitrate)
        rec.update({"word_rel": w_rel, "word_dur": dur, "word_bytes": sz})
    if stop_ev.is_set():
        return rec
    if args.overwrite or not (out_root / m_rel).exists() or "meaning_rel" not in rec:
        m_txt = format_meaning_for_v4(e.tts_meaning)
        dur, sz, _ = _synth_clip(client, guard, m_txt, voice_id, args.meaning_model, out_root / m_rel, "meaning", args.bitrate)
        rec.update({"meaning_rel": m_rel, "meaning_dur": dur, "meaning_bytes": sz})
    return rec


def _is_pair_complete(out_root: Path, audio_id: str) -> bool:
    w_path, m_path = out_root / f"w/{audio_id}.m4a", out_root / f"m/{audio_id}.m4a"
    return w_path.exists() and w_path.stat().st_size > 0 and m_path.exists() and m_path.stat().st_size > 0


def _run_full(args: argparse.Namespace, entries: list, overrides: dict[str, str], client: ElevenLabsClient, guard: CreditGuard, voice_id: str, out_root: Path, letters: dict[str, dict], by_id: dict[str, dict]) -> int:
    _ensure_letters(args, client, guard, voice_id, out_root, letters)
    manifest_path = out_root / "audio_manifest.json"
    pending = entries if args.overwrite else [e for e in entries if not _is_pair_complete(out_root, e.audio_id)]
    batch_size = max(1, args.batch_size)
    print(f"QUEUE_READY | pending_count={len(pending):,} | batch_size={batch_size} | max_credits={guard.max_spend:,} | min_reserve={guard.min_reserve:,}", flush=True)
    lock, stop_ev, done, last_word = threading.Lock(), threading.Event(), 0, "-"
    try:
        with ThreadPoolExecutor(max_workers=max(1, args.workers)) as pool:
            for start in range(0, len(pending), batch_size):
                if stop_ev.is_set():
                    break
                chunk = pending[start : start + batch_size]
                futs = {
                    pool.submit(_process_entry, args, e, by_id.get(e.audio_id), overrides, client, guard, voice_id, out_root, stop_ev): e
                    for e in chunk
                }
                for fut in as_completed(futs):
                    try:
                        rec = fut.result()
                    except CreditBudgetExhaustedError as exc:
                        stop_ev.set()
                        for rem_fut in futs:
                            rem_fut.cancel()
                        print(f"DURDURULDU (Kredi Koruması): {exc}", flush=True)
                        break
                    if rec:
                        last_word = str(rec.get("display", last_word))
                        with lock:
                            by_id[rec["audio_id"]] = rec
                            done += 1
                _save_manifest(manifest_path, letters, by_id, {"spent": guard.spent_credits, "remaining": guard.est_remaining})
                print(f"[{done}/{len(pending)}] son='{last_word}' harcanan={guard.spent_credits:,} kalan~{guard.est_remaining:,}", flush=True)
    finally:
        stats = {"entries": len(by_id), "letters": len(letters), "spent": guard.spent_credits, "remaining": guard.sync_balance()}
        _save_manifest(manifest_path, letters, by_id, stats)
        print(f"ÖZET: entries={stats['entries']} letters={stats['letters']} harcanan={stats['spent']:,} kalan={stats['remaining']:,}", flush=True)
    return 0


def main(argv: list[str] | None = None) -> int:
    p = argparse.ArgumentParser(description="Credit-safe ElevenLabs v4 + v4 Turbo audio pipeline")
    p.add_argument("--mode", choices=("dry-run", "pilot", "full"), default="dry-run")
    p.add_argument("--queue", choices=("corpus", "freq-expansion"), default="corpus")
    p.add_argument("--voice", default="Mert Can")
    p.add_argument("--voice-id", default="")
    p.add_argument("--word-model", default="eleven_v4")
    p.add_argument("--meaning-model", default="eleven_v4_turbo")
    p.add_argument("--extra-count", type=int, default=3000)
    p.add_argument("--max-candidates", type=int, default=16000)
    p.add_argument("--batch-size", type=int, default=50)
    p.add_argument("--workers", type=int, default=4)
    p.add_argument("--out", default="tools/tts_corpus_out_v4")
    p.add_argument("--min-reserve", type=int, default=2000)
    p.add_argument("--max-credits", type=int, default=0)
    p.add_argument("--bitrate", default="48k")
    p.add_argument("--overwrite", action="store_true")
    args = p.parse_args(argv)

    overrides = load_elevenlabs_overrides()
    out_root = Path(args.out)
    q_summary: dict | None = None
    if args.queue == "freq-expansion":
        entries, q_summary = load_frequency_expansion_queue(
            Path("assets/data/dictionary.tsv.gz"), out_root, max_candidates=args.max_candidates, overrides=overrides
        )
    else:
        entries, _ = load_corpus_plus_priority_dictionary(
            Path("assets/data/risale_corpus.json.gz"), Path("assets/data/dictionary.tsv.gz"), Path("tools/tts_corpus_out"), args.extra_count
        )

    if args.mode == "dry-run":
        return _run_dry(args, entries, overrides, q_summary=q_summary)

    client = ElevenLabsClient()
    guard = CreditGuard(client, min_reserve=args.min_reserve, max_spend=args.max_credits, sync_every=50)
    if args.voice_id.strip():
        voice_id = args.voice_id.strip()
        try:
            resolved_name = client.get_voice_name(voice_id)
        except RuntimeError:
            resolved_name = args.voice
    else:
        voice_id, resolved_name = client.resolve_voice_id(args.voice)
    print(f"CONNECTED | tier={guard.tier} | remaining={guard.start_remaining:,} | voice={resolved_name} ({voice_id})", flush=True)
    letters, by_id = _load_manifest(out_root / "audio_manifest.json")
    if args.mode == "pilot":
        return _run_pilot(args, entries, overrides, client, guard, voice_id, out_root, letters, by_id)
    return _run_full(args, entries, overrides, client, guard, voice_id, out_root, letters, by_id)


if __name__ == "__main__":
    raise SystemExit(main())
