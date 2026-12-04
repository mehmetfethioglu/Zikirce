# Cühela — Karanlıktan Hikmete

Türkçenin köklü lügat hazinesini, 23 kitaplık **Risale-i Nur Külliyatı**ndan seçilmiş **4.433** sahih vecize ve **5.840** seslendirilmiş kelimeyle birleştiren Flutter kelime, vecize ve bilgi oyunu (`v4.7.0+17`).

## Özellikler
- **27 Harf, 27 Soru Çarkı:** A'dan Z'ye her harf için süreli bilgi yarışı, pas/2. tur mekaniği ve `cuhela://challenge/...` derin bağlantı (deep link) desteğiyle birebir meydan okuma.
- **23 Medrese & 2.5D İzometrik Dünya:** Harf matrisinde kelime avı + vecize boşluk doldurma, Halil talebe maskotu, günlük görevler ve 7 günlük hikmet sandığı.
- **Akıllı Sözlük & SM-2 Aralıklı Tekrar:** 43.115 kelimelik yerel sözlük (`assets/data/dictionary.tsv.gz`), gerçek SM-2 tekrar motoru, Plus 10 soruluk Zayıf Kelime Kampı, Cloudflare R2 byte-range ses yayını ve Ayarlar üzerinden çevrimdışı ses paketi / 40 MB LRU önbellek yönetimi.
- **Haftalık Divan Ligi, Bulut Yedek & Süreli Entitlement:** Cloudflare Workers + D1 üzerinde haftalık 20'li kohort ligi, sunucu doğrulamalı süreli/ömür boyu Cühela Plus (`GET /v1/entitlement`, `POST /v1/entitlement/verify`), Google/Apple OAuth, kurtarma kodu ve uygulama içi kalıcı hesap silme (`DELETE /v1/account`).
- **Editöryal Paylaşım Stüdyosu & Atölye:** Çözdüğün vecizeleri özel tasarım kartlara dönüştürme, Cühela Plus ve Akçe ekonomisi.

## Mimari
- **İstemci:** Flutter + Riverpod (`lib/core`, `lib/data`, `lib/features`)
- **Backend:** Cloudflare Workers + D1 (SQLite) + R2 (`cloud/cuhela-api`)
- **Veri Üretimi:** `tools/` altındaki Python betikleri (`risale_corpus.json.gz`, `dictionary.tsv.gz`, ses paketi)

## Geliştirme ve Test
### Flutter
```bash
flutter pub get
flutter analyze --no-pub
flutter test
```

### Backend (`cloud/cuhela-api`)
```bash
cd cloud/cuhela-api
npm ci
npm run types
npm run typecheck
npm test
```
