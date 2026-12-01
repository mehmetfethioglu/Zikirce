# Akarworks Proje Kuralları (v7.4 — 6-Sensei Yalın Mimari, Strangler Fig & Andon)

> **Not:** Çekirdek 6-Sensei, Poka-Yoke ve Kota Ekonomisi kuralları Global Anayasa (`C:\Users\theak\.gemini\GEMINI.md`) üzerinden yüklenir.

## 1. Kod Kalitesi, Strangler Fig & 120 FPS Standartları
- Değişen Dart dosyalarında `dart analyze --no-fatal-infos <değişen_dosyalar>` çıktısında **0 Hata / 0 Uyarı** zorunludur.
- Yeni UI dosyaları `≤350`, servis/veri dosyaları `≤400` satır tutulur; `>500` satırlık mevcut dev dosyalara yeni özellik gömülmez (**Strangler Fig** ile temiz modül çıkarılıp `≤+20` satır ince wiring yapılır ve yanıt sonunda 1 satır **`ANDON:`** parçalama teklifi verilir).
- Proje geneli mimari borç haritası için `akarworks_unified_audit.py --andon-board zikirce_` (`0` token) kullanılır.
- Riverpod `ref.watch(provider.select(...))` izolasyonu, `const` widget ayrıştırması ve tüm controller/timer/subscription nesnelerinin `dispose()` içinde temizliği şarttır.

## 2. Git & Dağıtım Güvenliği
- Uzaktan otonom görevlerde (`pending_coding_task.json`) yönetici onayı olmadan `main` dalına birleştirme veya mağaza yayını yapılmaz.
