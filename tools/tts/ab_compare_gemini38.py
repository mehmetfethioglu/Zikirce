#!/usr/bin/env python3
"""Generate 15 hardest Ottoman-Turkish words individually via Gemini 3.8 Flash TTS."""

from __future__ import annotations

import argparse
from pathlib import Path
import sys

sys.path.insert(0, str(Path(__file__).resolve().parents[1]))
from tts.ab_compare_html import STEMS, build_comparison_html  # noqa: E402
from tts.audio_postprocess import (  # noqa: E402
    check_pcm_not_silent,
    pcm_to_wav,
    probe_wav_duration,
    validate_clip_duration,
)
from tts.cloud_gemini_tts_client import _strip_wav_header_if_present  # noqa: E402
from tts.cuhela_tts_config import HARDEST_WORDS  # noqa: E402
from tts.gemini_tts_client import (  # noqa: E402
    _extract_pcm_bytes,
    _is_transient_error,
    _retry_delay_seconds,
    resolve_api_key,
)
import time  # noqa: E402


class _Gemini38Synthesizer:
    """GenAI v1beta TTS client matching Google AI Studio's `gemini-3.8-flash-tts` schema."""

    def __init__(self, api_key: str, model: str) -> None:
        from google import genai
        from google.genai import types

        self._types = types
        self.model = model
        self._client = genai.Client(
            api_key=api_key,
            http_options=types.HttpOptions(api_version="v1beta", timeout=120_000),
        )

    def synthesize_pcm(self, word_text: str, voice_name: str) -> bytes:
        t = self._types
        cfg = t.GenerateContentConfig(
            temperature=1.0,
            response_modalities=["audio"],
            speech_config=t.SpeechConfig(
                voice_config=t.VoiceConfig(
                    prebuilt_voice_config=t.PrebuiltVoiceConfig(voice_name=voice_name.lower())
                )
            ),
        )
        prompt = f"## Transcript:\n{word_text}"
        for attempt in range(4):
            try:
                resp = self._client.models.generate_content(model=self.model, contents=prompt, config=cfg)
                return _extract_pcm_bytes(resp)
            except Exception as exc:
                if attempt >= 3 or not _is_transient_error(exc):
                    raise
                delay_s = _retry_delay_seconds(exc, attempt)
                print(f"  [retry {attempt+1}] {delay_s:.0f}s bekleniyor...", flush=True)
                time.sleep(delay_s)
        raise RuntimeError("Gemini TTS retry exhausted")


def main() -> int:
    parser = argparse.ArgumentParser(description="Generate Gemini 3.8 Flash TTS clips for Cühela A/B comparison.")
    parser.add_argument("--api-key", default=None, help="Gemini API key (or set GEMINI_API_KEY)")
    parser.add_argument("--model", default="gemini-3.8-flash-tts")
    parser.add_argument("--voice", default="Charon")
    parser.add_argument("--out", default="tools/tts_ab_compare")
    args = parser.parse_args()

    out_root = Path(args.out)
    out_dir = out_root / "gemini38"
    out_dir.mkdir(parents=True, exist_ok=True)

    client = _Gemini38Synthesizer(resolve_api_key(args.api_key), args.model)
    for word, stem in zip(HARDEST_WORDS, STEMS):
        wav_path = out_dir / f"{stem}.wav"
        if wav_path.exists() and not validate_clip_duration(probe_wav_duration(wav_path), "word", word.display):
            print(f"SKIP {stem}.wav ({probe_wav_duration(wav_path):.2f}s)", flush=True)
            continue
        pcm = _strip_wav_header_if_present(client.synthesize_pcm(f"{word.display}.", args.voice))
        if not check_pcm_not_silent(pcm):
            raise RuntimeError(f"Silent PCM output for {word.display}")
        dur = pcm_to_wav(pcm, wav_path)
        bad = validate_clip_duration(dur, "word", word.display)
        if bad:
            raise RuntimeError(f"{stem}: {bad}")
        print(f"OK {stem}.wav ({dur:.2f}s, {wav_path.stat().st_size}B)", flush=True)

    build_comparison_html(out_root)
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
