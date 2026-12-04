"""Pure REST Google Cloud Text-to-Speech Gemini-TTS client (zero C-extensions)."""

from __future__ import annotations

import base64
import io
import threading
import time
import wave

import google.auth
import google.auth.transport.requests
import requests

CLOUD_TTS_ENDPOINT = "https://texttospeech.googleapis.com/v1/text:synthesize"
_RETRYABLE_STATUS_CODES = frozenset({429, 499, 500, 502, 503, 504})
_FATAL_STATUS_CODES = frozenset({400, 401, 403, 404})


def _split_style_and_text(raw_prompt: str) -> tuple[str | None, str]:
    """Split combined directive+body prompt into (style_prompt, spoken_text)."""
    if "\n\n" in raw_prompt:
        style, body = raw_prompt.split("\n\n", 1)
        clean_style = style.rstrip(":").strip() or None
        return clean_style, body.strip()
    return None, raw_prompt.strip()


def _strip_wav_header_if_present(audio_bytes: bytes) -> bytes:
    """Strip RIFF/WAV header from LINEAR16 audio so callers receive raw PCM."""
    if len(audio_bytes) >= 44 and audio_bytes[:4] == b"RIFF":
        with wave.open(io.BytesIO(audio_bytes), "rb") as wf:
            return wf.readframes(wf.getnframes())
    return audio_bytes


class CloudGeminiTtsClient:
    """Pure REST wrapper for Google Cloud Text-to-Speech Gemini-TTS."""

    def __init__(
        self,
        project_id: str | None = None,
        model: str = "gemini-2.5-flash-tts",
        language_code: str = "tr-TR",
        max_retries: int = 4,
        timeout_sec: float = 90.0,
        session: requests.Session | None = None,
        credentials: object | None = None,
    ) -> None:
        self.project_id = project_id.strip() if project_id and project_id.strip() else None
        self.model = model
        self.language_code = language_code
        self.max_retries = max_retries
        self.timeout_sec = timeout_sec

        if credentials is None:
            creds, detected_project = google.auth.default(
                scopes=["https://www.googleapis.com/auth/cloud-platform"]
            )
            self._credentials = creds
            if not self.project_id and detected_project:
                self.project_id = str(detected_project).strip() or None
        else:
            self._credentials = credentials

        self._auth_request = google.auth.transport.requests.Request()
        self._token_lock = threading.Lock()
        self._injected_session = session
        self._thread_local = threading.local()

    def _get_session(self) -> requests.Session:
        if self._injected_session is not None:
            return self._injected_session
        sess = getattr(self._thread_local, "session", None)
        if sess is None:
            sess = requests.Session()
            self._thread_local.session = sess
        return sess

    def _bearer_token(self) -> str:
        with self._token_lock:
            if not getattr(self._credentials, "valid", False) or not getattr(self._credentials, "token", None):
                self._credentials.refresh(self._auth_request)
            return str(self._credentials.token)

    def synthesize_pcm(
        self,
        prompt: str,
        voice_name: str,
        max_output_tokens: int | None = None,
    ) -> bytes:
        """Synthesize 24 kHz 16-bit mono PCM via Cloud Text-to-Speech REST v1."""
        del max_output_tokens  # Cloud TTS manages audio token length internally.
        style_prompt, spoken_text = _split_style_and_text(prompt)

        input_obj: dict[str, str] = {"text": spoken_text}
        if style_prompt is not None:
            input_obj["prompt"] = style_prompt

        payload: dict[str, object] = {
            "input": input_obj,
            "voice": {
                "languageCode": self.language_code,
                "name": voice_name,
                "modelName": self.model,
            },
            "audioConfig": {
                "audioEncoding": "LINEAR16",
                "sampleRateHertz": 24000,
            },
        }

        last_exc: Exception | None = None
        for attempt in range(self.max_retries):
            headers = {
                "Authorization": f"Bearer {self._bearer_token()}",
                "Content-Type": "application/json; charset=utf-8",
            }
            if self.project_id:
                headers["x-goog-user-project"] = self.project_id

            try:
                resp = self._get_session().post(
                    CLOUD_TTS_ENDPOINT,
                    headers=headers,
                    json=payload,
                    timeout=self.timeout_sec,
                )
            except requests.RequestException as exc:
                last_exc = exc
                if attempt + 1 >= self.max_retries:
                    raise
                delay_s = float(min(2 ** (attempt + 1), 32))
                print(
                    f"  [Cloud TTS retry {attempt + 1}/{self.max_retries}] ağ hatası, {delay_s:.0f} sn bekleniyor...",
                    flush=True,
                )
                time.sleep(delay_s)
                continue

            if resp.status_code in _FATAL_STATUS_CODES:
                raise RuntimeError(f"Cloud TTS HTTP {resp.status_code}: {resp.text[:400]}")

            if resp.status_code in _RETRYABLE_STATUS_CODES:
                last_exc = RuntimeError(f"Cloud TTS HTTP {resp.status_code}: {resp.text[:400]}")
                if attempt + 1 >= self.max_retries:
                    raise last_exc
                delay_s = float(min(2 ** (attempt + 1), 32))
                print(
                    f"  [Cloud TTS retry {attempt + 1}/{self.max_retries}] HTTP {resp.status_code}, {delay_s:.0f} sn bekleniyor...",
                    flush=True,
                )
                time.sleep(delay_s)
                continue

            if resp.status_code >= 400:
                raise RuntimeError(f"Cloud TTS HTTP {resp.status_code}: {resp.text[:400]}")

            data = resp.json()
            audio_b64 = data.get("audioContent")
            if not audio_b64:
                raise RuntimeError("Cloud TTS yanıtında audioContent bulunamadı.")
            return _strip_wav_header_if_present(base64.b64decode(audio_b64))

        raise RuntimeError(f"Cloud TTS isteği başarısız oldu: {last_exc}")
