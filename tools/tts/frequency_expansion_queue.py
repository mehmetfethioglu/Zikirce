"""Clean Risale-i Nur + Hadith frequency ordering for ElevenLabs expansion."""

from __future__ import annotations

from collections import Counter
import gzip
import json
import os
from pathlib import Path
import sqlite3
import tempfile

from tts.corpus_catalog import CorpusWordEntry
from tts.dictionary_priority_catalog import (
    DEFAULT_BOOKS_DIR,
    _RISALE_BOOK_FILES,
    _STOPWORDS,
    _WORD_SPAN_RE,
    _is_daily_clean,
    _load_dictionary_rows,
    _norm_key,
    _to_entry,
)

_RISALE_FILENAMES: frozenset[str] = frozenset(fname for _, fname in _RISALE_BOOK_FILES)
_TR_SUFFIXES: tuple[str, ...] = (
    "LERİNDEN", "LARINDAN", "LERİNE", "LARINA", "LERİNİ", "LARINI",
    "LERDEN", "LARDAN", "LERDE", "LARDA", "LERİN", "LARIN", "LERİ", "LARI",
    "LER", "LAR", "NDAN", "NDEN", "NİN", "NIN", "NUN", "NÜN", "YLA", "YLE",
    "DEN", "DAN", "TEN", "TAN", "DİR", "DIR", "DUR", "DÜR", "TİR", "TIR",
    "TUR", "TÜR", "SİZ", "SIZ", "SUZ", "SÜZ", "NDE", "NDA",
)
_TIER2_HOMOGRAPH_BLOCK = frozenset({"KURAN"})


def compute_clean_corpus_frequencies(
    dict_keys: set[str],
    books_dir: Path = DEFAULT_BOOKS_DIR,
    cache_path: Path | None = None,
) -> dict[str, tuple[int, int, int, int]]:
    """Return key -> (risale_freq, risale_spread, hadith_freq, hadith_spread)."""
    if cache_path and cache_path.exists():
        cached = json.loads(cache_path.read_text(encoding="utf-8"))
        return {k: (int(v[0]), int(v[1]), int(v[2]), int(v[3])) for k, v in cached.items() if k in dict_keys}

    if not books_dir.exists():
        return {}

    r_freq: Counter[str] = Counter()
    r_spread: Counter[str] = Counter()
    h_freq: Counter[str] = Counter()
    h_spread: Counter[str] = Counter()
    scanned_any = False

    for db_gz in sorted(books_dir.glob("*.db.gz")):
        if "lugat" in db_gz.name.lower():
            continue
        is_risale = db_gz.name in _RISALE_FILENAMES
        scanned_any = True
        with tempfile.NamedTemporaryFile(suffix=".db", delete=False) as tf:
            tmp_path = tf.name
            with db_gz.open("rb") as raw_fh:
                tf.write(gzip.decompress(raw_fh.read()))
        try:
            conn = sqlite3.connect(tmp_path)
            seen_in_book: set[str] = set()
            for (txt,) in conn.execute("SELECT turkish_text FROM pages WHERE turkish_text IS NOT NULL"):
                for match in _WORD_SPAN_RE.finditer(txt):
                    tok = _norm_key(match.group(0))
                    if not tok:
                        continue
                    matched_key: str | None = tok if tok in dict_keys else None
                    if matched_key is None and len(tok) >= 8:
                        for suf in _TR_SUFFIXES:
                            if tok.endswith(suf):
                                stem = tok[: -len(suf)]
                                if len(stem) >= 5 and stem in dict_keys:
                                    matched_key = stem
                                    break
                    if matched_key is not None:
                        if is_risale:
                            r_freq[matched_key] += 1
                        else:
                            h_freq[matched_key] += 1
                        seen_in_book.add(matched_key)
            target_spread = r_spread if is_risale else h_spread
            for k in seen_in_book:
                target_spread[k] += 1
            conn.close()
        finally:
            os.unlink(tmp_path)

    all_keys = set(r_freq.keys()) | set(h_freq.keys())
    result = {k: (r_freq[k], r_spread[k], h_freq[k], h_spread[k]) for k in all_keys}
    if cache_path and scanned_any:
        cache_path.parent.mkdir(parents=True, exist_ok=True)
        tmp = cache_path.with_suffix(".json.tmp")
        tmp.write_text(json.dumps({k: list(v) for k, v in result.items()}, ensure_ascii=False), encoding="utf-8")
        tmp.replace(cache_path)
    return result


def _existing_manifest_sets(out_root: Path) -> tuple[set[str], set[str]]:
    manifest_path = out_root / "audio_manifest.json"
    if not manifest_path.exists():
        return set(), set()
    try:
        raw = json.loads(manifest_path.read_text(encoding="utf-8"))
        entries = raw.get("entries", [])
        keys = {str(x["key"]) for x in entries if isinstance(x, dict) and "key" in x}
        ids = {str(x["audio_id"]) for x in entries if isinstance(x, dict) and "audio_id" in x}
        return keys, ids
    except (json.JSONDecodeError, OSError):
        return set(), set()


def _has_pair_on_disk(out_root: Path, audio_id: str) -> bool:
    w_path = out_root / "w" / f"{audio_id}.m4a"
    m_path = out_root / "m" / f"{audio_id}.m4a"
    return (
        w_path.exists() and w_path.stat().st_size > 0
        and m_path.exists() and m_path.stat().st_size > 0
    )


def _summarize_records(records: list[dict], total_remaining: int, existing_count: int) -> dict:
    bands = Counter(int(r.get("band", 0)) for r in records)
    return {
        "existing_count": existing_count,
        "total_remaining": total_remaining,
        "queued_count": len(records),
        "band_0_risale": bands[0],
        "band_1_hadith": bands[1],
        "band_2_tier1_freq0": bands[2],
        "band_3_tier2_freq0": bands[3],
        "band_4_noise": bands[4],
        "top_preview": [
            {
                "display": r["display"],
                "key": r["key"],
                "total_freq": r["total_freq"],
                "risale_freq": r.get("risale_freq", r["total_freq"]),
                "hadith_freq": r.get("hadith_freq", 0),
                "book_spread": r["book_spread"],
                "tier": r["tier"],
                "band": r["band"],
            }
            for r in records[:20]
        ],
    }


def load_frequency_expansion_queue(
    dictionary_path: Path,
    out_root: Path,
    max_candidates: int = 16000,
    overrides: dict[str, str] | None = None,
    books_dir: Path = DEFAULT_BOOKS_DIR,
    rebuild: bool = False,
) -> tuple[list[CorpusWordEntry], dict]:
    """Load strictly frequency-ordered unvoiced dictionary entries for expansion."""
    override_map = overrides or {}
    dict_rows = _load_dictionary_rows(dictionary_path)
    existing_keys, existing_ids = _existing_manifest_sets(out_root)
    queue_path = out_root / "freq_expansion_queue.json"

    if queue_path.exists() and not rebuild:
        payload = json.loads(queue_path.read_text(encoding="utf-8"))
        filtered = [
            it for it in payload.get("entries", [])
            if it.get("key") in dict_rows
            and it.get("key") not in existing_keys
            and it.get("audio_id") not in existing_ids
            and not _has_pair_on_disk(out_root, str(it.get("audio_id", "")))
        ][:max_candidates]
        entries = [_to_entry(dict_rows[str(it["key"])], override_map) for it in filtered]
        total_rem = int(payload.get("total_remaining", len(filtered)))
        return entries, _summarize_records(filtered, total_rem, len(existing_ids))

    freqs = compute_clean_corpus_frequencies(
        set(dict_rows.keys()),
        books_dir=books_dir,
        cache_path=out_root / "risale_clean_freq_cache.json",
    )

    candidates: list[tuple[tuple, int, object, tuple[int, int, int, int]]] = []
    for row in dict_rows.values():
        if row.key in existing_keys or row.audio_id in existing_ids:
            continue
        if _has_pair_on_disk(out_root, row.audio_id):
            continue
        r_f, r_sp, h_f, h_sp = freqs.get(row.key, (0, 0, 0, 0))
        daily_clean = _is_daily_clean(row.key, row.clue, row.tier)
        is_noise = (row.key in _STOPWORDS) or (
            row.tier == 2 and (len(row.key) <= 3 or row.key in _TIER2_HOMOGRAPH_BLOCK)
        )
        if not is_noise and r_f > 0:
            band = 0
            sort_key = (0, -r_f, -r_sp, row.tier, -h_f, row.key)
        elif not is_noise and h_f > 0:
            band = 1
            sort_key = (1, -h_f, -h_sp, row.tier, row.key)
        elif not is_noise and row.tier == 1:
            band = 2
            sort_key = (2, 0 if daily_clean else 1, len(row.key), row.key)
        elif not is_noise:
            band = 3
            clean_t2 = 4 <= len(row.key) <= 11 and 8 <= len(row.clue) <= 95
            sort_key = (3, 0 if clean_t2 else 1, len(row.key), row.key)
        else:
            band = 4
            sort_key = (4, -r_f, -h_f, row.key)
        candidates.append((sort_key, band, row, (r_f, r_sp, h_f, h_sp)))

    candidates.sort(key=lambda item: item[0])
    seen_ids: set[str] = set(existing_ids)
    deduped: list[tuple[int, object, tuple[int, int, int, int]]] = []
    for _, band, row, ft in candidates:
        if row.audio_id in seen_ids:
            continue
        seen_ids.add(row.audio_id)
        deduped.append((band, row, ft))

    total_remaining = len(deduped)
    records: list[dict] = []
    entries: list[CorpusWordEntry] = []
    for band, row, (r_f, r_sp, h_f, h_sp) in deduped[:max_candidates]:
        entries.append(_to_entry(row, override_map))
        records.append({
            "key": row.key,
            "audio_id": row.audio_id,
            "display": row.display,
            "tier": row.tier,
            "band": band,
            "total_freq": r_f + h_f,
            "risale_freq": r_f,
            "hadith_freq": h_f,
            "book_spread": r_sp + h_sp,
        })

    out_root.mkdir(parents=True, exist_ok=True)
    tmp = queue_path.with_suffix(".json.tmp")
    tmp.write_text(
        json.dumps({"total_remaining": total_remaining, "entries": records}, ensure_ascii=False, indent=2),
        encoding="utf-8",
    )
    tmp.replace(queue_path)
    return entries, _summarize_records(records, total_remaining, len(existing_ids))
