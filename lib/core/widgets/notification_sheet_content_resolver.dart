import '../../app/router/app_deep_link_router.dart';
import '../services/notification_db_service.dart';

class NotificationSheetContent {
  final String badge;
  final String icon;
  final String title;
  final String body;
  final String ctaLabel;
  final bool allowCopy;

  const NotificationSheetContent({
    required this.badge,
    required this.icon,
    required this.title,
    required this.body,
    required this.ctaLabel,
    this.allowCopy = false,
  });
}

NotificationSheetContent resolveNotificationSheetContent(
  NotificationDetailSpec spec,
  bool isTr,
) {
  switch (spec.kind) {
    case NotificationDetailKind.quranReminder:
    case NotificationDetailKind.quranAudioDownload:
    case NotificationDetailKind.zikirReminder:
      return _resolveQuranOrZikirContent(spec, isTr);
    case NotificationDetailKind.kazaReminder:
    case NotificationDetailKind.prayerTimeFarz:
    case NotificationDetailKind.irfanReminder:
    case NotificationDetailKind.statsReminder:
      return _resolvePrayerOrHubContent(spec, isTr);
    case NotificationDetailKind.prayerQuestion:
    case NotificationDetailKind.specialSpiritual:
      return NotificationSheetContent(
        badge: isTr ? 'Bildirim Detayı' : 'Notification Detail',
        icon: '🔔',
        title: isTr ? 'Hatırlatma' : 'Reminder',
        body: isTr ? 'İlgili bölüm açıldı.' : 'The related section has been opened.',
        ctaLabel: isTr ? 'Tamam' : 'Done',
      );
  }
}

NotificationSheetContent _resolveQuranOrZikirContent(
  NotificationDetailSpec spec,
  bool isTr,
) {
  if (spec.kind == NotificationDetailKind.quranReminder) {
    return NotificationSheetContent(
      badge: isTr ? "Kur'an-ı Kerim" : "Qur'an",
      icon: '📖',
      title: isTr ? "Günlük Kur'an Hatırlatması" : "Daily Qur'an Reminder",
      body: isTr
          ? "Günün Kur'an tilavetini tamamlayıp manevi hedefine bir adım daha yaklaş."
          : "Complete your daily Qur'an recitation and move closer to your spiritual goal.",
      ctaLabel: isTr ? "Kur'an Sayfasına Geç" : "Go to Qur'an Page",
    );
  }
  if (spec.kind == NotificationDetailKind.quranAudioDownload) {
    return NotificationSheetContent(
      badge: isTr ? "Kur'an Ses Kütüphanesi" : "Qur'an Audio Library",
      icon: '🎧',
      title: spec.customTitle ?? (isTr ? "Kur'an Ses Dosyaları" : "Qur'an Audio Files"),
      body: spec.customBody ??
          (isTr
              ? "İndirilen Kur'an ses dosyalarını Kur'an sayfasından çevrimdışı dinleyebilirsiniz."
              : "You can listen to downloaded Qur'an audio files offline from the Qur'an page."),
      ctaLabel: isTr ? "Kur'an Sayfasına Geç" : "Go to Qur'an Page",
    );
  }
  final item = spec.reminderItemId != null
      ? NotificationDbService.getNotificationById(spec.reminderItemId!)
      : null;
  return NotificationSheetContent(
    badge: item != null && item.category.trim().isNotEmpty
        ? item.category.trim()
        : (isTr ? 'Zikir' : 'Dhikr'),
    icon: '📿',
    title: item != null && item.title.trim().isNotEmpty
        ? item.title.trim()
        : (isTr ? 'Günlük Zikir Hatırlatması' : 'Daily Dhikr Reminder'),
    body: item != null && item.content.trim().isNotEmpty
        ? item.content.trim()
        : (isTr
            ? 'Günlük zikir hedefini tamamlayıp manevi serini koru.'
            : 'Complete your daily dhikr goal and keep your spiritual streak alive.'),
    ctaLabel: isTr ? 'Zikre Başla' : 'Start Dhikr',
    allowCopy: true,
  );
}

NotificationSheetContent _resolvePrayerOrHubContent(
  NotificationDetailSpec spec,
  bool isTr,
) {
  switch (spec.kind) {
    case NotificationDetailKind.kazaReminder:
      return NotificationSheetContent(
        badge: isTr ? 'Namaz & Kaza' : 'Prayer & Kaza',
        icon: '🕌',
        title: isTr ? 'Kaza Namazı Hatırlatması' : 'Kaza Prayer Reminder',
        body: isTr
            ? 'Kaza borçlarınızı düzenli olarak takip edip namaz sayfasından güncelleyebilirsiniz.'
            : 'Track and update your remaining kaza prayers right from the prayers page.',
        ctaLabel: isTr ? 'Namaz Sayfasına Geç' : 'Go to Prayers Page',
      );
    case NotificationDetailKind.prayerTimeFarz:
      final pName = spec.prayerName?.trim();
      return NotificationSheetContent(
        badge: isTr ? 'Vakit Bildirimi' : 'Prayer Time',
        icon: '🕌',
        title: (pName != null && pName.isNotEmpty)
            ? (isTr ? '$pName Vakti' : '$pName Time')
            : (isTr ? 'Namaz Vakti' : 'Prayer Time'),
        body: isTr
            ? 'Namaz vakti girdi. Vakit bilgilerini ve namaz takibini bu sayfadan görüntüleyebilirsiniz.'
            : 'Prayer time has arrived. View timings and track your prayers on this page.',
        ctaLabel: isTr ? 'Namaz Sayfasına Geç' : 'Go to Prayers Page',
      );
    case NotificationDetailKind.irfanReminder:
      return NotificationSheetContent(
        badge: isTr ? 'İrfan Meydanı' : 'Irfan Plaza',
        icon: '✨',
        title: isTr ? 'İrfan Meydanı Hatırlatması' : 'Irfan Plaza Reminder',
        body: isTr
            ? 'Günün İrfan halkasını ve 32 Farz ilmihal okumalarını tamamlamak için hazırsınız.'
            : "You are ready to continue today's Irfan quiz and 32 Farz readings.",
        ctaLabel: isTr ? 'İrfan Meydanına Geç' : 'Go to Irfan Plaza',
      );
    default:
      return NotificationSheetContent(
        badge: isTr ? 'İstatistikler' : 'Statistics',
        icon: '📊',
        title: isTr ? 'İbadet İstatistik Özeti' : 'Worship Statistics Summary',
        body: isTr
            ? 'Günlük ve haftalık ibadet ilerlemenizi detaylı istatistikler ekranından inceleyebilirsiniz.'
            : 'Inspect your daily and weekly worship progress on the detailed statistics page.',
        ctaLabel: isTr ? 'İstatistikleri İncele' : 'View Statistics',
      );
  }
}
