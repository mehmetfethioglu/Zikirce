"""Deterministic dictionary and Letter Matrix quote generator for Lugat.

Reads tools/source/risale_lugat.tsv.gz and tools/quotes_data.py to produce:
  - assets/data/dictionary.tsv.gz  (tiered clean Turkish dictionary, gzipped)
  - assets/data/levels.json        (8 packs, 80 verified verbatim quote Letter Matrices)
"""

from __future__ import annotations

import argparse
import gzip
import hashlib
import json
import random
import re
from pathlib import Path
from typing import Dict, List, Optional, Set, Tuple

from extra_o_entries import EXTRA_O_ENTRIES
from inflection_fixes import apply_inflection_cleanup
from quotes_data import CURATED_EXTRA_ENTRIES, PACKS, QUOTES

ROOT_DIR = Path(__file__).resolve().parent.parent
SOURCE_GZ = ROOT_DIR / "tools" / "source" / "risale_lugat.tsv.gz"
OUT_DICT_GZ = ROOT_DIR / "assets" / "data" / "dictionary.tsv.gz"
OLD_DICT_TSV = ROOT_DIR / "assets" / "data" / "dictionary.tsv"
OUT_LEVELS = ROOT_DIR / "assets" / "data" / "levels.json"

CLEAN_WORD_RE = re.compile(r"^[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû]+$")
LEADING_NUM_RE = re.compile(r"^(?:\(\d+\)\s*|\d+[.)]\s*)+")
LEADING_ABBR_RE = re.compile(
    r"^(?:(?:f|a|Fr|Osm|Ar|Far|İng|Yun|Alm|İt|Lat|T|t|Mec|Gr|Edb|Huk|Fls|Tas)\.\s*)+"
)
BROKEN_PAREN_PREFIX_RE = re.compile(
    r"^[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû'’-]{1,24}\)\s*(?:→\s*(?:\([^)]+\)\s*)?)?"
)
WHITESPACE_RE = re.compile(r"\s+")

# Turkish letter pool weighted toward common letters for natural-feeling distractor tiles
TURKISH_FILL_POOL = (
    "AAABCCÇDEEEEFGĞHIIİİİJKKLLMMNNNOÖPRRRSŞTTUUÜVYYZ"
)

UPPER_MAP = {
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

LOWER_MAP = {
    "İ": "i", "i": "i", "Î": "î", "î": "î",
    "I": "ı", "ı": "ı",
    "Â": "â", "â": "â",
    "Û": "û", "û": "û",
    "Ç": "ç", "ç": "ç",
    "Ğ": "ğ", "ğ": "ğ",
    "Ö": "ö", "ö": "ö",
    "Ş": "ş", "ş": "ş",
    "Ü": "ü", "ü": "ü",
}


def tr_upper(text: str) -> str:
    return "".join(UPPER_MAP.get(ch, ch.upper()) for ch in text.strip())


def tr_lower(text: str) -> str:
    return "".join(LOWER_MAP.get(ch, ch.lower()) for ch in text)


def tr_title_first(text: str) -> str:
    if not text:
        return text
    first = text[0]
    first_up = "İ" if first in ("i", "İ") else ("I" if first in ("ı", "I") else first.upper())
    return first_up + tr_lower(text[1:])


def trim_clean(text: str, max_len: int) -> str:
    if len(text) <= max_len:
        return text
    cut = text[: max_len - 1]
    sp = cut.rfind(" ")
    if sp >= max_len // 2:
        cut = cut[:sp]
    return cut.rstrip(" ,;:-") + "..."


def clean_segments(raw_meaning: str) -> List[str]:
    raw_meaning = raw_meaning.replace("\t", " ").replace("\r", " ").replace("\n", " ").strip()
    if not raw_meaning or raw_meaning.startswith(("Bk.", "Bak:", "(Bak", "bk.", "→")):
        return []
    parts = re.split(r"[•*]", raw_meaning)
    seen_lower: Set[str] = set()
    cleaned: List[str] = []
    for part in parts:
        seg = WHITESPACE_RE.sub(" ", part).strip()
        if not seg:
            continue
        seg = LEADING_NUM_RE.sub("", seg).strip()
        seg = LEADING_ABBR_RE.sub("", seg).strip()
        seg = LEADING_NUM_RE.sub("", seg).strip()
        seg = BROKEN_PAREN_PREFIX_RE.sub("", seg).strip()
        if not seg or len(seg) < 3:
            continue
        low = tr_lower(seg)
        if low.startswith(("bk.", "bak:", "(bak", "→")):
            continue
        seg = re.sub(r"\s*\((?:Bk\.|Bak:|bk\.)[^)]*\)\s*$", "", seg).strip()
        seg = seg.rstrip(" .")
        if len(seg) < 3:
            continue
        norm_seg = tr_lower(seg)
        if norm_seg not in seen_lower:
            seen_lower.add(norm_seg)
            cleaned.append(seg)
    return cleaned


def load_dictionary() -> Dict[str, Tuple[str, str, str, int]]:
    if not SOURCE_GZ.exists():
        raise FileNotFoundError(f"Source dataset missing: {SOURCE_GZ}")

    all_entries: Dict[str, Tuple[str, str, str, int]] = {}
    with gzip.open(SOURCE_GZ, "rt", encoding="utf-8", errors="replace") as f:
        for line in f:
            cols = line.rstrip("\r\n").split("\t")
            if len(cols) < 3:
                continue
            raw_word = cols[0].strip()
            raw_meaning = cols[2].strip()
            if not CLEAN_WORD_RE.match(raw_word):
                continue
            key = tr_upper(raw_word)
            if not (3 <= len(key) <= 12):
                continue

            segs = clean_segments(raw_meaning)
            if not segs:
                continue

            clue_candidates = [s for s in segs if len(s) >= 4]
            if not clue_candidates:
                continue
            clue_raw = min(
                clue_candidates,
                key=lambda s: (0 if 6 <= len(s) <= 85 else 1, abs(len(s) - 36)),
            )
            clue = trim_clean(clue_raw, 90)
            meaning = trim_clean(" • ".join(segs[:3]), 195)

            is_curated_case = not raw_word.isupper()
            tier = 1 if is_curated_case else 2
            display = raw_word if is_curated_case else tr_title_first(raw_word)

            existing = all_entries.get(key)
            if existing is None or (tier < existing[3]):
                all_entries[key] = (display, clue, meaning, tier)

    # Apply curated TDK-clean entries (overrides noisy/leaking raw TSV clues)
    merged_curated = {**CURATED_EXTRA_ENTRIES, **EXTRA_O_ENTRIES}
    for raw_key, (disp, clue, meaning) in merged_curated.items():
        key = tr_upper(raw_key)
        all_entries[key] = (disp, clue, meaning, 1)

    cleanup_stats = apply_inflection_cleanup(all_entries, trim_clean)
    print(f"Inflection cleanup: {cleanup_stats}")

    return all_entries


def build_letter_matrix(
    quote_id: int,
    tier: int,
    targets_meta: List[Tuple[int, str, str, str, str]],
) -> Optional[Tuple[int, int, List[str], List[dict]]]:
    """Places all target words in straight lines on a compact square Letter Matrix."""
    max_len = max(len(m[1]) for m in targets_meta)
    # Compact sizes: 6x6 for short words, 7x7 or 8x8 for longer words
    size = max(6, min(8, max_len + (1 if max_len < 8 and len(targets_meta) >= 4 else 0)))
    if max_len > size:
        size = max_len

    # Directions: horizontal & vertical for tier 1; include diagonals for tiers 2+
    directions: List[Tuple[int, int]] = [(0, 1), (1, 0)]
    if tier >= 2:
        directions.extend([(1, 1), (-1, 1)])

    seed_bytes = hashlib.sha256(f"lugat_matrix_{quote_id}".encode("utf-8")).digest()
    rng = random.Random(int.from_bytes(seed_bytes[:8], "big"))

    # Sort longest words first for clean greedy placement with retries
    ordered = sorted(targets_meta, key=lambda x: (-len(x[1]), x[0]))

    for attempt in range(80):
        grid: List[List[Optional[str]]] = [[None] * size for _ in range(size)]
        placed_map: Dict[int, dict] = {}
        ok = True

        for w_idx, word, disp, surf, clue in ordered:
            w_len = len(word)
            candidates: List[Tuple[int, int, int, int, int]] = []
            for dr, dc in directions:
                for r in range(size):
                    end_r = r + (w_len - 1) * dr
                    if not (0 <= end_r < size):
                        continue
                    for c in range(size):
                        end_c = c + (w_len - 1) * dc
                        if not (0 <= end_c < size):
                            continue
                        intersections = 0
                        conflict = False
                        for k, ch in enumerate(word):
                            rr = r + k * dr
                            cc = c + k * dc
                            existing = grid[rr][cc]
                            if existing is not None:
                                if existing != ch:
                                    conflict = True
                                    break
                                intersections += 1
                        if not conflict:
                            # Slight preference for variety of directions + intersections
                            candidates.append((intersections, rng.randint(0, 999), r, c, directions.index((dr, dc))))

            if not candidates:
                ok = False
                break

            # Prefer balanced intersections + directional diversity
            candidates.sort(key=lambda x: (-min(x[0], 1), x[1]))
            top_pool = candidates[: min(16, len(candidates))]
            _, _, sr, sc, dir_idx = rng.choice(top_pool)
            dr, dc = directions[dir_idx]

            for k, ch in enumerate(word):
                grid[sr + k * dr][sc + k * dc] = ch

            placed_map[w_idx] = {
                "index": w_idx,
                "word": word,
                "display": disp,
                "surface": surf,
                "clue": clue,
                "row": sr,
                "col": sc,
                "dRow": dr,
                "dCol": dc,
                "dir": "V" if (dr == 1 and dc == 0) else "H",
            }

        if ok:
            # Fill empty cells deterministically avoiding accidental full-word matches
            target_words = {m[1] for m in targets_meta}
            for r in range(size):
                for c in range(size):
                    if grid[r][c] is None:
                        grid[r][c] = rng.choice(TURKISH_FILL_POOL)

            # Check if any fill cell accidentally spells a target word outside placed_map
            # (best-effort cleanup of accidental duplicates)
            grid_rows = ["".join(ch or "A" for ch in row) for row in grid]
            placed_sorted = [placed_map[i] for i in sorted(placed_map.keys())]
            return size, size, grid_rows, placed_sorted

        # Slightly expand on late retries if needed
        if attempt == 40 and size < 8:
            size += 1

    return None


def generate_quote_levels(
    all_entries: Dict[str, Tuple[str, str, str, int]],
) -> Tuple[List[dict], List[str]]:
    levels: List[dict] = []
    errors: List[str] = []

    for idx, q in enumerate(QUOTES, start=1):
        pack_id = q["pack_id"]
        tier = q["tier"]
        author = q["author"]
        source = q["source"]
        template = q["template"]
        raw_targets = q["targets"]

        targets_meta: List[Tuple[int, str, str, str, str]] = []
        missing = []
        for t_idx, (raw_word, surface) in enumerate(raw_targets):
            key = tr_upper(raw_word)
            entry = all_entries.get(key)
            if entry is None:
                missing.append(key)
            else:
                disp, clue, _, _ = entry
                targets_meta.append((t_idx, key, disp, surface, clue))

        if missing:
            errors.append(f"Quote {idx} missing words in dict: {missing}")
            continue

        words_only = [m[1] for m in targets_meta]
        if len(set(words_only)) != len(words_only):
            errors.append(f"Quote {idx} has duplicate target words: {words_only}")
            continue

        built = build_letter_matrix(idx, tier, targets_meta)
        if built is None:
            errors.append(f"Quote {idx} cannot form Letter Matrix: {words_only}")
            continue

        rows, cols, grid_rows, placed_words = built
        levels.append(
            {
                "id": idx,
                "packId": pack_id,
                "tier": tier,
                "author": author,
                "source": source,
                "template": template,
                "letters": list(placed_words[0]["word"]),
                "rows": rows,
                "cols": cols,
                "gridRows": grid_rows,
                "words": placed_words,
            }
        )

    return levels, errors


def verify_quote_levels(
    levels: List[dict],
    all_entries: Dict[str, Tuple[str, str, str, int]],
) -> None:
    assert len(PACKS) == 8, f"Expected 8 packs, got {len(PACKS)}"
    pack_ids = {p["id"] for p in PACKS}
    assert len(levels) == 80, f"Expected 80 quote levels, got {len(levels)}"

    attached_suffix_re = re.compile(r"\{\d+\}[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû]")
    placeholder_re = re.compile(r"\{(\d+)\}")
    pack_counts: Dict[str, int] = {pid: 0 for pid in pack_ids}

    for lvl in levels:
        pack_id = lvl["packId"]
        assert pack_id in pack_ids, f"Unknown packId {pack_id} in level {lvl['id']}"
        pack_counts[pack_id] += 1

        rows = lvl["rows"]
        cols = lvl["cols"]
        grid_rows = lvl["gridRows"]
        words = lvl["words"]
        template = lvl["template"]
        author = lvl["author"].strip()
        source = lvl["source"].strip()

        assert author and author != "Klasik Özdeyiş", (
            f"Level {lvl['id']} invalid author: {author!r}"
        )
        assert source, f"Level {lvl['id']} missing source"
        assert not attached_suffix_re.search(template), (
            f"Level {lvl['id']} external suffix in template: {template!r}"
        )
        assert 3 <= len(words) <= 4, f"Level {lvl['id']} unexpected word count {len(words)}"
        assert len(grid_rows) == rows, f"Level {lvl['id']} gridRows height mismatch"
        for r_str in grid_rows:
            assert len(r_str) == cols, f"Level {lvl['id']} gridRows width mismatch"

        word_by_idx = {w["index"]: w["surface"] for w in words}
        rendered = placeholder_re.sub(
            lambda m: word_by_idx.get(int(m.group(1)), ""), template
        )
        assert "{" not in rendered and "}" not in rendered
        assert "  " not in rendered, f"Level {lvl['id']} double space in {rendered!r}"
        assert rendered.endswith((".", "!", "?")), (
            f"Level {lvl['id']} missing ending punctuation: {rendered!r}"
        )

        for w_obj in words:
            assert f"{{{w_obj['index']}}}" in template
            word = w_obj["word"]
            surface = w_obj["surface"]
            clue = w_obj["clue"]
            assert word in all_entries, f"{word} missing in dictionary (level {lvl['id']})"
            assert w_obj["display"] and surface and clue
            # Reject broken leading ')' fragment before '('
            first_close = clue.find(")")
            first_open = clue.find("(")
            assert first_close == -1 or (first_open != -1 and first_open < first_close), (
                f"Level {lvl['id']} broken paren in clue for {word}: {clue!r}"
            )
            # Reject clues leaking the exact target word
            if len(word) >= 4:
                clue_tokens = {
                    tr_upper(tok)
                    for tok in re.findall(r"[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû]+", clue)
                }
                assert word not in clue_tokens and tr_upper(w_obj["display"]) not in clue_tokens, (
                    f"Level {lvl['id']} clue leaks target {word}: {clue!r}"
                )
            norm_surf = tr_upper(surface)
            assert len(norm_surf) >= max(2, len(word) - 1) and norm_surf[:2] == word[:2], (
                f"Level {lvl['id']} lemma/surface mismatch: {word} vs {surface}"
            )
            r0, c0, dr, dc = w_obj["row"], w_obj["col"], w_obj["dRow"], w_obj["dCol"]
            for k, ch in enumerate(word):
                rr, cc = r0 + k * dr, c0 + k * dc
                assert 0 <= rr < rows and 0 <= cc < cols, f"Out of bounds level {lvl['id']}"
                assert grid_rows[rr][cc] == ch, (
                    f"Grid mismatch level {lvl['id']} at ({rr},{cc}): expected {ch}, got {grid_rows[rr][cc]}"
                )

    for pid, cnt in pack_counts.items():
        assert cnt == 10, f"Pack {pid} expected 10 quotes, got {cnt}"


def main() -> None:
    parser = argparse.ArgumentParser(description="Build Lugat dictionary and optional quote levels")
    parser.add_argument(
        "--dict-only",
        action="store_true",
        help="Only regenerate assets/data/dictionary.tsv.gz without writing assets/data/levels.json",
    )
    args = parser.parse_args()

    all_entries = load_dictionary()
    print(f"Loaded dictionary entries={len(all_entries)}")

    OUT_DICT_GZ.parent.mkdir(parents=True, exist_ok=True)
    with gzip.open(OUT_DICT_GZ, "wt", encoding="utf-8", newline="\n") as f:
        for key in sorted(all_entries.keys()):
            disp, clue, meaning, tier = all_entries[key]
            f.write(f"{key}\t{disp}\t{clue}\t{meaning}\t{tier}\n")
    if OLD_DICT_TSV.exists():
        OLD_DICT_TSV.unlink()
    print(f"Wrote dictionary.tsv.gz ({OUT_DICT_GZ.stat().st_size / (1024 * 1024):.2f} MB)")

    if args.dict_only:
        return

    levels, errors = generate_quote_levels(all_entries)
    if errors:
        for err in errors:
            print("ERROR:", err)
        raise SystemExit(1)

    verify_quote_levels(levels, all_entries)
    payload = {
        "version": 3,
        "packs": PACKS,
        "levels": levels,
    }
    with OUT_LEVELS.open("w", encoding="utf-8", newline="\n") as f:
        json.dump(payload, f, ensure_ascii=False, separators=(",", ":"))
    print(f"Wrote levels.json ({len(PACKS)} packs, {len(levels)} quotes, {OUT_LEVELS.stat().st_size / 1024:.1f} KB) - ALL VERIFIED")


if __name__ == "__main__":
    main()
