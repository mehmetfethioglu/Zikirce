#!/usr/bin/env python3
"""Cühela voice audition & 15 hardest Ottoman-Turkish words pilot CLI."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
import sys
from typing import Any

from tts.audio_postprocess import AudioArtifact, encode_m4a, pcm_to_wav, probe_wav_duration, require_ffmpeg
from tts.audition_html import write_audition_html
from tts.cuhela_tts_config import (
    ALL_KNOWN_VOICES,
    AUDITION_VOICES,
    DEFAULT_VOICE,
    HARDEST_WORDS,
    VoiceCandidate,
    build_audition_prompt,
    build_word_prompt,
    sanitize_meaning_for_tts,
)
from tts.gemini_tts_client import GeminiTtsClient, TtsSynthesizer


def _parse_voices(raw_voices: str | None) -> list[VoiceCandidate]:
    if not raw_voices:
        return list(AUDITION_VOICES)
    selected: list[VoiceCandidate] = []
    for token in raw_voices.split(","):
        name = token.strip()
        if not name:
            continue
        selected.append(
            ALL_KNOWN_VOICES.get(
                name,
                VoiceCandidate(name=name, gender="Özel", timbre_tr="Özel Ses", fit_note_tr="Kullanıcı seçimi"),
            )
        )
    return selected


def _synthesize_or_reuse(
    client: TtsSynthesizer,
    prompt: str,
    voice_name: str,
    wav_path: Path,
    m4a_path: Path,
    bitrate: str,
    overwrite: bool,
) -> AudioArtifact:
    if not overwrite and wav_path.exists() and m4a_path.exists() and m4a_path.stat().st_size > 0:
        return AudioArtifact(
            wav_path=wav_path,
            m4a_path=m4a_path,
            duration_sec=round(probe_wav_duration(wav_path), 2),
            m4a_bytes=m4a_path.stat().st_size,
        )
    pcm_bytes = client.synthesize_pcm(prompt=prompt, voice_name=voice_name)
    pcm_to_wav(pcm_bytes, wav_path)
    return encode_m4a(wav_path, m4a_path, bitrate=bitrate)


def _run_dry_run(args: argparse.Namespace, voices: list[VoiceCandidate]) -> int:
    ffmpeg_bin = require_ffmpeg()
    print(f"[DRY-RUN] model={args.model} | bitrate={args.bitrate} | ffmpeg={ffmpeg_bin}")
    if args.mode in ("audition", "all"):
        print(f"\n--- SES SEÇİMİ ({len(voices)} ses) ---")
        for v in voices:
            print(f"  - {v.name} ({v.gender}, {v.timbre_tr}): {v.fit_note_tr}")
        print("\nÖrnek Audition Prompt:\n" + build_audition_prompt())
    if args.mode in ("hardest", "all"):
        print(f"\n--- EN ZOR {len(HARDEST_WORDS)} KELİME (voice={args.voice}) ---")
        for i, w in enumerate(HARDEST_WORDS, 1):
            clean = sanitize_meaning_for_tts(w.raw_meaning)
            print(f"  {i:02d}. {w.display} [{w.category_tr}] -> {clean}")
        print("\nÖrnek Kelime Prompt (01):\n" + build_word_prompt(HARDEST_WORDS[0], not args.word_only))
    aud_sec = len(voices) * 22 if args.mode in ("audition", "all") else 0
    word_sec = len(HARDEST_WORDS) * (1.2 if args.word_only else 4.2) if args.mode in ("hardest", "all") else 0
    est_usd = (aud_sec + word_sec) * 25.0 / 1_000_000.0 * 10.0
    print(f"\nTahmini toplam ses: ~{aud_sec + word_sec:.0f} sn | Tahmini Gemini TTS maliyeti: ~${est_usd:.4f}")
    return 0


def _load_existing_manifest(manifest_path: Path) -> dict[str, Any]:
    if manifest_path.exists():
        try:
            return json.loads(manifest_path.read_text(encoding="utf-8"))
        except json.JSONDecodeError as exc:
            print(f"Uyarı: Mevcut manifest okunamadı ({exc}), sıfırdan yazılıyor.", file=sys.stderr)
    return {}


def main(argv: list[str] | None = None) -> int:
    parser = argparse.ArgumentParser(description="Cühela Gemini 2.5 Flash TTS Ses Seçimi & Zor Kelime Pilotu")
    parser.add_argument("--mode", choices=("audition", "hardest", "all"), default="audition")
    parser.add_argument("--voice", default=DEFAULT_VOICE, help="hardest modu için seçilen ses adı")
    parser.add_argument("--voices", default=None, help="audition modu için virgülle ayrılmış ses listesi")
    parser.add_argument("--model", default="gemini-2.5-flash-preview-tts")
    parser.add_argument("--bitrate", default="48k", choices=("32k", "48k"))
    parser.add_argument("--out", default="tools/tts_audition_out")
    parser.add_argument("--word-only", action="store_true", help="Yalnızca kelimeyi seslendir (anlamsız)")
    parser.add_argument("--overwrite", action="store_true", help="Var olan dosyaların üzerine yaz")
    parser.add_argument("--dry-run", action="store_true", help="API çağrısı yapmadan planı doğrula")
    args = parser.parse_args(argv)

    voices = _parse_voices(args.voices)
    if args.dry_run:
        return _run_dry_run(args, voices)

    require_ffmpeg()
    out_dir = Path(args.out)
    out_dir.mkdir(parents=True, exist_ok=True)
    manifest_path = out_dir / "manifest.json"
    existing = _load_existing_manifest(manifest_path)

    client = GeminiTtsClient(model=args.model)
    audition_items: list[dict[str, Any]] = list(existing.get("audition", []))
    word_items: list[dict[str, Any]] = list(existing.get("hardest", []))

    if args.mode in ("audition", "all"):
        audition_items = []
        prompt = build_audition_prompt()
        for v in voices:
            slug = v.name.lower()
            wav_rel, m4a_rel = f"audition/{slug}.wav", f"audition/{slug}.m4a"
            print(f"[Audition] {v.name} üretiliyor...")
            art = _synthesize_or_reuse(
                client, prompt, v.name, out_dir / wav_rel, out_dir / m4a_rel, args.bitrate, args.overwrite
            )
            audition_items.append({
                "voice": v.name, "gender": v.gender, "timbre_tr": v.timbre_tr,
                "fit_note_tr": v.fit_note_tr, "wav_rel": wav_rel, "m4a_rel": m4a_rel,
                "duration_sec": art.duration_sec, "m4a_bytes": art.m4a_bytes,
            })

    if args.mode in ("hardest", "all"):
        word_items = []
        voice_slug = args.voice.lower()
        for idx, word in enumerate(HARDEST_WORDS, 1):
            clean = sanitize_meaning_for_tts(word.raw_meaning)
            prompt = build_word_prompt(word, include_meaning=not args.word_only)
            stem = f"{idx:02d}_{word.key.lower()}_{voice_slug}"
            wav_rel, m4a_rel = f"hardest/{stem}.wav", f"hardest/{stem}.m4a"
            print(f"[Hardest {idx:02d}/{len(HARDEST_WORDS)}] {word.display} ({args.voice})...")
            art = _synthesize_or_reuse(
                client, prompt, args.voice, out_dir / wav_rel, out_dir / m4a_rel, args.bitrate, args.overwrite
            )
            word_items.append({
                "key": word.key, "display": word.display, "clean_meaning": clean,
                "category_tr": word.category_tr, "voice": args.voice,
                "wav_rel": wav_rel, "m4a_rel": m4a_rel,
                "duration_sec": art.duration_sec, "m4a_bytes": art.m4a_bytes,
            })

    manifest = {"model": args.model, "bitrate": args.bitrate, "audition": audition_items, "hardest": word_items}
    manifest_path.write_text(json.dumps(manifest, ensure_ascii=False, indent=2), encoding="utf-8")
    index_path = write_audition_html(out_dir, audition_items, word_items, args.model)
    print(f"\nTamamlandı! Dinleme sayfası: {index_path.resolve()}")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
