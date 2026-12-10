"""Credit-safe ElevenLabs REST v1 TTS client with hard balance guard."""

from __future__ import annotations

from dataclasses import dataclass
import os
import threading
import time
import requests

ELEVENLABS_BASE = "https://api.elevenlabs.io/v1"
_RETRY_CODES = frozenset({429, 500, 502, 503, 504})


class CreditBudgetExhaustedError(RuntimeError):
    """Raised before making an API call that would cross the credit reserve."""


class CreditRateMismatchError(RuntimeError):
    """Raised when an API model bills higher credits/char than allowed."""


@dataclass(frozen=True)
class SubscriptionInfo:
    """Snapshot of the user's ElevenLabs credit quota."""

    character_count: int
    character_limit: int
    remaining: int
    tier: str
    can_extend: bool


def resolve_api_key(explicit_key: str | None = None) -> str:
    """Resolve ElevenLabs API key from explicit arg or ELEVENLABS_API_KEY."""
    for cand in (explicit_key, os.environ.get("ELEVENLABS_API_KEY")):
        if cand and cand.strip():
            return cand.strip()
    raise RuntimeError(
        "ELEVENLABS_API_KEY tanımlı değil. `https://elevenlabs.io/app/developers/api-keys` "
        "üzerinden anahtar alıp ortam değişkeni olarak tanımlayın."
    )


def estimate_credit_cost(text: str, model_id: str) -> int:
    """Estimate ElevenLabs API credit cost (1.0x standard, 0.5x turbo/flash)."""
    chars = max(1, len(text))
    if "turbo" in model_id or "flash" in model_id:
        return max(1, (chars + 1) // 2)
    return chars


class CreditGuard:
    """Thread-safe budget enforcer preventing zero-overage credit exhaustion."""

    def __init__(
        self,
        client: ElevenLabsClient,
        min_reserve: int = 2000,
        max_spend: int = 0,
        sync_every: int = 50,
    ) -> None:
        self._client = client
        self.min_reserve = max(0, min_reserve)
        self.max_spend = max(0, max_spend)
        self.sync_every = max(1, sync_every)
        self._lock = threading.Lock()
        sub = client.get_subscription()
        self.start_remaining = sub.remaining
        self.est_remaining = sub.remaining
        self.spent_credits = 0
        self.calls_since_sync = 0
        self.tier = sub.tier

    def _effective_remaining_locked(self) -> int:
        return min(self.est_remaining, max(0, self.start_remaining - self.spent_credits))

    def check_before(self, estimated_cost: int) -> None:
        with self._lock:
            eff_remaining = self._effective_remaining_locked()
            if eff_remaining - estimated_cost < self.min_reserve:
                raise CreditBudgetExhaustedError(
                    f"Güvenli kredi sınırına ulaşıldı (kalan~{eff_remaining:,}, "
                    f"alt sınır={self.min_reserve:,}). Ek maliyet çıkmaması için durduruldu."
                )
            if self.max_spend > 0 and self.spent_credits + estimated_cost > self.max_spend:
                raise CreditBudgetExhaustedError(
                    f"Oturum kredi tavanına ulaşıldı ({self.spent_credits:,}/{self.max_spend:,})."
                )

    def record_spend(self, actual_cost: int) -> int:
        with self._lock:
            cost = max(0, actual_cost)
            self.spent_credits += cost
            self.est_remaining = min(
                max(0, self.est_remaining - cost),
                max(0, self.start_remaining - self.spent_credits),
            )
            self.calls_since_sync += 1
            should_sync = self.calls_since_sync >= self.sync_every
            rem = self.est_remaining
        if should_sync:
            return self.sync_balance()
        return rem

    def sync_balance(self) -> int:
        sub = self._client.get_subscription()
        with self._lock:
            self.est_remaining = min(sub.remaining, max(0, self.start_remaining - self.spent_credits))
            self.calls_since_sync = 0
            return self.est_remaining


class ElevenLabsClient:
    """Minimal requests-based ElevenLabs REST v1 client."""

    def __init__(self, api_key: str | None = None, max_retries: int = 8, timeout_sec: float = 90.0) -> None:
        self._api_key = resolve_api_key(api_key)
        self.max_retries = max_retries
        self.timeout_sec = timeout_sec
        self._tls = threading.local()

    def _session(self) -> requests.Session:
        sess = getattr(self._tls, "session", None)
        if sess is None:
            sess = requests.Session()
            sess.headers.update({"xi-api-key": self._api_key})
            self._tls.session = sess
        return sess

    def _request(self, method: str, path: str, label: str, **kwargs) -> requests.Response:
        url = f"{ELEVENLABS_BASE}{path}"
        last_err: Exception | None = None
        for attempt in range(self.max_retries):
            req_kwargs = dict(kwargs)
            if attempt >= 1:
                hdrs = dict(req_kwargs.get("headers") or {})
                hdrs["Connection"] = "close"
                req_kwargs["headers"] = hdrs
            try:
                r = self._session().request(method, url, timeout=self.timeout_sec, **req_kwargs)
                if r.status_code == 200:
                    return r
                if r.status_code in _RETRY_CODES and attempt + 1 < self.max_retries:
                    self._tls.session = None
                    time.sleep(min(2.0 * (2**attempt), 25.0))
                    continue
                raise RuntimeError(f"ElevenLabs {label} HTTP {r.status_code}: {r.text[:300]}")
            except requests.RequestException as exc:
                last_err = exc
                self._tls.session = None
                if attempt + 1 < self.max_retries:
                    time.sleep(min(2.0 * (2**attempt), 25.0))
                    continue
                raise RuntimeError(f"ElevenLabs {label} ağ hatası: {exc}") from exc
        raise RuntimeError(f"ElevenLabs {label} başarısız oldu: {last_err}")

    def get_voice_name(self, voice_id: str) -> str:
        r = self._request("GET", f"/voices/{voice_id}", "voice")
        return str(r.json().get("name", voice_id))

    def get_subscription(self) -> SubscriptionInfo:
        r = self._request("GET", "/user/subscription", "subscription")
        d = r.json()
        used = int(d.get("character_count", 0))
        limit = int(d.get("character_limit", 0))
        return SubscriptionInfo(
            character_count=used,
            character_limit=limit,
            remaining=max(0, limit - used),
            tier=str(d.get("tier", "unknown")),
            can_extend=bool(d.get("can_extend_character_limit", False)),
        )

    def resolve_voice_id(self, voice_name_query: str) -> tuple[str, str]:
        r = self._request("GET", "/voices", "voices")
        q = voice_name_query.strip().lower()
        voices = r.json().get("voices", [])
        for v in voices:
            name = str(v.get("name", ""))
            if name.lower() == q or q in name.lower():
                return str(v["voice_id"]), name
        raise RuntimeError(f"Ses bulunamadı: '{voice_name_query}' (toplam {len(voices)} ses tarandı).")

    def synthesize(
        self,
        text: str,
        voice_id: str,
        model_id: str,
        language_code: str = "tr",
        output_format: str = "mp3_44100_128",
        stability: float = 0.50,
        similarity_boost: float = 0.75,
    ) -> tuple[bytes, int]:
        payload = {
            "text": text,
            "model_id": model_id,
            "language_code": language_code,
            "voice_settings": {"stability": stability, "similarity_boost": similarity_boost},
        }
        r = self._request(
            "POST",
            f"/text-to-speech/{voice_id}",
            "TTS",
            params={"output_format": output_format},
            json=payload,
        )
        if not r.content:
            raise RuntimeError("ElevenLabs TTS boş ses yanıtı döndürdü.")
        raw_cost = r.headers.get("character-cost") or r.headers.get("x-character-count")
        cost = int(raw_cost) if raw_cost and raw_cost.isdigit() else estimate_credit_cost(text, model_id)
        return r.content, cost
