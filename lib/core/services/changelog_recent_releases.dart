part of 'changelog_service.dart';

/// En güncel sürüm notları (Strangler Fig ayrımı — v2.5.0+).
const List<ChangelogRelease> kRecentChangelogReleases = [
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
