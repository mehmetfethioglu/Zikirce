"""Clean Turkish recipe typos, NFD Unicode, and punctuation defects in Kilerce SQLite & export D1 delta SQL."""
import argparse
import json
import re
import shutil
import sqlite3
import unicodedata
from pathlib import Path

DEFAULT_DB = Path(r"c:\Users\theak\Downloads\ym\kilerce_recipes.db")
DEFAULT_OUT_DIR = Path(r"c:\Users\theak\Downloads\ym\d1_typo_fix_chunks")
TR_TRANS = str.maketrans("çğıöşüÇĞİIÖŞÜâîûÂÎÛ", "cgiosucgiiosuaiuaiu")

SAFE_WORD_MAP: dict[str, str] = {
    "yada": "ya da", "herkez": "herkes", "herkeze": "herkese", "herkezi": "herkesi", "herkezin": "herkesin",
    "yanlız": "yalnız", "yanliz": "yalnız", "yalnış": "yanlış", "yalnis": "yanlış", "yanliş": "yanlış",
    "birşey": "bir şey", "herşey": "her şey", "herşeyi": "her şeyi", "hiçbirşey": "hiçbir şey",
    "maydonoz": "maydanoz", "maydonozu": "maydanozu", "maydonozları": "maydanozları", "maydonozla": "maydanozla",
    "maydonozlu": "maydanozlu", "maydonozun": "maydanozun", "sarmısak": "sarımsak", "sarmısağı": "sarımsağı",
    "sarmısakları": "sarımsakları", "sarmısaklı": "sarımsaklı", "sarmısağ": "sarımsak", "karnıbahar": "karnabahar",
    "karnıbaharı": "karnabaharı", "karnıbaharları": "karnabaharları", "karnıbaharlı": "karnabaharlı",
    "fasülye": "fasulye", "fasülyesi": "fasulyesi", "fasülyeleri": "fasulyeleri", "fasülyeyi": "fasulyeyi",
    "terayağı": "tereyağı", "terayağ": "tereyağı", "tereyağ": "tereyağı", "zeytinyağ": "zeytinyağı",
    "sıvıyağ": "sıvı yağ", "sıvıyağı": "sıvı yağı", "sıvıyağını": "sıvı yağını", "sıvıyağda": "sıvı yağda",
    "sıvıyağla": "sıvı yağla", "sıvıyağlı": "sıvı yağlı", "ayçiçekyağı": "ayçiçek yağı",
    "üzerilerine": "üzerlerine", "üzerilerini": "üzerlerini", "üzerilerinde": "üzerlerinde", "üzerilerinden": "üzerlerinden",
    "usulu": "usulü", "usülü": "usulü", "usülu": "usulü", "pürüzüsüz": "pürüzsüz", "pürüsüz": "pürüzsüz",
    "pürüzsüs": "pürüzsüz", "puruzsuz": "pürüzsüz", "deyecek": "değecek", "olucak": "olacak",
    "olucaktır": "olacaktır", "işitilmiş": "ısıtılmış", "ışınmış": "ısınmış", "inçe": "ince", "havuçu": "havucu",
    "yavaşca": "yavaşça", "kontrollu": "kontrollü", "tarcın": "tarçın", "tarcını": "tarçını", "tarcınlı": "tarçınlı",
    "ayçicek": "ayçiçek", "kasığı": "kaşığı", "kasık": "kaşık", "kaşığ": "kaşığı", "kagıt": "kağıt",
    "kagit": "kağıt", "kagıda": "kağıda", "kagida": "kağıda", "kagıdı": "kağıdı", "seker": "şeker",
    "sekeri": "şekeri", "sekerini": "şekerini", "sekerli": "şekerli", "sekilde": "şekilde", "şekılde": "şekilde",
    "seklinde": "şeklinde", "sekil": "şekil", "seklini": "şeklini", "sekli": "şekli", "icin": "için",
    "ayni": "aynı", "uzerine": "üzerine", "uzerini": "üzerini", "uzerinde": "üzerinde", "uzeri": "üzeri",
    "icine": "içine", "icinde": "içinde", "icerisine": "içerisine", "onceden": "önceden", "oncelikle": "öncelikle",
    "strec": "streç", "santi": "şanti", "santiyi": "şantiyi", "yarim": "yarım", "dakıka": "dakika", "dakik": "dakika",
    "ekleyıp": "ekleyip", "ekleyın": "ekleyin", "ekliyip": "ekleyip", "ekliyelim": "ekleyelim",
    "ekliyerek": "ekleyerek", "ekliyebilirsiniz": "ekleyebilirsiniz", "bekliyip": "bekleyip", "bekliyelim": "bekleyelim",
    "bekliyerek": "bekleyerek", "bekliyebilirsiniz": "bekleyebilirsiniz", "hazırlıyalım": "hazırlayalım",
    "hazırlıyıp": "hazırlayıp", "hazırlıyarak": "hazırlayarak", "haşlıyalım": "haşlayalım", "haşlıyıp": "haşlayıp",
    "haşlıyarak": "haşlayarak", "dilimliyelim": "dilimleyelim", "rendeliyelim": "rendeleyelim", "soteliyelim": "soteleyelim",
    "yağlıyalım": "yağlayalım", "yağlıyıp": "yağlayıp", "pişirın": "pişirin", "pisirelim": "pişirelim",
    "pisirin": "pişirin", "isittigimiz": "ısıttığımız", "firin": "fırın", "firinda": "fırında", "firina": "fırına",
    "firindan": "fırından", "yaklasık": "yaklaşık", "yaklasik": "yaklaşık", "ardindan": "ardından", "bardagı": "bardağı",
    "bardagi": "bardağı", "kasigi": "kaşığı", "vanilyayi": "vanilyayı", "çikolatayi": "çikolatayı",
    "cikolata": "çikolata", "cikolatayi": "çikolatayı", "kremayi": "kremayı", "serbeti": "şerbeti",
    "sarisini": "sarısını", "kopuk": "köpük", "erittigimiz": "erittiğimiz", "cirpin": "çırpın", "cirpalim": "çırpalım",
    "birakin": "bırakın", "birakalim": "bırakalım", "koyalim": "koyalım", "kizarana": "kızarana",
    "pembelesene": "pembeleşene", "kucuk": "küçük", "alsin": "alsın", "cokta": "çok da", "bikaç": "birkaç",
    "biçok": "birçok", "tenceye": "tencereye", "çıktıkran": "çıktıktan", "batırp": "batırıp", "altığını": "altını",
    "salcamiz": "salçamız", "salcamizi": "salçamızı", "pogaca": "poğaça", "poğaca": "poğaça", "ekmegi": "ekmeği",
    "begendi": "beğendi", "tursu": "turşu", "tursusu": "turşusu", "mühürleyın": "mühürleyin", "yuksek": "yüksek",
    "sogan": "soğan", "sogani": "soğanı", "sarimsak": "sarımsak", "sarimsagi": "sarımsağı", "karistir": "karıştır",
    "karistirin": "karıştırın", "karistiralim": "karıştıralım", "karistirip": "karıştırıp", "karştırılır": "karıştırılır",
    "guzelce": "güzelce", "dograyin": "doğrayın", "dograyalim": "doğrayalım", "haslayin": "haşlayın",
    "haslayalim": "haşlayalım", "kizartin": "kızartın", "soguyunca": "soğuyunca", "soguduktan": "soğuduktan",
    "sogumaya": "soğumaya", "yumusayana": "yumuşayana", "yumusayinca": "yumuşayınca", "sicak": "sıcak", "soguk": "soğuk",
    "sut": "süt", "sutu": "sütü", "yogurt": "yoğurt", "yogurdu": "yoğurdu", "yagli": "yağlı", "cesit": "çeşit",
    "baharati": "baharatı", "attiktan": "attıktan", "cekip": "çekip", "dokup": "döküp", "dokelim": "dökelim",
    "suzun": "süzün", "suzelim": "süzelim", "suzup": "süzüp", "alip": "alıp", "alalim": "alalım",
    "suresi": "süresi", "salca": "salça", "salcayi": "salçayı", "acın": "açın", "alin": "alın",
}

_INVISIBLE_RE = re.compile(r"[\u2060\u2063\u00ad\u200b\u200c\u200e\u200f\ufeff]")
_WORD_TOKEN_RE = re.compile(r"\b([A-Za-zÇĞİÖŞÜçğıöşü]+)\b(?!['’])")
_DOT_CAP_SPLIT_RE = re.compile(r"\.([A-ZÇĞİÖŞÜ])\s+([a-zçğıöşü]{2,})")
_LETTER_DOT_DIGIT_RE = re.compile(r"([A-Za-zÇĞİÖŞÜçğıöşü])\.(\d)")
_PUNCT_PAREN_RE = re.compile(r"([.,;:!?])\(")
_PAREN_LETTER_RE = re.compile(r"\)([A-Za-zÇĞİÖŞÜçğıöşü])")
_COMMA_VE_RE = re.compile(r",\s+ve\b")
_NUM_APOS_SPACE_RE = re.compile(r"(\d)\s+['’](er|ar|şer|şar|lı|li|lu|lü|lık|lik|luk|lük|de|da|te|ta|den|dan|ten|tan)\b")
_REPEAT_WORDS = ("ve", "kadar", "olarak", "için", "üzerine", "fırında", "elde", "sonra", "diğer", "güzelce", "kaşar")
_REPEAT_PAIR_RES = [(re.compile(rf"\b{w}\s+{w}\b"), w) for w in _REPEAT_WORDS] + [
    (re.compile(r"\bVe\s+ve\b"), "Ve"), (re.compile(r"\bbir\s+bir\s+fırın\b"), "bir fırın"),
]
_CONTEXT_RES = [
    (re.compile(r"\b(bir|Bir|1|yarım|Yarım)\s+şu\s+bardağ"), r"\1 su bardağ"),
    (re.compile(r"\bcay\s+(bardağ|kaşığ)"), r"çay \1"),
    (re.compile(r"\b(S|s)ütun\s+(içine|üzerine|içerisine)\b"), r"\1ütün \2"),
    (re.compile(r"\b(ılık|Ilık|soğuk|Soğuk|sıcak|Sıcak)\s+sütun\b"), r"\1 sütün"),
    (re.compile(r"\b(K|k)öyü\s+(kıvam|renge|ama\s+akışkan|bir\s+kıvam)"), r"\1oyu \2"),
    (re.compile(r"\b(altını|ocağı|ateşi)\s+kişin\b"), r"\1 kısın"),
    (re.compile(r"\bIlik\s+(su|süt|sütü|suyla|sütle)\b"), r"Ilık \1"),
    (re.compile(r"\bİlik\s+(su|süt|suyla|sütle)\b"), r"Ilık \1"),
    (re.compile(r"\bilik\s+(su|süt|sütü|suyla|sütle)\b"), r"ılık \1"),
    (re.compile(r"\b([Yy]umuşayana|[Kk]ızarana|[Pp]işene|[Pp]embeleşene|[Ee]riyene)\s+kasar\b"), r"\1 kadar"),
    (re.compile(r"\bkaşar\s+kasar\b"), "kaşar"),
    (re.compile(r"\bkasar\s+(peynir\w*)\b"), r"kaşar \1"),
    (re.compile(r"\b(rendelenmiş|dilimlenmiş|üstüne|üzerine)\s+kasar\b"), r"\1 kaşar"),
    (re.compile(r"çay bardağı işe bastıralım"), "çay bardağı ile bastıralım"),
    (re.compile(r"kişin üzerin dizin"), "kişin üzerine dizin"),
    (re.compile(r"(?<!ilk )\b(K|k)arşıma(?!\s+çık)"), lambda m: f"{'K' if m.group(1) == 'K' else 'k'}arışıma"),
]
_SPLIT_SUFFIX_RES = [
    (re.compile(r"\brendesi ni\b"), "rendesini"), (re.compile(r"\blabne yi\b"), "labneyi"),
    (re.compile(r"\btozu nu\b"), "tozunu"), (re.compile(r"\bvanilya yı\b"), "vanilyayı"),
    (re.compile(r"\byarısınıda\b"), "yarısını da"), (re.compile(r"\büzerilerinde ki\b"), "üzerlerindeki"),
]
_ORPHAN_STEPS = {"Ve.", "Afiyetle."}


def tr_lower(text: str) -> str:
    return text.replace("İ", "i").replace("I", "ı").lower()


def tr_upper_first(text: str) -> str:
    if not text:
        return text
    first = text[0]
    up = "İ" if first == "i" else ("I" if first == "ı" else first.upper())
    return up + text[1:]


def tr_upper_all(text: str) -> str:
    return text.replace("i", "İ").replace("ı", "I").upper()


def turkish_fold(text: str) -> str:
    folded = text.translate(TR_TRANS).lower()
    return re.sub(r"[^a-z0-9]+", " ", folded).strip()


def sql_literal(val) -> str:
    if val is None:
        return "NULL"
    if isinstance(val, bool):
        return "1" if val else "0"
    if isinstance(val, (int, float)):
        return repr(val)
    return "'" + str(val).replace("\x00", "").replace("'", "''") + "'"


def _build_fts_match_literal(old_fold: str) -> str | None:
    """Build an FTS5 column-filtered MATCH literal from pre-update folded tokens to avoid full table scans."""
    seen: list[str] = []
    for tok in old_fold.split():
        if len(tok) >= 2 and tok.isalnum() and tok not in seen:
            seen.append(tok)
            if len(seen) >= 6:
                break
    if not seen:
        return None
    expr = "search_fold: " + " ".join(f'"{t}"' for t in seen)
    return sql_literal(expr)


def _match_case(original: str, replacement: str) -> str:
    if original.isupper() and len(original) > 1:
        return tr_upper_all(replacement)
    if original[0].isupper():
        return tr_upper_first(replacement)
    return replacement


def _replace_safe_words(text: str) -> str:
    def _sub(m: re.Match) -> str:
        tok = m.group(1)
        mapped = SAFE_WORD_MAP.get(tr_lower(tok))
        return _match_case(tok, mapped) if mapped else tok

    return _WORD_TOKEN_RE.sub(_sub, text)


def _fix_punctuation_and_splits(text: str) -> str:
    s = _DOT_CAP_SPLIT_RE.sub(lambda m: f". {m.group(1)}{m.group(2)}", re.sub(r"\.O\s+", ". O ", text))
    s = _PAREN_LETTER_RE.sub(r") \1", _PUNCT_PAREN_RE.sub(r"\1 (", _LETTER_DOT_DIGIT_RE.sub(r"\1. \2", s)))
    s = s.replace("...", "\uE001")
    for pat, rep in ((r",\.", "."), (r";,", ";"), (r"\.;", "."), (r"\.\s*v\.$", "."), (r"\)\.\.", ")."), (r"\.\)\.", ").")):
        s = re.sub(pat, rep, s)
    s = _NUM_APOS_SPACE_RE.sub(r"\1'\2", _COMMA_VE_RE.sub(" ve", s.replace("\uE001", "...")))
    for rx, rep in _SPLIT_SUFFIX_RES:
        s = rx.sub(rep, s)
    return s


def clean_text(text: str, *, is_step: bool = False) -> str:
    """Normalize Unicode, strip invisibles, and fix Turkish typos/spacing."""
    if not text:
        return text
    s = unicodedata.normalize("NFC", text)
    s = s.replace("\xa0", " ")
    s = _INVISIBLE_RE.sub("", s)
    if is_step:
        s = _fix_punctuation_and_splits(s)
    s = _replace_safe_words(s)
    for rx, rep in _CONTEXT_RES:
        s = rx.sub(rep, s)
    if is_step:
        for rx, rep in _REPEAT_PAIR_RES:
            s = rx.sub(rep, s)
        s = re.sub(r"\s+Afiyetle\.$", "", s)
    return re.sub(r" {2,}", " ", s).strip()


def clean_steps_list(steps: list[str]) -> list[str]:
    """Clean each step and drop orphan junk steps when multiple steps exist."""
    cleaned = [clean_text(s, is_step=True) for s in steps]
    cleaned = [s for s in cleaned if s]
    if len(cleaned) > 1:
        filtered = [s for s in cleaned if s not in _ORPHAN_STEPS]
        if filtered:
            return filtered
    return cleaned


def clean_ingredients_list(items: list[dict]) -> list[dict]:
    """Clean display/name/unit/note inside ingredients_json dicts."""
    out: list[dict] = []
    for item in items:
        if not isinstance(item, dict):
            out.append(item)
            continue
        copy_item = dict(item)
        for key in ("display", "name", "unit", "note"):
            val = copy_item.get(key)
            if isinstance(val, str) and val:
                copy_item[key] = clean_text(val, is_step=False)
        out.append(copy_item)
    return out


def process_database(db_path: Path, out_dir: Path, *, apply: bool, chunk_size: int = 200) -> dict:
    """Scan/update SQLite DB and emit D1-safe delta SQL chunks."""
    if not db_path.exists():
        raise FileNotFoundError(f"SQLite DB not found: {db_path}")

    conn = sqlite3.connect(str(db_path))
    conn.row_factory = sqlite3.Row
    cur = conn.cursor()

    recipes = cur.execute(
        "SELECT id, title, subtitle, category, kilerce_category, ingredients_json, steps_json "
        "FROM recipes ORDER BY id ASC"
    ).fetchall()

    ing_rows_by_recipe: dict[str, list[sqlite3.Row]] = {}
    for ir in cur.execute(
        "SELECT id, recipe_id, display, name, unit, note FROM recipe_ingredients ORDER BY id ASC"
    ):
        ing_rows_by_recipe.setdefault(ir["recipe_id"], []).append(ir)

    recipe_updates: list[dict] = []
    samples: list[tuple[str, str, str, str]] = []
    stats = {"title": 0, "subtitle": 0, "steps": 0, "ingredients_json": 0, "recipe_ingredients": 0}

    for r in recipes:
        rid = r["id"]
        old_title, old_sub = r["title"], r["subtitle"]
        old_ings = json.loads(r["ingredients_json"])
        old_steps = json.loads(r["steps_json"])

        new_title = clean_text(old_title, is_step=False)
        new_sub = clean_text(old_sub, is_step=False)
        new_ings = clean_ingredients_list(old_ings)
        new_steps = clean_steps_list(old_steps)

        new_ings_json = json.dumps(new_ings, ensure_ascii=False)
        new_steps_json = json.dumps(new_steps, ensure_ascii=False)
        old_ings_json = json.dumps(old_ings, ensure_ascii=False)
        old_steps_json = json.dumps(old_steps, ensure_ascii=False)

        changed = False
        if new_title != old_title:
            stats["title"] += 1
            changed = True
            if len(samples) < 40:
                samples.append((rid, "title", old_title, new_title))
        if new_sub != old_sub:
            stats["subtitle"] += 1
            changed = True
            if len(samples) < 40:
                samples.append((rid, "subtitle", old_sub, new_sub))
        if new_steps_json != old_steps_json:
            stats["steps"] += 1
            changed = True
            for os_i, ns_i in zip(old_steps, new_steps):
                if os_i != ns_i and len(samples) < 40:
                    samples.append((rid, "step", os_i, ns_i))
                    break
        if new_ings_json != old_ings_json:
            stats["ingredients_json"] += 1
            changed = True

        old_ing_names = " ".join(str(x.get("name") or "") for x in old_ings if isinstance(x, dict))
        old_fold = turkish_fold(f"{old_title} {r['category']} {r['kilerce_category']} {old_ing_names}")
        ing_names = " ".join(str(x.get("name") or "") for x in new_ings if isinstance(x, dict))
        new_fold = turkish_fold(f"{new_title} {r['category']} {r['kilerce_category']} {ing_names}")

        rec_ing_updates: list[tuple[int, str, str, str, str]] = []
        for ir in ing_rows_by_recipe.get(rid, ()):
            nd = clean_text(ir["display"] or "", is_step=False)
            nn = clean_text(ir["name"] or "", is_step=False)
            nu = clean_text(ir["unit"] or "", is_step=False)
            nt = clean_text(ir["note"] or "", is_step=False)
            if (nd, nn, nu, nt) != (ir["display"] or "", ir["name"] or "", ir["unit"] or "", ir["note"] or ""):
                stats["recipe_ingredients"] += 1
                rec_ing_updates.append((ir["id"], nd, nn, nu, nt))

        if changed or rec_ing_updates:
            recipe_updates.append({
                "id": rid,
                "title": new_title,
                "subtitle": new_sub,
                "ingredients_json": new_ings_json,
                "steps_json": new_steps_json,
                "old_search_fold": old_fold,
                "search_fold": new_fold,
                "ing_names": ing_names,
                "fts_dirty": new_title != old_title or new_ings_json != old_ings_json,
                "row_changed": changed,
                "ing_updates": rec_ing_updates,
            })

    if apply and recipe_updates:
        has_fold = "search_fold" in {r[1] for r in cur.execute("PRAGMA table_info(recipes)").fetchall()}
        sql_r = ("UPDATE recipes SET title=?, subtitle=?, ingredients_json=?, steps_json=?"
                 + (", search_fold=? WHERE id=?" if has_fold else " WHERE id=?"))
        for upd in recipe_updates:
            if upd["row_changed"]:
                params = (upd["title"], upd["subtitle"], upd["ingredients_json"], upd["steps_json"])
                cur.execute(sql_r, params + ((upd["search_fold"], upd["id"]) if has_fold else (upd["id"],)))
            for iid, nd, nn, nu, nt in upd["ing_updates"]:
                cur.execute("UPDATE recipe_ingredients SET display=?, name=?, unit=?, note=? WHERE id=?", (nd, nn, nu, nt, iid))
        conn.commit()
        _write_delta_chunks(out_dir, recipe_updates, chunk_size)

    conn.close()
    chunks_n = (len(recipe_updates) + chunk_size - 1) // chunk_size if (apply and recipe_updates) else 0
    return {"recipes_changed": len(recipe_updates), "stats": stats, "samples": samples, "chunks_written": chunks_n}


def _write_delta_chunks(out_dir: Path, updates: list[dict], chunk_size: int) -> None:
    out_dir.mkdir(parents=True, exist_ok=True)
    for old_f in out_dir.glob("fix_*.sql"):
        old_f.unlink()
    for idx, start in enumerate(range(0, len(updates), chunk_size), start=1):
        lines = [f"-- Kilerce D1 typo fix chunk {idx:03d}"]
        for upd in updates[start : start + chunk_size]:
            if upd["row_changed"]:
                lines.append(
                    f"UPDATE recipes SET title={sql_literal(upd['title'])}, subtitle={sql_literal(upd['subtitle'])}, "
                    f"ingredients_json={sql_literal(upd['ingredients_json'])}, steps_json={sql_literal(upd['steps_json'])}, "
                    f"search_fold={sql_literal(upd['search_fold'])} WHERE id={sql_literal(upd['id'])};"
                )
            for iid, nd, nn, nu, nt in upd["ing_updates"]:
                lines.append(
                    f"UPDATE recipe_ingredients SET display={sql_literal(nd)}, name={sql_literal(nn)}, "
                    f"unit={sql_literal(nu)}, note={sql_literal(nt)} WHERE id={iid};"
                )
            if upd["fts_dirty"]:
                match_lit = _build_fts_match_literal(upd.get("old_search_fold", ""))
                if match_lit:
                    lines.append(
                        f"DELETE FROM recipes_fts WHERE rowid IN ("
                        f"SELECT rowid FROM recipes_fts WHERE recipes_fts MATCH {match_lit} "
                        f"AND recipe_id={sql_literal(upd['id'])});"
                    )
                lines.append(
                    "INSERT INTO recipes_fts (recipe_id, title, ingredients_text, search_fold) VALUES ("
                    f"{sql_literal(upd['id'])}, {sql_literal(upd['title'])}, "
                    f"{sql_literal(upd['ing_names'])}, {sql_literal(upd['search_fold'])});"
                )
        (out_dir / f"fix_{idx:03d}.sql").write_text("\n".join(lines) + "\n", encoding="utf-8", newline="\n")


def run_self_test() -> None:
    """Verify Turkish casing, NFD normalization, punctuation, and false-positive safety."""
    cases = [
        ("Önceden işitilmiş 180° firinda pişirın.", "Önceden ısıtılmış 180° fırında pişirin.", True),
        ("Fırın sıcaklığını kontrol edin, Fırın hazır.", "Fırın sıcaklığını kontrol edin, Fırın hazır.", True),
        ("Işınmış tavaya tereyağ ve sıvıyağ ekleyin.", "Isınmış tavaya tereyağı ve sıvı yağ ekleyin.", True),
        ("Maydonoz ve sarmısağı doğrayın.O sırada bekleyin.", "Maydanoz ve sarımsağı doğrayın. O sırada bekleyin.", True),
        ("Kıyın.S oğanları ekleyin.K avanoz dolana kadar.", "Kıyın. Soğanları ekleyin. Kavanoz dolana kadar.", True),
        ("Kaldırın.15 dakika bekleyin.(Suyunu sıkın.)İyice.", "Kaldırın. 15 dakika bekleyin. (Suyunu sıkın.) İyice.", True),
        ("Üzerilerine 1 'er kaşık, ve tuz sürülür.v.", "Üzerlerine 1'er kaşık ve tuz sürülür.", True),
        ("1 şu bardağı sütun içine koyun, köyü kıvam alsın.", "1 su bardağı sütün içine koyun, koyu kıvam alsın.", True),
        ("Peynir rendesi ni ekleyin ve ve karıştırın.", "Peynir rendesini ekleyin ve karıştırın.", True),
        ("Ilik su ile açın, ateşi kişin, sütun başında bekleyin.", "Ilık su ile açın, ateşi kısın, sütun başında bekleyin.", True),
        ("Yumuşayana kasar pişirin, sonra kasar peyniri ekleyin.", "Yumuşayana kadar pişirin, sonra kaşar peyniri ekleyin.", True),
        ("İlk karşıma çıkan şurup şişesi kışın kullanılır.", "İlk karşıma çıkan şurup şişesi kışın kullanılır.", True),
        ("C\u0327ikolata ve pog\u0306ac\u0327a\u2060 haz\u0131r.", "Çikolata ve poğaça hazır.", False),
        ("tereyağ'ı eritin", "tereyağ'ı eritin", True),
    ]
    for src, expected, is_step in cases:
        actual = clean_text(src, is_step=is_step)
        assert actual == expected, f"Mismatch:\n  src: {src!r}\n  exp: {expected!r}\n  got: {actual!r}"
        assert clean_text(actual, is_step=is_step) == actual, f"Not idempotent: {actual!r}"

    assert clean_steps_list(["Karıştırın.", "Ve."]) == ["Karıştırın."]
    assert clean_steps_list(["Afiyetle."]) == ["Afiyetle."]

    mem = sqlite3.connect(":memory:")
    mem.execute(
        "CREATE VIRTUAL TABLE recipes_fts USING fts5("
        "recipe_id UNINDEXED, title, ingredients_text, search_fold, tokenize='unicode61')"
    )
    old_fold = turkish_fold("Maydonozlu Pogaca corba sarmisak")
    new_fold = turkish_fold("Maydanozlu Poğaça corba sarımsak")
    mem.execute(
        "INSERT INTO recipes_fts (recipe_id, title, ingredients_text, search_fold) VALUES (?, ?, ?, ?)",
        ("r_1", "Maydonozlu Pogaca", "sarmisak", old_fold),
    )
    mem.execute(
        "INSERT INTO recipes_fts (recipe_id, title, ingredients_text, search_fold) VALUES (?, ?, ?, ?)",
        ("r_2", "Mercimek Corbasi", "mercimek", turkish_fold("Mercimek Corbasi mercimek")),
    )
    match_lit = _build_fts_match_literal(old_fold)
    assert match_lit is not None
    subq = f"SELECT rowid FROM recipes_fts WHERE recipes_fts MATCH {match_lit} AND recipe_id='r_1'"
    plan = " ".join(str(row) for row in mem.execute(f"EXPLAIN QUERY PLAN {subq}").fetchall())
    assert "VIRTUAL TABLE INDEX" in plan, f"Expected FTS5 index lookup, got: {plan}"
    mem.execute(f"DELETE FROM recipes_fts WHERE rowid IN ({subq})")
    mem.execute(
        "INSERT INTO recipes_fts (recipe_id, title, ingredients_text, search_fold) VALUES (?, ?, ?, ?)",
        ("r_1", "Maydanozlu Poğaça", "sarımsak", new_fold),
    )
    rows = mem.execute("SELECT recipe_id, title FROM recipes_fts ORDER BY recipe_id").fetchall()
    assert rows == [("r_1", "Maydanozlu Poğaça"), ("r_2", "Mercimek Corbasi")], f"Unexpected rows: {rows}"
    mem.close()
    print("SELF_TEST_OK")


def main() -> None:
    parser = argparse.ArgumentParser(description="Fix Turkish typos & encoding in Kilerce recipes DB.")
    parser.add_argument("--db", type=Path, default=DEFAULT_DB)
    parser.add_argument("--out-dir", type=Path, default=DEFAULT_OUT_DIR)
    parser.add_argument("--chunk-size", type=int, default=200)
    parser.add_argument("--self-test", action="store_true")
    parser.add_argument("--dry-run", action="store_true")
    parser.add_argument("--apply", action="store_true")
    args = parser.parse_args()

    if args.self_test:
        run_self_test()
        if not args.dry_run and not args.apply:
            return
    if args.apply:
        bak = args.db.with_name(args.db.name + ".bak_pre_typo_fix")
        if not bak.exists():
            shutil.copy2(args.db, bak)
            print(f"BACKUP_CREATED={bak}")
        res = process_database(args.db, args.out_dir, apply=True, chunk_size=args.chunk_size)
        print(f"APPLY_OK recipes_changed={res['recipes_changed']} chunks={res['chunks_written']} stats={res['stats']}")
    elif args.dry_run:
        res = process_database(args.db, args.out_dir, apply=False, chunk_size=args.chunk_size)
        print(f"DRY_RUN recipes_changed={res['recipes_changed']} stats={res['stats']}")
        for rid, field, old_v, new_v in res["samples"]:
            print(f"  [{rid}:{field}]\n    - {old_v[:140]}\n    + {new_v[:140]}")


if __name__ == "__main__":
    main()
