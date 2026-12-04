"""Priority dictionary selection for incremental Cühela TTS expansion."""

from __future__ import annotations

from collections import Counter
from dataclasses import dataclass
import gzip
import json
import os
from pathlib import Path
import re
import sqlite3
import tempfile

from tts.corpus_catalog import CorpusWordEntry, load_corpus_words
from tts.cuhela_tts_config import make_audio_id, sanitize_meaning_for_tts

DEFAULT_BOOKS_DIR = Path(r"C:\Users\theak\source\repos\zikirce-indir\books")
_FREE_PACK_IDS = frozenset({"rn_sozler", "rn_mektubat", "rn_lemalar"})
_SCARCE_LETTERS = frozenset({"Ç", "I", "O", "Ö", "Ü"})
_STOPWORDS = frozenset({
    "OLAN", "İÇİN", "GİBİ", "DAHA", "KADAR", "ONUN", "BİRİ", "YİNE", "FAKAT",
    "ÇÜNKÜ", "BELKİ", "HATTA", "ŞİMDİ", "BÖYLE", "ŞÖYLE", "KENDİ", "BÜTÜN",
    "BAŞKA", "SONRA", "ÖNCE", "EĞER", "DEĞİL", "ANCAK", "SANKİ", "ZİRA",
    "OLUR", "EDER", "OLUP", "EDİP", "BANA", "SANA", "ONLAR", "BUNLAR",
    "ŞUNLAR", "KİMİ", "NASIL", "NİÇİN", "NEDEN", "DAHİ", "EVET", "SENİN",
    "BENİM", "BÜYÜK", "KÜÇÜK", "YALNIZ", "BERABER", "GEÇMİŞ", "DEMEK",
    "MESELA", "BAZI", "AYNI", "BİRKAÇ", "HERKES", "ŞEYLER", "ONUNLA",
    "ONLARI", "BUNLARI", "BİZİM", "SİZİN", "KENDİNİ", "İÇİNDE", "ÜSTÜNDE",
    "ALTINDA", "ORADA", "BURADA", "ŞURADA", "HANGİ", "YOKSA", "LAKİN",
    "DEREK", "OLMUŞ", "ETMİŞ", "GELİR", "GİDER", "VERİR", "ALIR", "YAPAR",
    "ÖRNEK",
})
_WORD_SPAN_RE = re.compile(r"[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû'’\-]+")
_NON_TR_UPPER_RE = re.compile(r"[^A-ZÇĞİÖŞÜ]")
_TR_UPPER_MAP = {
    "i": "İ", "İ": "İ", "î": "İ", "Î": "İ",
    "ı": "I", "I": "I",
    "a": "A", "A": "A", "â": "A", "Â": "A",
    "u": "U", "U": "U", "û": "U", "Û": "U",
    "ç": "Ç", "Ç": "Ç",
    "ğ": "Ğ", "Ğ": "Ğ",
    "ö": "Ö", "Ö": "Ö",
    "ş": "Ş", "Ş": "Ş",
    "ü": "Ü", "Ü": "Ü",
}

_RISALE_BOOK_FILES: tuple[tuple[str, str], ...] = (
    ("rn_sozler", "rn_sozler_v1.db.gz"),
    ("rn_mektubat", "rn_mektubat_v1.db.gz"),
    ("rn_lemalar", "rn_lemalar_v1.db.gz"),
    ("rn_sualar", "rn_sualar_v1.db.gz"),
    ("rn_mesnevi", "rn_mesnevi_v1.db.gz"),
    ("rn_isaratul_icaz", "rn_isaratul_icaz_v1.db.gz"),
    ("rn_asayi_musa", "rn_asayi_musa_v1.db.gz"),
    ("rn_muhakemat", "rn_muhakemat_v1.db.gz"),
    ("rn_hutbe_munazarat", "rn_hutbe_munazarat_v1.db.gz"),
    ("rn_nurun_ilk_kapisi", "rn_nurun_ilk_kapisi_v1.db.gz"),
    ("rn_kucuk_sozler", "rn_kucuk_sozler_v1.db.gz"),
    ("rn_hasir_risalesi", "rn_hasir_risalesi_v1.db.gz"),
    ("rn_ayetul_kubra", "rn_ayetul_kubra_v1.db.gz"),
    ("rn_genclik_rehberi", "rn_genclik_rehberi_v1.db.gz"),
    ("rn_hanimlar_rehberi", "rn_hanimlar_rehberi_v1.db.gz"),
    ("rn_hastalar_risalesi", "rn_hastalar_risalesi_v1.db.gz"),
    ("rn_ihtiyarlar_risalesi", "rn_ihtiyarlar_risalesi_v1.db.gz"),
    ("rn_ihlas_uhuvvet", "rn_ihlas_uhuvvet_v1.db.gz"),
    ("rn_meyve_risalesi", "rn_meyve_risalesi_v1.db.gz"),
    ("rn_mirac_kader", "rn_mirac_kader_v1.db.gz"),
    ("rn_munacat_risalesi", "rn_munacat_risalesi_v1.db.gz"),
    ("rn_ramazan_iktisat_sukur", "rn_ramazan_iktisat_sukur_v1.db.gz"),
    ("rn_tabiat_risalesi", "rn_tabiat_risalesi_v1.db.gz"),
)


@dataclass(frozen=True)
class _DictRow:
    key: str
    audio_id: str
    display: str
    clue: str
    tts_meaning: str
    tier: int


def _norm_key(text: str) -> str:
    upper = "".join(_TR_UPPER_MAP.get(ch, ch.upper()) for ch in text.strip())
    return _NON_TR_UPPER_RE.sub("", upper)


def _is_daily_clean(key: str, clue: str, tier: int) -> bool:
    if tier != 1 or not (4 <= len(key) <= 11) or not (8 <= len(clue) <= 95):
        return False
    if ")" in clue and "(" not in clue:
        return False
    return key not in _norm_key(clue)


def _has_clip(out_dir: Path, folder: str, audio_id: str) -> bool:
    clip = out_dir / folder / f"{audio_id}.m4a"
    return clip.exists() and clip.stat().st_size > 0


def _load_dictionary_rows(dictionary_path: Path) -> dict[str, _DictRow]:
    rows: dict[str, _DictRow] = {}
    with gzip.open(dictionary_path, "rt", encoding="utf-8") as fh:
        for line in fh:
            parts = line.rstrip("\n").split("\t")
            if len(parts) < 5:
                continue
            key, display, clue, _, tier_s = parts[0], parts[1], parts[2], parts[3], parts[4]
            tts_meaning = sanitize_meaning_for_tts(clue)
            if not tts_meaning.strip():
                continue
            rows[key] = _DictRow(
                key=key,
                audio_id=make_audio_id(key),
                display=display,
                clue=clue,
                tts_meaning=tts_meaning,
                tier=int(tier_s),
            )
    return rows


def compute_risale_word_frequencies(
    dict_keys: set[str],
    books_dir: Path,
    cache_path: Path | None = None,
) -> dict[str, tuple[int, int, int]]:
    """Return key -> (total_freq, book_spread, free_freq) across Risale-i Nur DBs."""
    if cache_path and cache_path.exists():
        cached = json.loads(cache_path.read_text(encoding="utf-8"))
        return {k: (int(v[0]), int(v[1]), int(v[2])) for k, v in cached.items() if k in dict_keys}

    if not books_dir.exists():
        return {}

    total_freq: Counter[str] = Counter()
    free_freq: Counter[str] = Counter()
    book_spread: Counter[str] = Counter()
    scanned_any = False

    for pack_id, fname in _RISALE_BOOK_FILES:
        db_gz = books_dir / fname
        if not db_gz.exists():
            continue
        scanned_any = True
        with tempfile.NamedTemporaryFile(suffix=".db", delete=False) as tf:
            tmp_path = tf.name
            with gzip.open(db_gz, "rb") as gz:
                tf.write(gz.read())
        try:
            conn = sqlite3.connect(tmp_path)
            seen_in_book: set[str] = set()
            for (txt,) in conn.execute("SELECT turkish_text FROM pages WHERE turkish_text IS NOT NULL"):
                for match in _WORD_SPAN_RE.finditer(txt):
                    key = _norm_key(match.group(0))
                    if key in dict_keys:
                        total_freq[key] += 1
                        seen_in_book.add(key)
                        if pack_id in _FREE_PACK_IDS:
                            free_freq[key] += 1
            for key in seen_in_book:
                book_spread[key] += 1
            conn.close()
        finally:
            os.unlink(tmp_path)

    result = {k: (total_freq[k], book_spread[k], free_freq[k]) for k in total_freq}
    if cache_path and scanned_any:
        cache_path.parent.mkdir(parents=True, exist_ok=True)
        cache_path.write_text(
            json.dumps({k: list(v) for k, v in result.items()}, ensure_ascii=False),
            encoding="utf-8",
        )
    return result


def _to_entry(row: _DictRow, overrides: dict[str, str]) -> CorpusWordEntry:
    return CorpusWordEntry(
        key=row.key,
        audio_id=row.audio_id,
        display=row.display,
        tts_word=overrides.get(row.key, row.display),
        raw_meaning=row.clue,
        tts_meaning=row.tts_meaning,
        pack_ids=("dict_priority_v2",),
    )


def load_corpus_plus_priority_dictionary(
    corpus_path: Path,
    dictionary_path: Path,
    out_dir: Path,
    next_count: int,
    overrides: dict[str, str] | None = None,
    books_dir: Path = DEFAULT_BOOKS_DIR,
) -> tuple[list[CorpusWordEntry], dict[str, int]]:
    """Return base corpus entries followed by a frozen priority queue of N dictionary words."""
    override_map = overrides or {}
    base_entries = load_corpus_words(corpus_path, overrides=override_map)
    dict_rows = _load_dictionary_rows(dictionary_path)
    queue_path = out_dir / f"priority_queue_{next_count}.json"

    if queue_path.exists():
        payload = json.loads(queue_path.read_text(encoding="utf-8"))
        items = payload.get("entries", [])
        selected = [_to_entry(dict_rows[item["key"]], override_map) for item in items if item["key"] in dict_rows]
        stats = {
            "base_count": len(base_entries),
            "selected_count": len(selected),
            "scarce_count": sum(1 for item in items if item.get("scarce_letter")),
            "daily_clean_count": sum(1 for item in items if item.get("daily_clean")),
            "with_risale_freq_count": sum(1 for item in items if int(item.get("total_freq", 0)) > 0),
        }
        return base_entries + selected, stats

    base_keys = {e.key for e in base_entries}
    base_ids = {e.audio_id for e in base_entries}
    freqs = compute_risale_word_frequencies(
        set(dict_rows.keys()),
        books_dir=books_dir,
        cache_path=out_dir / "risale_freq_cache.json",
    )

    candidates: list[tuple[tuple[int, int, int, int, str], _DictRow, bool, bool, tuple[int, int, int]]] = []
    for row in dict_rows.values():
        if row.key in base_keys or row.audio_id in base_ids:
            continue
        if _has_clip(out_dir, "w", row.audio_id) and _has_clip(out_dir, "m", row.audio_id):
            continue
        daily_clean = _is_daily_clean(row.key, row.clue, row.tier)
        is_stop = row.key in _STOPWORDS
        scarce = daily_clean and not is_stop and bool(row.key) and row.key[0] in _SCARCE_LETTERS
        total_f, spread_f, free_f = freqs.get(row.key, (0, 0, 0))
        bucket = 2 if is_stop else (0 if scarce else (1 if daily_clean else (2 if row.tier == 1 else 3)))
        sort_key = (bucket, -total_f, -spread_f, -free_f, row.key)
        candidates.append((sort_key, row, daily_clean, scarce, (total_f, spread_f, free_f)))

    candidates.sort(key=lambda item: item[0])
    seen_ids: set[str] = set(base_ids)
    selected: list[CorpusWordEntry] = []
    queue_records: list[dict[str, object]] = []

    for _, row, daily_clean, scarce, (total_f, spread_f, free_f) in candidates:
        if row.audio_id in seen_ids:
            continue
        seen_ids.add(row.audio_id)
        selected.append(_to_entry(row, override_map))
        queue_records.append({
            "key": row.key,
            "audio_id": row.audio_id,
            "display": row.display,
            "tier": row.tier,
            "daily_clean": daily_clean,
            "scarce_letter": scarce,
            "total_freq": total_f,
            "book_spread": spread_f,
            "free_freq": free_f,
        })
        if len(selected) >= next_count:
            break

    out_dir.mkdir(parents=True, exist_ok=True)
    queue_path.write_text(
        json.dumps({"nextCount": next_count, "entries": queue_records}, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    stats = {
        "base_count": len(base_entries),
        "selected_count": len(selected),
        "scarce_count": sum(1 for r in queue_records if r["scarce_letter"]),
        "daily_clean_count": sum(1 for r in queue_records if r["daily_clean"]),
        "with_risale_freq_count": sum(1 for r in queue_records if int(r["total_freq"]) > 0),
    }
    return base_entries + selected, stats
