# Tahrir v1.16.0+22 — Tester & Mağaza Sürüm Notları (Zikirce_ Standardı)

## 1. Google Play Console (< 500 Karakter XML)

```xml
<tr-TR>
• Yüksek Hassasiyetli OCR (Faz 1–3): 1280/1600px DBNet tarama, Dengeli / Yüksek Hassasiyet profili ve tek tıkla Derin Tashih.
• Hatasız Sayfa Sıralama: NMS çiftleme temizliği, çift sütun yoğunluk koruması ve görsel satır sıralamasıyla kayık sayfalar düzeltildi.
• Adaptif Deskew & Tesseract 5: Eğik taramalarda otomatik hizalama, şüpheli/Arapça satırlarda çevrimdışı LSTM ikinci görüş doğrulaması.
</tr-TR>
<en-US>
• High-Precision OCR (Phases 1–3): 1280/1600px DBNet detection, Balanced / High Precision profiles, and one-tap Deep Re-Scan.
• Accurate Reading Order: NMS deduplication, density-guarded 2-column detection, and visual row-band sorting fix scrambled pages.
• Adaptive Deskew & Tesseract 5: Automatic skew correction and offline LSTM second-opinion verification for low-confidence/Arabic lines.
</en-US>
```

## 2. Apple App Store Connect (Bu Sürümdeki Yenilikler / What's New)

### Türkçe (tr)
- **Yüksek Hassasiyetli Hibrit OCR (Faz 1–3):** **Dengeli** ve **Yüksek Hassasiyet** profilleri eklendi; şüpheli ve Arapça satırlarda cihaz içi **Apple Vision / Tesseract 5** ikinci görüş doğrulaması ve tek tıkla **Tek Sayfa Derin Tashih** ile eksik kelime kaçırma oranı en aza indirildi.
- **Akıllı Düzen & Satır Sıralama (`Layout Reflow`):** NMS/IoU çiftleme temizliği, yoğunluk korumalı çift sütun tespiti ve görsel satır-bant X sıralamasıyla sayfa atlama ve karışık satır sorunları giderildi.
- **Adaptif Eğrilik Düzeltme & Modüler Mimari:** Eğik taramalar için otomatik deskew desteği ve akıcı 120 FPS arayüz için tamamen modülerleştirilmiş okuma/ayar motoru sunuldu.

### English (en-US)
- **High-Precision Hybrid OCR (Phases 1–3):** Added **Balanced** and **High Precision** profiles, on-device **Apple Vision / Tesseract 5** second-opinion arbitration for weak and Arabic lines, plus one-tap **Single-Page Deep Re-Scan**.
- **Accurate Layout & Reading Order:** Added NMS/IoU box deduplication, density-guarded 2-column detection, and visual row-band X-sorting to eliminate scrambled reading order.
- **Adaptive Deskew & Modular Architecture:** Added automatic skew correction for tilted scans and a clean modularized reader/settings pipeline for smooth 120 FPS performance.
