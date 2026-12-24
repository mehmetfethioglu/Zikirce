import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

/// Bildirim kanal ve temel ID sabitleri.
const String kDefaultNotificationSound = 'Kumru Sesi';

abstract final class NotificationIds {
  static const String channelBulbul = 'zikirce_channel_bulbul_v3';
  static const String channelKumru = 'zikirce_channel_kumru_v3';
  static const String channelEzan = 'zikirce_channel_ezan_v2';
  static const String channelSela = 'zikirce_channel_sela_v2';
  static const String channelFeraciye = 'zikirce_channel_feraciye_v2';
  static const String channelDefault = 'zikirce_channel_default_v3';
  static const String channelSilent = 'zikirce_channel_silent_v3';
  static const String channelQuran = 'zikirce_channel_quran_v3';
  static const String channelDownload = 'zikirce_channel_download_v1';

  static const int basePrayerNotificationId = 1000;
  static const int baseQuestionNotificationId = 6000;
  static const int baseSpecialWeeklyNotificationId = 6500;
  static const int dailyKazaReminderNotificationId = 7000;
  static const int dailyQuranReminderNotificationId = 8000;
  static const int dailyZikirReminderNotificationId = 8100;
  static const int baseSeasonalReligiousDayNotificationId = 8400;
  static const int ramadanSahurNotificationId = 8500;
  static const int ramadanIftarNotificationId = 8501;
  static const int hifzMorningReminderNotificationId = 8600;
  static const int hifzEveningReminderNotificationId = 8601;
  static const int hifzFadingAlertNotificationId = 8602;
  static const int audioDownloadNotificationId = 9000;
  static const String darwinLongAudioCategory = 'zikirce_long_spiritual_audio';
}

class NotificationChannelConfig {
  final String channelId;
  final String channelName;
  final String description;
  final AndroidNotificationSound? sound;
  final String? darwinSound;
  final bool playSound;
  final bool enableVibration;
  final Importance importance;

  const NotificationChannelConfig({
    required this.channelId,
    required this.channelName,
    required this.description,
    this.sound,
    this.darwinSound,
    required this.playSound,
    required this.enableVibration,
    required this.importance,
  });
}

const _silentChannelConfig = NotificationChannelConfig(
  channelId: NotificationIds.channelSilent,
  channelName: 'Zikirce (Sessiz)',
  description: 'Sessiz bildirimler',
  playSound: false,
  enableVibration: false,
  importance: Importance.low,
);

const _defaultChannelConfig = NotificationChannelConfig(
  channelId: NotificationIds.channelDefault,
  channelName: 'Zikirce (Standart)',
  description: 'Standart bildirim sesi',
  playSound: true,
  enableVibration: true,
  importance: Importance.max,
);

const _bulbulChannelConfig = NotificationChannelConfig(
  channelId: NotificationIds.channelBulbul,
  channelName: 'Zikirce (Bülbül Sesi)',
  description: 'Bülbül kuşu sesi ile hatırlatma',
  sound: RawResourceAndroidNotificationSound('bulbul'),
  darwinSound: 'bulbul.wav',
  playSound: true,
  enableVibration: true,
  importance: Importance.max,
);

const _kumruChannelConfig = NotificationChannelConfig(
  channelId: NotificationIds.channelKumru,
  channelName: 'Zikirce (Kumru Sesi)',
  description: 'Kumru kuşu sesi ile hatırlatma',
  sound: RawResourceAndroidNotificationSound('kumru'),
  darwinSound: 'kumru.wav',
  playSound: true,
  enableVibration: true,
  importance: Importance.max,
);

NotificationChannelConfig _soundChannelConfig(
  String id,
  String name,
  String desc,
  String raw,
) =>
    NotificationChannelConfig(
      channelId: id,
      channelName: name,
      description: desc,
      sound: RawResourceAndroidNotificationSound(raw),
      darwinSound: '$raw.wav',
      playSound: true,
      enableVibration: true,
      importance: Importance.max,
    );

/// Seçilen ses adına göre kanal konfigürasyonunu döndürür.
NotificationChannelConfig resolveNotificationChannelConfig(String soundName) {
  final lower = soundName.toLowerCase();
  if (lower.contains('ezan')) {
    return _soundChannelConfig(
      NotificationIds.channelEzan,
      'Zikirce (Ezan Sesi)',
      'Ezan-ı Muhammedi sesi ile bildirim',
      'ezan',
    );
  }
  if (lower.contains('sela') ||
      lower.contains('salâ') ||
      lower.contains('sala')) {
    return _soundChannelConfig(
      NotificationIds.channelSela,
      'Zikirce (Salâ Sesi)',
      'Cuma ve Perşembe gecesi Salâ sesi ile bildirim',
      'sela',
    );
  }
  if (lower.contains('feraciye')) {
    return _soundChannelConfig(
      NotificationIds.channelFeraciye,
      'Zikirce (Feraciye Duası)',
      'Perşembe akşamı Feraciye Duası ile bildirim',
      'feraciye',
    );
  }
  if (lower.contains('bülbül') ||
      lower.contains('bulbul') ||
      lower.contains('nightingale')) {
    return _bulbulChannelConfig;
  }
  if (lower.contains('kumru') || lower.contains('dove')) {
    return _kumruChannelConfig;
  }
  if (lower.contains('sessiz') || lower.contains('silent')) {
    return _silentChannelConfig;
  }
  if (lower.contains('varsayılan') ||
      lower.contains('default') ||
      lower.contains('click')) {
    return _defaultChannelConfig;
  }
  return _kumruChannelConfig;
}

NotificationDetails createNotificationDetails({
  required NotificationChannelConfig config,
  required String title,
}) {
  final androidDetails = AndroidNotificationDetails(
    config.channelId,
    config.channelName,
    channelDescription: config.description,
    importance: config.importance,
    priority: Priority.max,
    sound: config.sound,
    playSound: config.playSound,
    enableVibration: config.enableVibration,
    icon: '@mipmap/ic_launcher',
    visibility: NotificationVisibility.public,
    channelShowBadge: true,
    category: AndroidNotificationCategory.reminder,
    ticker: title,
  );
  final isLongSpiritualAudio = config.channelId == NotificationIds.channelEzan ||
      config.channelId == NotificationIds.channelSela ||
      config.channelId == NotificationIds.channelFeraciye;
  final darwinDetails = DarwinNotificationDetails(
    presentAlert: true,
    presentBanner: true,
    presentList: true,
    presentBadge: true,
    presentSound: config.playSound,
    sound: config.playSound ? config.darwinSound : null,
    categoryIdentifier:
        isLongSpiritualAudio ? NotificationIds.darwinLongAudioCategory : null,
  );
  return NotificationDetails(android: androidDetails, iOS: darwinDetails);
}

/// Android 8+ bildirim kanallarını ve eski v1 kanallarının temizliğini uygular.
Future<void> registerAndroidNotificationChannels(
  AndroidFlutterLocalNotificationsPlugin androidImpl,
) async {
  try {
    await androidImpl.deleteNotificationChannel('zikirce_channel_ezan_v1');
    await androidImpl.deleteNotificationChannel('zikirce_channel_sela_v1');
    await androidImpl.deleteNotificationChannel('zikirce_channel_feraciye_v1');
  } catch (e) {
    debugPrint('[local_notification_service.dart] suppressed error: $e');
  }

  final vibration = Int64List.fromList([0, 500, 250, 500]);
  const ledColor = Color(0xFF10B981);
  const specs = [
    (NotificationIds.channelBulbul, 'Zikirce (Bülbül Sesi)', 'Bülbül kuşu sesi ile hatırlatma ve vakit bildirimleri', 'bulbul'),
    (NotificationIds.channelKumru, 'Zikirce (Kumru Sesi)', 'Kumru kuşu sesi ile hatırlatma ve vakit bildirimleri', 'kumru'),
    (NotificationIds.channelEzan, 'Zikirce (Ezan Sesi)', 'Ezan-ı Muhammedi sesi ile vakit bildirimleri', 'ezan'),
    (NotificationIds.channelSela, 'Zikirce (Salâ Sesi)', 'Cuma ve Perşembe gecesi Salâ bildirimleri', 'sela'),
    (NotificationIds.channelFeraciye, 'Zikirce (Feraciye Duası)', 'Perşembe akşamı Feraciye Duası bildirimleri', 'feraciye'),
    (NotificationIds.channelDefault, 'Zikirce (Standart)', 'Standart bildirim sesi', null),
    (NotificationIds.channelQuran, 'Zikirce (Kur\'an Hatırlatıcısı)', 'Günlük Kur\'an-ı Kerim okuma hatırlatması', 'kumru'),
  ];

  for (final s in specs) {
    await androidImpl.createNotificationChannel(
      AndroidNotificationChannel(
        s.$1,
        s.$2,
        description: s.$3,
        importance: Importance.max,
        sound: s.$4 != null ? RawResourceAndroidNotificationSound(s.$4!) : null,
        playSound: true,
        enableVibration: true,
        vibrationPattern: vibration,
        enableLights: true,
        ledColor: ledColor,
        showBadge: true,
        audioAttributesUsage: AudioAttributesUsage.notification,
      ),
    );
  }

  await androidImpl.createNotificationChannel(
    const AndroidNotificationChannel(
      NotificationIds.channelSilent,
      'Zikirce (Sessiz)',
      description: 'Sessiz bildirimler',
      importance: Importance.low,
      playSound: false,
      enableVibration: false,
      showBadge: true,
    ),
  );
  await androidImpl.createNotificationChannel(
    const AndroidNotificationChannel(
      NotificationIds.channelDownload,
      'Zikirce (Ses İndirme)',
      description: 'Kur\'an-ı Kerim ses dosyaları indirme ilerlemesi',
      importance: Importance.low,
      playSound: false,
      enableVibration: false,
      showBadge: false,
    ),
  );
}
