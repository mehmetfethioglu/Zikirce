import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum ChangelogType {
  newFeature,
  improvement,
  bugFix,
}

class ChangelogItem {
  final ChangelogType type;
  final String titleTr;
  final String titleEn;
  final String descTr;
  final String descEn;
  final IconData icon;

  const ChangelogItem({
    required this.type,
    required this.titleTr,
    required this.titleEn,
    required this.descTr,
    required this.descEn,
    required this.icon,
  });

  String getTitle(String languageCode) => languageCode == 'tr' ? titleTr : titleEn;
  String getDescription(String languageCode) => languageCode == 'tr' ? descTr : descEn;
}

class ChangelogRelease {
  final int versionCode;
  final String versionName;
  final String releaseDateTr;
  final String releaseDateEn;
  final List<ChangelogItem> items;

  const ChangelogRelease({
    required this.versionCode,
    required this.versionName,
    required this.releaseDateTr,
    required this.releaseDateEn,
    required this.items,
  });

  String getReleaseDate(String languageCode) => languageCode == 'tr' ? releaseDateTr : releaseDateEn;
}

class ChangelogService {
  static const String _prefKeyLastSeenVersionCode = 'Changelog_LastSeenVersionCode';
  static const int currentVersionCode = 31;
  static const String currentVersionName = '3.6.0';

  /// Sürüm geçmişi (En yeni sürüm en başta yer alır)
  static const List<ChangelogRelease> releases = [
    ChangelogRelease(
      versionCode: 31, versionName: '3.6.0', releaseDateTr: 'Aralık 2026', releaseDateEn: 'December 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature, icon: Icons.camera_alt_rounded,
          titleTr: 'AI Dolap Fotoğrafı Tarama & Sesli Kiler Girişi', titleEn: 'AI Fridge Photo Scan & Voice Pantry Input',
          descTr: 'Buzdolabınızın fotoğrafını çekin veya söylediklerinizi otomatik olarak stok ve son kullanma tahminiyle kilere ekleyin.',
          descEn: 'Snap a photo of your fridge or speak items aloud to automatically detect and add groceries with smart expiry estimates.',
        ),
        ChangelogItem(
          type: ChangelogType.newFeature, icon: Icons.groups_rounded,
          titleTr: 'Ortak Ev Kileri & Canlı Alışveriş Senkronu', titleEn: 'Shared Household Pantry & Live Shopping Sync',
          descTr: 'Davet koduyla ev halkınızı bağlayın; kiler ve alışveriş listeniz tüm cihazlarda gerçek zamanlı eşitlensin.',
          descEn: 'Connect your household with an invite code so pantry stock and live shopping lists stay synced across devices.',
        ),
        ChangelogItem(
          type: ChangelogType.newFeature, icon: Icons.timer_rounded,
          titleTr: 'Adım Adım Pişirme Modu & İsraf Tasarruf Takibi', titleEn: 'Hands-Free Cooking Mode & Waste Savings Tracker',
          descTr: 'Tarif adımları içinde yerleşik zamanlayıcılar ile pişirin; aylık kurtarılan ürün ve tasarruf istatistiklerinizi takip edin.',
          descEn: 'Cook hands-free with step-by-step timers parsed directly from recipes and track monthly food waste savings.',
        ),
        ChangelogItem(
          type: ChangelogType.improvement, icon: Icons.translate_rounded,
          titleTr: 'Almanca Dil Desteği, Dil Seçici & Performans', titleEn: 'German Language Support, Language Switcher & Performance',
          descTr: 'Ayarlar üzerinden Türkçe, İngilizce ve Almanca dil seçimi eklendi; modüler mimari ile daha akıcı deneyim sağlandı.',
          descEn: 'Added German localization and an in-app language switcher alongside modular performance and consent upgrades.',
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 30, versionName: '3.5.0', releaseDateTr: 'Aralık 2026', releaseDateEn: 'December 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature, icon: Icons.swipe_rounded,
          titleTr: 'Kaydırarak Damak Tadı Seçimi & Akıllı Liste', titleEn: 'Swipe Taste Preferences & Smarter Weekly Plans',
          descTr: 'Tarifleri sağa/sola kaydırarak beğenip eleyin; öneriler ve akıllı haftalık listeniz tercihlerinize göre şekillensin.',
          descEn: 'Swipe recipes right or left to teach Kilerce your taste; recommendations and smart weekly meal plans adapt automatically.',
        ),
        ChangelogItem(
          type: ChangelogType.improvement, icon: Icons.auto_awesome_rounded,
          titleTr: 'Gelişmiş Mutfak Bildirimleri & Performans', titleEn: 'Smarter Kitchen Reminders & Performance',
          descTr: 'Sabah menüsü ve SKT uyarıları iyileştirildi; modüler mutfak motoru ile daha hızlı akış sağlandı.',
          descEn: 'Improved morning menu and expiry reminders with a faster, modular recipe & meal-plan engine.',
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 29,
      versionName: '3.4.0',
      releaseDateTr: 'Aralık 2026',
      releaseDateEn: 'December 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Yeni 3 Sekmeli Sade Tasarım & Yemek Listem Ana Sayfası',
          titleEn: 'New 3-Tab Calm Layout & Meal Plan Home',
          descTr:
              'Yemek Listem artık doğrudan ana sayfa! Tarifler sekmesiz akışa geçti; Kilerim ve Barkod & Analiz ise Alışveriş sekmesindeki kartlarla tek dokunuşla açılıyor.',
          descEn:
              'Meal Plan is now your home screen! Recipes moved to a tabless feed, while My Pantry and Barcode & Scan open cleanly from cards in the Shopping tab.',
          icon: Icons.auto_awesome_mosaic_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Çerçevesiz Kartlar & Daha Ferah Okunabilirlik',
          titleEn: 'Borderless Cards & Cleaner Readability',
          descTr:
              'Kilerce renk paleti korunarak boğucu kart çerçeveleri kaldırıldı; haftalık plan ayarları tek Planla menüsünde toplandı.',
          descEn:
              'Removed heavy card borders while keeping Kilerce signature colors, and tucked planner controls into a single clean Plan sheet.',
          icon: Icons.palette_outlined,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 28,
      versionName: '3.3.11',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'Google ile Giriş & Bulut Yedekleme Düzeltmesi',
          titleEn: 'Google Sign-In & Cloud Backup Fix',
          descTr:
              'Android ve iOS cihazlarda Google hesabı bağlantısı ve Google Drive yedekleme kararlılığı giderildi; iOS OAuth yönlendirmesi eklendi.',
          descEn:
              'Fixed Google account sign-in and Google Drive backup reliability across Android and iOS, including iOS UIScene OAuth redirect handling.',
          icon: Icons.cloud_done_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Daha Net Bağlantı & Oturum Geri Bildirimleri',
          titleEn: 'Clearer Auth & Sync Error Feedback',
          descTr:
              'Oturum açma ve bulut eşitleme sırasındaki hata mesajları sadeleştirilip daha anlaşılır hale getirildi.',
          descEn:
              'Improved sign-in and cloud sync error messages for clearer troubleshooting.',
          icon: Icons.verified_user_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 27,
      versionName: '3.3.10',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'Kesintisiz Tarif Görselleri & Otomatik Yenileme',
          titleEn: 'Reliable Dish Photos & Auto-Refresh',
          descTr:
              'Tarif görselleri için 24 saatlik imzalı bağlantılar ve otomatik yeniden deneme eklendi; görsellerin logoya düşmesi giderildi.',
          descEn:
              'Added 24-hour signed media links and automatic retry/refresh so recipe dish photos load reliably.',
          icon: Icons.photo_library_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Ultra Hızlı Bulut Tarif Eşleştirme',
          titleEn: 'Ultra-Fast Cloud Recipe Matching',
          descTr:
              '23.933+ tariflik kiler eşleştirme indeksi optimize edilerek daha hızlı ve kesintisiz çalışması sağlandı.',
          descEn:
              'Optimized the 23,933+ recipe pantry matching index for faster and more reliable cloud results.',
          icon: Icons.speed_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 26,
      versionName: '3.3.9',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Saate Göre Dinamik Tarif Keşfi',
          titleEn: 'Time-of-Day Dynamic Recipe Discovery',
          descTr:
              'Sabah kahvaltılıklar, öğle/akşam yemekler ve çorbalar, gece hafif/pratik tarifler otomatik olarak en üstte sıralanır.',
          descEn:
              'Breakfast dishes appear first in the morning, main meals and soups in the afternoon/evening, and light quick picks late at night.',
          icon: Icons.schedule_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Hızlı Bulut Eşleştirme & Akıllı Önbellek',
          titleEn: 'Faster Cloud Matching & Smart Caching',
          descTr:
              'Tarif eşleştirme ve arama performansı hızlandırıldı; gereksiz ağ istekleri azaltılarak çok daha akıcı deneyim sağlandı.',
          descEn:
              'Accelerated cloud recipe matching and search with smart caching for a smoother, faster experience.',
          icon: Icons.bolt_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 25,
      versionName: '3.3.8',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Sadeleştirilmiş Bakanlık Kara Listesi & Profil Menüsü',
          titleEn: 'Simplified Ministry Blacklist & Profile Menu',
          descTr:
              'Kara liste kartları sadeleştirildi; üst çubuktaki profil fotoğrafına dokunarak hesap, aile profili, kara liste, kılavuz ve ayarlara hızlıca ulaşabilirsiniz.',
          descEn:
              'Streamlined blacklist cards and replaced top-bar clutter with a profile avatar menu for quick access to account, family profiles, blacklist, guide, and settings.',
          icon: Icons.account_circle_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Sabah Menü & Eksik Malzeme Bildirimleri',
          titleEn: 'Morning Menu & Missing Ingredient Alerts',
          descTr:
              'Bugünkü menünüz için kilerinizde eksik ürün varsa sabah belirlenen saatte bildirimle hatırlatma yapılır.',
          descEn:
              'Morning local notifications now remind you when planned dishes for today have missing pantry ingredients.',
          icon: Icons.notifications_active_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'İlk Açılış Kullanım Kılavuzu',
          titleEn: 'First-Launch Interactive User Guide',
          descTr:
              'Yeni başlayanlar için kiler, sabah bildirimleri ve gıda güvenliği adımlarını anlatan 5 adımlı kullanım kılavuzu eklendi.',
          descEn:
              'Added a 5-step walkthrough explaining pantry tracking, morning menu reminders, and food safety checks.',
          icon: Icons.menu_book_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Temsili Görsel Bilgilendirmesi & Tarif Fotoğrafı Gönder',
          titleEn: 'Representative Dish Notice & Recipe Photo Feedback',
          descTr:
              'Temsili yemek görsellerinin yerine kendi pişirdiğiniz tarif fotoğraflarını Ayarlar veya tarif detayı üzerinden kolayca paylaşabilirsiniz.',
          descEn:
              'Added clear notice for representative dish images and a quick feedback flow to submit real recipe photos via Settings or recipe details.',
          icon: Icons.add_a_photo_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 24,
      versionName: '3.3.7',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Gemini 3.5 Flash-Lite Akıllı Fiş & Etiket OCR',
          titleEn: 'Gemini 3.5 Flash-Lite Smart Receipt & Label OCR',
          descTr:
              'Market fişi, ürün bildirimi ve etiket okuma adımları Gemini 3.5 Flash-Lite bulut görüş motoruyla güçlendirildi; çevrimdışı durumda cihaz içi ML Kit yedeği otomatik devreye girer.',
          descEn:
              'Upgraded receipt scanning, product submission, and ingredient label OCR with Gemini 3.5 Flash-Lite vision and automatic on-device ML Kit fallback.',
          icon: Icons.document_scanner_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 23,
      versionName: '3.3.6',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Gerçek Siyah OLED & Soft Mint Tema',
          titleEn: 'True-Black OLED & Soft Mint Theme',
          descTr:
              'Koyu tema OLED ekranlar için gerçek siyah (#000000) tabana, açık tema ise yumuşak mint pastel tonlara ayarlandı.',
          descEn:
              'Tuned the dark theme to true OLED black (#000000) and refreshed the light theme with soft mint pastel tones.',
          icon: Icons.contrast_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'Tarif Yemek Görselleri Düzeltildi',
          titleEn: 'Recipe Dish Images Restored',
          descTr:
              'Sunucu medya imzalama anahtarı release derlemesine dahil edilerek yemek görsellerinin logo yerine gerçek fotoğraflarla yüklenmesi sağlandı.',
          descEn:
              'Included the edge media signing key in release builds so recipe cards load real dish photographs instead of the fallback logo.',
          icon: Icons.image_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 22,
      versionName: '3.3.5',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Yumuşak Pastel Açık & Koyu Tema',
          titleEn: 'Soft Pastel Light & Dark Theme',
          descTr:
              'Açık ve koyu temalar sıcak yulaf ve botanik arduvaz pastel renk paletiyle yenilendi.',
          descEn:
              'Light and dark themes were refreshed with warm oat and botanical slate pastel palettes.',
          icon: Icons.palette_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Sadeleştirilmiş Kilerim Ekranı',
          titleEn: 'Simplified Pantry Screen',
          descTr:
              'Kilerim sayfası ve ürün kartları tek satırlı sade düzen, hızlı miktar hapı ve detay penceresiyle sadeleştirildi.',
          descEn:
              'Simplified the Pantry screen and item cards with a clean single-row layout, quick quantity pill, and detail sheet.',
          icon: Icons.kitchen_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Modern Barkod & Ürün Analiz Arayüzü',
          titleEn: 'Modernized Barcode & Product Analysis UI',
          descTr:
              'Barkod tarama ve ürün analiz raporu ekranları temiz pastel kartlarla modernize edildi.',
          descEn:
              'Modernized the barcode scanner and product result screens with clean pastel cards.',
          icon: Icons.qr_code_scanner_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 21,
      versionName: '3.3.4',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Yemek Listem İçin Tam Görselli Sade Kartlar',
          titleEn: 'Full-Bleed Minimal Meal Planner Cards',
          descTr:
              'Haftalık yemek listesindeki öğün kartları Tarif Keşfet ile aynı tam boy görsel, yalın skor ve minimal simge tasarımına geçirildi; dar ekranlardaki küçük taşmalar giderildi.',
          descEn:
              'Planned meal cards in the weekly planner now share the clean full-bleed dish photography and minimal icon overlays from Recipe Explorer, with tight-screen overflows fixed.',
          icon: Icons.photo_library_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Yüzen Günlük Mutfak Asistanı Balonu',
          titleEn: 'Floating Daily Kitchen Assistant Bubble',
          descTr:
              'Kilerim ve Yemek Listem ekranlarındaki büyük asistan kartı yerine sağ alt köşede rozetli yüzen sohbet balonu eklendi; dokunulunca tüm yoklamalar alttan açılır pencerede listelenir.',
          descEn:
              'Replaced the large inline assistant banner with a compact floating corner bubble and badge on Pantry and Meal Planner screens, opening all active prompts in a bottom sheet.',
          icon: Icons.assistant_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 20,
      versionName: '3.3.3',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'Pro, Promo Kod & Ödüllü Reklam Bulut Senkronu',
          titleEn: 'Cloud Sync for Pro, Promo Codes & Rewarded Ads',
          descTr:
              'TESTER2026 promo kodu ve 3 ödüllü reklamla kazanılan Pro erişimi artık bulut API ile anında eşitleniyor; tarif detaylarında hatalı ödeme duvarı açılması engellendi.',
          descEn:
              'Pro access unlocked via the TESTER2026 promo code or 3 rewarded ads now syncs directly with the cloud API, preventing false paywalls on recipe details.',
          icon: Icons.cloud_done_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'D1 & KV Hak Doğrulama Dayanıklılığı',
          titleEn: 'Resilient D1 & KV Entitlement Verification',
          descTr:
              'Cloudflare Edge Worker katmanında günlük yazma limiti veya KV kısıtlarına karşı güvenli yedekleme ile kesintisiz tarif detayı açılışı sağlandı.',
          descEn:
              'Added resilient fallback handling on the Cloudflare Edge Worker layer so recipe details open smoothly without transient quota errors.',
          icon: Icons.verified_user_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 19,
      versionName: '3.3.2',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: '🍽️ Tam Sayfa Tarif Detayı & Minimal Görsel Kartlar',
          titleEn: '🍽️ Full-Page Recipe Detail & Minimal Full-Bleed Cards',
          descTr: 'Tarif detayları artık sadeleştirilmiş tam sayfa görünümde açılır; yemek kartları ise tam görsel ve yalın ikonlarla yenilendi.',
          descEn: 'Recipe details now open in a clean full-page layout, and recipe cards feature full-bleed imagery with minimal icons.',
          icon: Icons.auto_awesome_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '⚙️ Yeni Kilerce Ayarlar & Pro Ödül Merkezi',
          titleEn: '⚙️ New Kilerce Settings & Pro Rewards Center',
          descTr: 'Tema, tam JSON yedekleme, SKT bildirimleri, abonelik ve reklam ödülleri tek bir Ayarlar sayfasında toplandı.',
          descEn: 'Theme, full JSON backup, expiry alerts, subscriptions, and ad rewards are unified in a dedicated Settings screen.',
          icon: Icons.settings_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: '⚡ Bulut Tarif Kararlılık Düzeltmesi',
          titleEn: '⚡ Cloud Recipe Reliability Fix',
          descTr: 'Bazı bulut tariflerde oluşan geçici sunucu hatası giderildi ve otomatik yeniden deneme desteği eklendi.',
          descEn: 'Fixed transient server errors when opening cloud recipes and added automatic retry handling.',
          icon: Icons.verified_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 16,
      versionName: '3.2.2',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '🥗 Kilerce Marka Dönüşümü & iOS TestFlight Desteği',
          titleEn: '🥗 Kilerce Rebrand & iOS TestFlight Readiness',
          descTr: 'OrganicScore artık Kilerce! 100 tariflik 7 bölge Anadolu mutfağı, barkod/fiş OCR/barkodsuz pazar kiler yönetimi ve iOS TestFlight altyapısı ile yayında.',
          descEn: 'OrganicScore is now Kilerce! Launches with a 100-recipe 7-region Turkish cuisine catalog, barcode/receipt OCR/unbarcoded pantry tracking, and iOS TestFlight support.',
          icon: Icons.rocket_launch_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: '🛡️ Kapalı Test Reklam Uyumu & Helal/E-Kodu Denetimi',
          titleEn: '🛡️ Closed Testing Ad Compliance & Clean-Label Guardrails',
          descTr: 'Android ve iOS kapalı test süreçleri için platform bazlı resmi test reklam kimlikleri ve geliştirilmiş temiz içerik analizi entegre edildi.',
          descEn: 'Integrated platform-aware official test ad unit IDs for Android Closed Testing and iOS TestFlight alongside enhanced clean-label checks.',
          icon: Icons.verified_user_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 15,
      versionName: '3.2.1',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '🍽️ 100 Tariflik Genişletilmiş Türk Ev Mutfağı Kataloğu',
          titleEn: '🍽️ Expanded 100-Recipe Turkish Home Cuisine Catalog',
          descTr: 'Uşak tarhanası, çılbır, yaprak sarma, biber dolması, imam bayıldı, barbunya pilaki, etli bamya, tas kebabı, sulu köfte, hamsi buğulama, kısır, mercimek köftesi, aşure ve Hamsiköy sütlacıyla 100 tarife ulaşıldı.',
          descEn: 'Expanded the catalog to 100 Turkish classics including tarhana soup, cilbir, stuffed grape leaves, imam bayildi, okra stew, sour meatball stew, anchovy steam, ashure, and baked rice pudding.',
          icon: Icons.restaurant_menu_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: '🏅 Kilerce Amblemli Yalın Kartlar & Video Altyapı Hazırlığı',
          titleEn: '🏅 Branded Kilerce Emblem Cards & Video URL Readiness',
          descTr: 'Yanıltıcı paylaşımlı yemek fotoğrafları kaldırılarak kart başlıklarında özgün Kilerce amblemine geçildi; ileride eklenecek tarif videoları için videoUrl desteği tanımlandı.',
          descEn: 'Replaced shared placeholder dish images with the signature Kilerce emblem across cards and added videoUrl schema support for upcoming step-by-step cooking videos.',
          icon: Icons.verified_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 14,
      versionName: '3.2.0',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: '✨ Yalın Tarif Keşfi, Tek Satır Akıllı Filtre & Hızlı Takvim Ekleme',
          titleEn: '✨ Streamlined Recipe Cards, Single-Row Smart Filters & Quick Add',
          descTr: 'Bölge, kategori ve öncelik filtreleri tek satırda yalnızca seçili öğeleri gösterecek şekilde sadeleştirildi; yemek kartlarına kritik özet ve tek dokunuşla "Takvime Ekle" butonu eklendi.',
          descEn: 'Simplified multi-facet recipe filters into a clean single row showing only active selections, and refreshed recipe cards with key metrics plus a quick Add to Plan button.',
          icon: Icons.tune_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '🧺 Barkodsuz Pazar, Kasap & Ev Yapımı Toplu Kiler Girişi',
          titleEn: '🧺 Unbarcoded Market, Butcher & Homemade Batch Pantry Intake',
          descTr: 'Barkodsuz taze et, manav, balıkçı, aktar ve ev yapımı kışlık ürünleri 6 kanal ve doğal dil sepetiyle ("yarım kilo kıyma, 2 kg domates") saniyeler içinde kilere ekleyin.',
          descEn: 'Add unbarcoded butcher, produce, fish, and homemade staples in seconds via 6 dedicated source channels and batch natural-text parsing.',
          icon: Icons.storefront_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '👨‍🍳 Günlük Mutfak Asistanı, Öğün Yoklaması & İsraf Kurtarma',
          titleEn: '👨‍🍳 Daily Kitchen Assistant, Meal Check-Ins & Waste Rescue',
          descTr: 'Günü gelen tariflerde eksik habercisi, öğün saatinde "Pişirdim / Ertele" ve boş öğün tüketim yoklaması ile kiler stoklarınızı güncel tutun; bekleyen ürünleri israf önleyici tariflerle değerlendirin.',
          descEn: 'Get proactive missing-ingredient alerts, planned/unplanned meal pantry check-ins, and targeted waste-rescue recipes for expiring or stagnant pantry items.',
          icon: Icons.auto_awesome_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 13,
      versionName: '3.1.0',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '🗺️ Türkiye 7 Bölge Yöresel Yemek Kataloğu & Görselli Tarifler',
          titleEn: '🗺️ 7-Region Turkish Cuisine Catalog & Visual Recipes',
          descTr: 'Marmara\'dan Güneydoğu\'ya 7 bölgemize göre ayrılmış 84 temiz içerikli tarif; stüdyo yemek görselleri, yöre bilgisi, gramaj ve adım adım yapılışıyla eklendi.',
          descEn: 'Explore 84 clean-label Turkish recipes categorized across all 7 geographical regions with dish imagery, origin cities, portion weights, and detailed steps.',
          icon: Icons.restaurant_menu_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '🍲 Kiler Uyumlu Yöresel Haftalık Menü & Porsiyon Ölçekleme',
          titleEn: '🍲 Pantry-Synced Regional Meal Plan & Portion Scaling',
          descTr: '7 Bölge Yöresel Sofra planlayıcı ile haftalık menünüzü kilerinizdeki malzemelerle kurun; porsiyon arttıkça kalori, gramaj, makro ve ölçüleri canlı ölçekleyin.',
          descEn: 'Plan weekly menus with the 7-Region Anatolian Tour preset synced to your pantry while scaling calories, portion grams, macros, and ingredients live.',
          icon: Icons.calendar_month_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: '✨ Yeni Modern Kilerce Amblemi (Menü, Yemek & Sağlık)',
          titleEn: '✨ New Modern Kilerce Emblem (Menu, Meal & Health)',
          descTr: 'Kilerce\'nin yemek planlama, Anadolu mutfağı ve temiz içerikli sağlıklı yaşam vizyonunu yansıtan yepyeni uygulama ikonu ve marka amblemi yayında.',
          descEn: 'Updated Kilerce app icon and emblem highlighting menu planning, warm home-cooked meals, and natural health.',
          icon: Icons.auto_awesome_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 12,
      versionName: '3.0.0',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '🥗 Kilerce: Barkod, Dolap & Tarif Dönüşümü',
          titleEn: '🥗 Kilerce: Barcode, Pantry & Recipe Assistant',
          descTr: 'Uygulamamız artık Kilerce! Barkod okutarak, Hızlı Mutfak Çipleriyle veya Market Fişi fotoğrafı (OCR) çekerek aldığınız ürünleri Buzdolabı, Kiler ve Dondurucunuza kaydedin.',
          descEn: 'Welcome to Kilerce! Add groceries to your Fridge, Pantry, and Freezer via barcode scanning, Quick Kitchen Chips, or Receipt OCR.',
          icon: Icons.kitchen_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '👨‍🍳 3 Katmanlı Akıllı Şef: Evdeki Malzemelerle Ne Pişirsem?',
          titleEn: '👨‍🍳 3-Tier Smart Chef: Recipes from Your Pantry',
          descTr: 'Dolabınızdaki malzemelerle %100 eşleşen yemekleri, tazeliği bitmek üzere olan ürünleri kurtaran tarifleri ve yemeğin toplam Sağlık Skorunu anında görün.',
          descEn: 'Discover recipes matching 100% of your pantry items, prioritize expiring ingredients to prevent food waste, and view each meal\'s Health Score.',
          icon: Icons.restaurant_menu_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '🛒 Akıllı Alışveriş Listesi & Tek Tıkla Kilere Aktarım',
          titleEn: '🛒 Smart Shopping List & One-Tap Pantry Transfer',
          descTr: 'Pişirdiğiniz yemeklerin malzemeleri stoktan düşer, biten veya tarif için eksik olan ürünler Alışveriş Listenize eklenir ve alındığında tek dokunuşla kilere geçer.',
          descEn: 'Cooked recipes automatically update your stock, while finished or missing ingredients move to your Smart Shopping List and back to your pantry with one tap.',
          icon: Icons.shopping_cart_checkout_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 11,
      versionName: '2.0.0',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '⚔️ Bio-Guardians RPG & 3D Pixar Düello Arenası',
          titleEn: '⚔️ Bio-Guardians RPG & 3D Pixar Duel Arena',
          descTr: 'Barkodu taranan ürünlerdeki katkı maddeleri, emülgatörler ve yasaklı içerikler artık 3D Toksik Boss\'a dönüşüyor! Kendi 3D Pixar Muhafızlarınla düelloya gir.',
          descEn: 'Additives, emulsifiers, and restricted ingredients in scanned barcodes now spawn 3D Toxic Bosses! Battle them with your 3D Pixar Bio-Guardians.',
          icon: Icons.sports_mma_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '🧬 3D Pixar Animoji Stüdyosu & Kişisel OrganicScore',
          titleEn: '🧬 3D Pixar Animoji Studio & Personal OrganicScore',
          descTr: 'Taranan ürünlerde "Aldım / Rafa Bıraktım" seçimiyle kendi Yaşayan Kişisel OrganicScore\'unu yükselt ve Boy/Kilo verine göre şekillenen 3D karakterini özelleştir.',
          descEn: 'Boost your Living Personal OrganicScore with "Bought / Left on Shelf" feedback and customize your 3D Pixar avatar synced with your height and weight.',
          icon: Icons.face_retouching_natural_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '🏃‍♂️ Adımsayar, Detoks Görevleri & Akıllı Saat Köprüsü',
          titleEn: '🏃‍♂️ Step Counter, Detox Quests & Smartwatch Bridge',
          descTr: 'Health Connect, Apple Watch ve cihaz adımsayarınla attığın her 1.000 adımı Biyo-Enerjiye dönüştür ve Detoks görevlerini tamamla!',
          descEn: 'Convert every 1,000 steps into Bio-Energy via Health Connect, Apple Watch, and device pedometer to complete metabolic Detox Quests!',
          icon: Icons.directions_walk_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 10,
      versionName: '1.0.5',
      releaseDateTr: 'October 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Otonom yiletirme: lgili grev mimari stan',
          titleEn: 'Autonomous Improvement: Task verified an',
          descTr: 'Otonom yiletirme: lgili grev mimari standartlara uygun olarak tamamland ve doruland.',
          descEn: 'Autonomous Improvement: Task verified and implemented adhering to architecture standards.',
          icon: Icons.auto_awesome_rounded,
        ),
      ],
    ),

    ChangelogRelease(
      versionCode: 9,
      versionName: '1.0.4',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Otonom Fabrika Entegrasyonu & Sürüm Notları',
          titleEn: 'Autonomous Factory Integration & What\'s New',
          descTr: 'Akarworks otonom yazılım fabrikası entegrasyonu tamamlandı. Artık her güncellemede yenilikler anında telefonunuzda!',
          descEn: 'Akarworks autonomous software factory integration completed. Release notes now appear automatically on update!',
          icon: Icons.auto_awesome_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Taklit & Tağşiş Listesi Doğrulaması',
          titleEn: 'Food Authenticity & Adulteration Checks',
          descTr: 'Bakanlık taklit ve tağşiş veri setleri doğrulamaları optimize edildi, arama hızı artırıldı.',
          descEn: 'Ministry adulteration datasets and brand matching algorithms have been optimized.',
          icon: Icons.verified_user_rounded,
        ),
      ],
    ),
  ];

  /// Uygulama ilk açıldığında sürüm kontrolü yapar ve gerekiyorsa pop-up gösterir
  static Future<void> checkAndShowOnStartup(BuildContext context) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final lastSeen = prefs.getInt(_prefKeyLastSeenVersionCode) ?? 0;

      if (currentVersionCode > lastSeen) {
        if (!context.mounted) return;
        await showChangelogModal(context, release: releases.first);
        await prefs.setInt(_prefKeyLastSeenVersionCode, currentVersionCode);
      }
    } catch (e) {
      debugPrint('[ChangelogService] Kontrol hatası: $e');
    }
  }

  /// Ayarlar veya Profil ekranından geçmiş sürümleri görüntüleme modalı
  static Future<void> showHistory(BuildContext context) async {
    await showChangelogModal(context, release: releases.first, isHistory: true);
  }

  /// Sürüm notları BottomSheet penceresi
  static Future<void> showChangelogModal(
    BuildContext context, {
    required ChangelogRelease release,
    bool isHistory = false,
  }) async {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final locale = Localizations.localeOf(context).languageCode;

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF1E1E2E) : Colors.white,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.3),
                blurRadius: 20,
                offset: const Offset(0, -4),
              ),
            ],
          ),
          padding: EdgeInsets.only(
            top: 16,
            left: 20,
            right: 20,
            bottom: MediaQuery.of(ctx).padding.bottom + 20,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(
                child: Container(
                  width: 48,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.withValues(alpha: 0.4),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: const Color(0xFF4CAF50).withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: const Icon(
                      Icons.new_releases_rounded,
                      color: Color(0xFF4CAF50),
                      size: 26,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          locale == 'tr' ? 'Neler Yeni?' : 'What\'s New?',
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        Text(
                          'v${release.versionName} (${release.getReleaseDate(locale)})',
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white60 : Colors.black54,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Flexible(
                child: SingleChildScrollView(
                  physics: const BouncingScrollPhysics(),
                  child: Column(
                    children: release.items.map((item) {
                      Color badgeColor;
                      String badgeText;
                      switch (item.type) {
                        case ChangelogType.newFeature:
                          badgeColor = const Color(0xFF4CAF50);
                          badgeText = locale == 'tr' ? 'YENİ' : 'NEW';
                          break;
                        case ChangelogType.improvement:
                          badgeColor = const Color(0xFF2196F3);
                          badgeText = locale == 'tr' ? 'GELİŞTİRME' : 'IMPROVE';
                          break;
                        case ChangelogType.bugFix:
                          badgeColor = const Color(0xFFFF9800);
                          badgeText = locale == 'tr' ? 'DÜZELTME' : 'FIX';
                          break;
                      }

                      return Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: isDark ? const Color(0xFF27273A) : const Color(0xFFF7F9FA),
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: isDark ? Colors.white10 : Colors.black.withValues(alpha: 0.05),
                          ),
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: badgeColor.withValues(alpha: 0.12),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(item.icon, color: badgeColor, size: 20),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                        decoration: BoxDecoration(
                                          color: badgeColor,
                                          borderRadius: BorderRadius.circular(6),
                                        ),
                                        child: Text(
                                          badgeText,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9,
                                            fontWeight: FontWeight.bold,
                                            letterSpacing: 0.5,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          item.getTitle(locale),
                                          style: TextStyle(
                                            fontSize: 14,
                                            fontWeight: FontWeight.w600,
                                            color: isDark ? Colors.white : Colors.black87,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    item.getDescription(locale),
                                    style: TextStyle(
                                      fontSize: 12,
                                      height: 1.4,
                                      color: isDark ? Colors.white70 : Colors.black54,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ),
                      );
                    }).toList(),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () => Navigator.of(ctx).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CAF50),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                child: Text(
                  locale == 'tr' ? 'Anladım, Devam Et' : 'Got it, Continue',
                  style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
