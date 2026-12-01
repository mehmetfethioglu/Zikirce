"""Deterministic corpus word catalog and pack filtering for Cühela TTS."""

from __future__ import annotations

from collections import defaultdict
from dataclasses import dataclass
import gzip
import json
from pathlib import Path

from tts.cuhela_tts_config import make_audio_id, sanitize_meaning_for_tts

FREE_PACK_ORDER: tuple[str, ...] = ("rn_sozler", "rn_mektubat", "rn_lemalar")
_FREE_RANK: dict[str, int] = {pid: idx for idx, pid in enumerate(FREE_PACK_ORDER)}


@dataclass(frozen=True)
class CorpusWordEntry:
    """Single unique corpus word paired with its separate word & meaning TTS inputs."""

    key: str
    audio_id: str
    display: str
    tts_word: str
    raw_meaning: str
    tts_meaning: str
    pack_ids: tuple[str, ...]


def load_corpus_packs(corpus_path: Path) -> list[dict]:
    """Return pack metadata dictionaries from risale_corpus.json.gz."""
    with gzip.open(corpus_path, "rt", encoding="utf-8") as fh:
        corpus = json.load(fh)
    return list(corpus.get("packs", []))


def load_corpus_words(
    corpus_path: Path,
    overrides: dict[str, str] | None = None,
    pack_ids: list[str] | None = None,
) -> list[CorpusWordEntry]:
    """Load unique session words, clean meanings, apply overrides, and sort free packs first."""
    with gzip.open(corpus_path, "rt", encoding="utf-8") as fh:
        corpus = json.load(fh)

    override_map = overrides or {}
    pack_filter = set(pack_ids) if pack_ids else None
    raw_by_key: dict[str, tuple[str, str]] = {}
    packs_by_key: dict[str, list[str]] = defaultdict(list)

    for quote in corpus.get("quotes", []):
        pid = str(quote["p"])
        for word_tuple in quote.get("w", []):
            key, display, _, raw_meaning = (
                str(word_tuple[0]),
                str(word_tuple[1]),
                str(word_tuple[2]),
                str(word_tuple[3]),
            )
            if key not in raw_by_key:
                raw_by_key[key] = (display, raw_meaning)
            if pid not in packs_by_key[key]:
                packs_by_key[key].append(pid)

    entries: list[CorpusWordEntry] = []
    for key, (display, raw_meaning) in raw_by_key.items():
        pids = tuple(packs_by_key[key])
        if pack_filter and not (pack_filter & set(pids)):
            continue
        tts_meaning = sanitize_meaning_for_tts(raw_meaning)
        entries.append(
            CorpusWordEntry(
                key=key,
                audio_id=make_audio_id(key),
                display=display,
                tts_word=override_map.get(key, display),
                raw_meaning=raw_meaning,
                tts_meaning=tts_meaning,
                pack_ids=pids,
            )
        )

    def _sort_key(item: CorpusWordEntry) -> tuple[int, str]:
        ranks = [_FREE_RANK[p] for p in item.pack_ids if p in _FREE_RANK]
        return (min(ranks) if ranks else len(FREE_PACK_ORDER), item.key)

    entries.sort(key=_sort_key)
    return entries
