# Cühela — Mağaza (ASO) Yayın Paketi & Boyut Denetimi

## 1. Google Play Store & App Store Başlık / Alt Başlık / Açıklama

### Türkçe (`tr-TR`) — Ana Pazar
- **Uygulama Adı (≤30 karakter):** `Cühela — Risale Lügat & 27Soru` *(30 kr)*
- **Kısa Açıklama / Alt Başlık:**
  - App Store Alt Başlık (≤30): `Risale-i Nur Lügat & 27 Soru` *(28 kr)*
  - Google Play Kısa Açıklama (≤80): `43.000+ lügat, 5.840 sesli kelime, SM-2 tekrar ve 23 eserlik Risale-i Nur oyunu` *(80 kr)*
- **Anahtar Kelimeler (`iOS Keywords` — 100 kr sınırı):**
  `risale-i nur,osmanlıca sözlük,lügat,kelime oyunu,vecize,27 soru,sm2 tekrar,sesli sözlük,çevrimdışı` *(96 kr)*

#### Tam Açıklama (`tr-TR`)
> **Karanlıktan Hikmete.** Günlük telaş içinde 5 dakikanı zihnini ve gönlünü bileyen bir kelime yolculuğuna ayır.
>
> **Cühela**; Türkçenin köklü lügat hazinesini, 23 kitaplık **Risale-i Nur Külliyatı**ndan seçilmiş 4.000+ sahih vecizeyle birleştiren reklamsız, çevrimdışı oynanabilen yerli kelime ve irfan oyunudur.
>
> **3 Farklı Mod — Tek İrfan Puanı:**
> - **27 Harf, 27 Soru Çarkı:** A'dan Z'ye her harf için süreli kelime yarışı! Bilmediğini pas geç, 2. turda yakala; aynı soru linkiyle arkadaşlarına meydan oku.
> - **Medrese Kelime Avı & Vecize Tamamlama:** Harf matrisinden kelimeleri kaydırarak bul, ardından vecizedeki boşlukları doğru kelimelerle tamamla.
> - **Günün Tek Vecizesi & 7 Günlük Hikmet Sandığı:** Günde 2 dakikalık kısa odak oturumu, seri koruma mührü ve spoiler'sız paylaşım kartı.
>
> **Öne Çıkan Özellikler:**
> - Stüdyo kalitesinde **5.840 sesli kelime ve anlam anlatımı** + Ayarlar'dan tek dokunuşla **çevrimdışı ses paketi indirme**.
> - **SM-2 Akıllı Tekrar & Zayıf Kelime Kampı:** Keşfettiğin kelimeleri bilimsel unutma eğrisine göre pekiştir.
> - **Sıralamalı Divan Ligi:** Her hafta 20 kişilik gerçek oyuncu gruplarında yükselme/korunma mücadelesi.
> - **Editöryal Paylaşım Atölyesi:** Çözdüğün vecizeleri altın yaldız, gece mavi veya tezhip temalı kartlara dönüştürüp paylaş.
> - **Tam Çevrimdışı & İsteğe Bağlı Bulut Yedek:** Google veya Apple hesabınla ilerlemeni ve süreli/ömür boyu **Cühela Plus** hakkını cihazlar arasında güvenle taşı.

---

### English (`en-US`) — Global Listing

> **UYARI:** Uygulama içi İngilizce yerelleştirme (`l10n`) tamamlanana kadar mağaza yayını yalnızca `tr-TR` hedefiyle açılmalıdır. İngilizce mağaza vitrininden indirip %100 Türkçe ekran gören kullanıcıların olumsuz puan vermemesi için `en-US` listelemesi `l10n` sonrası aktif edilmelidir.
- **App Name (≤30 chars):** `Cühela — Turkish Word & Wisdom` *(30 chars)*
- **Subtitle (iOS ≤30):** `27-Letter Quiz & Word Hunt` *(26 chars)*
- **Short Description (Play ≤80):** `Turkish vocabulary hunt, 27-letter speed quiz & classic wisdom quotes. Offline!` *(79 chars)*
- **Keywords (`iOS` ≤100):** `turkish word game,vocabulary,quiz wheel,wisdom quotes,offline puzzle,ottoman,memory,daily trivia` *(95 chars)*

---

## 2. 6 Slaytlık Ekran Görüntüsü Senaryosu (Screenshots Storyboard)

| Sıra | Başlık (Büyük Tipografi) | Alt Satır | Ekran |
| --- | --- | --- | --- |
| 1 | **27 Harf, 27 Soru** | Hızlı lügat çarkında seri yakala! | `DailyChallengeScreen` (turkuaz + sarı çark) |
| 2 | **Kelime Avla, Vecize Aç** | Tahtada kaydır, hikmeti tamamla | `WordHuntStageView` (matris + yüzen Combo) |
| 3 | **23 Külliyat Medresesi** | Halil ile şehir haritasında ilerle | `HomeLobbyScreen` (2.5D izometrik harita) |
| 4 | **Haftalık 20'li Divan Ligi** | Gerçek oyuncularla adil yarış | `WeeklyCohortSheet` (yükselme çizgisiyle) |
| 5 | **Arkadaşına Meydan Oku** | Aynı 27 soruyla birebir düello | `DailyChallengeSummaryView` + paylaşım kartı |
| 6 | **Kişisel Vecize Kartın** | Beğendiğin sözü tasarıma dönüştür | `QuoteShareStudioScreen` (altın tema) |

---

## 3. Veri Güvenliği (Google Play Data Safety & Apple Privacy Nutrition Label)

- **Profil Fotoğrafı:** Yalnızca cihaz içi yerel depolama; hiçbir sunucuya yüklenmez.
- **İsteğe Bağlı Bulut Eşitleme / Google & Apple Girişi:** İlerleme JSON'ı, kullanıcı adı ve doğrulanmış kimlik hash'i şifreli HTTPS ile Cloudflare D1 üzerinde saklanır (`cuhela-api.kilerce.workers.dev`); hesap bağlantısı kesme ve **tüm bulut + cihaz verilerini kalıcı silme** (`DELETE /v1/account`) doğrudan **Ayarlar → Hesabımı ve Bulut Verilerimi Kalıcı Sil** adımından yapılabilir.
- **Anonim Performans & Çökme Telemetrisi:** Yalnızca anonim `playerId`, sürüm, platform, oturum tamamlama adımları ve hata stack-trace özeti kendi birinci taraf Cloudflare D1 tablomuza (`app_events`, `app_crashes`) yazılır; üçüncü taraf reklam takip SDK'sı veya IDFA satışı **yoktur**.
- **Sıralama & Lig Gizliliği:** Kamuya açık günlük sıralama ve haftalık lig yanıtları diğer oyuncuların ham `playerId` değerini maskeler (`pub_*`).
- **Ödeme:** `in_app_purchase` (Google Play Billing / StoreKit 2) üzerinden **Cühela Plus**; kart bilgisi uygulama tarafından görülmez/işlenmez.

---

## 4. AAB Paket Boyutu Denetim Notu (~60.16 MB -> Mağaza İndirme Boyutu ~12 MB)

`build/app/outputs/bundle/release/app-release.aab` (`60.16 MB`) inceleme özeti:
1. **Play Tarafından Son Kullanıcıya Gönderilmeyen Kısımlar (~29.0 MB):**
   - `BUNDLE-METADATA/com.android.tools.build.debugsymbols/` (`~27.85 MB` native debug symbols — yalnızca Google Play Console sembolleştirme için eklenir, indirilen APK'ya dahil edilmez)
   - `BUNDLE-METADATA/.../proguard.map` (`1.15 MB` R8 mapping)
2. **ABI Bazlı Tek Cihaz İndirme Boyutu:**
   - Her kullanıcı yalnızca kendi işlemci mimarisinin (`arm64-v8a` ~8.03 MB veya `armeabi-v7a` ~7.63 MB) native kütüphanelerini + tek `assets` katmanını (`~4.8 MB`) indirir -> **gerçek mağaza indirme boyutu ~12–13 MB** bandındadır.
3. **Yapılan Temizlik:**
   - `pubspec.yaml` içinde kod tarafından hiç referans verilmeyen `assets/icon/app_icon.png` (`1.24 MB`) bundle varlıklarından çıkarıldı (`android/mipmap-*` ve `ios/Assets.xcassets` yerel uygulama ikonları etkilenmez).
