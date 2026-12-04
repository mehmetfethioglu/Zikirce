#!/usr/bin/env python3
"""Resumable batch+silence-split generator for separate Cühela word (w/) and meaning (m/) .m4a clips."""

from __future__ import annotations

import argparse
import inspect
import json
from pathlib import Path
import threading
import time
from typing import Any
import zipfile

from tts.audio_postprocess import (
    check_pcm_not_silent,
    encode_m4a,
    pcm_to_wav,
    require_ffmpeg,
    validate_clip_duration,
)
from tts.batch_splitter import detect_speech_segments, split_batch_pcm_with_diag
from tts.corpus_catalog import CorpusWordEntry, load_corpus_words
from tts.corpus_preview_html import write_corpus_preview_html
from tts.dictionary_priority_catalog import load_corpus_plus_priority_dictionary
from tts.cuhela_tts_config import (
    DEFAULT_VOICE,
    build_isolated_meaning_prompt,
    build_isolated_word_prompt,
    build_meaning_batch_prompt,
    build_word_batch_prompt,
    compute_max_output_tokens,
    load_pronunciation_overrides,
)
from tts.cloud_gemini_tts_client import CloudGeminiTtsClient
from tts.gemini_tts_client import GeminiTtsClient, TtsSynthesizer
from tts.parallel_batch import run_chunks_parallel

DEFAULT_CORPUS = Path("assets/data/risale_corpus.json.gz")
_STATE_LOCK = threading.Lock()


class DailyQuotaExceededError(RuntimeError):
    """Raised when Gemini API returns a per-day quota exhaustion error."""


class FatalApiError(RuntimeError):
    """Raised on non-retryable auth/request errors so batches fail fast on call #1."""


class BudgetExceededError(RuntimeError):
    """Raised when cumulative billed audio cost reaches --max-usd."""


def _current_usd(stats: dict[str, float]) -> float:
    return float(stats["billed_sec"]) / 3600.0 * 0.90


def _call_synth_with_budget(
    synthesizer: TtsSynthesizer,
    prompt: str,
    voice: str,
    max_tokens: int,
    pacing_sec: float,
    stats: dict[str, float],
    max_usd: float,
) -> bytes:
    with _STATE_LOCK:
        usd = _current_usd(stats)
    if max_usd > 0 and usd >= max_usd:
        raise BudgetExceededError(f"Maliyet sınırı aşıldı (${usd:.3f} >= ${max_usd:.2f}).")
    if pacing_sec > 0:
        time.sleep(pacing_sec)
    params = inspect.signature(synthesizer.synthesize_pcm).parameters
    pcm = synthesizer.synthesize_pcm(prompt=prompt, voice_name=voice, max_output_tokens=max_tokens) if "max_output_tokens" in params else synthesizer.synthesize_pcm(prompt=prompt, voice_name=voice)
    with _STATE_LOCK:
        stats["api_calls"] += 1
        stats["billed_sec"] += len(pcm) / 48000.0
    return pcm


def _is_daily_quota_error(exc: Exception) -> bool:
    msg = str(exc)
    return "429" in msg and ("PerDay" in msg or "GenerateRequestsPerDay" in msg)


def _is_fatal_api_error(exc: Exception) -> bool:
    msg = str(exc).upper()
    return any(
        tok in msg
        for tok in ("400", "401", "403", "404", "API_KEY_INVALID", "PERMISSION_DENIED", "UNAUTHENTICATED", "SERVICE_DISABLED")
    )


def _encode_pcm_clip(pcm: bytes, m4a_path: Path, bitrate: str) -> int:
    wav_path = m4a_path.with_suffix(".tmp.wav")
    try:
        pcm_to_wav(pcm, wav_path)
        artifact = encode_m4a(wav_path, m4a_path, bitrate=bitrate, remove_wav=True)
        return artifact.m4a_bytes
    finally:
        if wav_path.exists():
            wav_path.unlink(missing_ok=True)


def _generate_single_clip(
    synthesizer: TtsSynthesizer, entry: CorpusWordEntry, kind: str, m4a_path: Path,
    voice: str, bitrate: str, pacing_sec: float, stats: dict[str, float], max_usd: float, max_attempts: int = 3,
) -> tuple[int, str | None]:
    text = entry.tts_word if kind == "word" else entry.tts_meaning
    prompt = build_isolated_word_prompt(text) if kind == "word" else build_isolated_meaning_prompt(text)
    max_tokens = compute_max_output_tokens([text], kind)
    last_error = "Bilinmeyen hata"
    for attempt in range(1, max_attempts + 1):
        try:
            print(f"-> [{kind}] tekil isteniyor: {entry.display}...", flush=True)
            pcm = _call_synth_with_budget(synthesizer, prompt, voice, max_tokens, pacing_sec, stats, max_usd)
            if not check_pcm_not_silent(pcm):
                last_error = "Sessiz PCM çıktısı"
                print(f"!! [{kind}] {entry.display}: {last_error}", flush=True)
                continue
            slices, _ = split_batch_pcm_with_diag(pcm, [text], kind=kind)
            if slices:
                pcm = slices[0]
            else:
                spans = detect_speech_segments(pcm, min_gap_sec=1.5, pad_sec=0.025)
                if spans:
                    pcm = pcm[spans[0][0] : spans[-1][1]]
            dur = len(pcm) / 48000.0
            dur_err = validate_clip_duration(dur, kind=kind, text=text)
            if dur_err:
                last_error = dur_err
                print(f"!! [{kind}] {entry.display}: {last_error}", flush=True)
                if (kind == "word" and dur > 10.0) or (kind == "meaning" and dur > 20.0):
                    break
                continue
            nbytes = _encode_pcm_clip(pcm, m4a_path, bitrate)
            print(f"<- [{kind}] PCM {dur:.1f} sn | +1 .m4a kaydedildi ({entry.audio_id})", flush=True)
            return nbytes, None
        except (DailyQuotaExceededError, FatalApiError, BudgetExceededError):
            raise
        except Exception as exc:
            if _is_daily_quota_error(exc):
                raise DailyQuotaExceededError(str(exc)) from exc
            if _is_fatal_api_error(exc):
                raise FatalApiError(str(exc)) from exc
            last_error = f"Deneme {attempt}: {exc}"
            print(f"!! [{kind}] {entry.display} API hatası: {last_error}", flush=True)
    return 0, last_error


def _process_batch_recursive(
    chunk: list[CorpusWordEntry], kind: str, synthesizer: TtsSynthesizer, out_dir: Path,
    voice: str, bitrate: str, pacing_sec: float, failures: list[dict[str, str]], stats: dict[str, float], max_usd: float,
) -> None:
    folder = "w" if kind == "word" else "m"
    if len(chunk) == 1:
        entry = chunk[0]
        _, err = _generate_single_clip(
            synthesizer, entry, kind, out_dir / folder / f"{entry.audio_id}.m4a", voice, bitrate, pacing_sec, stats, max_usd
        )
        if err:
            with _STATE_LOCK:
                failures.append({"key": entry.key, "audio_id": entry.audio_id, "kind": kind, "error": err})
        return

    texts = [e.tts_word if kind == "word" else e.tts_meaning for e in chunk]
    prompt = build_word_batch_prompt(texts) if kind == "word" else build_meaning_batch_prompt(texts)
    max_tokens = compute_max_output_tokens(texts, kind)
    print(f"-> [{kind}] {len(chunk)} öğe isteniyor ({chunk[0].display}..{chunk[-1].display}, max_tok={max_tokens})...", flush=True)
    try:
        pcm = _call_synth_with_budget(synthesizer, prompt, voice, max_tokens, pacing_sec, stats, max_usd)
    except (DailyQuotaExceededError, FatalApiError, BudgetExceededError):
        raise
    except Exception as exc:
        if _is_daily_quota_error(exc):
            raise DailyQuotaExceededError(str(exc)) from exc
        if _is_fatal_api_error(exc):
            raise FatalApiError(str(exc)) from exc
        if "inline_data" in str(exc):
            print(f"!! [{kind}] {exc} -> izole etmek için ikiye bölünüyor", flush=True)
            with _STATE_LOCK:
                stats["bisections"] += 1
            mid = len(chunk) // 2
            _process_batch_recursive(chunk[:mid], kind, synthesizer, out_dir, voice, bitrate, pacing_sec, failures, stats, max_usd)
            _process_batch_recursive(chunk[mid:], kind, synthesizer, out_dir, voice, bitrate, pacing_sec, failures, stats, max_usd)
            return
        print(f"!! [{kind}] API hatası ({len(chunk)} öğe atlandı, ikiye bölünmedi): {exc}", flush=True)
        with _STATE_LOCK:
            for entry in chunk:
                failures.append({"key": entry.key, "audio_id": entry.audio_id, "kind": kind, "error": str(exc)})
        return

    dur = len(pcm) / 48000.0
    slices, diag = split_batch_pcm_with_diag(pcm, texts, kind=kind)
    print(f"<- [{kind}] PCM {dur:.1f} sn | {diag}", flush=True)
    if slices is not None:
        for entry, clip_pcm in zip(chunk, slices):
            _encode_pcm_clip(clip_pcm, out_dir / folder / f"{entry.audio_id}.m4a", bitrate)
        print(f"   +{len(slices)} .m4a kaydedildi ({folder}/)", flush=True)
        return

    with _STATE_LOCK:
        stats["bisections"] += 1
    mid = len(chunk) // 2
    print(f"   ↳ ikiye bölünüyor: {mid} + {len(chunk) - mid}", flush=True)
    _process_batch_recursive(chunk[:mid], kind, synthesizer, out_dir, voice, bitrate, pacing_sec, failures, stats, max_usd)
    _process_batch_recursive(chunk[mid:], kind, synthesizer, out_dir, voice, bitrate, pacing_sec, failures, stats, max_usd)


def _write_manifest(
    entries: list[CorpusWordEntry], out_dir: Path, voice: str, bitrate: str,
    failures: list[dict[str, str]], stats: dict[str, int],
) -> dict[str, Any]:
    records: list[dict[str, Any]] = []
    for entry in entries:
        w_rel, m_rel = f"w/{entry.audio_id}.m4a", f"m/{entry.audio_id}.m4a"
        w_path, m_path = out_dir / w_rel, out_dir / m_rel
        if w_path.exists() and m_path.exists() and w_path.stat().st_size > 0 and m_path.stat().st_size > 0:
            records.append({
                "key": entry.key, "audio_id": entry.audio_id, "display": entry.display,
                "tts_word": entry.tts_word, "tts_meaning": entry.tts_meaning,
                "word_rel": w_rel, "meaning_rel": m_rel,
                "word_bytes": w_path.stat().st_size, "meaning_bytes": m_path.stat().st_size,
                "pack_ids": list(entry.pack_ids),
            })
    with _STATE_LOCK:
        manifest = {
            "version": 1, "voice": voice, "bitrate": bitrate,
            "wordCount": len(records), "failedClipCount": len(failures),
            "bisections": int(stats["bisections"]),
            "billedUsd": round(_current_usd(stats), 4),
            "quotaStopped": bool(stats["quota_stopped"]),
            "budgetStopped": bool(stats["budget_stopped"]),
            "entries": records,
        }
        tmp_manifest = out_dir / "audio_manifest.json.tmp"
        tmp_manifest.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
        tmp_manifest.replace(out_dir / "audio_manifest.json")
        if failures:
            (out_dir / "failed_clips.jsonl").write_text("\n".join(json.dumps(f, ensure_ascii=False) for f in failures) + "\n", encoding="utf-8")
        else:
            (out_dir / "failed_clips.jsonl").unlink(missing_ok=True)
        write_corpus_preview_html(out_dir, records, voice=voice)
    return manifest


def run_batch(
    entries: list[CorpusWordEntry], synthesizer: TtsSynthesizer, out_dir: Path,
    voice: str = DEFAULT_VOICE, bitrate: str = "32k", workers: int = 1, overwrite: bool = False,
    word_batch_size: int = 12, meaning_batch_size: int = 10, pacing_sec: float = 0.0, max_usd: float = 10.00,
) -> dict[str, Any]:
    """Generate separate word & meaning clips in batch+bisect mode and save manifest incrementally."""
    out_dir.mkdir(parents=True, exist_ok=True)
    failures: list[dict[str, str]] = []
    stats: dict[str, float] = {
        "api_calls": 0, "bisections": 0, "billed_sec": 0.0, "quota_stopped": 0, "budget_stopped": 0,
    }

    def _pending(folder: str) -> list[CorpusWordEntry]:
        if overwrite:
            return list(entries)
        return [e for e in entries if not ((out_dir / folder / f"{e.audio_id}.m4a").exists() and (out_dir / folder / f"{e.audio_id}.m4a").stat().st_size > 0)]

    try:
        for kind, folder, bsize in (("word", "w", word_batch_size), ("meaning", "m", meaning_batch_size)):
            todo = _pending(folder)
            print(f"[{kind}] Bekleyen: {len(todo)} / {len(entries)}", flush=True)
            step, done_count = max(1, bsize), 0
            def _on_done(n: int) -> None:
                nonlocal done_count
                done_count += n
                _write_manifest(entries, out_dir, voice, bitrate, failures, stats)
                with _STATE_LOCK:
                    usd, calls, bis, errs = _current_usd(stats), int(stats["api_calls"]), int(stats["bisections"]), len(failures)
                print(f"  [{kind}] {done_count}/{len(todo)} | API: {calls} | ikiye bölme: {bis} | hata: {errs} | maliyet: ${usd:.3f}/${max_usd:.2f}", flush=True)
            if workers <= 1:
                for idx in range(0, len(todo), step):
                    batch = todo[idx : idx + step]
                    _process_batch_recursive(batch, kind, synthesizer, out_dir, voice, bitrate, pacing_sec, failures, stats, max_usd)
                    _on_done(len(batch))
            else:
                chunks = [todo[idx : idx + step] for idx in range(0, len(todo), step)]
                run_chunks_parallel(chunks, workers, lambda ch: _process_batch_recursive(ch, kind, synthesizer, out_dir, voice, bitrate, pacing_sec, failures, stats, max_usd), _on_done, threading.Event(), (DailyQuotaExceededError, FatalApiError, BudgetExceededError))
    except DailyQuotaExceededError as exc:
        stats["quota_stopped"] = 1
        print(f"Günlük kota doldu; ilerleme güvenle kaydediliyor: {exc}", flush=True)
    except BudgetExceededError as exc:
        stats["budget_stopped"] = 1
        print(f"Maliyet freni devrede; ilerleme güvenle kaydedildi: {exc}", flush=True)
    except FatalApiError as exc:
        print(f"Ölümcül API hatası (anında durduruldu): {exc}", flush=True)
        raise
    finally:
        manifest = _write_manifest(entries, out_dir, voice, bitrate, failures, stats)
    return manifest


def _build_zip(out_dir: Path) -> Path:
    zip_path = out_dir / "audio_pack_v1.zip"
    with zipfile.ZipFile(zip_path, "w", compression=zipfile.ZIP_DEFLATED) as zf:
        zf.write(out_dir / "audio_manifest.json", arcname="audio_manifest.json")
        for folder in ("w", "m"):
            sub = out_dir / folder
            if sub.exists():
                for clip in sorted(sub.glob("*.m4a")):
                    zf.write(clip, arcname=f"{folder}/{clip.name}")
    return zip_path


def _run_dry_run(entries: list[CorpusWordEntry], args: argparse.Namespace) -> int:
    ffmpeg_bin = require_ffmpeg()
    out_dir = Path(args.out)
    def _is_pending(folder: str, aid: str) -> bool:
        p = out_dir / folder / f"{aid}.m4a"
        return args.overwrite or not (p.exists() and p.stat().st_size > 0)
    pending_w = [e for e in entries if _is_pending("w", e.audio_id)]
    pending_m = [e for e in entries if _is_pending("m", e.audio_id)]
    ids = {e.audio_id for e in entries}
    empty_meanings = [e.key for e in entries if not e.tts_meaning.strip()]
    est_sec = (sum(len(e.tts_word) for e in pending_w) + sum(len(e.tts_meaning) for e in pending_m)) / 13.5 + len(pending_w) * 0.4 + len(pending_m) * 0.7
    kbps = int(args.bitrate.rstrip("k"))
    est_mb = est_sec * (kbps * 1000 / 8.0) / (1024 * 1024)
    est_usd = est_sec * 25.0 / 1_000_000.0 * 10.0
    w_calls = (len(pending_w) + args.word_batch_size - 1) // max(1, args.word_batch_size)
    m_calls = (len(pending_m) + args.meaning_batch_size - 1) // max(1, args.meaning_batch_size)
    print(f"[DRY-RUN] voice={args.voice} | model={args.model} | bitrate={args.bitrate} | ffmpeg={ffmpeg_bin}")
    print(f"Kelime: {len(entries)} | Bekleyen: {len(pending_w)}w + {len(pending_m)}m | Tahmini toplu API isteği: ~{w_calls + m_calls} ({w_calls}w + {m_calls}m)")
    print(f"Audio ID çakışması: {len(entries) - len(ids)} | Boş anlam: {len(empty_meanings)}")
    print(f"Tahmini yeni ses: {est_sec / 3600:.2f} saat | AAC {args.bitrate}: ~{est_mb:.1f} MB | Maliyet: ~${est_usd:.2f}")
    return 1 if (len(entries) != len(ids) or empty_meanings) else 0


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Cühela Batch+Silence-Split Corpus TTS Üreticisi")
    parser.add_argument("--corpus", default=str(DEFAULT_CORPUS))
    parser.add_argument("--dictionary", default="assets/data/dictionary.tsv.gz")
    parser.add_argument("--dictionary-next", type=int, default=0, help="Mevcut korpusa ek olarak sözlükten öncelikli N kelime ekle")
    parser.add_argument("--pack", default=None)
    parser.add_argument("--all", action="store_true")
    parser.add_argument("--limit", type=int, default=0)
    parser.add_argument("--backend", default="cloud", choices=("cloud", "aistudio"))
    parser.add_argument("--project", default="cuhela")
    parser.add_argument("--voice", default=DEFAULT_VOICE)
    parser.add_argument("--model", default=None)
    parser.add_argument("--bitrate", default="32k", choices=("24k", "32k", "48k"))
    parser.add_argument("--word-batch-size", type=int, default=8)
    parser.add_argument("--meaning-batch-size", type=int, default=6)
    parser.add_argument("--pacing", type=float, default=None)
    parser.add_argument("--workers", type=int, default=1)
    parser.add_argument("--max-usd", type=float, default=10.00, help="Sert maliyet tavanı (USD)")
    parser.add_argument("--single-mode", action="store_true", help="Batch yerine tek tek üret")
    parser.add_argument("--probe", action="store_true", help="1 kelime + 1 anlam ile 5 sn canlı doğrulama")
    parser.add_argument("--out", default="tools/tts_corpus_out")
    parser.add_argument("--overwrite", action="store_true")
    parser.add_argument("--zip", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    args = parser.parse_args(argv)

    if args.model is None:
        args.model = "gemini-2.5-flash-tts" if args.backend == "cloud" else "gemini-2.5-flash-preview-tts"
    if args.pacing is None:
        args.pacing = 0.4 if args.backend == "cloud" else 6.5
    if args.probe:
        args.limit, args.word_batch_size, args.meaning_batch_size, args.pacing = 1, 1, 1, 0.0
    elif args.single_mode:
        args.word_batch_size, args.meaning_batch_size = 1, 1
    overrides = load_pronunciation_overrides()
    if args.dictionary_next > 0:
        entries, pstats = load_corpus_plus_priority_dictionary(Path(args.corpus), Path(args.dictionary), Path(args.out), next_count=args.dictionary_next, overrides=overrides)
        print(f"[Öncelik] Taban: {pstats['base_count']} | Seçilen: {pstats['selected_count']} (nadir harf: {pstats['scarce_count']}, 27-Soru temiz: {pstats['daily_clean_count']}, Risale frekanslı: {pstats['with_risale_freq_count']})")
    else:
        pack_ids = None if (args.all or not args.pack) else [p.strip() for p in args.pack.split(",") if p.strip()]
        entries = load_corpus_words(Path(args.corpus), overrides=overrides, pack_ids=pack_ids)
    if args.limit > 0:
        entries = entries[: args.limit]
    if args.dry_run:
        return _run_dry_run(entries, args)

    require_ffmpeg()
    client: TtsSynthesizer = CloudGeminiTtsClient(project_id=args.project, model=args.model) if args.backend == "cloud" else GeminiTtsClient(model=args.model)
    out_dir = Path(args.out)
    manifest = run_batch(entries, client, out_dir, voice=args.voice, bitrate=args.bitrate, workers=args.workers, overwrite=args.overwrite, word_batch_size=args.word_batch_size, meaning_batch_size=args.meaning_batch_size, pacing_sec=args.pacing, max_usd=args.max_usd)
    if args.zip:
        zp = _build_zip(out_dir)
        print(f"Zip paketi hazır: {zp} ({zp.stat().st_size / (1024 * 1024):.1f} MB)", flush=True)
    print(f"Tamamlandı: {manifest['wordCount']} kelime | ikiye bölme: {manifest['bisections']} | hata: {manifest['failedClipCount']}", flush=True)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
