import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'changelog_recent_releases.dart';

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
  static const int currentVersionCode = 72;
  static const String currentVersionName = '2.5.0';

  /// Sürüm geçmişi (En yeni sürüm en başta yer alır)
  static const List<ChangelogRelease> releases = [
    ...kRecentChangelogReleases,
    ChangelogRelease(
      versionCode: 71,
      versionName: '2.4.1',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Yenilenen Ana Sayfa, Hızlı Erişim Şeridi & Canlı Vakit Sayacı',
          titleEn: 'Refined Bento Home, Quick-Access Ribbon & Live Prayer Countdown',
          descTr: 'Profil kartı sadeleştirilip profil fotoğrafı büyütüldü; altına Telafi Görevleri, Kıble Bulucu, Günlük Hedefler, Tilâvet Secdesi, Ezan Ayarları, Hatim Duası, Fıkıh ve Ezber kısayol şeridi eklendi. Minimal 5 vakit namaz kartı üstüne sonraki vakte kalan süreyi gösteren canlı sayaç yerleştirildi; zikir/seri kartları kompaktlaştırıldı ve trend grafiğinin yan boşlukları daraltıldı.',
          descEn: 'Simplified the profile header with a larger avatar and added a horizontal quick-access ribbon for Make-up Tasks, Qibla Finder, Daily Goals, Sajdah Tilawah, Adhan Alerts, Khatam Dua, Fiqh, and Hifz. Added a live next-prayer countdown strip above the minimal 5-prayer card, compacted dhikr/streak cards, and widened the 7-day trend chart.',
          icon: Icons.dashboard_customize_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Donanım Destekli Yerel 3B Kıble Pusulası & GPS Köprüsü',
          titleEn: 'Hardware-Backed Native 3D Qibla Compass & GPS Bridge',
          descTr: 'Android ve iOS için doğrudan donanım sensörleri (rotasyon vektörü/manyetometre) ve konum köprüsüyle çalışan yerel kıble sensör motoru eklendi; daha kararlı, düşük gecikmeli ve titreşimsiz Kâbe yönlendirmesi sağlandı.',
          descEn: 'Added native hardware sensor and GPS bridges for Android and iOS to power the 3D Qibla Finder with lower latency, tighter heading stability, and smoother calibration.',
          icon: Icons.explore_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Akıllı Bildirim & Ana Ekran Widget Derin Yönlendirmesi',
          titleEn: 'Smart Notification & Home Widget Deep Routing',
          descTr: 'Namaz vakti, 32 Farz, Feraciye/Salâ fazileti, Kur’ân, zikir ve kaza bildirimlerine veya ana ekran widget’larına dokunulduğunda ilgili ekran ve detay alt sayfası doğrudan açılacak şekilde derin bağlantı yönlendirmesi yenilendi.',
          descEn: 'Upgraded deep routing from local notifications and home widgets so tapping prayer, 32 Farz, Feraciye/Sala, Quran, dhikr, or qada alerts opens the exact target screen and detail sheet.',
          icon: Icons.notifications_active_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 70,
      versionName: '2.4.0',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '3B Kıble Bulucu & İftitah Tekbiri Deneyimi',
          titleEn: '3D Qibla Finder & Opening Takbir Experience',
          descTr: 'Eğim düzeltmeli pusula ve küresel WMM manyetik sapma düzeltmesiyle gerçek Kâbe yönünü hassas biçimde bulun. Anıtsal 3B Kâbe külliyesi, seccade sahnesi (Erkek Figür, Kadın Figür, Sadece Seccade modları), 3 adımlı görsel rehber, sıfır kayma hizalama kilidi, gündüz güneşle doğrulama, manyetik parazit kalibrasyon uyarısı ve isteğe bağlı sesli İftitah Tekbiri eklendi.',
          descEn: 'Find the true direction of the Kaaba with a tilt-compensated compass and global WMM magnetic declination. Features a monumental 3D Kaaba sanctuary and prayer rug scene (Male, Female, or Rug-Only modes), a 3-step visual guide, zero-drift alignment lock, daytime solar verification, magnetic interference calibration alerts, and optional spoken Opening Takbir.',
          icon: Icons.explore_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Katlanabilir Telefon & Geniş Ekran (Çift Panel / Rahle) Desteği',
          titleEn: 'Foldable & Large-Screen Adaptive Support (Two-Pane / Rahle)',
          descTr: 'Android katlanabilir cihazlarda menteşe algılamalı Kitap ve Masaüstü düzenleri, iPad ve geniş ekranlarda uyarlanabilir çift panel ve yan gezinme rayı ile Rahle çift sayfa Mushaf okuma deneyimi sunuldu; ana ekranlar her pencere boyutuna taşmasız uyum sağlar.',
          descEn: 'Added hinge-aware Book and Tabletop layouts for Android foldables, adaptive two-pane layouts and side NavigationRail on iPad and large screens, plus Rahle dual-page open-book Mushaf reading across core screens.',
          icon: Icons.devices_fold_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Zikirce TV Ekran Yansıtma & Mukabele Ses-Ok Senkronizasyonu',
          titleEn: 'Zikirce TV Casting & Mukabele Audio-Pointer Sync',
          descTr: 'Zikirce TV modunda tek dokunuşla AirPlay/HDMI (iOS) ve Smart View/Miracast/Cast (Android) ekran yansıtma ve canlı bağlantı durumu eklendi; kablosuz veya kablolu TV gecikmeleri için ayarlanabilir (-600 ms ile +300 ms) ses-işaretçi senkron ofseti sunuldu.',
          descEn: 'Added one-tap AirPlay/HDMI (iOS) and Smart View/Miracast/Cast (Android) screen mirroring with live status in Zikirce TV mode, plus configurable (-600 ms to +300 ms) audio-to-pointer sync compensation.',
          icon: Icons.cast_connected_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Tilâvet Secdesi Hatırlatıcısı, Kelime Takibi & Kararlılık Düzeltmeleri',
          titleEn: 'Sajdah al-Tilawah Reminders, Word Tracking & Stability Fixes',
          descTr: 'Tilâvet Secdesi borcu ve yüzen hatırlatıcı şeritleri daha geniş dokunma alanıyla (44×44) yenilendi; uzun âyetlerde kelime takipli otomatik kaydırma iyileştirildi; Günlük Hedefler sandığı, Altın-Elmas takası ve seri kurtarma pencerelerindeki kararlılık sorunları giderildi.',
          descEn: 'Redesigned Sajdah al-Tilawah debt and floating reminder banners with 44x44 touch targets, improved word-tracked auto-scrolling on long verses, and fixed dialog context stability in Daily Goals, Gold-Diamond Exchange, and Streak Recovery sheets.',
          icon: Icons.auto_awesome_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 69,
      versionName: '2.3.1',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'TV Modundan Çıkış & Telefon Ekranı Düzeltmesi (iOS & Android)',
          titleEn: 'TV Mode Exit & Phone Layout Fix (iOS & Android)',
          descTr: 'iOS ve Android telefonlarda TV Modu açıldığında kapatılamaması hatası giderildi. Zikirce TV üst çubuğuna tek dokunuşla çalışan «TV Modundan Çık» butonu, Android geri tuşu ile çıkış desteği, telefon ekranlarına tam uyumlu taşmasız düzen ve çıkışta otomatik dikey ekran dönüşü eklendi.',
          descEn: 'Fixed an issue where TV Mode could not be turned off on iOS and Android phones. Added a one-tap "Exit TV Mode" button in the Zikirce TV top bar, Android back-button exit support, overflow-free responsive phone layout, and automatic portrait orientation restoration.',
          icon: Icons.tv_off_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Minimal Bento Ana Sayfa & Detaylı İstatistikler',
          titleEn: 'Minimal Bento Home & Detailed Statistics',
          descTr: 'Açılış ekranı sade Bento kartlarıyla (Günlük Zikir halkası, 7 günlük seri ritmi, tek dokunuşla 5 vakit namaz kapsülleri) yenilendi; tüm grafik, ısı haritası ve rozetler ayrı Detaylı İstatistikler ekranına taşındı. Ayarlar > Ekran altına doğrudan Zikirmatik ile açılış seçeneği eklendi.',
          descEn: 'Redesigned the home screen with calm Bento cards (Daily Dhikr ring, 7-day streak rhythm, one-tap 5 daily prayer capsules) and moved charts, heatmap, and badges to a dedicated Detailed Statistics screen, plus an optional start-on-dhikr setting.',
          icon: Icons.home_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Kelime Takipli Mushaf Kaydırma & Diyanet İlmihali Genişlemesi',
          titleEn: 'Word-Tracked Mushaf Scrolling & Catechism Expansion',
          descTr: 'Mushaf, Mukabele Hatim ve Ezber ekranlarında senkronize Arapça kelime takibi ve akıcı satır kaydırma iyileştirildi; İrfan Meydanı’na Diyanet İslam İlmihali soruları eklendi.',
          descEn: 'Improved synchronized Arabic word highlighting and smooth auto-scrolling across Mushaf, Mukabele Khatm, and Memorization screens, and expanded Arena of Wisdom with new Catechism questions.',
          icon: Icons.menu_book_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 68,
      versionName: '2.3.0',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'İrfan Meydanı, 32 Farz Kütüphanesi & SM-2 Hafıza Tekrarı',
          titleEn: 'Arena of Wisdom, 32 Farz Library & SM-2 Spaced Review',
          descTr: 'Alt menüye eklenen yeni İrfan sekmesiyle Günün 5 İrfan Sorusu, 228+ sahih kaynaklı sorudan oluşan İlim Halkaları (Kur’ân, Siyer, 32 Farz & İlmihal, Esmâ & Dua, Külliyat), SM-2 Aralıklı Hafıza Tekrarı, Külliyat okuma tavsiyeleri, doğrudan ilgili zikri çekme bağlantıları ve 5 yeni İrfan rozeti sunuldu.',
          descEn: 'Added the new Wisdom tab featuring the Daily 5 Wisdom Quiz, Circles of Knowledge with 228+ verified questions across Quran, Seerah, 32 Farz & Catechism, Asma & Dua, and Islamic Library, SM-2 Spaced Review, reading recommendations, linked dhikr practice, and 5 new Wisdom badges.',
          icon: Icons.psychology_alt_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Zikir Vakur Kart Karuseli & Hızlı Seçim Çekmecesi',
          titleEn: 'Dhikr Vakur Card Carousel & Quick Selection Sheet',
          descTr: 'Zikirmatik ekranından tek dokunuşla açılan yeni Vakur Kart Karuseli seçim çekmecesi, özel zikir oluşturma, fiziksel tesbih/yüzük sayacı adedi içe aktarma ve Feraciye Duası tashihi tamamlandı.',
          descEn: 'Redesigned one-tap Dhikr Selection Sheet with Vakur Cards, custom litany creation, physical prayer bead count import, and Feraciye Prayer text refinements.',
          icon: Icons.view_carousel_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Çift Sayfa Mushaf Düzeni, Mukabele Hatim & Zikirce TV Hub',
          titleEn: 'Dual-Page Mushaf Spread, Mukabele Khatm & Zikirce TV Hub',
          descTr: 'Geniş ekran çift sayfa Mushaf mizanpajı, Mukabele Hatim akışı ve Zikirce TV Hub performans ve arayüz iyileştirmeleri yapıldı.',
          descEn: 'Enhanced wide-screen dual-page Mushaf spread layout, Mukabele Khatm flow, and Zikirce TV Hub visual and performance polish.',
          icon: Icons.auto_stories_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 67,
      versionName: '2.2.1',
      releaseDateTr: 'Kasım 2026',
      releaseDateEn: 'November 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Bildirim Ayarları Sadeleştirmesi & Feraciye / Salâ Tercih Kaydı',
          titleEn: 'Streamlined Notification Settings & Feraciye / Sala Preference Persistence',
          descTr: 'Ayarlar ve Namaz Vakti Bildirimleri ekranları daha sade ve dengeli bir tasarıma kavuşturuldu. Feraciye Duası ve Perşembe/Cuma Salâsı bildirimleri varsayılan olarak kapalı hale getirildi; açma/kapama ve saat tercihleriniz kalıcı olarak kaydedilir.',
          descEn: 'Redesigned Settings and Prayer Notification screens for a cleaner, balanced layout. Feraciye Prayer and Thursday/Friday Sala notifications now default to off, and your custom toggle and timing preferences are reliably persisted.',
          icon: Icons.notifications_active_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Feraciye, Salâ ve Ayar Önizlemelerinde Mushaf Hattı & Lafzatullah Vurgusu',
          titleEn: 'Mushaf Calligraphy & Divine Name Highlighting in Feraciye, Sala & Previews',
          descTr: 'Feraciye Duası, Perşembe/Cuma Salâsı ve Ayarlar önizleme kartlarındaki Arapça metinler; seçili Kur’ân hattı, kırmızı Lafzatullah/Rab lafzı vurgusu ve Selçuklu durak gülleriyle Mushaf okuma sayfası kalitesinde gösterilir.',
          descEn: 'Arabic texts in the Feraciye Prayer, Thursday/Friday Sala, and Settings preview cards now render with your active Quranic calligraphy font, ruby-red Divine Name highlights, and Seljuk rosette stop markers.',
          icon: Icons.auto_awesome_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '40 Eserlik Külliyat, 16 Cep Risalesi & 84.141 Maddelik Risale-i Nur Lügati',
          titleEn: '40-Volume Library, 16 Pocket Risales & 84,141-Entry Risale-i Nur Dictionary',
          descTr: 'Külliyat rafına 16 müstakil Risale-i Nur Küçük Eseri ve 84.141 maddelik Risale-i Nur Büyük Lügati eklendi. Osmanlıca kelime ve kalıp tamlamalar tema uyumlu kök renklendirmesiyle vurgulanır; dokunulduğunda anında lügat mânâsı açılır.',
          descEn: 'Added 16 standalone Pocket Risale works and the 84,141-entry Risale-i Nur Dictionary with theme-adaptive root coloring and instant tap-to-view definitions.',
          icon: Icons.menu_book_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 66,
      versionName: '2.2.0',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '40 Eserlik Külliyat, 16 Cep Risalesi & 84.141 Maddelik Risale-i Nur Lügati',
          titleEn: '40-Volume Library, 16 Pocket Risales & 84,141-Entry Risale-i Nur Dictionary',
          descTr: 'Külliyat rafına 16 müstakil Risale-i Nur Küçük Eseri ve 84.141 maddelik Risale-i Nur Büyük Lügati eklendi. Eserleri okurken Osmanlıca kelime ve kalıp tamlamalar tema uyumlu kehribar/bakır kök renklendirmesiyle vurgulanır, dokunulduğunda anında lügat mânâsı açılır ve Arapça metinler Kur’ân hattıyla (Allah ve Rab lafızları kırmızı) gösterilir.',
          descEn: 'Added 16 standalone Pocket Risale works and the 84,141-entry Risale-i Nur Dictionary. Ottoman words and compound phrases are highlighted with theme-adaptive root coloring for instant tap-to-view definitions, and all embedded Arabic texts render in authentic Quranic calligraphy with ruby-red Divine Name highlights.',
          icon: Icons.menu_book_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Hassas Ses-Kelime Senkronizasyonu, Kayan Kırmızı Ok Takibi & Besmele',
          titleEn: 'Precision Audio-Word Sync, Sliding Red Arrow Tracking & Basmala Start',
          descTr: 'Mukabele, Kelime Takipli Dinleme Talimi ve Mushaf ses oynatıcısında tekil âyet kaynak mimarisi ve güncellenen zaman damgası veritabanı ile 6.236 âyette sıfır gecikmeli ses-kelime uyumu, kelimenin altında sağdan sola akıcı kayan kırmızı "Ok ile Takip" işaretçisi ve Besmele-i Şerîf ile başlama özelliği sunuldu.',
          descEn: 'Achieved zero-drift audio-to-word synchronization across all 6,236 verses with single-track per-verse playback, smooth right-to-left sliding red Arrow Pointer tracking, and Basmala recitation at session start.',
          icon: Icons.graphic_eq_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Külliyat Ana Ekran / Kilit Ekranı Widget’ı & Dinamik Âyet/Hadis Paylaşım Stüdyosu',
          titleEn: 'Library Home / Lock Screen Widgets & Dynamic Verse/Hadith Sharing Studio',
          descTr: 'Son okunan eseri, ilerleme yüzdesini ve tek dokunuşla kaldığınız sayfadan devam etme özelliğini sunan Külliyat Widget’ı; paylaşım kartlarında 60+ âyet/hadis seçici, sayfa içi Tilâvet Secdesi rozetleri ve vakti girmeyen namaz koruması eklendi.',
          descEn: 'Added Home and Lock Screen Library Widgets with one-tap resume reading, a 60+ dynamic Verse/Hadith picker for share cards, in-page Sajdah al-Tilawah badges across all Quran modes, and a prayer time guard.',
          icon: Icons.widgets_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 65,
      versionName: '2.1.10',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'iOS Paylaşım Kartı & Görsel Paylaşım Düzeltmesi',
          titleEn: 'iOS Share Card & Image Sharing Fix',
          descTr: 'iOS cihazlarda zikir, seri, namaz ve ibadet karnesi paylaşım kartlarını görsel veya metin olarak paylaşırken oluşan paylaşım penceresi (sharePositionOrigin) hatası kalıcı olarak giderildi.',
          descEn: 'Resolved an issue on iOS devices where sharing dhikr, streak, prayer, and worship summary cards as images or text could fail to open the system share sheet (sharePositionOrigin).',
          icon: Icons.ios_share_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Bulut Senkronizasyonu & Yedek Paylaşım Kararlılığı',
          titleEn: 'Cloud Sync & Backup Export Stability',
          descTr: 'Google Drive bulut senkronizasyonu izin geri dönüşü ve yerel yedek dosyası dışa aktarım adımları güçlendirildi.',
          descEn: 'Enhanced Google Drive cloud sync permission fallback and local backup file export reliability.',
          icon: Icons.cloud_done_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 64,
      versionName: '2.1.9',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Matbû Kur’ân-ı Kerîm Hatim Duası & Mushaf Sahife Görünümü',
          titleEn: 'Printed Mushaf Khatm Prayer & Illuminated Page Layout',
          descTr: 'Mushafların sonunda yer alan tam metin Hatim ve Bağışlama Duası (Duâü Hatmi’l-Kur’âni’l-Azîm), varsayılan Matbû Arapça sahife görünümü, Kur’ân okuma hattı, Lafzatullah vurgusu ve Selçuklu durak gülleriyle eklendi.',
          descEn: 'Added the complete traditional Khatm al-Quran Prayer with default Printed Mushaf Arabic layout, authentic Quranic calligraphy, Divine Name highlighting, and Seljuk rosette verse markers.',
          icon: Icons.menu_book_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '4 Modlu Kur’ân Okuma, 7 Meâl Kıyaslama & 5 Klasik Tefsir',
          titleEn: '4-Mode Quran Reader, 7 Translations & 5 Classical Tafseers',
          descTr: 'Mushaf, Âyet+Meâl, Akıcı Kitap Meâli ve Sayfa İçi Tefsir modları; 7 Türkçe meâl karşılaştırması ve Kur’ân Yolu, Beyzâvî, Mâtürîdî, Keşşâf ve Râzî tam metin tefsir kütüphanesi entegre edildi.',
          descEn: 'Introduced 4 reading modes (Mushaf, Verse+Translation, Flowing Book, In-Page Tafseer), 7 comparative Turkish translations, and 5 full-text classical Tafseer works.',
          icon: Icons.auto_stories_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: '23 Eserlik İslami Külliyat & Ok ile Kelime Takibi',
          titleEn: '23-Volume Islamic Library & Arrow Word Tracking',
          descTr: 'Kütüb-i Sitte, Riyâzü’s-Sâlihîn ve Risale-i Nur Külliyatı tek raflı Külliyat kütüphanesine eklendi; sesli tilâvette "Ok ile Takip" işaretçisi ve 6.236 âyetlik hassas akustik senkronizasyon sunuldu.',
          descEn: 'Added a 23-volume Islamic Library (Kutub al-Sittah, Riyad as-Salihin, Risale-i Nur) and introduced the "Arrow Pointer" word-tracking mode with acoustic sync across all 6,236 verses.',
          icon: Icons.collections_bookmark_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'İnteraktif Kullanım Kılavuzu & 146 Zikir Sahih Hadis Kaynakları',
          titleEn: 'Interactive User Guide & Authentic Hadith References',
          descTr: 'Ayarlar’a anlık aramalı kapsamlı Kullanım Kılavuzu eklendi; 99 Esmâü’l-Hüsnâ ve tüm zikirler Kütüb-i Sitte sahih hadis kaynaklarıyla zenginleştirildi.',
          descEn: 'Added an interactive searchable User Guide in Settings and enriched all 146 default dhikrs and 99 Names of Allah with authentic Hadith citations.',
          icon: Icons.help_center_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 63,
      versionName: '2.1.8',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Manevi Paylaşım Stüdyosu & Ayet-Hadis Kartları',
          titleEn: 'Spiritual Sharing Studio & Verse-Hadith Cards',
          descTr: 'Zikir, seri (streak) ve hızlı istatistik kartlarına zengin ayet ve hadis-i şerif entegrasyonu, İslami özel gün & Cuma tebrik rozetleri ve Selçuklu yaldız detayları eklendi.',
          descEn: 'Dynamic Quran verses, Hadiths, Islamic special day/Friday greeting badges, and refined Seljuk golden geometry added to dhikr, streak, and statistics share cards.',
          icon: Icons.share_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Hedef Tamamlama & Paylaşım Bildirimi',
          titleEn: 'Goal Completion & Sharing Celebration',
          descTr: 'Namaz, Kur\'an, zikir ve ezber hedeflerine ulaşıldığında doğrudan manevi tebrik kartı oluşturma ve Ayarlar\'dan yönetilebilir paylaşım hatırlatıcısı sunuldu.',
          descEn: 'Celebration prompts and instant sharing card studio upon completing prayer, Quran, dhikr, or memorization goals, with toggleable settings.',
          icon: Icons.emoji_events_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'iOS Kilit Ekranı (Lock Screen) Araçları İyileştirmeleri',
          titleEn: 'iOS Lock Screen Widget Optimizations',
          descTr: 'Namaz vakti sayacı, zikir zinciri ve hicri takvim kilit ekranı araçlarının senkronizasyon hassasiyeti ve görsel uyumu artırıldı.',
          descEn: 'Enhanced synchronization precision and visual alignment for Prayer Times, Dhikr streak, and Hijri Calendar Lock Screen widgets.',
          icon: Icons.lock_clock_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 62,
      versionName: '2.1.7',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'iOS Kilit Ekranı (Lock Screen) Araçları Desteği',
          titleEn: 'iOS Lock Screen Widgets Support',
          descTr: 'Namaz vakitleri, sıradaki vakit geri sayımı, günlük zikir sayısı, zikir zinciri (seri), manevi kalp ve hicri takvim kilit ekranına eklenebilir araçlar (dairesel, dikdörtgen ve satır içi) olarak entegre edildi.',
          descEn: 'Prayer times, live countdowns, daily dhikr counters, streak chains, spiritual heart metrics, and Hijri calendar are now available as native iOS Lock Screen widgets (circular, rectangular, and inline).',
          icon: Icons.lock_clock_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 61,
      versionName: '2.1.6',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'iOS Arka Planda Kesintisiz Kur\'an & Talim Dinleme',
          titleEn: 'Seamless iOS Background Quran & Talim Playback',
          descTr: 'Kelime Takipli Dinleme Talimi, Mukabele ve Mushaf ekranlarında uygulama arka plana alındığında veya ekran kapatıldığında (kilit ekranında) ayetler arası kesintisiz geçiş ve tilavet devamlılığı sağlandı.',
          descEn: 'Continuous gapless verse-to-verse recitation in Word-by-Word Talim, Mukabele, and Mushaf when the app is in the background or the screen is locked.',
          icon: Icons.headphones_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'iOS Kilit Ekranı, Denetim Merkezi & Dynamic Island Medya Kontrolleri',
          titleEn: 'iOS Lock Screen, Control Center & Dynamic Island Media Controls',
          descTr: 'Okunan sûre ve âyet bilgisi ile oynat/duraklat ve önceki/sonraki âyet geçiş kontrolleri iOS Kilit Ekranı ve Dynamic Island\'a entegre edildi.',
          descEn: 'Integrated active Surah & Ayah metadata and play/pause/skip controls directly into iOS Lock Screen, Control Center, and Dynamic Island.',
          icon: Icons.queue_music_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'App Store Gizlilik Manifestosu & İzin Uyumluluğu',
          titleEn: 'App Store Privacy Manifest & Permission Compliance',
          descTr: 'iOS PrivacyInfo.xcprivacy manifestosu, arka plan çalışma modları ve uygulama içi gizlilik açıklamaları Apple standartlarına tam uyumlu hale getirildi.',
          descEn: 'Added native iOS PrivacyInfo.xcprivacy manifest and aligned background capability declarations with Apple App Store guidelines.',
          icon: Icons.verified_user_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 60,
      versionName: '2.1.5',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'iOS WidgetKit Selçuklu Analog Saati & Kilit Ekranı',
          titleEn: 'iOS WidgetKit Seljuk Analog Clock & Lock Screen',
          descTr: 'iOS Ana Ekran ve Kilit Ekranı için 8 köşeli Selçuklu motifli estetik analog namaz saati ve zenginleştirilmiş vakit takip widget\'ları eklendi.',
          descEn: 'Introduced an exquisite 8-pointed Seljuk star analog prayer clock and enriched prayer widgets for iOS Home Screen & Lock Screen.',
          icon: Icons.access_time_filled_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Canlı Vakit Dilimli Analog Saat Kadranı',
          titleEn: 'Live Sector-Highlighted Analog Clock Dial',
          descTr: 'Uygulama içi vakit kartlarına dinamik akrep/yelkovan ve namaz vakit dilimlerini görselleştiren zarif Selçuklu analog saat kadranı entegre edildi.',
          descEn: 'Integrated an elegant Seljuk analog clock dial with real-time hands and dynamic prayer sector highlights in daily prayer cards.',
          icon: Icons.watch_later_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Zarif Açılış Ekranı & Tema Uyumu',
          titleEn: 'Refined Native Splash & Theme Cohesion',
          descTr: 'Açılış logosu ve native splash mimarisi baştan sona yenilenerek açık ve koyu temalara kusursuz uyum sağlandı.',
          descEn: 'Native splash architecture and brand identity updated for zero-flicker transitions and perfect dark/light harmony.',
          icon: Icons.palette_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'WidgetKit Arka Plan Senkronizasyonu & Kararlılık',
          titleEn: 'WidgetKit Background Sync & Performance Polish',
          descTr: 'App Group veri aktarım kanalı güçlendirildi; pil tüketimi optimize edilirken vakit ve seri güncellemeleri anlık hale getirildi.',
          descEn: 'Reinforced native App Group data bridge for near-instant prayer and streak widget synchronization with minimal battery impact.',
          icon: Icons.sync_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 59,
      versionName: '2.1.4',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Namaz Bildirimleri & Saat Dilimi Hassasiyeti',
          titleEn: 'Prayer Notifications & Timezone Precision',
          descTr: 'iOS için namaz vakit bildirimleri ve kaza takip ("Namazınızı Kıldınız mı? 🕌") soru hatırlatmalarının yerel saat dilimi çizelgelemesi güçlendirildi; tüm bildirimlerin tam vaktinde ulaşması sağlandı.',
          descEn: 'Enhanced local timezone scheduling for prayer entry notifications and missed prayer reminders on iOS, guaranteeing pinpoint accuracy across time zones.',
          icon: Icons.notifications_active_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Kelimeli Mushaf & Arapça Harf Bütünlüğü',
          titleEn: 'Word-by-Word Mushaf & Arabic Typography Precision',
          descTr: 'Kelimeli Mushaf, İnteraktif Talim ve Mukabele ekranlarında Arapça metin akışı, harf bitişikliği ve kelime odaklı ses takibi daha pürüzsüz ve hatasız hale getirildi.',
          descEn: 'Refined Arabic typography ligature continuity and word-by-word audio synchronicity across Mushaf reader, Interactive Talim, and Mukabele hatim screens.',
          icon: Icons.menu_book_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Kararlılık & Sistem İyileştirmeleri',
          titleEn: 'Stability & System Polish',
          descTr: 'App Store Connect ve TestFlight dağıtım altyapısı güncellendi, genel bellek yönetimi ve kullanıcı arayüzü akıcılığı artırıldı.',
          descEn: 'Updated App Store Connect and TestFlight delivery pipeline, along with general memory management and UI responsiveness enhancements.',
          icon: Icons.auto_awesome_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 58,
      versionName: '2.1.3',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Akıcı ve Hızlı Açılış Deneyimi',
          titleEn: 'Smoother & Faster Launch Experience',
          descTr: 'Uygulamanın açılış performansı baştan sona optimize edildi. Bekleme süreleri en aza indirilerek zikir ve ibadetlerinize çok daha hızlı ve akıcı şekilde ulaşmanız sağlandı.',
          descEn: 'App startup performance has been thoroughly optimized to minimize waiting time, welcoming you to your daily dhikrs and prayers faster and smoother than ever.',
          icon: Icons.flash_on_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Zarif Tema Uyumu',
          titleEn: 'Refined Theme Harmony',
          descTr: 'Açılış ekranı, cihazınızın açık ve koyu görünüm tercihlerine kusursuz uyum sağlayacak şekilde yenilendi.',
          descEn: 'The launch presentation now seamlessly harmonizes with your device light and dark appearance settings.',
          icon: Icons.palette_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Kararlılık ve Kullanım Kolaylığı',
          titleEn: 'Performance & Usability Polish',
          descTr: 'Zikir sayacı, Kur\'an okuma hedefleri ve namaz vakitleri genelinde kullanıcı deneyimini daha pürüzsüz hale getiren iyileştirmeler yapıldı.',
          descEn: 'Subtle usability refinements and stability enhancements across the dhikr counter, Quran reading goals, and prayer companion.',
          icon: Icons.auto_awesome_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 57,
      versionName: '2.1.2',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Namaz Bildirimleri & Ayarlar Konsolidasyonu',
          titleEn: 'Prayer Notifications & Settings Consolidation',
          descTr: 'Namaz vakit bildirim ayarları yenilendi! Ana aç/kapa şalteri ile tüm vakitler tek tıkla durdurulabilir; vakit bildirimleri, kaza hatırlatması ve ses tercihleri merkezi olarak yönetilir.',
          descEn: 'Prayer time notification settings have been unified! Easily toggle all reminders with a master switch, customize individual prayers, question reminders, and sound preferences centrally.',
          icon: Icons.notifications_active_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Android Namaz Vakit Widget\'ları & Canlı Senkronizasyon',
          titleEn: 'Android Prayer Widgets & Live Sync',
          descTr: 'Dijital, analog saat ve geri sayım widget\'ları arka plan alarm entegrasyonu ile daha hassas ve kesintisiz çalışacak şekilde optimize edildi.',
          descEn: 'Digital and analog prayer clock widgets and countdowns now operate with precision background alarm scheduling.',
          icon: Icons.widgets_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Kaza Takibi & Vakit Öncesi Soru Bildirimi',
          titleEn: 'Missed Prayer Tracking & Question Reminder',
          descTr: 'Vakit çıkmadan önce kaza takip hatırlatması ("Namazınızı Kıldınız mı?") ve arka plan çizelgeleme mimarisi güçlendirildi.',
          descEn: 'Pre-prayer expiry reminders and missed prayer tracking have been refined for deterministic notifications.',
          icon: Icons.mosque_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'Kararlılık & İzin Kontrol Rehberi',
          titleEn: 'Stability & System Permission Guidance',
          descTr: 'Xiaomi HyperOS ve Android 14 exact alarm izinleri için rehber bağlantısı eklendi, bildirim çizelgeleme döngüleri iyileştirildi.',
          descEn: 'Exact alarm permission checks for Xiaomi HyperOS / Android 14 integrated, and scheduling loops strengthened.',
          icon: Icons.verified_user_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 56,
      versionName: '2.1.1',
      releaseDateTr: 'Ekim 2026',
      releaseDateEn: 'October 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Sure Rozetleri & Kümülatif Okuma Takibi',
          titleEn: 'Surah Badges & Cumulative Reading Tracker',
          descTr: 'Mülk, Vâkıa, Yâsîn, Fetih, Rahmân, Kehf ve tüm özel sureleriniz için kümülatif okuma sayaçları aktif! Her okumanız rozet kartına anında işlenir ve 40 okumada kilit açılır.',
          descEn: 'Cumulative reading counters are now active for Mulk, Waqiah, Yasin, Al-Fath, Ar-Rahman, Al-Kahf and all custom surahs! Reads advance your badge progress towards 40 reads.',
          icon: Icons.military_tech_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Kelime Takipli Dinleme & Talim Entegrasyonu',
          titleEn: 'Word-by-Word Listening & Talim Integration',
          descTr: 'Kelime takipli dinlemede sureyi tamamladığınızda okuma kaydı ve rozet ilerlemesi otomatik olarak hesabınıza işlenir.',
          descEn: 'Completing a surah in Word-by-Word listening automatically logs your reading progress and contributes to badge achievements.',
          icon: Icons.headphones_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Mushaf Son Sayfa & Anında Rozet Teklifi',
          titleEn: 'Mushaf Completion & Instant Badge Creation',
          descTr: 'Mushafta bir surenin son sayfasına geldiğinizde tek dokunuşla sûreyi okundu işaretleyebilir; henüz rozeti yoksa tek tıkla özel rozet kartı oluşturabilirsiniz.',
          descEn: 'Easily mark surahs as completed on their final page in the Mushaf, or create a new custom badge card with a single tap.',
          icon: Icons.auto_stories_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'Oturum & Sayaç Senkronizasyon İyileştirmesi',
          titleEn: 'Session & Counter Synchronization Fix',
          descTr: 'Sure sayaçlarının oturumlar arasında eksiksiz ve bağımsız senkronize olması sağlandı, gün atlamalarında sayaç sıfırlanma sorunu giderildi.',
          descEn: 'Fixed surah reading counters across multi-user sessions and prevented reset of cumulative reading counts on missed days.',
          icon: Icons.sync_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 55,
      versionName: '2.1.0',
      releaseDateTr: 'Eylül 2026',
      releaseDateEn: 'September 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'iOS WidgetKit & Kilit Ekranı Desteği',
          titleEn: 'iOS WidgetKit & Lock Screen Support',
          descTr: 'Ezan Vakitleri ve Günün Serisi (Streak) widget\'ları artık Ana Ekranınızda ve Kilit Ekranınızda! Namaz vakitlerini ve zikir zincirinizi anlık takip edin.',
          descEn: 'Prayer Times and Daily Streak widgets are now available on your iOS Home Screen and Lock Screen with live updates.',
          icon: Icons.widgets_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Sistem Uyumlu Akıllı Renkler',
          titleEn: 'Adaptive System Theme Support',
          descTr: 'Widget\'lar cihazınızın açık ve koyu mod dinamiklerine göre otomatik olarak adapte olur.',
          descEn: 'Widgets adapt dynamically to light and dark system color modes.',
          icon: Icons.palette_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Arka Plan Senkronizasyon İyileştirmesi',
          titleEn: 'Background Sync Engine Upgrade',
          descTr: 'Vakit değişiklikleri ve zikir istatistikleri yerel App Group köprüsü ile anlık ve verimli senkronize edilir.',
          descEn: 'Prayer calculations and dhikr progress sync seamlessly via native App Groups.',
          icon: Icons.sync_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 54,
      versionName: '2.0.10',
      releaseDateTr: 'Eylül 2026',
      releaseDateEn: 'September 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Genişletilmiş Cihaz & Ekran Desteği',
          titleEn: 'Expanded Device & Screen Support',
          descTr: 'Jiroskop ve donanım gereksinimleri optimize edilerek binlerce yeni cihaz, tablet ve katlanabilir ekran için kusursuz uyum sağlandı.',
          descEn: 'Hardware requirements were optimized to ensure full compatibility across thousands of phones, tablets, and foldables.',
          icon: Icons.devices_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Akıllı Bulut Senkronizasyonu',
          titleEn: 'Smart Cloud Sync Engine',
          descTr: 'Zikir, hatim ve ayarlarınız cihazlar arasında otomatik ve akıllı veri uzlaştırma motoru ile güvenle senkronize edilir.',
          descEn: 'Seamlessly sync your dhikr, hatim, and settings across devices with automated reconciliation.',
          icon: Icons.cloud_sync_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Gizlilik ve İzin Hijyeni',
          titleEn: 'Privacy & Permission Hygiene',
          descTr: 'Gereksiz arka plan izinleri kaldırıldı, pil tüketimi ve sistem kaynak kullanımı minimize edildi.',
          descEn: 'Background permissions were streamlined to minimize battery drain and system footprint.',
          icon: Icons.security_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'Mushaf & Arayüz İyileştirmeleri',
          titleEn: 'Mushaf & UI Enhancements',
          descTr: 'Masaüstü ve geniş ekran navigasyonu ile Mushaf okuma deneyimi daha akıcı hale getirildi.',
          descEn: 'Refined Mushaf reading flow and navigation buttons on wide and desktop screens.',
          icon: Icons.menu_book_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 52,
      versionName: '2.0.9',
      releaseDateTr: 'Eylül 2026',
      releaseDateEn: 'September 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Android 15 & Google Play Optimizasyonu',
          titleEn: 'Android 15 & Google Play Optimization',
          descTr: 'Google Play en son kararlı güvenlik ve sistem politikalarına (Target SDK 35) tam uyum sağlandı.',
          descEn: 'Fully adapted to the latest Google Play security & platform standards (Target SDK 35).',
          icon: Icons.verified_user_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Hafifletilmiş ve Optimize İzinler',
          titleEn: 'Streamlined Permissions',
          descTr: 'Kullanılmayan sistem izinleri temizlendi. Uygulama artık daha az kaynak tüketiyor ve çok daha hızlı açılıyor.',
          descEn: 'Unused permissions were removed. The app consumes fewer background resources and launches faster.',
          icon: Icons.speed_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.bugFix,
          titleTr: 'Ezan & Bildirim Kararlılığı',
          titleEn: 'Prayer & Notification Stability',
          descTr: 'Arka plan vakit alarmları ve bildirim zamanlayıcıları cihaz kilitliyken dahi kusursuz çalışacak şekilde güçlendirildi.',
          descEn: 'Background prayer alarms and notification triggers were reinforced for seamless delivery while device is locked.',
          icon: Icons.notifications_active_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Yenilikler ve Sürüm Notları Ekranı',
          titleEn: 'What\'s New & Release Notes Screen',
          descTr: 'Zikirce güncellendiğinde nelerin değiştiğini artık ilk açılışta ve Ayarlar menüsünden dilediğiniz an inceleyebilirsiniz.',
          descEn: 'Discover what is new upon updating and review release history anytime in Settings.',
          icon: Icons.auto_awesome_rounded,
        ),
      ],
    ),
    ChangelogRelease(
      versionCode: 50,
      versionName: '2.0.7',
      releaseDateTr: 'Ağustos 2026',
      releaseDateEn: 'August 2026',
      items: [
        ChangelogItem(
          type: ChangelogType.newFeature,
          titleTr: 'Google Drive Bulut Yedekleme & Profil Senkronizasyonu',
          titleEn: 'Google Drive Cloud Backup & Profile Sync',
          descTr: 'Zikirlerinizi, hatimlerinizi ve ayarlarınızı güvenle Google Drive hesabınıza yedekleme ve birden çok profille senkronize etme imkanı.',
          descEn: 'Safely backup dhikr, hatim, and settings to your Google Drive account with seamless multi-profile synchronization.',
          icon: Icons.cloud_done_rounded,
        ),
        ChangelogItem(
          type: ChangelogType.improvement,
          titleTr: 'Widget Performans İyileştirmeleri',
          titleEn: 'Widget Performance Upgrades',
          descTr: 'Ana ekran namaz ve zikir sayaç widget\'larının pil tüketimi düşürüldü, anlık güncellemeleri hızlandırıldı.',
          descEn: 'Reduced battery impact and improved real-time updates for home screen prayer and dhikr widgets.',
          icon: Icons.widgets_rounded,
        ),
      ],
    ),
  ];

  /// Mevcut sürüm için yenilikler çekmecesinin açılması gerekiyor mu?
  /// Sadece daha önce uygulamayı kullanmış ve yeni sürüme geçmiş kullanıcılarda `true` döner.
  static Future<bool> shouldShowWhatsNew() async {
    final prefs = await SharedPreferences.getInstance();
    final targetCode = effectiveVersionCode;
    if (!prefs.containsKey(_prefKeyLastSeenVersionCode)) {
      // Eğer anahtar hiç yoksa:
      // Kullanıcı eski bir sürümden geliyorsa (örneğin onboarding tamamlanmışsa) yenilikleri göster.
      // Sıfırdan temiz kurulum yapmışsa gösterme.
      final isOnboardingCompleted = prefs.getBool('IsOnboardingCompleted') ?? false;
      if (isOnboardingCompleted) {
        return true;
      } else {
        // Yeni kurulum: Mevcut sürümü görüldü işaretle, onboarding sonrası rahatsız etme.
        await prefs.setInt(_prefKeyLastSeenVersionCode, targetCode);
        return false;
      }
    }

    final lastSeen = prefs.getInt(_prefKeyLastSeenVersionCode) ?? 0;
    return lastSeen < targetCode;
  }

  /// Mevcut sürümü görüldü olarak kaydet
  static Future<void> markCurrentVersionAsSeen() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_prefKeyLastSeenVersionCode, effectiveVersionCode);
  }

  /// En güncel sürüm kaydı
  static ChangelogRelease get latestRelease => releases.first;

  /// Derleme zamanı (--dart-define) veya ChangelogService üzerindeki en güncel sürüm adı
  static String get effectiveVersionName {
    const envName = String.fromEnvironment('FLUTTER_BUILD_NAME');
    if (envName.isNotEmpty) return envName;
    if (releases.isNotEmpty && releases.first.versionCode >= currentVersionCode) {
      return releases.first.versionName;
    }
    return currentVersionName;
  }

  /// Derleme zamanı (--dart-define) veya ChangelogService üzerindeki en güncel yapı numarası
  static int get effectiveVersionCode {
    const envNumber = String.fromEnvironment('FLUTTER_BUILD_NUMBER');
    final parsedEnv = int.tryParse(envNumber);
    if (parsedEnv != null && parsedEnv > 0) return parsedEnv;
    if (releases.isNotEmpty && releases.first.versionCode > currentVersionCode) {
      return releases.first.versionCode;
    }
    return currentVersionCode;
  }

  static ({String versionName, int versionCode})? _cachedRuntimeVersion;

  /// Platform (Android PackageInfo / iOS Info.plist / Masaüstü pubspec.yaml) ve
  /// ChangelogService sürümlerini karşılaştırarak en güncel (versionName, versionCode) çiftini döner.
  /// Böylece pubspec.yaml veya ChangelogService güncellendiğinde Ayarlar ekranı otomatik güncellenir.
  static Future<({String versionName, int versionCode})> getRuntimeVersion() async {
    if (_cachedRuntimeVersion != null) return _cachedRuntimeVersion!;

    String bestName = effectiveVersionName;
    int bestCode = effectiveVersionCode;

    if (!kIsWeb) {
      try {
        if (Platform.isAndroid) {
          const channel = MethodChannel('com.akarworks.zikirce/battery_optimization');
          final res = await channel.invokeMapMethod<String, dynamic>('getAppVersion');
          if (res != null) {
            final nativeName = (res['versionName'] as String?)?.trim() ?? '';
            final nativeCode = (res['versionCode'] as num?)?.toInt() ?? 0;
            if (nativeCode > bestCode ||
                (nativeCode == bestCode &&
                    nativeName.isNotEmpty &&
                    _compareSemVer(nativeName, bestName) > 0)) {
              bestCode = nativeCode;
              bestName = nativeName;
            }
          }
        } else if (Platform.isIOS) {
          const channel = MethodChannel('com.akarworks.zikirce/audio_background');
          final res = await channel.invokeMapMethod<String, dynamic>('getAppVersion');
          if (res != null) {
            final nativeName = (res['versionName'] as String?)?.trim() ?? '';
            final nativeCode = (res['versionCode'] as num?)?.toInt() ?? 0;
            if (nativeCode > bestCode ||
                (nativeCode == bestCode &&
                    nativeName.isNotEmpty &&
                    _compareSemVer(nativeName, bestName) > 0)) {
              bestCode = nativeCode;
              bestName = nativeName;
            }
          }
        } else if (Platform.isWindows || Platform.isMacOS || Platform.isLinux) {
          final pubspecFile = File('pubspec.yaml');
          if (await pubspecFile.exists()) {
            final content = await pubspecFile.readAsString();
            final match = RegExp(r'^version:\s*([0-9]+\.[0-9]+\.[0-9]+)(?:\+([0-9]+))?', multiLine: true)
                .firstMatch(content);
            if (match != null) {
              final pubName = match.group(1) ?? '';
              final pubCode = int.tryParse(match.group(2) ?? '') ?? bestCode;
              if (pubCode > bestCode ||
                  (pubCode == bestCode &&
                      pubName.isNotEmpty &&
                      _compareSemVer(pubName, bestName) > 0)) {
                bestCode = pubCode;
                bestName = pubName;
              }
            }
          }
        }
      } catch (_) {
        // Fallback to effectiveVersionName / effectiveVersionCode
      }
    }

    final resolved = (versionName: bestName, versionCode: bestCode);
    _cachedRuntimeVersion = resolved;
    return resolved;
  }

  /// Dil tercihine göre standart sürüm etiketi üretir: "Versiyon 2.1.8 (Build 63)"
  static String formatVersionLabel({
    required bool isTurkish,
    String? versionName,
    int? versionCode,
  }) {
    final vName = (versionName != null && versionName.isNotEmpty) ? versionName : effectiveVersionName;
    final vCode = (versionCode != null && versionCode > 0) ? versionCode : effectiveVersionCode;
    return isTurkish ? 'Versiyon $vName (Build $vCode)' : 'Version $vName (Build $vCode)';
  }

  static int _compareSemVer(String a, String b) {
    final aParts = a.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    final bParts = b.split('.').map((e) => int.tryParse(e) ?? 0).toList();
    for (int i = 0; i < 3; i++) {
      final av = i < aParts.length ? aParts[i] : 0;
      final bv = i < bParts.length ? bParts[i] : 0;
      if (av != bv) return av.compareTo(bv);
    }
    return 0;
  }
}
