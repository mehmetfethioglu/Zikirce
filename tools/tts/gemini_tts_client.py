"""Gemini 2.5 Flash TTS client with Protocol abstraction and transient retry handling."""

from __future__ import annotations

import base64
import os
import re
import time
from typing import Protocol


class TtsSynthesizer(Protocol):
    """Protocol for text-to-speech synthesizers returning raw 24 kHz 16-bit mono PCM."""

    def synthesize_pcm(
        self,
        prompt: str,
        voice_name: str,
        max_output_tokens: int | None = None,
    ) -> bytes:
        """Generate raw PCM audio bytes for the given prompt and prebuilt voice."""


def resolve_api_key(explicit_key: str | None = None) -> str:
    """Resolve Gemini API key from explicit argument or environment variables."""
    for candidate in (
        explicit_key,
        os.environ.get("GEMINI_API_KEY"),
        os.environ.get("GOOGLE_API_KEY"),
    ):
        if candidate and candidate.strip():
            return candidate.strip()
    raise RuntimeError(
        "GEMINI_API_KEY ortam değişkeni tanımlı değil. "
        "PowerShell'de `$env:GEMINI_API_KEY=\"AIza...\"` yazarak Google AI Studio "
        "anahtarınızı tanımlayıp komutu yeniden çalıştırın."
    )


def _is_transient_error(exc: Exception) -> bool:
    msg = str(exc).lower()
    if "perday" in msg or "generaterequestsperday" in msg:
        return False
    return any(
        code in msg
        for code in ("429", "503", "resource_exhausted", "unavailable", "timeout", "timed out", "inline_data")
    )


def _retry_delay_seconds(exc: Exception, attempt: int) -> float:
    msg = str(exc)
    match = re.search(r"retry(?: in|Delay['\":\s]+)(\d+(?:\.\d+)?)\s*s", msg, re.IGNORECASE)
    if match:
        return min(float(match.group(1)) + 1.0, 65.0)
    return float(2 ** (attempt + 1))


def _extract_pcm_bytes(response: object) -> bytes:
    candidates = getattr(response, "candidates", None) or []
    reasons: list[str] = []
    for candidate in candidates:
        fr = getattr(candidate, "finish_reason", None)
        if fr is not None:
            reasons.append(str(fr))
        content = getattr(candidate, "content", None)
        parts = getattr(content, "parts", None) or []
        for part in parts:
            inline = getattr(part, "inline_data", None)
            data = getattr(inline, "data", None) if inline is not None else None
            if isinstance(data, (bytes, bytearray)) and data:
                return bytes(data)
            if isinstance(data, str) and data:
                return base64.b64decode(data)
    reason_note = f" (finish_reason={','.join(reasons)})" if reasons else ""
    raise RuntimeError(f"Gemini TTS yanıtında ses verisi (inline_data) bulunamadı{reason_note}.")


class GeminiTtsClient:
    """Google GenAI SDK wrapper for gemini-2.5-flash-preview-tts."""

    def __init__(
        self,
        api_key: str | None = None,
        model: str = "gemini-2.5-flash-preview-tts",
        max_retries: int = 3,
    ) -> None:
        self._api_key = resolve_api_key(api_key)
        self.model = model
        self.max_retries = max_retries
        from google import genai  # Lazy import so dry-run/tests work without client init
        from google.genai import types

        self._client = genai.Client(
            api_key=self._api_key,
            http_options=types.HttpOptions(api_version="v1beta", timeout=240_000),
        )

    def synthesize_pcm(
        self,
        prompt: str,
        voice_name: str,
        max_output_tokens: int | None = None,
    ) -> bytes:
        """Synthesize raw 24 kHz PCM audio via Gemini TTS with exponential backoff."""
        from google.genai import types

        cfg_kwargs: dict[str, object] = {
            "response_modalities": ["AUDIO"],
            "speech_config": types.SpeechConfig(
                voice_config=types.VoiceConfig(
                    prebuilt_voice_config=types.PrebuiltVoiceConfig(
                        voice_name=voice_name,
                    )
                )
            ),
        }
        if max_output_tokens is not None:
            cfg_kwargs["max_output_tokens"] = max_output_tokens
        config = types.GenerateContentConfig(**cfg_kwargs)
        last_exc: Exception | None = None
        inline_retries = 0
        for attempt in range(self.max_retries):
            try:
                response = self._client.models.generate_content(
                    model=self.model,
                    contents=prompt,
                    config=config,
                )
                return _extract_pcm_bytes(response)
            except Exception as exc:
                last_exc = exc
                if "inline_data" in str(exc).lower():
                    inline_retries += 1
                    if inline_retries > 1:
                        raise
                if attempt + 1 >= self.max_retries or not _is_transient_error(exc):
                    raise
                delay_s = _retry_delay_seconds(exc, attempt)
                print(
                    f"  [TTS retry {attempt + 1}/{self.max_retries}] geçici hata, {delay_s:.1f} sn bekleniyor...",
                    flush=True,
                )
                time.sleep(delay_s)
        raise RuntimeError(f"Gemini TTS isteği başarısız oldu: {last_exc}")
