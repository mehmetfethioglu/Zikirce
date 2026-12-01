"""Curated Turkish inflectional cleanup for Lugat Tier-1/Tier-2 dictionary entries.

Maps inflected/conjugated/dotless-typo dictionary keys to canonical base lemmas
and repairs broken `; Bk.` clues without blind suffix stripping.
"""

from __future__ import annotations

from typing import Callable, Dict, Optional, Tuple

DictEntry = Tuple[str, str, str, int]
LemmatizeTarget = Tuple[Optional[str], Optional[str], bool]

# Maps BAD_KEY -> (target_key, target_display, prefer_bad_clue).
# target_key=None drops the entry without migrating it.
INFLECTED_LEMMATIZE_MAP: Dict[str, LemmatizeTarget] = {
    # Group A: Consonant-softened -k -> -ğ + case/possessive/copula
    "LAİKLİĞİN": ("LAİKLİK", "Lâiklik", False), "ANARŞİLİĞİ": ("ANARŞİLİK", "Anarşilik", False),
    "AZİZLİĞİ": ("AZİZLİK", "Azizlik", False), "BAŞIBOZUĞA": ("BAŞIBOZUK", "Başıbozuk", False),
    "BEDEVİLİĞE": ("BEDEVİLİK", "Bedevîlik", False), "BENLİĞİ": ("BENLİK", "Benlik", False),
    "BOLŞEVİĞİN": ("BOLŞEVİK", "Bolşevik", True), "BÖLÜĞÜNDE": ("BÖLÜK", "Bölük", False),
    "DELLALLIĞI": ("DELLALLIK", "Dellâllık", False), "DELLALLIĞIN": ("DELLALLIK", "Dellâllık", False),
    "DİVANELİĞİN": ("DİVANELİK", "Dîvanelik", False), "DÜLGERLİĞE": ("DÜLGERLİK", "Dülgerlik", False),
    "ECİRLİĞİ": ("ECİRLİK", "Ecirlik", False), "FELEĞE": ("FELEK", "Felek", False),
    "FELEĞİN": ("FELEK", "Felek", False), "FELEĞİNİN": ("FELEK", "Felek", False),
    "FENALIĞA": ("FENALIK", "Fenalık", False), "FENALIĞI": ("FENALIK", "Fenalık", False),
    "FİRAVUNLUĞA": ("FİRAVUNLUK", "Firavunluk", False), "HAŞİRSİZLİĞE": ("HAŞİRSİZLİK", "Haşirsizlik", False),
    "HODFURUŞLUĞA": ("HODFURUŞLUK", "Hodfuruşluk", False), "İSEVİLİĞİN": ("İSEVİLİK", "İsevîlik", False),
    "MADDİYUNLUĞU": ("MADDİYUNLUK", "Maddiyunluk", False), "MEKİĞİ": ("MEKİK", "Mekik", False),
    "MESLEĞE": ("MESLEK", "Meslek", False), "MESLEĞİ": ("MESLEK", "Meslek", False),
    "MESLEĞİDİR": ("MESLEK", "Meslek", False), "MESLEĞİMİZ": ("MESLEK", "Meslek", False),
    "MESLEĞİMİZİN": ("MESLEK", "Meslek", False), "MESLEĞİN": ("MESLEK", "Meslek", False),
    "MESLEĞİNİZE": ("MESLEK", "Meslek", False), "MESLEĞİYLE": ("MESLEK", "Meslek", False),
    "MUVAFIĞA": ("MUVAFIK", "Muvâfık", False), "MÜNAFIĞA": ("MÜNAFIK", "Münâfık", False),
    "MÜNAFIĞI": ("MÜNAFIK", "Münâfık", False), "PURUTLUĞA": ("PURUTLUK", "Purutluk", False),
    "RİSALECEĞİ": ("RİSALECİK", "Risalecik", False), "RİSALECİĞİ": ("RİSALECİK", "Risalecik", False),
    "SEMEĞE": ("SEMEK", "Semek", False), "ŞİALIĞIN": ("ŞİALIK", "Şialık", False),
    "ZEMBEREĞİ": ("ZEMBEREK", "Zemberek", False), "ZINDIĞI": ("ZINDIK", "Zındık", False),
    "ZINDIĞIN": ("ZINDIK", "Zındık", False),
    # Group B: Conjugated / inflected verbs & verbal nouns
    "ADDEDER": ("ADDETMEK", "Addetmek", False), "ADDEDEREK": ("ADDETMEK", "Addetmek", False),
    "ADDEDİLEREK": ("ADDEDİLMEK", "Addedilmek", False), "ADDEDİYOR": ("ADDETMEK", "Addetmek", False),
    "ADDETSEK": ("ADDETMEK", "Addetmek", False), "AHZEDİP": ("AHZETMEK", "Ahzetmek", False),
    "AHZETMİŞTİR": ("AHZETMEK", "Ahzetmek", False), "AKDEDER": ("AKDETMEK", "Akdetmek", False),
    "ATFEDİLEN": ("ATFETMEK", "Atfetmek", False), "AZLEDER": ("AZLETMEK", "Azletmek", False),
    "AZLEDEREK": ("AZLETMEK", "Azletmek", False), "AZLEDİLDİ": ("AZLETMEK", "Azletmek", False),
    "AZLEDİP": ("AZLETMEK", "Azletmek", False), "AZLEDİYOR": ("AZLETMEK", "Azletmek", False),
    "AZLETMİŞ": ("AZLETMEK", "Azletmek", False), "AZLEYLEDİ": ("AZLETMEK", "Azletmek", False),
    "AZMETTİK": ("AZMETMEK", "Azmetmek", False), "AZMETTİĞİMİZ": ("AZMETMEK", "Azmetmek", False),
    "BAHSEDER": ("BAHSETMEK", "Bahsetmek", False), "BAHSEDİYOR": ("BAHSETMEK", "Bahsetmek", False),
    "BAHSETMİYOR": ("BAHSETMEK", "Bahsetmek", False), "BASTEDER": ("BASTETMEK", "Bastetmek", False),
    "EDEREK": (None, None, False), "FASLEDİP": ("FASLETMEK", "Fasletmek", False),
    "FEHMEDER": ("FEHMETMEK", "Fehmetmek", False), "FEHMEDİLİYOR": ("FEHMEDİLMEK", "Fehmedilmek", False),
    "FEHMOLUNUR": ("FEHMEDİLMEK", "Fehmedilmek", False), "GARKEDER": ("GARKETMEK", "Garketmek", False),
    "HAMLEDİP": ("HAMLETMEK", "Hamletmek", False), "HASREDER": ("HASRETMEK", "Hasretmek", False),
    "HASREDİP": ("HASRETMEK", "Hasretmek", False), "HASRETMİŞTİR": ("HASRETMEK", "Hasretmek", False),
    "HASRETSE": ("HASRETMEK", "Hasretmek", False), "HAŞREDİP": ("HAŞRETMEK", "Haşretmek", False),
    "HIFZEDİLEN": ("HIFZETMEK", "Hıfzetmek", False), "HIFZEDİYOR": ("HIFZETMEK", "Hıfzetmek", False),
    "HIFZEYLEDİ": ("HIFZETMEK", "Hıfzetmek", False), "HİCVETMİŞ": ("HİCVETMEK", "Hicvetmek", False),
    "HÜKMEDER": ("HÜKMETMEK", "Hükmetmek", False), "HÜKMEDİYOR": ("HÜKMETMEK", "Hükmetmek", False),
    "HÜKMETMEYE": ("HÜKMETMEK", "Hükmetmek", False), "HÜKMETMİŞLER": ("HÜKMETMEK", "Hükmetmek", False),
    "HÜKMEYLER": ("HÜKMETMEK", "Hükmetmek", False), "KABZEDİLECEK": ("KABZETMEK", "Kabzetmek", False),
    "KAHRETSİN": ("KAHRETMEK", "Kahretmek", False), "KALBEDEN": ("KALBETMEK", "Kalbetmek", False),
    "KALBEDİYOR": ("KALBETMEK", "Kalbetmek", False), "KALBETMİŞ": ("KALBETMEK", "Kalbetmek", False),
    "KALBOLDU": ("KALBOLMAK", "Kalbolmak", False), "KASREDİLMESİ": ("KASRETMEK", "Kasretmek", False),
    "KASREDİLİR": ("KASRETMEK", "Kasretmek", False), "KATLETSE": ("KATLETMEK", "Katletmek", False),
    "KESBETMEDEN": ("KESBETMEK", "Kesbetmek", False), "KEŞFEDEN": ("KEŞFETMEK", "Keşfetmek", False),
    "KEŞFEDER": ("KEŞFETMEK", "Keşfetmek", False), "KEŞFEDİP": ("KEŞFETMEK", "Keşfetmek", False),
    "KEŞFETMİŞ": ("KEŞFETMEK", "Keşfetmek", False), "MAHVETMESİ": ("MAHVETMEK", "Mahvetmek", False),
    "MAHVOLMUŞ": ("MAHVOLMAK", "Mahvolmak", False), "MAHVOLUP": ("MAHVOLMAK", "Mahvolmak", False),
    "MAHVOLUR": ("MAHVOLMAK", "Mahvolmak", False), "MASSEDER": ("MASSETMEK", "Massetmek", False),
    "MASSEDİP": ("MASSETMEK", "Massetmek", False), "MEDHEDEN": ("MEDHETMEK", "Medhetmek", False),
    "MEDHEDİYOR": ("MEDHETMEK", "Medhetmek", False), "METHEDER": ("METHETMEK", "Methetmek", False),
    "MESHEDİYOR": ("MESHETMEK", "Meshetmek", False), "MESHETTİ": ("MESHETMEK", "Meshetmek", False),
    "MIHLADILAR": ("MIHLAMAK", "Mıhlamak", False), "NAKZETMEZ": ("NAKZETMEK", "Nakzetmek", False),
    "NAKŞEDİP": ("NAKŞETMEK", "Nakşetmek", False), "NAKŞOLUNAN": ("NAKŞETMEK", "Nakşetmek", False),
    "NASSEDEREK": ("NASSETMEK", "Nassetmek", False), "NAZMEDEN": ("NAZMETMEK", "Nazmetmek", False),
    "NAZMETTİ": ("NAZMETMEK", "Nazmetmek", False), "NAZMEYLEYİP": ("NAZMETMEK", "Nazmetmek", False),
    "NEFYEDİP": ("NEFYETMEK", "Nefyetmek", False), "NEFYEDİYOR": ("NEFYETMEK", "Nefyetmek", False),
    "NEFYETMİŞLER": ("NEFYETMEK", "Nefyetmek", False), "NESHOLUP": ("NESHOLMAK", "Nesholmak", False),
    "NEZREYLEMİŞ": ("NEZRETMEK", "Nezretmek", False), "NEŞREDER": ("NEŞRETMEK", "Neşretmek", False),
    "NEŞREDİLECEK": ("NEŞRETMEK", "Neşretmek", False), "NEŞREDİP": ("NEŞRETMEK", "Neşretmek", False),
    "NEŞREDİYOR": ("NEŞRETMEK", "Neşretmek", False), "NEŞRETMESİ": ("NEŞRETMEK", "Neşretmek", False),
    "NEŞRETMİŞTİR": ("NEŞRETMEK", "Neşretmek", False), "NEŞRETTİĞİ": ("NEŞRETMEK", "Neşretmek", False),
    "RAPTEDEN": ("RAPTETMEK", "Raptetmek", False), "RAPTEDİLMİŞ": ("RAPTETMEK", "Raptetmek", False),
    "RAPTEDİLSE": ("RAPTETMEK", "Raptetmek", False), "RAPTEDİP": ("RAPTETMEK", "Raptetmek", False),
    "RAPTETMİŞ": ("RAPTETMEK", "Raptetmek", False), "RAPTETTİĞİ": ("RAPTETMEK", "Raptetmek", False),
    "REDDEDİLMİŞ": ("REDDETMEK", "Reddetmek", False), "REDDETTİĞİ": ("REDDETMEK", "Reddetmek", False),
    "SEDDEDER": ("SEDDETMEK", "Seddetmek", False), "SEDDEDİLİR": ("SEDDETMEK", "Seddetmek", False),
    "SEDDETMİŞLER": ("SEDDETMEK", "Seddetmek", False), "SELBEDİP": ("SELBETMEK", "Selbetmek", False),
    "SETREDİLMİŞ": ("SETRETMEK", "Setretmek", False), "SETRETMEYE": ("SETRETMEK", "Setretmek", False),
    "SETRETTİĞİ": ("SETRETMEK", "Setretmek", False), "SETREYLEMİŞ": ("SETRETMEK", "Setretmek", False),
    "ŞAŞALANDIĞI": ("ŞAŞALANMAK", "Şaşalanmak", False), "ŞETMEDİP": ("ŞETMETMEK", "Şetmetmek", False),
    "TAYYEDER": ("TAYYETMEK", "Tayyetmek", False), "TAYYEDEREK": ("TAYYETMEK", "Tayyetmek", False),
    "TAYYEDİLEN": ("TAYYETMEK", "Tayyetmek", False), "TAYYEDİLMİŞ": ("TAYYETMEK", "Tayyetmek", False),
    "TAYYEDİP": ("TAYYETMEK", "Tayyetmek", False), "VAKFEDEN": ("VAKFETMEK", "Vakfetmek", False),
    "VAKFEDİLMİŞ": ("VAKFETMEK", "Vakfetmek", False), "VEHMEYLEDİ": ("VEHMETMEK", "Vehmetmek", False),
    "YADEDİLEN": ("YADETMEK", "Yâdetmek", False), "ZAPTEDEREK": ("ZAPTETMEK", "Zaptetmek", False),
    "ZAPTEDİLSİN": ("ZAPTETMEK", "Zaptetmek", False), "ZAPTEDİLİR": ("ZAPTETMEK", "Zaptetmek", False),
    "ZAPTETSE": ("ZAPTETMEK", "Zaptetmek", False), "ZEMMEDER": ("ZEMMETMEK", "Zemmetmek", False),
    "ZİKREDER": ("ZİKRETMEK", "Zikretmek", False), "ZİKREDİLECEK": ("ZİKRETMEK", "Zikretmek", False),
    "ZİKREDİLİR": ("ZİKRETMEK", "Zikretmek", False), "ZİKREDİYOR": ("ZİKRETMEK", "Zikretmek", False),
    "ZİKRETMEYE": ("ZİKRETMEK", "Zikretmek", False), "ZİKROLUNAN": ("ZİKRETMEK", "Zikretmek", False),
    # Group C: Plural+case, 1p/2p possessives, and bare-meaning plurals
    "AĞLAR": (None, None, False), "AHİRLERİNDE": ("AHİR", "Âhir", False),
    "ALEYHİMİZDE": ("ALEYH", "Aleyh", False), "BAHSİMİZ": ("BAHİS", "Bahis", False),
    "BENDELERİ": ("BENDE", "Bende", False), "DARAĞAÇLARI": ("DARAĞACI", "Darağacı", False),
    "HİTABELERDE": ("HİTABE", "Hitabe", False), "İNDİMİZ": ("İND", "İnd", False),
    "İNDİMİZDE": ("İND", "İnd", False), "İNTİZAMLARIN": ("İNTİZAM", "İntizam", False),
    "MABEYNLERİ": ("MABEYN", "Mâbeyn", False), "MALUMUNUZ": ("MALUM", "Malûm", False),
    "MUHATAPLARI": ("MUHATAP", "Muhatap", False), "MÜMKÜNLERİN": ("MÜMKÜN", "Mümkün", False),
    "NAKİLLER": ("NAKİL", "Nâkil", False), "NAMINIZA": ("NAM", "Nâm", False),
    "NAMUSLARIYLA": ("NAMUS", "Namus", False), "NAZARINIZDA": ("NAZAR", "Nazar", False),
    "NEFSİMİZE": ("NEFİS", "Nefis", False), "NEFSİMİZDEN": ("NEFİS", "Nefis", False),
    "SEYYİDİM": ("SEYYİD", "Seyyid", False), "TAHİYYELERLE": ("TAHİYYE", "Tahiyye", False),
    "VELEDİM": ("VELED", "Veled", False), "VÜCUDLARINA": ("VÜCUD", "Vücûd", False),
    "ZATINIZ": ("ZAT", "Zât", False),
    # Group D: Noun case/possessive/genitive/dative/locative/ablative/instrumental/copula
    "ACAİPTİR": ("ACAİP", "Acâip", False), "AHERİ": ("AHER", "Âher", False),
    "AHİRİ": ("AHİR", "Âhir", False), "ASHABI": ("ASHAB", "Ashâb", False),
    "BATINI": ("BATIN", "Bâtın", False), "BEDAYİİ": ("BEDAYİ", "Bedâyi", False),
    "BEYTİ": ("BEYT", "Beyt", False), "BİNASINA": ("BİNA", "Bina", False),
    "CEHLİ": ("CEHİL", "Cehil", False), "CEHLİN": ("CEHİL", "Cehil", False),
    "CEZBEYE": ("CEZBE", "Cezbe", False), "CİSMİN": ("CİSİM", "Cisim", False),
    "CÜMLEDEN": ("CÜMLE", "Cümle", False), "DAHLİ": ("DAHL", "Dahl", False),
    "DECCALIN": ("DECCAL", "Deccâl", False), "DELALETİYLE": ("DELALET", "Delâlet", False),
    "DİLİ": ("DİL", "Dil", False), "DÜSTURU": ("DÜSTUR", "Düstur", True),
    "ECRİ": ("ECİR", "Ecîr", False), "ELTAFI": ("ELTAF", "Eltâf", False),
    "ENMUZECİ": ("ENMUZEC", "Enmûzec", False), "ENVAI": ("ENVA", "Envâ", False),
    "ESASI": ("ESAS", "Esas", True), "FARZINDAN": ("FARZ", "Farz", False),
    "FATIRININ": ("FATIR", "Fâtır", False), "FİHRİSTE": ("FİHRİST", "Fihrist", False),
    "GALEYANA": ("GALEYAN", "Galeyân", False), "GALİBİ": ("GALİB", "Galib", False),
    "GAYBDAN": ("GAYB", "Gayb", False), "HAKİKATİ": ("HAKİKAT", "Hakîkat", False),
    "HAKİMİN": ("HAKİM", "Hakîm", False), "HALLAKI": ("HALLAK", "Hallâk", False),
    "HAMLİNDEN": ("HAML", "Haml", False), "HAŞRE": ("HAŞİR", "Haşir", False),
    "HAŞRİN": ("HAŞİR", "Haşir", False), "HIFZINA": ("HIFZ", "Hıfz", False),
    "HİDAYETE": ("HİDAYET", "Hidâyet", False), "HİLKATTEN": ("HİLKAT", "Hilkat", False),
    "HİTABEDE": ("HİTABE", "Hitabe", False), "HUMSU": ("HUMS", "Hums", False),
    "HUSULE": ("HUSUL", "Husûl", False), "HÜKMÜ": ("HÜKÜM", "Hüküm", False),
    "HÜKMÜN": ("HÜKÜM", "Hüküm", False), "HÜKMÜYLE": ("HÜKÜM", "Hüküm", False),
    "IZTIRABATINA": ("IZTIRABAT", "Iztırâbât", False), "İCABI": ("İCAP", "İcap", False),
    "İÇTİMAI": ("İÇTİMA", "İçtimâ", False), "İHTİZAZA": ("İHTİZAZ", "İhtizâz", False),
    "İKTİZASI": ("İKTİZA", "İktizâ", False), "İNTACI": ("İNTAC", "İntâc", False),
    "İNTİAŞA": ("İNTİAŞ", "İntiaş", False), "İŞAADA": ("İŞAA", "İşâa", False),
    "İŞTAHA": ("İŞTAH", "İştah", False), "İTİDALE": ("İTİDAL", "İtidâl", False),
    "KABRE": ("KABİR", "Kabir", False), "KALEME": ("KALEM", "Kalem", False),
    "KANAATI": ("KANAAT", "Kanâat", False), "KANAATİ": ("KANAAT", "Kanâat", False),
    "KEMALİNİN": ("KEMAL", "Kemâl", False), "KEŞFLE": ("KEŞİF", "Keşif", False),
    "KİBRİ": ("KİBİR", "Kibir", False), "KUBHU": ("KUBH", "Kubh", False),
    "KÜFRE": ("KÜFÜR", "Küfür", False), "KÜFRÜN": ("KÜFÜR", "Küfür", False),
    "KÜFVÜ": ("KÜFV", "Küfv", False), "LİSANA": ("LİSAN", "Lisân", False),
    "LUTFU": ("LÜTUF", "Lütûf", False), "MAHKEMESİ": ("MAHKEME", "Mahkeme", False),
    "MARUZATTA": ("MARUZAT", "Mâruzat", False), "MASNUU": ("MASNU", "Masnû", False),
    "MAZHARI": ("MAZHAR", "Mazhar", False), "MEBDEE": ("MEBDE", "Mebde", False),
    "MEBDEİ": ("MEBDE", "Mebde", False), "MECMUU": ("MECMU", "Mecmû", False),
    "MENAFİİ": ("MENAFİ", "Menâfi", False), "MENBAI": ("MENBA", "Menbâ", False),
    "MENŞEİ": ("MENŞE", "Menşe", False), "MERHAMETE": ("MERHAMET", "Merhamet", False),
    "MEYLİ": ("MEYİL", "Meyil", False), "MİHENGİ": ("MİHENK", "Mihenk", False),
    "MİSLİNE": ("MİSİL", "Misil", False), "MİZANININ": ("MİZAN", "Mîzan", False),
    "MUHALDİR": ("MUHAL", "Muhâl", False), "MUHALEFETTE": ("MUHALEFET", "Muhâlefet", False),
    "MUHASSALI": ("MUHASSAL", "Muhassal", False), "MUKABELEDE": ("MUKABELE", "Mukâbele", True),
    "MUKABİLDİR": ("MUKABİL", "Mukâbil", False), "MUKTEZASI": ("MUKTEZA", "Muktezâ", False),
    "MUSİBETİ": ("MUSİBET", "Musîbet", False), "MUTTALAI": ("MUTTALA", "Muttala", False),
    "MÜDDEİUMUMU": ("MÜDDEİUMUMİ", "Müddeiumumî", False), "MÜTALAADA": ("MÜTALAA", "Mütalâa", False),
    "NAKŞI": ("NAKIŞ", "Nakış", False), "NAMINA": ("NAM", "Nâm", False),
    "NEFİ": ("NEF", "Nef", False), "NEFSİNE": ("NEFİS", "Nefis", False),
    "NEFSİNİ": ("NEFİS", "Nefis", False), "NEFSİYLE": ("NEFİS", "Nefis", False),
    "NISFI": ("NISF", "Nısf", False), "REVAÇTA": ("REVAÇ", "Revaç", False),
    "RUBUBİYETTE": ("RUBUBİYET", "Rubûbiyet", False), "RÜKUA": ("RÜKU", "Rükû", False),
    "RÜKNÜ": ("RÜKÜN", "Rükün", False), "SADEDE": ("SADED", "Saded", False),
    "SAMİİ": ("SAMİ", "Sâmi", False), "SANİİ": ("SANİ", "Sânî", False),
    "SATHI": ("SATIH", "Satıh", False), "SEMADAN": ("SEMA", "Semâ", False),
    "SEVKİYLE": ("SEVK", "Sevk", False), "SIBGATININ": ("SIBGAT", "Sıbgat", False),
    "SIRRIYLA": ("SIR", "Sır", False), "SİMURGA": ("SİMURG", "Simurg", False),
    "SURETİ": ("SURET", "Sûret", False), "SÜRURUYLA": ("SÜRUR", "Sürûr", False),
    "ŞECERİN": ("ŞECER", "Şecer", False), "ŞERİDİNE": ("ŞER", "Şer", False),
    "TAAHHÜDÜNÜN": ("TAAHHÜD", "Taahhüd", False), "TAALLUKU": ("TAALLUK", "Taallûk", False),
    "TAARRÜFÜNÜN": ("TAARRÜF", "Taarrüf", False), "TABA": ("TAB", "Tab", False),
    "TAHABBÜBÜNÜN": ("TAHABBÜB", "Tahabbüb", False), "TAHANNÜNÜNÜN": ("TAHANNÜN", "Tahannün", False),
    "TAHAYYÜRDE": ("TAHAYYÜR", "Tahayyür", False), "TAHSİNİN": ("TAHSİN", "Tahsin", False),
    "TAİFESİNE": ("TAİFE", "Tâife", False), "TANZİMİNİN": ("TANZİM", "Tanzîm", False),
    "TECEZZİDEN": ("TECEZZİ", "Tecezzî", False), "TELİFİ": ("TELİF", "Telif", False),
    "TEMAYÜZÜ": ("TEMAYÜZ", "Temayüz", False), "TEMİNİ": ("TEMİN", "Temin", False),
    "TEMSİLATIYLA": ("TEMSİLAT", "Temsîlât", False), "TESİRATI": ("TESİRAT", "Tesirât", False),
    "TEVEDDÜDÜNÜ": ("TEVEDDÜD", "Teveddüd", False), "TEVZİNİNİN": ("TEVZİN", "Tevzîn", False),
    "UMUMUN": ("UMUM", "Umûm", False), "UZVA": ("UZUV", "Uzuv", False),
    "UZVUN": ("UZUV", "Uzuv", False), "VASFINDAN": ("VASIF", "Vasıf", False),
    "VAZİ": ("VAZ", "Vaz", False), "VUKUA": ("VUKU", "Vuku", False),
    "VUKUU": ("VUKU", "Vuku", False), "VÜCUDA": ("VÜCUD", "Vücûd", False),
    "VÜCUDU": ("VÜCUD", "Vücûd", False), "VÜCUTTA": ("VÜCUT", "Vücut", False),
    "YADA": ("YAD", "Yâd", False), "YADINA": ("YAD", "Yâd", False),
    "ZATINI": ("ZAT", "Zât", False), "ZERRATI": ("ZERRAT", "Zerrât", False),
    "ZİYAI": ("ZİYA", "Ziyâ", False), "ZİYNETİNİN": ("ZİYNET", "Ziynet", False),
    "ZUHURA": ("ZUHUR", "Zuhûr", False),
    # Group E: Dotless -ı duplicates of Ottoman -î adjectives
    "AHLAKI": ("AHLAKİ", "Ahlâkî", False), "AKLI": ("AKLİ", "Aklî", False),
    "ALI": ("ALİ", "Âlî", False), "ASI": ("ASİ", "Âsî", False),
    "ATI": ("ATİ", "Âtî", True), "BAKI": ("BAKİ", "Bâkî", False),
    "HAFI": ("HAFİ", "Hafî", True), "HAYATI": ("HAYATİ", "Hayatî", False),
    "İHTİYACI": ("İHTİYACİ", "İhtiyacî", False), "İLHAMI": ("İLHAMİ", "İlhamî", False),
    "İMANI": ("İMANİ", "Îmânî", False), "İNSANI": ("İNSANİ", "İnsanî", False),
    "İSLAMI": ("İSLAMİ", "İslâmî", False), "İTİBARI": ("İTİBARİ", "İtibarî", False),
    "İTTİFAKI": ("İTTİFAKİ", "İttifakî", False), "KARI": ("KARİ", "Kârî", True),
    "ŞAHSI": ("ŞAHSİ", "Şahsî", False), "ŞEYTANI": ("ŞEYTANİ", "Şeytanî", False),
    "VAKI": ("VAKİ", "Vâki", True), "VASI": ("VASİ", "Vâsî", True),
    "VİCDANI": ("VİCDANİ", "Vicdanî", False), "ZATI": ("ZATİ", "Zâtî", False),
    "ZAYI": ("ZAYİ", "Zâyi", False),
}

EXPLICIT_CLUE_FIXES: Dict[str, Tuple[str, str, str]] = {
    "BOLŞEVİK": ("Bolşevik", "Komünist", "Komünist • Bolşevizm taraftarı"),
    "KOMÜNİSTLİK": ("Komünistlik", "Komünizm düşüncesi veya taraftarlığı", "Komünizm düşüncesi veya taraftarlığı"),
    "DÜSTUR": ("Düstur", "Kâide, kural, genel ilke", "Kâide, kural, genel ilke • Kanun, yasa"),
    "ESAS": ("Esas", "Ana, temel, asıl dayanak", "Ana, temel, asıl dayanak • Kök, başlangıç"),
    "MUKABELE": ("Mukâbele", "Karşılık verme, cevaplama", "Karşılık verme, cevaplama • Karşılaştırma"),
    "ATİ": ("Âtî", "Gelecek, ileride olacak zaman", "Gelecek, ileride olacak zaman"),
    "HAFİ": ("Hafî", "Gizli, saklı, görünmeyen", "Gizli, saklı, görünmeyen"),
    "KARİ": ("Kârî", "Okuyucu, okuyan kimse", "Okuyucu, okuyan kimse"),
    "VAKİ": ("Vâki", "Olmuş, meydana gelmiş, gerçekleşmiş", "Olmuş, meydana gelmiş, gerçekleşmiş"),
    "VASİ": ("Vâsî", "Geniş, kapsamlı, bol", "Geniş, kapsamlı, bol"),
}


def apply_inflection_cleanup(
    all_entries: Dict[str, DictEntry],
    trim_fn: Callable[[str, int], str],
) -> Dict[str, int]:
    """Removes or lemmatizes inflected dictionary keys and repairs broken clues."""
    stats = {"removed": 0, "renamed": 0, "upgraded": 0, "clue_fixed": 0}

    for bad_key, (target_key, target_display, prefer_bad_clue) in INFLECTED_LEMMATIZE_MAP.items():
        if bad_key not in all_entries:
            continue
        bad_disp, bad_clue, bad_meaning, _ = all_entries.pop(bad_key)

        if target_key is None or not (3 <= len(target_key) <= 12):
            stats["removed"] += 1
            continue

        if target_key not in all_entries:
            all_entries[target_key] = (target_display or bad_disp, bad_clue, bad_meaning, 1)
            stats["renamed"] += 1
            continue

        ex_disp, ex_clue, ex_meaning, ex_tier = all_entries[target_key]
        if prefer_bad_clue or ex_tier > 1 or ex_clue.startswith(";"):
            merged_meaning = bad_meaning
            if ex_meaning and not ex_meaning.startswith(";") and ex_meaning != bad_meaning:
                merged_meaning = trim_fn(f"{bad_meaning} • {ex_meaning}", 195)
            all_entries[target_key] = (target_display or ex_disp, bad_clue, merged_meaning, 1)
            stats["upgraded"] += 1
        else:
            stats["removed"] += 1

    for key, (disp, clue, meaning) in EXPLICIT_CLUE_FIXES.items():
        if key in all_entries:
            all_entries[key] = (disp, clue, meaning, 1)
            stats["clue_fixed"] += 1

    return stats
