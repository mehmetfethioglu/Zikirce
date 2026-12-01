"""Unit and asset-verification tests for Lugat inflectional dictionary cleanup."""

from __future__ import annotations

import gzip
from pathlib import Path
import sys
import unittest

REPO_ROOT = Path(__file__).resolve().parents[2]
sys.path.insert(0, str(REPO_ROOT / "tools"))

from build_dictionary import trim_clean  # noqa: E402
from inflection_fixes import (  # noqa: E402
    EXPLICIT_CLUE_FIXES,
    INFLECTED_LEMMATIZE_MAP,
    apply_inflection_cleanup,
)

DICT_GZ = REPO_ROOT / "assets" / "data" / "dictionary.tsv.gz"


class InflectionCleanupUnitTests(unittest.TestCase):
    def test_drops_inflected_duplicate_when_tier1_lemma_exists(self) -> None:
        entries = {
            "LAİKLİK": ("Lâiklik", "Din ve devlet işlerinin birbirinden ayrılması", "Detay", 1),
            "LAİKLİĞİN": ("Lâikliğin", "Din ve devlet işlerinin birbirinden ayrılması", "Detay", 1),
        }
        stats = apply_inflection_cleanup(entries, trim_clean)
        self.assertNotIn("LAİKLİĞİN", entries)
        self.assertIn("LAİKLİK", entries)
        self.assertEqual(stats["removed"], 1)

    def test_renames_when_canonical_lemma_is_missing(self) -> None:
        entries = {
            "ŞİALIĞIN": ("Şialığın", "Şia Mezhebi", "Şia Mezhebi", 1),
        }
        stats = apply_inflection_cleanup(entries, trim_clean)
        self.assertNotIn("ŞİALIĞIN", entries)
        self.assertEqual(entries["ŞİALIK"], ("Şialık", "Şia Mezhebi", "Şia Mezhebi", 1))
        self.assertEqual(stats["renamed"], 1)

    def test_upgrades_tier2_lemma_and_fixes_semicolon_clue(self) -> None:
        entries = {
            "ECİRLİK": ("Ecirlik", "Ücretle çalışma", "Ücretle çalışma", 2),
            "ECİRLİĞİ": ("Ecirliği", "Ücretli iş", "Ücretli iş", 1),
            "BOLŞEVİK": ("Bolşevik", "; Bk. bolşevizm", "; Bk. bolşevizm", 1),
            "BOLŞEVİĞİN": ("Bolşeviğin", "Komünist", "Komünist", 1),
        }
        stats = apply_inflection_cleanup(entries, trim_clean)
        self.assertNotIn("ECİRLİĞİ", entries)
        self.assertEqual(entries["ECİRLİK"][3], 1)
        self.assertNotIn("BOLŞEVİĞİN", entries)
        self.assertEqual(entries["BOLŞEVİK"], (*EXPLICIT_CLUE_FIXES["BOLŞEVİK"], 1))
        self.assertGreaterEqual(stats["upgraded"], 2)
        self.assertGreaterEqual(stats["clue_fixed"], 1)

    def test_skips_targets_outside_length_bounds(self) -> None:
        entries = {
            "AĞLAR": ("Ağlar", "Balık tuzağı", "Balık tuzağı", 1),
            "EDEREK": ("Ederek", "Yaparak", "Yaparak", 1),
        }
        stats = apply_inflection_cleanup(entries, trim_clean)
        self.assertEqual(entries, {})
        self.assertEqual(stats["removed"], 2)

    def test_all_map_targets_respect_length_range(self) -> None:
        for bad_key, (target_key, _, _) in INFLECTED_LEMMATIZE_MAP.items():
            self.assertTrue(3 <= len(bad_key) <= 12, f"Bad key length out of bounds: {bad_key}")
            if target_key is not None:
                self.assertTrue(
                    3 <= len(target_key) <= 12,
                    f"Target key length out of bounds: {bad_key} -> {target_key}",
                )


class GeneratedDictionaryVerificationTests(unittest.TestCase):
    @classmethod
    def setUpClass(cls) -> None:
        cls.entries: dict[str, tuple[str, str, str, int]] = {}
        with gzip.open(DICT_GZ, "rt", encoding="utf-8") as fh:
            for line in fh:
                cols = line.rstrip("\r\n").split("\t")
                if len(cols) >= 5:
                    cls.entries[cols[0]] = (cols[1], cols[2], cols[3], int(cols[4]))

    def test_laiklik_present_and_laikligin_removed(self) -> None:
        self.assertNotIn("LAİKLİĞİN", self.entries)
        self.assertIn("LAİKLİK", self.entries)
        disp, clue, _, tier = self.entries["LAİKLİK"]
        self.assertEqual(disp, "Lâiklik")
        self.assertEqual(clue, "Din ve devlet işlerinin birbirinden ayrılması")
        self.assertEqual(tier, 1)

    def test_representative_inflected_keys_removed(self) -> None:
        removed_keys = [
            "ANARŞİLİĞİ", "DELLALLIĞIN", "MESLEĞİN", "FELEĞİN", "BOLŞEVİĞİN",
            "ADDEDEREK", "AZMETTİĞİMİZ", "BAHSİMİZ", "MUHATAPLARI", "MÜMKÜNLERİN",
            "DÜSTURU", "ESASI", "HİTABEDE", "İMANI", "ŞİALIĞIN",
            "HAŞİRSİZLİĞE", "RİSALECİĞİ", "AĞLAR", "EDEREK", "MUKABELEDE",
        ]
        for key in removed_keys:
            self.assertNotIn(key, self.entries, f"Expected inflected key removed: {key}")

    def test_canonical_lemmas_present_tier1_without_broken_clues(self) -> None:
        canonical_keys = [
            "LAİKLİK", "ANARŞİLİK", "DELLALLIK", "MESLEK", "FELEK",
            "BOLŞEVİK", "ŞİALIK", "AZİZLİK", "HAŞİRSİZLİK", "RİSALECİK",
            "DÜSTUR", "ESAS", "MUKABELE", "İMANİ", "ATİ", "HAFİ",
            "KARİ", "VAKİ", "VASİ", "KOMÜNİSTLİK",
        ]
        for key in canonical_keys:
            self.assertIn(key, self.entries, f"Expected canonical key missing: {key}")
            _, clue, _, tier = self.entries[key]
            self.assertEqual(tier, 1, f"Expected Tier 1 for {key}")
            self.assertFalse(clue.startswith(";"), f"Broken clue on {key}: {clue}")

    def test_genuine_ottoman_and_turkish_lemmas_preserved(self) -> None:
        preserved_keys = [
            "BAĞİ", "MÜBALAĞA", "DAĞDAĞA", "EBEDEN", "ADETEN", "EDİP",
            "KEDER", "PEDER", "YETMİŞ", "AKABİNDE", "HAKKIYLA", "İTİBARİYLE",
            "VASITASIYLA", "EBEDİYE", "KUDSİYE", "EMEVİLER", "KELER",
            "ASTRONOMİ", "GEMİ",
        ]
        for key in preserved_keys:
            self.assertIn(key, self.entries, f"Legitimate lemma should remain: {key}")
