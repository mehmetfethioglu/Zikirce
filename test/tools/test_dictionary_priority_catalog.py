"""Unit tests for priority dictionary selection and resumable queue freezing."""

from __future__ import annotations

import gzip
import json
from pathlib import Path
import sqlite3
import struct
import sys
import tempfile
import unittest

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "tools"))

import generate_corpus_audio  # noqa: E402
from tts.cuhela_tts_config import make_audio_id  # noqa: E402
from tts.dictionary_priority_catalog import (  # noqa: E402
    compute_risale_word_frequencies,
    load_corpus_plus_priority_dictionary,
)


def _write_test_corpus(path: Path, entries: list[tuple[str, str, str]]) -> None:
    payload = {
        "version": 4,
        "packs": [{"id": "rn_sozler", "title": "Sözler"}],
        "quotes": [
            {
                "p": "rn_sozler",
                "s": "Sözler",
                "t": "{0}",
                "w": [[k, d, d, m] for (k, d, m) in entries],
            }
        ],
    }
    with gzip.open(path, "wt", encoding="utf-8") as fh:
        json.dump(payload, fh, ensure_ascii=False)


def _write_test_dictionary(path: Path, rows: list[tuple[str, str, str, int]]) -> None:
    with gzip.open(path, "wt", encoding="utf-8") as fh:
        for key, display, clue, tier in rows:
            fh.write(f"{key}\t{display}\t{clue}\t{clue}\t{tier}\n")


def _write_test_book(books_dir: Path, fname: str, texts: list[str]) -> None:
    books_dir.mkdir(parents=True, exist_ok=True)
    raw_db = books_dir / (fname[:-3] + ".tmp.db")
    conn = sqlite3.connect(raw_db)
    conn.execute("CREATE TABLE pages (page_no INTEGER, turkish_text TEXT)")
    for idx, txt in enumerate(texts, start=1):
        conn.execute("INSERT INTO pages (page_no, turkish_text) VALUES (?, ?)", (idx, txt))
    conn.commit()
    conn.close()
    with raw_db.open("rb") as src, gzip.open(books_dir / fname, "wb") as dst:
        dst.write(src.read())
    raw_db.unlink()


class DictionaryPriorityCatalogTests(unittest.TestCase):
    def test_priority_ordering_excludes_voiced_and_preserves_base(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            corpus_path = root / "corpus.json.gz"
            dict_path = root / "dict.tsv.gz"
            out_dir = root / "out"
            books_dir = root / "books"

            _write_test_corpus(corpus_path, [("ABES", "Abes", "Boş ve faydasız şey")])
            _write_test_dictionary(
                dict_path,
                [
                    ("ABES", "Abes", "Boş ve faydasız şey", 1),
                    ("VOİCED", "Voiced", "Zaten seslendirilmiş kelime", 1),
                    ("BOSANLAM", "BoşAnlam", "(Osm.)", 1),
                    ("ÇARE", "Çare", "Bir sorunun çözüm yolu", 1),
                    ("ÖRNEK", "Örnek", "Benzeri yapılan model şey", 1),
                    ("EVET", "Evet", "Onaylama ve kabul sözü", 1),
                    ("ADALET", "Adalet", "Hak ve hukuka uygunluk", 1),
                    ("BASİRET", "Basiret", "İleri görüşlülük ve sezgi", 1),
                    ("TIERİKİ", "Tierİki", "İkinci katman örnek kelime", 2),
                ],
            )
            # Mark VOİCED as already having w/ and m/ clips.
            voiced_id = make_audio_id("VOİCED")
            (out_dir / "w").mkdir(parents=True, exist_ok=True)
            (out_dir / "m").mkdir(parents=True, exist_ok=True)
            (out_dir / "w" / f"{voiced_id}.m4a").write_bytes(b"audio")
            (out_dir / "m" / f"{voiced_id}.m4a").write_bytes(b"audio")

            _write_test_book(
                books_dir,
                "rn_sozler_v1.db.gz",
                ["Evet evet evet örnek örnek basiret basiret basiret adalet tieriki çare"],
            )

            entries, stats = load_corpus_plus_priority_dictionary(
                corpus_path,
                dict_path,
                out_dir,
                next_count=5,
                books_dir=books_dir,
            )

            keys = [e.key for e in entries]
            self.assertEqual(keys[0], "ABES")
            self.assertEqual(keys[1:4], ["ÇARE", "BASİRET", "ADALET"])
            self.assertIn(keys[4], {"EVET", "ÖRNEK"})
            self.assertEqual(len({e.audio_id for e in entries}), len(entries))
            self.assertEqual(stats["base_count"], 1)
            self.assertEqual(stats["selected_count"], 5)
            self.assertEqual(stats["scarce_count"], 1)
            self.assertEqual(stats["daily_clean_count"], 5)

    def test_frozen_queue_does_not_shift_on_resume(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            corpus_path = root / "corpus.json.gz"
            dict_path = root / "dict.tsv.gz"
            out_dir = root / "out"
            books_dir = root / "missing_books"

            _write_test_corpus(corpus_path, [("ABES", "Abes", "Boş ve faydasız şey")])
            _write_test_dictionary(
                dict_path,
                [
                    ("ABES", "Abes", "Boş ve faydasız şey", 1),
                    ("ALİM", "Âlim", "Bilgisi derin olan kimse", 1),
                    ("BİLGİN", "Bilgin", "İlim sahibi kimse", 1),
                    ("CESUR", "Cesur", "Korkusuz ve yürekli", 1),
                ],
            )

            first_entries, _ = load_corpus_plus_priority_dictionary(
                corpus_path, dict_path, out_dir, next_count=2, books_dir=books_dir
            )
            first_selected = [e.key for e in first_entries[1:]]

            # Simulate first queued word completing before an interruption.
            first_aid = make_audio_id(first_selected[0])
            (out_dir / "w").mkdir(parents=True, exist_ok=True)
            (out_dir / "m").mkdir(parents=True, exist_ok=True)
            (out_dir / "w" / f"{first_aid}.m4a").write_bytes(b"done")
            (out_dir / "m" / f"{first_aid}.m4a").write_bytes(b"done")

            second_entries, _ = load_corpus_plus_priority_dictionary(
                corpus_path, dict_path, out_dir, next_count=2, books_dir=books_dir
            )
            self.assertEqual([e.key for e in second_entries[1:]], first_selected)

    def test_risale_frequency_cache_and_cli_dry_run(self) -> None:
        with tempfile.TemporaryDirectory() as tmp:
            root = Path(tmp)
            books_dir = root / "books"
            cache_path = root / "freq_cache.json"
            _write_test_book(books_dir, "rn_sozler_v1.db.gz", ["Hikmet hikmet marifet"])
            freqs = compute_risale_word_frequencies(
                {"HİKMET", "MARİFET"}, books_dir, cache_path=cache_path
            )
            self.assertEqual(freqs["HİKMET"], (2, 1, 2))
            self.assertEqual(freqs["MARİFET"], (1, 1, 1))
            # Ensure cache file is reused even if books_dir is empty/absent.
            cached = compute_risale_word_frequencies(
                {"HİKMET"}, root / "absent_books", cache_path=cache_path
            )
            self.assertEqual(cached["HİKMET"], (2, 1, 2))

            code = generate_corpus_audio.main(
                ["--dictionary-next", "10", "--dry-run", "--out", str(root / "dry_out")]
            )
            self.assertEqual(code, 0)

    def test_runaway_word_hallucination_fails_fast_on_first_attempt(self) -> None:
        from tts.corpus_catalog import CorpusWordEntry

        n = 12 * 24000
        long_pcm = struct.pack(f"<{n}h", *[5000 if i % 40 < 20 else -5000 for i in range(n)])

        class RunawaySynth:
            def __init__(self) -> None:
                self.calls = 0

            def synthesize_pcm(self, prompt: str, voice_name: str, max_output_tokens: int | None = None) -> bytes:
                self.calls += 1
                return long_pcm

        synth = RunawaySynth()
        entry = CorpusWordEntry(
            key="EVET",
            audio_id=make_audio_id("EVET"),
            display="Evet",
            tts_word="Evet",
            raw_meaning="Onaylama sözü",
            tts_meaning="Onaylama sözü",
            pack_ids=("dict_priority_v2",),
        )
        stats = {"api_calls": 0, "billed_sec": 0.0}
        with tempfile.TemporaryDirectory() as tmp:
            nbytes, err = generate_corpus_audio._generate_single_clip(
                synth, entry, "word", Path(tmp) / "evet.m4a", "Charon", "32k", 0.0, stats, 4.50
            )
        self.assertEqual(nbytes, 0)
        self.assertIsNotNone(err)
        self.assertEqual(synth.calls, 1)

    def test_split_batch_trims_edge_silence_and_hiss(self) -> None:
        from tts.batch_splitter import split_batch_pcm_with_diag

        sr = 24000
        hiss = struct.pack(f"<{int(1.2 * sr)}h", *[380 if i % 2 == 0 else -380 for i in range(int(1.2 * sr))])
        speech = struct.pack(f"<{int(0.8 * sr)}h", *[6000 if i % 40 < 20 else -6000 for i in range(int(0.8 * sr))])
        batch_pcm = hiss + speech + hiss + speech + hiss * 6
        chunks, diag = split_batch_pcm_with_diag(batch_pcm, ["Birinci anlam", "İkinci anlam"], kind="meaning")
        self.assertIsNotNone(chunks, diag)
        assert chunks is not None
        self.assertEqual(len(chunks), 2)
        for c in chunks:
            dur = len(c) / float(sr * 2)
            self.assertLess(dur, 1.0, f"Edge silence was not trimmed: {dur:.2f}s")

    def test_parallel_run_batch_creates_manifest_and_respects_budget(self) -> None:
        from tts.corpus_catalog import CorpusWordEntry

        n_ok = int(0.8 * 24000)
        ok_pcm = struct.pack(f"<{n_ok}h", *[5000 if i % 40 < 20 else -5000 for i in range(n_ok)])
        entries = [
            CorpusWordEntry(
                key=f"KELIME{i}",
                audio_id=make_audio_id(f"KELIME{i}"),
                display=f"Kelime{i}",
                tts_word=f"Kelime{i}",
                raw_meaning=f"Anlam açıklaması {i}",
                tts_meaning=f"Anlam açıklaması {i}",
                pack_ids=("dict_priority_v2",),
            )
            for i in range(6)
        ]

        class OkSynth:
            def synthesize_pcm(self, prompt: str, voice_name: str, max_output_tokens: int | None = None) -> bytes:
                return ok_pcm

        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            manifest = generate_corpus_audio.run_batch(
                entries, OkSynth(), out_dir, voice="Charon", bitrate="32k",
                workers=3, word_batch_size=1, meaning_batch_size=1,
            )
            self.assertEqual(manifest["wordCount"], 6)
            self.assertEqual(manifest["failedClipCount"], 0)
            self.assertTrue((out_dir / "audio_manifest.json").exists())

        n_costly = 40 * 24000
        costly_pcm = struct.pack(f"<{n_costly}h", *[5000 if i % 40 < 20 else -5000 for i in range(n_costly)])

        class CostlySynth:
            def synthesize_pcm(self, prompt: str, voice_name: str, max_output_tokens: int | None = None) -> bytes:
                return costly_pcm

        with tempfile.TemporaryDirectory() as tmp:
            out_dir = Path(tmp)
            manifest = generate_corpus_audio.run_batch(
                entries, CostlySynth(), out_dir, voice="Charon", bitrate="32k",
                workers=3, word_batch_size=1, meaning_batch_size=1, max_usd=0.015,
            )
            self.assertTrue(manifest["budgetStopped"])
            self.assertTrue((out_dir / "audio_manifest.json").exists())


if __name__ == "__main__":
    unittest.main()
