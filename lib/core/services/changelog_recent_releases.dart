part of 'changelog_service.dart';

/// En güncel sürüm notları (Strangler Fig ayrımı — v2.5.0+).
const List<ChangelogRelease> kRecentChangelogReleases = [
  ChangelogRelease(
    versionCode: 74,
    versionName: '2.6.0',
    releaseDateTr: 'Aralık 2026',
    releaseDateEn: 'December 2026',
    items: [
      ChangelogItem(
        type: ChangelogType.newFeature,
        titleTr: 'Osmanlı Hafızlık, Dijital Hoca & FSRS Ezber Planı',
        titleEn: 'Ottoman Hifz, Digital Teacher & FSRS Study Planner',
        descTr:
            'Kişiselleştirilmiş müfredat sihirbazı, aralıklı tekrar (FSRS) ezber planlayıcısı, Arapça sesli dinletme (Dijital Hoca), Hata Defteri, Refik halkası ve Android/iOS Hafızlık ana ekran widget’ı eklendi.',
        descEn:
            'Added an Ottoman Hifz curriculum wizard, FSRS spaced-repetition planner, Arabic voice recitation checker (Digital Hoca), mistake notebook, peer accountability circle, and Android/iOS Hifz home widgets.',
        icon: Icons.menu_book_rounded,
      ),
      ChangelogItem(
        type: ChangelogType.improvement,
        titleTr: 'Akıllı Tilâvet Secdesi Oturum & Kurtarma Takibi',
        titleEn: 'Smart Sajdah al-Tilawah Session & Recovery Tracking',
        descTr:
            'Secde âyetli sayfalar artık göründüğü anda otomatik borç yazmaz; okuma oturumu sonunda veya kesilen oturumdan sonraki açılışta net onay penceresiyle sorarak borç takibini doğru yönetir.',
        descEn:
            'Pages containing a Sajdah verse no longer add debt blindly on view; an exit confirmation and interrupted-session recovery dialog asks clearly before recording.',
        icon: Icons.verified_rounded,
      ),
      ChangelogItem(
        type: ChangelogType.improvement,
        titleTr: 'Mushaf Dinleme Modu Otomatik Sayfa Takibi',
        titleEn: 'Mushaf Audio Mode Automatic Page Tracking',
        descTr:
            'Kur’ân-ı Kerîm okurken bir âyete dokunup dinleme moduna geçildiğinde, ses yeni sayfaya geçerken Mushaf sayfası ve çift sayfa Rahle görünümü otomatik olarak eşlik eder.',
        descEn:
            'When listening directly from Mushaf verses, both single-page and dual-page Rahle views automatically turn to follow audio playback across pages.',
        icon: Icons.graphic_eq_rounded,
      ),
      ChangelogItem(
        type: ChangelogType.bugFix,
        titleTr: 'Diyanet 2025–2030 Hicrî Takvim, Külliyat Rafı & Kararlılık',
        titleEn: 'Diyanet 2025–2030 Hijri Calendar, Library Shelf & Stability',
        descTr:
            'İmsakiye, ana sayfa ve Android/iOS widget’ları resmi Diyanet 2025–2030 Hicrî takvim verisiyle tek kaynakta hizalandı; Külliyat özel raf yönetimi ve Google Drive yedekleme kararlılığı güçlendirildi.',
        descEn:
            'Unified Imsakiye, home views, and Android/iOS widgets on official Diyanet 2025–2030 Hijri dates, enhanced Library shelf management, and hardened Google Drive backup recovery.',
        icon: Icons.calendar_month_rounded,
      ),
    ],
  ),
  ChangelogRelease(
    versionCode: 72,
    versionName: '2.5.0',
    releaseDateTr: 'Aralık 2026',
    releaseDateEn: 'December 2026',
    items: [
      ChangelogItem(
        type: ChangelogType.newFeature,
        titleTr: 'Üç Aylar, Ramazan İmsakiyesi & Sezonluk Widget’lar',
        titleEn: 'Three Months, Ramadan Imsakiye & Seasonal Widgets',
        descTr:
            'Dini günler, kandil bildirimleri, Ramazan geri sayımı ve imsakiye merkezi ile iOS ve Android ana ekran widget’ları eklendi.',
        descEn:
            'Added religious days, Ramadan countdown, and Imsakiye hub along with seasonal home screen widgets for iOS and Android.',
        icon: Icons.nights_stay_rounded,
      ),
      ChangelogItem(
        type: ChangelogType.newFeature,
        titleTr: 'iOS 26+ AlarmKit & Gelişmiş Salâ / Feraciye Bildirimleri',
        titleEn: 'iOS 26+ AlarmKit & Enhanced Sala / Feraciye Alerts',
        descTr:
            'iOS 26+ cihazlarda AlarmKit ile kesintisiz Ezan/Salâ/Feraciye alarm desteği; önceki iOS sürümlerinde doğal durakta bitip kilit ekranından dokunarak kaldığı yerden devam eden yerel bildirimler ve tam sayfa Salâ & Feraciye fazileti ekranı eklendi.',
        descEn:
            'Added iOS 26+ AlarmKit support for uninterrupted Adhan/Sala/Feraciye alerts, natural phrase-pause alerts with lock-screen continuation on earlier iOS versions, and a full-screen Sala & Feraciye virtue page.',
        icon: Icons.notifications_active_rounded,
      ),
      ChangelogItem(
        type: ChangelogType.improvement,
        titleTr: 'Cuma Karşılaması & Hızlı Geri Bildirim',
        titleEn: 'Friday Welcome & Quick Feedback Redirect',
        descTr:
            'Cuma günleri uygulamaya ilk girişte modern "Hayırlı Cumalar" karşılaması ve doğrudan açık geri bildirim paneli yönlendirmesi eklendi.',
        descEn:
            'Added a modern "Jumu’ah Mubarak" greeting popup on first entry on Fridays with direct navigation to the expanded feedback panel.',
        icon: Icons.mosque_rounded,
      ),
      ChangelogItem(
        type: ChangelogType.bugFix,
        titleTr: 'Gezinme, Ses Boyutu & Mimari İyileştirmeler',
        titleEn: 'Navigation, Audio Size & Architecture Refinements',
        descTr:
            'Seri Koruma Kalkanı sayfasından Ana Sayfa dönüşü düzeltildi, ses dosyaları optimize edilerek uygulama boyutu küçültüldü ve iOS yerel köprüleri modülerleştirildi.',
        descEn:
            'Fixed Home navigation from the Streak Shield screen, optimized bundled audio footprint, and modularized native iOS bridges.',
        icon: Icons.tune_rounded,
      ),
    ],
  ),
];
