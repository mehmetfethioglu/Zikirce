"""Voice candidates, hardest Ottoman-Turkish word samples, and prompt builders for Cühela TTS."""

from __future__ import annotations

from dataclasses import dataclass
import hashlib
import json
from pathlib import Path
import re


@dataclass(frozen=True)
class VoiceCandidate:
    """Metadata describing a prebuilt Gemini TTS voice candidate for Cühela."""

    name: str
    gender: str
    timbre_tr: str
    fit_note_tr: str


@dataclass(frozen=True)
class HardWordSample:
    """Corpus word sample selected for pronunciation testing."""

    key: str
    display: str
    raw_meaning: str
    category_tr: str


DEFAULT_VOICE = "Charon"

AUDITION_VOICES: tuple[VoiceCandidate, ...] = (
    VoiceCandidate(
        name="Enceladus",
        gender="Erkek",
        timbre_tr="Nefesli & Samimi",
        fit_note_tr="Gece radyosu / sıcak sesli kitap hissi; en az yapay ton.",
    ),
    VoiceCandidate(
        name="Charon",
        gender="Erkek",
        timbre_tr="Dingin & Bilge",
        fit_note_tr="Oturaklı belgesel ve edebiyat anlatıcısı.",
    ),
    VoiceCandidate(
        name="Orus",
        gender="Erkek",
        timbre_tr="Tok & Ağırbaşlı",
        fit_note_tr="Net vurgulu, klasik edebiyat spikeri.",
    ),
    VoiceCandidate(
        name="Sadaltager",
        gender="Erkek",
        timbre_tr="Huzurlu & Öğretici",
        fit_note_tr="Ölçülü, sakin ve güven veren âlim tonu.",
    ),
    VoiceCandidate(
        name="Sulafat",
        gender="Kadın",
        timbre_tr="Sıcak & İnsancıl",
        fit_note_tr="Samimi, içten sesli kitap okuyucusu.",
    ),
    VoiceCandidate(
        name="Vindemiatrix",
        gender="Kadın",
        timbre_tr="Yumuşak & Zarif",
        fit_note_tr="Dinlendirici, sakin ve şiirsel anlatım.",
    ),
)

EXTRA_VOICES: dict[str, VoiceCandidate] = {
    "Gacrux": VoiceCandidate(
        name="Gacrux",
        gender="Kadın",
        timbre_tr="Olgun & Oturaklı",
        fit_note_tr="Orta perdeden dingin, olgun kadın anlatıcı.",
    ),
}

ALL_KNOWN_VOICES: dict[str, VoiceCandidate] = {
    **{v.name: v for v in AUDITION_VOICES},
    **EXTRA_VOICES,
}

HARDEST_WORDS: tuple[HardWordSample, ...] = (
    HardWordSample("ZÜLCELAL", "Zülcelâl", "Sonsuz haşmet ve yücelik sahibi Allah", "İnceltme (lâ)"),
    HardWordSample("RAHİMANE", "Rahîmâne", "Çok merhametli ve şefkatli bir şekilde", "Çift şapka (î + â)"),
    HardWordSample("TELAKKİ", "Telâkkî", "Karşılamak. Almak. Kabul etmek", "Şedde + çift şapka (lâ + kkî)"),
    HardWordSample("MÜNAKKAŞ", "Münakkâş", "Nakışlı, süslü, nakşedilmiş, işlemeli, resimli", "Şedde + kâ inceltme"),
    HardWordSample("FEVKALADE", "Fevkalâde", "Olağanüstü, çok yüksek derecede", "İnceltme (lâ) + akıcılık"),
    HardWordSample("KAİNAT", "Kâinat", "Yaratılmış varlıklar, evren", "Kâ inceltme + ünlü geçişi"),
    HardWordSample("TECELLİ", "Tecellî", "Belirme, görünme, yansıma", "Şedde (ll) + uzun î"),
    HardWordSample("MURASSA", "Murassâ", "Değerli mücevherlerle süslenmiş şey", "Şedde (ss) + son uzun â"),
    HardWordSample("MUSANNA", "Musannâ", "Sanatlı, çok süslü", "Şedde (nn) + son uzun â"),
    HardWordSample("HODGAMLIK", "Hodgâmlık", "Kendi keyfini düşünme, bencillik yapma", "Gâ inceltme + uzatma"),
    HardWordSample("TAKLİDİ", "Taklîdî", "Delil ve sened istemeden kabul edilen", "Çift uzun î"),
    HardWordSample("MÜNAFİ", "Münâfî", "Zıt, uymaz, aksi, aykırı. Mugayir ve muhalif olan", "Uzun â + son uzun î"),
    HardWordSample("HİSSİYAT", "Hissiyât", "Hisler, ince duygular", "Şedde (ss) + uzun â"),
    HardWordSample("HÜKUMET", "Hükûmet", "İdare, yönetim; icra organı", "Kû inceltme + uzatma"),
    HardWordSample("TAGADDİ", "Tagaddî", "(Gıda. dan) Gıdalanmak, beslenmek", "Parantez temizliği + şedde + uzun î"),
)

STYLE_DIRECTIVE = (
    "Seslendirme Yönergesi (Türkçe): Sessiz, samimi bir odada kaliteli bir edebiyat sesli kitabı "
    "okuyan gerçek bir insan anlatıcı gibi doğal, sıcak, dingin ve acele etmeyen bir İstanbul "
    "Türkçesiyle oku. Robotik spiker vurgusundan, yapay zeka asistanı tonundan ve mekanik "
    "duraklamalardan kesinlikle kaçın. Kelime ile anlamı arasında doğal bir nefes payı bırak. "
    "Osmanlıca kökenli kelimelerdeki şapkalı ünlüleri (â, î, û) zarifçe uzat; kâ, gâ, lâ, kû "
    "hecelerini inceleştirerek telaffuz et; çift ünsüzleri (kk, ll, ss, nn, dd) abartıya kaçmadan "
    "doğal ve akıcı biçimde duyur. Yalnızca aşağıdaki metni seslendir, ek yorum yapma:"
)

_LEADING_PARENS_RE = re.compile(r"^\([^)]*\)\s*")
_INLINE_PARENS_RE = re.compile(r"\s*\([^)]*\)")
_MULTI_SPACE_RE = re.compile(r"\s+")
_TR_ASCII_MAP = str.maketrans("ÇĞİÖŞÜçğıöşüÂÎÛâîû", "cgiosucgiosuaiuaiu")

WORD_ONLY_STYLE_DIRECTIVE = (
    "Seslendirme Yönergesi (Türkçe - Yalnızca Kelime): Sıcak, dingin ve insancıl bir İstanbul "
    "edebiyat anlatıcısı gibi yalnızca verilen tek kelimeyi tane tane, tam ve doğal biçimde "
    "telaffuz et. Giriş, açıklama veya anlam ekleme. Osmanlıca şapkalı ünlüleri (â, î, û) zarifçe "
    "uzat; kâ, gâ, lâ, kû hecelerini inceleştir; çift ünsüzleri (kk, ll, ss, nn, dd, tt) ve "
    "arada kısa tire varsa (-k, -l gibi) şedde vurgusunu kelimeyi bölmeden netçe duyur:"
)

MEANING_ONLY_STYLE_DIRECTIVE = (
    "Seslendirme Yönergesi (Türkçe - Yalnızca Anlam İpucu): Sessiz bir odada bilgece bir soru "
    "ipucu okuyan gerçek bir insan anlatıcı gibi sıcak, sakin ve doğal İstanbul Türkçesiyle "
    "yalnızca aşağıdaki anlam metnini oku. Kelimenin kendisini söyleme, robotik spiker tonundan "
    "kaçın, ek yorum yapma:"
)


def make_audio_id(key: str) -> str:
    """Create a collision-free ASCII filename stem for any uppercase corpus word key."""
    slug = re.sub(r"[^a-z0-9]+", "_", key.translate(_TR_ASCII_MAP).lower()).strip("_") or "word"
    digest = hashlib.sha1(key.encode("utf-8")).hexdigest()[:8]
    return f"{slug}_{digest}"


def load_pronunciation_overrides(path: Path | None = None) -> dict[str, str]:
    """Load phonetic word overrides (e.g., geminated consonants) from JSON."""
    target = path or (Path(__file__).resolve().parent / "pronunciation_overrides.json")
    if not target.exists():
        return {}
    data = json.loads(target.read_text(encoding="utf-8"))
    return {str(k): str(v) for k, v in data.items()}


def sanitize_meaning_for_tts(raw: str) -> str:
    """Clean dictionary etymology tags, ellipses, and symbols into natural spoken Turkish."""
    text = raw.strip()
    text = _LEADING_PARENS_RE.sub("", text)
    text = _INLINE_PARENS_RE.sub("", text)
    if text.endswith(("...", "…")):
        stripped = re.sub(r"(?:\.\.\.|…)+$", "", text).rstrip()
        last_dot = stripped.rfind(". ")
        text = stripped[: last_dot + 1] if last_dot > 0 else stripped
    text = text.replace("•", ", ")
    text = re.sub(r"\s*,\s*", ", ", text)
    text = re.sub(r'[“”"«»]', "", text)
    text = re.sub(r"\bvb\.", "ve benzeri", text, flags=re.IGNORECASE)
    text = re.sub(r"\bvs\.", "vesaire", text, flags=re.IGNORECASE)
    text = re.sub(r"\bbkz\.", "bakınız", text, flags=re.IGNORECASE)
    text = re.sub(r"\bHz\.", "Hazreti", text)
    text = re.sub(r"(\d+)\s*kg\b", r"\1 kilogram", text, flags=re.IGNORECASE)
    text = _MULTI_SPACE_RE.sub(" ", text).strip(" ,;")
    return text


def build_audition_prompt() -> str:
    """Build a ~20-25 second Cühela narrator audition prompt covering tough Ottoman words."""
    transcript = (
        "Cühela lügatine hoş geldin.\n"
        "Zülcelâl... Sonsuz haşmet ve yücelik sahibi Allah.\n"
        "Rahîmâne... Çok merhametli ve şefkatli bir şekilde.\n"
        "Telâkkî... Karşılamak, almak, kabul etmek."
    )
    return f"{STYLE_DIRECTIVE}\n\n{transcript}"


def build_word_prompt(word: HardWordSample, include_meaning: bool = True) -> str:
    """Build a natural TTS prompt for a single word and optional cleaned meaning."""
    if not include_meaning:
        return f"{STYLE_DIRECTIVE}\n\n{word.display}."
    clean = sanitize_meaning_for_tts(word.raw_meaning)
    if not clean.endswith((".", "!", "?")):
        clean = f"{clean}."
    return f"{STYLE_DIRECTIVE}\n\n{word.display}... {clean}"


def build_isolated_word_prompt(tts_word: str) -> str:
    """Build a standalone prompt that speaks only the target word."""
    return f"{WORD_ONLY_STYLE_DIRECTIVE}\n\n{tts_word}."


def build_isolated_meaning_prompt(tts_meaning: str) -> str:
    """Build a standalone prompt that speaks only the quiz meaning clue."""
    text = tts_meaning.strip()
    if not text.endswith((".", "!", "?")):
        text = f"{text}."
    return f"{MEANING_ONLY_STYLE_DIRECTIVE}\n\n{text}"


WORD_BATCH_STYLE_DIRECTIVE = (
    "Seslendirme Yönergesi (Türkçe - Toplu Kelime Listesi): Sıcak, dingin ve insancıl bir İstanbul "
    "edebiyat anlatıcısı gibi aşağıdaki listedeki her satırda bulunan tek kelimeyi sırayla, tane tane "
    "ve doğal biçimde oku. Satır numarası, giriş veya açıklama ekleme. Osmanlıca şapkalı ünlüleri "
    "(â, î, û) zarifçe uzat; kâ, gâ, lâ, kû hecelerini inceleştir; çift ünsüzleri ve kısa tireyi "
    "(-k, -l) şedde vurgusuyla duyur. ÇOK ÖNEMLİ: Her kelimeden sonra kısa ve net bir duraklama "
    "(yaklaşık yarım saniye, 0.5 sn) bırak; kesinlikle uzun sessizlik yapma, sonra sıradaki kelimeye geç:"
)

MEANING_BATCH_STYLE_DIRECTIVE = (
    "Seslendirme Yönergesi (Türkçe - Toplu Anlam İpucu Listesi): Sıcak, sakin ve doğal bir İstanbul "
    "edebiyat anlatıcısı gibi aşağıdaki her satırdaki anlam cümlesini tek solukta, duraksamadan "
    "ve akıcı biçimde oku. Satır numarası, kelimenin kendisi veya ek yorum ekleme. ÇOK ÖNEMLİ: "
    "Her satırın sonundan sonra net ama kısa bir duraklama (yaklaşık 0.8 sn) bırak; kesinlikle "
    "uzun sessizlik yapma, sonra sıradaki satıra geç:"
)


def compute_max_output_tokens(texts: list[str], kind: str) -> int:
    """Compute a hard output-token ceiling (at 25 audio tokens/sec) to prevent silence inflation."""
    if not texts:
        return 120
    if kind == "word":
        max_sec = min(45.0, len(texts) * 2.4 + 4.0)
    else:
        est_sec = sum(len(t) / 11.0 + 1.1 for t in texts)
        max_sec = min(95.0, est_sec * 1.35 + 5.0)
    return max(120, int(round(max_sec * 25.0)))


def build_word_batch_prompt(tts_words: list[str]) -> str:
    """Build a batch TTS prompt reading each word cleanly with ~1.5s pauses between lines."""
    lines = [f"{w.strip()}." for w in tts_words if w.strip()]
    return f"{WORD_BATCH_STYLE_DIRECTIVE}\n\n" + "\n\n".join(lines)


def build_meaning_batch_prompt(tts_meanings: list[str]) -> str:
    """Build a batch TTS prompt reading each meaning in one breath with ~2s inter-item pauses."""
    lines: list[str] = []
    for raw in tts_meanings:
        one_breath = re.sub(r"\.\s+", ", ", raw.strip()).rstrip(" ,;")
        if one_breath and not one_breath.endswith((".", "!", "?")):
            one_breath = f"{one_breath}."
        if one_breath:
            lines.append(one_breath)
    return f"{MEANING_BATCH_STYLE_DIRECTIVE}\n\n" + "\n\n".join(lines)
