# Hasibu `v1.0.20` (Build `21`) Sürüm Notları

**Tarih:** 12.12.2026  
**Paket Kimliği:** `com.akarworks.hasibu`

## Öne Çıkan Yenilikler

1. **Açılışta Otomatik Bulut Kontrolü & Çekimi (`CloudAutoSyncCoordinator`)**
   - Kalıcı Google Bulut oturumu açılışta geri yüklenirken Drive üzerindeki yedeğin `modifiedTime` ve boyut filigranı kontrol edilir.
   - Daha güncel veri tespit edildiğinde `CloudRestoreMode.merge` ile kayıpsız birleştirme otomatik uygulanır; çevrimdışı/erişim hatasında oturum durumu korunur.

2. **Otomatik Senkronizasyon Yanı Kontrol Sıklığı Seçicisi**
   - `Otomatik Senkronizasyon` anahtarı açıldığında hemen yanında hazır aralıklar (`1–1440 dk`) ve **Özel süre belirle...** penceresi görünür.
   - Birleştirme senkronizasyonu sırasında her cihazın kendi `autoCloudBackupEnabled` ve `autoCloudBackupMinutes` tercihi korunur.

3. **Sessiz OAuth Yenileme & Strangler Fig Modülerleştirme**
   - Google Drive dosya listeleme sırasında süresi dolmuş erişim anahtarları sessizce yenilenir.
   - Drive senkronizasyon, veritabanı DAO, Bulut Merkezi UI ve PDKS denetleyicileri temiz, döngüsüz modüllere ayrıldı (`dart analyze` temiz, `149/149` test geçti).
