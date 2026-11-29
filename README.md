# Lügat

Modern editorial tasarımlı, %100 çevrimdışı Türkçe kelime bulmaca ve sözlük oyunu.

## Özellikler
- **Harf Çarkı & Çapraz Bulmaca:** 5 bölüm boyunca 250 deterministik, kesişimli kelime bulmacası.
- **Günlük Bulmaca:** Her gün aynı tarihe sabitlenen günlük bulmaca ve seri takibi.
- **Akıllı Sözlük:** 40.000+ tek kelimelik Türkçe kelime ve anlam havuzu; ek kelime ödülleri, arama, keşfedilen ve kayıtlı kelimeler.
- **Modern Editorial Arayüz:** Açık, Koyu ve Sistem tema desteği.

## Veri Seti ve Seviye Üretimi
Sözlük ve bulmaca seviyelerini `tools/source/risale_lugat.tsv.gz` kaynağından yeniden üretmek için:

```bash
python tools/build_dictionary.py
```

Bu komut `assets/data/dictionary.tsv` ve `assets/data/levels.json` dosyalarını oluşturur ve tüm kesişim kurallarını doğrular.

## Geliştirme ve Test
```bash
flutter pub get
flutter analyze
flutter test
```
