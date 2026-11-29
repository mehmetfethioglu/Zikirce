"""Builds assets/data/risale_corpus.json.gz from the 23 Risale-i Nur book DBs
in C:/Users/theak/source/repos/zikirce-indir/books matched against
assets/data/dictionary.tsv.gz.
"""

from __future__ import annotations

import gzip
import json
import os
import re
import sqlite3
import tempfile
from pathlib import Path
from typing import Dict, List, Optional, Set, Tuple

ROOT_DIR = Path(__file__).resolve().parent.parent
ZIKIRCE_BOOKS_DIR = Path(r"C:\Users\theak\source\repos\zikirce-indir\books")
DICT_GZ = ROOT_DIR / "assets" / "data" / "dictionary.tsv.gz"
OUT_CORPUS_GZ = ROOT_DIR / "assets" / "data" / "risale_corpus.json.gz"

TR_UPPER_MAP = {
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

BOOK_SPECS = [
    ("rn_sozler", "rn_sozler_v1.db.gz", "Sözler", "İman ve Kur'an hakikatlerinin ana eseri", 0, "auto_stories", "#2A6B5C", 320),
    ("rn_mektubat", "rn_mektubat_v1.db.gz", "Mektubat", "Suallere cevaplar ve hikmet mektupları", 0, "mail_outline", "#37538C", 300),
    ("rn_lemalar", "rn_lemalar_v1.db.gz", "Lem'alar", "İhlâs, sabır ve şifa pırıltıları", 0, "wb_sunny", "#B3651B", 280),
    ("rn_sualar", "rn_sualar_v1.db.gz", "Şuâlar", "Tevhid delilleri ve iman parıltıları", 100, "flare", "#8C3B2B", 280),
    ("rn_mesnevi", "rn_mesnevi_v1.db.gz", "Mesnevî-i Nûriye", "Katre, Hubab ve Zühre'den özlü hakikatler", 120, "history_edu", "#5C4B8A", 260),
    ("rn_isaratul_icaz", "rn_isaratul_icaz_v1.db.gz", "İşârâtü'l-İ'câz", "Fatiha ve Bakara tefsirinden belâgat incileri", 140, "menu_book", "#1F6E7D", 240),
    ("rn_asayi_musa", "rn_asayi_musa_v1.db.gz", "Asâ-yı Mûsâ", "İman erkânını ispat eden on bir hüccet", 120, "shield", "#2E7D5B", 220),
    ("rn_muhakemat", "rn_muhakemat_v1.db.gz", "Muhâkemat", "Hakikat, belâgat ve akîde mizanları", 160, "balance", "#4E5D6C", 200),
    ("rn_hutbe_munazarat", "rn_hutbe_munazarat_v1.db.gz", "Hutbe-i Şâmiye & Münâzarat", "Ümit, meşveret ve içtimaî reçeteler", 150, "forum", "#9C6615", 220),
    ("rn_nurun_ilk_kapisi", "rn_nurun_ilk_kapisi_v1.db.gz", "Nur'un İlk Kapısı", "İlk medrese dersleri, Sünûhat ve Tulûat", 140, "door_front", "#3B6E5C", 200),
    ("rn_kucuk_sozler", "rn_kucuk_sozler_v1.db.gz", "Küçük Sözler", "Kısa temsil ve hikâyelerle iman dersleri", 80, "auto_awesome", "#2A6B5C", 160),
    ("rn_hasir_risalesi", "rn_hasir_risalesi_v1.db.gz", "Haşir Risalesi", "Ebedî hayatın aklî ve kâinat çapında delilleri", 130, "brightness_high", "#7A3E48", 200),
    ("rn_ayetul_kubra", "rn_ayetul_kubra_v1.db.gz", "Âyetü'l-Kübrâ", "Kâinatı gezen yolcunun tevhid müşahedeleri", 110, "explore", "#274C77", 130),
    ("rn_genclik_rehberi", "rn_genclik_rehberi_v1.db.gz", "Gençlik Rehberi", "Gençlik nimetini ebedîleştiren irşadlar", 100, "compass_calibration", "#2D7A5E", 200),
    ("rn_hanimlar_rehberi", "rn_hanimlar_rehberi_v1.db.gz", "Hanımlar Rehberi", "Şefkat, aile ve edep üzerine hakikatler", 100, "favorite_border", "#8A4F7D", 180),
    ("rn_hastalar_risalesi", "rn_hastalar_risalesi_v1.db.gz", "Hastalar Risalesi", "Hastalık ve imtihanlara yirmi beş deva", 90, "healing", "#3D7A6E", 120),
    ("rn_ihtiyarlar_risalesi", "rn_ihtiyarlar_risalesi_v1.db.gz", "İhtiyarlar Risalesi", "Ömür ve gurbet mevsimine nurânî teselliler", 90, "hourglass_bottom", "#6D597A", 150),
    ("rn_ihlas_uhuvvet", "rn_ihlas_uhuvvet_v1.db.gz", "İhlâs ve Uhuvvet", "Kardeşlik, samimiyet ve tesanüd düsturları", 110, "handshake", "#B5651D", 180),
    ("rn_meyve_risalesi", "rn_meyve_risalesi_v1.db.gz", "Meyve Risalesi", "Medrese-i Yusufiye'den iman meyveleri", 100, "eco", "#4F772D", 150),
    ("rn_mirac_kader", "rn_mirac_kader_v1.db.gz", "Mi'rac ve Kader", "İlâhî takdir, cüz-i ihtiyarî ve Mi'rac sırrı", 120, "nights_stay", "#354F52", 170),
    ("rn_munacat_risalesi", "rn_munacat_risalesi_v1.db.gz", "Münâcat Risalesi", "Bütün mevcudat namına tefekkür ve niyaz", 90, "volunteer_activism", "#3A506B", 100),
    ("rn_ramazan_iktisat_sukur", "rn_ramazan_iktisat_sukur_v1.db.gz", "Ramazan, İktisat ve Şükür", "Oruç, kanaat ve şükrün hikmetleri", 90, "local_florist", "#8F5D2B", 110),
    ("rn_tabiat_risalesi", "rn_tabiat_risalesi_v1.db.gz", "Tabiat Risalesi", "Tabiatperestliği çürüten burhanlar", 90, "park", "#2C6E49", 95),
]

STOPWORDS: Set[str] = {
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
}

WEAK_OPENERS = (
    "Çünkü ", "Zira ", "Lâkin ", "Fakat ", "Yoksa ", "Demek ", "Ve ", "Hem ",
    "İşte ", "Bu ", "Şu ", "O ", "Onun ", "Bunun ", "Bunlar ", "Şunlar ",
    "Birinci", "İkinci", "Üçüncü", "Dördüncü", "Beşinci", "Altıncı",
)

ARABIC_RE = re.compile(r"[\u0600-\u06FF\u0750-\u077F\uFB50-\uFDFF\uFE70-\uFEFF]")
SENT_SPLIT_RE = re.compile(r"(?<=[.!?])\s+")
WORD_SPAN_RE = re.compile(r"[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû'’\-]+")
EXT_SUFFIX_RE = re.compile(r"\{\d+\}[A-Za-zÇçĞğİıÖöŞşÜüÂâÎîÛû]")
WHITESPACE_RE = re.compile(r"\s+")
CHAPTER_PREFIX_RE = re.compile(r"^\d+[-.)]\s*")
NUMBERED_LEAD_RE = re.compile(r"^(?:\d+[.)]|[IVX]+[.)])\s*")


def tr_upper(text: str) -> str:
    return "".join(TR_UPPER_MAP.get(ch, ch.upper()) for ch in text.strip())


def norm_key(text: str) -> str:
    return re.sub(r"[^A-ZÇĞİÖŞÜ]", "", tr_upper(text))


def load_clean_dictionary() -> Dict[str, Tuple[str, str, int]]:
    """Loads cleaned dictionary entries eligible for quote target words."""
    entries: Dict[str, Tuple[str, str, int]] = {}
    with gzip.open(DICT_GZ, "rt", encoding="utf-8") as f:
        for line in f:
            cols = line.rstrip("\r\n").split("\t")
            if len(cols) < 5:
                continue
            key, disp, clue, _, tier_str = cols[0], cols[1], cols[2], cols[3], cols[4]
            tier = int(tier_str)
            if len(clue) < 6 or (")" in clue and "(" not in clue):
                continue
            if len(key) >= 4 and key in norm_key(clue):
                continue
            entries[key] = (disp, clue, tier)
    return entries


def clean_source_label(reference: str, chapter_title: str, book_title: str) -> str:
    chap = CHAPTER_PREFIX_RE.sub("", (chapter_title or "").strip())
    if " • " in chap:
        chap = chap.split(" • ")[-1].strip()
    if chap:
        return f"{book_title} • {chap}"
    ref = (reference or "").strip()
    if ref:
        return re.sub(r"\s*\(s\.\s*\d+\)\s*$", "", ref).strip()
    return book_title


def is_valid_sentence(sent: str) -> bool:
    if not (42 <= len(sent) <= 155):
        return False
    if sent[0].islower() or sent[-1] not in ".!?":
        return False
    if ARABIC_RE.search(sent):
        return False
    if any(ch in sent for ch in ("(", ")", "[", "]", "*", "•", "—", "…", ":", ";", "\"", "«", "»")):
        return False
    if NUMBERED_LEAD_RE.match(sent):
        return False
    low = sent.lower()
    return not any(
        bad in low
        for bad in ("haşiye", "müsvedde", "tercümede", "dua etsinler", "yazılmıştır", "sayfa", "sh.")
    )


def score_sentence_candidate(
    sent: str,
    source_lbl: str,
    dict_map: Dict[str, Tuple[str, str, int]],
    seen_norm_sents: Set[str],
) -> Optional[Tuple[float, str, str, str, List[Tuple[str, str, str, str]]]]:
    if not is_valid_sentence(sent):
        return None
    sent_sig = norm_key(sent)
    if len(sent_sig) < 28 or sent_sig in seen_norm_sents:
        return None

    matches: List[Tuple[int, int, str, str, str, str, int]] = []
    seen_keys: Set[str] = set()
    for m in WORD_SPAN_RE.finditer(sent):
        surface = m.group(0)
        if "-" in surface or "'" in surface or "’" in surface:
            continue
        key = norm_key(surface)
        if not (4 <= len(key) <= 9) or key in STOPWORDS or key in seen_keys:
            continue
        entry = dict_map.get(key)
        if entry is None:
            continue
        disp, clue, tier = entry
        seen_keys.add(key)
        w_score = (10 if tier == 1 else 4) + min(len(key), 8)
        matches.append((m.start(), m.end(), key, disp, surface, clue, w_score))

    if len(matches) < 2:
        return None

    max_pick = min(4 if len(sent) >= 85 else 3, len(matches))
    chosen = sorted(matches, key=lambda x: (-x[6], -len(x[2])))[:max_pick]
    chosen.sort(key=lambda x: x[0])

    template = sent
    for idx in range(len(chosen) - 1, -1, -1):
        s_i, e_i, _, _, _, _, _ = chosen[idx]
        template = template[:s_i] + f"{{{idx}}}" + template[e_i:]

    if EXT_SUFFIX_RE.search(template) or "  " in template:
        return None

    seen_norm_sents.add(sent_sig)
    avg_w_score = sum(x[6] for x in chosen) / len(chosen)
    opener_penalty = 6.0 if sent.startswith(WEAK_OPENERS) else 0.0
    len_bonus = 4.0 if 60 <= len(sent) <= 120 else 0.0
    quote_score = avg_w_score + len(chosen) * 2.2 + len_bonus - opener_penalty
    words_meta = [(k, d, sf, cl) for (_, _, k, d, sf, cl, _) in chosen]
    return (quote_score, source_lbl, template, sent, words_meta)


def extract_book_quotes(
    db_path: Path,
    pack_id: str,
    book_title: str,
    dict_map: Dict[str, Tuple[str, str, int]],
    cap: int,
) -> List[dict]:
    with gzip.open(db_path, "rb") as gz, tempfile.NamedTemporaryFile(suffix=".db", delete=False) as tf:
        tf.write(gz.read())
        tmp_path = tf.name
    try:
        conn = sqlite3.connect(tmp_path)
        rows = conn.execute(
            "SELECT chapter_title, turkish_text, reference FROM pages ORDER BY page_no"
        ).fetchall()
        conn.close()
    finally:
        os.unlink(tmp_path)

    candidates: List[Tuple[float, str, str, str, List[Tuple[str, str, str, str]]]] = []
    seen_norm_sents: Set[str] = set()

    for chap_title, text, ref in rows:
        if not text:
            continue
        source_lbl = clean_source_label(ref, chap_title, book_title)
        for para in text.split("\n"):
            para = WHITESPACE_RE.sub(" ", para).strip()
            if len(para) < 42 or ARABIC_RE.search(para):
                continue
            for sent in SENT_SPLIT_RE.split(para):
                cand = score_sentence_candidate(sent.strip(), source_lbl, dict_map, seen_norm_sents)
                if cand is not None:
                    candidates.append(cand)

    candidates.sort(key=lambda x: (-x[0], x[3]))
    return [
        {
            "p": pack_id,
            "s": src,
            "t": tmpl,
            "w": [[k, d, sf, cl] for (k, d, sf, cl) in words_meta],
        }
        for (_, src, tmpl, _, words_meta) in candidates[:cap]
    ]


def main() -> None:
    dict_map = load_clean_dictionary()
    print(f"Loaded {len(dict_map)} clean dictionary entries")

    packs_out = []
    quotes_out = []
    next_id = 1

    for pack_id, fname, title, subtitle, price, icon_name, accent_hex, cap in BOOK_SPECS:
        db_path = ZIKIRCE_BOOKS_DIR / fname
        if not db_path.exists():
            raise FileNotFoundError(f"Missing book DB: {db_path}")
        book_quotes = extract_book_quotes(db_path, pack_id, title, dict_map, cap)
        for q in book_quotes:
            q["i"] = next_id
            next_id += 1
            quotes_out.append(q)
        packs_out.append({
            "id": pack_id,
            "title": title,
            "subtitle": subtitle,
            "authorGroup": "Bediüzzaman Said Nursî",
            "price": price,
            "iconName": icon_name,
            "accentHex": accent_hex,
        })
        print(f"  {pack_id:24s} ({title:28s}): {len(book_quotes):3d} quotes (cap {cap})")

    payload = {"version": 4, "packs": packs_out, "quotes": quotes_out}
    raw_bytes = json.dumps(payload, ensure_ascii=False, separators=(",", ":")).encode("utf-8")
    with gzip.open(OUT_CORPUS_GZ, "wb", compresslevel=9) as f:
        f.write(raw_bytes)
    kb = OUT_CORPUS_GZ.stat().st_size / 1024.0
    print(f"Wrote {OUT_CORPUS_GZ.name}: {len(packs_out)} packs, {len(quotes_out)} quotes, {kb:.1f} KB")


if __name__ == "__main__":
    main()
