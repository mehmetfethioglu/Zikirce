import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../features/namaz_vakitleri/data/farz_32_data.dart';
import 'local_notification_channels.dart';
import 'local_notification_prayer_scheduler.dart';
import 'local_notification_special_weekly.dart';
import 'notification_db_service.dart';

/// Günlük hatırlatıcılar (Kur'an/Zikir), test/anlık bildirim ve ses indirme ilerleme bildirimleri.
abstract final class LocalNotificationDailyAndDownload {
  static Future<void> showNotification({
    required FlutterLocalNotificationsPlugin plugin,
    required int id,
    required String title,
    required String body,
    String? sound,
    String? payload,
  }) async {
    var effectiveSound = sound ?? '';
    if (effectiveSound.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      effectiveSound =
          prefs.getString('SelectedReminderSound') ?? kDefaultNotificationSound;
    }
    final config = resolveNotificationChannelConfig(effectiveSound);
    await plugin.show(
      id,
      title,
      body,
      createNotificationDetails(config: config, title: title),
      payload: payload,
    );
  }

  static Future<void> scheduleDailyReminder({
    required FlutterLocalNotificationsPlugin plugin,
    required int id,
    required String timeHhmm,
    required bool isEnabled,
    required int defaultHour,
    required int defaultMinute,
    required String title,
    required String body,
    required String payload,
    required String logLabel,
  }) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await LocalNotificationPrayerScheduler.ensureTimezoneInitialized();
      await plugin.cancel(id);
      if (!isEnabled) return;

      final parts = timeHhmm.trim().split(':');
      if (parts.length < 2) return;
      final h = (int.tryParse(parts[0].trim()) ?? defaultHour).clamp(0, 23);
      final m = (int.tryParse(parts[1].trim()) ?? defaultMinute).clamp(0, 59);

      final now = tz.TZDateTime.now(tz.local);
      var scheduledTZ =
          tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m);
      if (scheduledTZ.isBefore(now)) {
        scheduledTZ = scheduledTZ.add(const Duration(days: 1));
      }

      final prefs = await SharedPreferences.getInstance();
      final soundSetting =
          prefs.getString('SelectedReminderSound') ?? kDefaultNotificationSound;
      final details = createNotificationDetails(
        config: resolveNotificationChannelConfig(soundSetting),
        title: title,
      );

      await scheduleZonedNotificationWithFallback(
        plugin: plugin,
        id: id,
        title: title,
        body: body,
        scheduledDate: scheduledTZ,
        notificationDetails: details,
        payload: payload,
        matchDateTimeComponents: DateTimeComponents.time,
      );
      debugPrint('[LocalNotificationService] Scheduled $logLabel at $scheduledTZ');
    } catch (e) {
      debugPrint('[LocalNotificationService] $logLabel error: $e');
    }
  }

  static Future<void> scheduleQuranDailyReminder({
    required FlutterLocalNotificationsPlugin plugin,
    required String timeHhmm,
    required bool isEnabled,
  }) =>
      scheduleDailyReminder(
        plugin: plugin,
        id: NotificationIds.dailyQuranReminderNotificationId,
        timeHhmm: timeHhmm,
        isEnabled: isEnabled,
        defaultHour: 21,
        defaultMinute: 0,
        title: '📖 Günlük Kur\'an Hatırlatması',
        body:
            'Günün Kur\'an tilavetini tamamlayıp manevi hedefine bir adım daha yaklaş.',
        payload: 'quran_reminder',
        logLabel: 'Quran daily reminder',
      );

  static Future<void> scheduleZikirDailyReminder({
    required FlutterLocalNotificationsPlugin plugin,
    required String timeHhmm,
    required bool isEnabled,
  }) async {
    final randomItem =
        isEnabled ? NotificationDbService.getRandomNotification() : null;
    final randomContent = randomItem?.content.trim();
    final body = (randomContent != null && randomContent.isNotEmpty)
        ? randomContent
        : 'Günlük zikir hedefini tamamlayıp manevi serini koru.';
    final payload = randomItem != null
        ? 'zikir_reminder|${randomItem.id}'
        : 'zikir_reminder';

    await scheduleDailyReminder(
      plugin: plugin,
      id: NotificationIds.dailyZikirReminderNotificationId,
      timeHhmm: timeHhmm,
      isEnabled: isEnabled,
      defaultHour: 9,
      defaultMinute: 0,
      title: '📿 Günlük Zikir Hatırlatması',
      body: body,
      payload: payload,
      logLabel: 'Zikir daily reminder',
    );
  }

  static Future<void> showTestNotification(
    FlutterLocalNotificationsPlugin plugin, {
    String? sound,
  }) async {
    final androidImpl = plugin.resolvePlatformSpecificImplementation<
        AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      await androidImpl.requestNotificationsPermission();
    }
    final iosImpl = plugin.resolvePlatformSpecificImplementation<
        IOSFlutterLocalNotificationsPlugin>();
    if (iosImpl != null) {
      await iosImpl.requestPermissions(alert: true, badge: true, sound: true);
    }

    var effectiveSound = sound ?? '';
    if (effectiveSound.isEmpty) {
      final prefs = await SharedPreferences.getInstance();
      effectiveSound = prefs.getString('SelectedPrayerSound') ??
          prefs.getString('SelectedReminderSound') ??
          kDefaultNotificationSound;
    }

    final sampleFarz = kFarz32List.first;
    final title = '🕌 Öğle Vakti Girdi • 32 Farz (#${sampleFarz.id})';
    final details = createNotificationDetails(
      config: resolveNotificationChannelConfig(effectiveSound),
      title: title,
    );

    await plugin.show(
      999,
      title,
      '${sampleFarz.title}: ${sampleFarz.notificationSummary}',
      details,
      payload: 'prayer_time|Öğle|${sampleFarz.id}',
    );
  }

  static Future<void> showDownloadProgressNotification({
    required FlutterLocalNotificationsPlugin plugin,
    required int current,
    required int total,
    required String statusText,
  }) async {
    try {
      final percent = total > 0 ? ((current / total) * 100).round() : 0;
      final androidDetails = AndroidNotificationDetails(
        NotificationIds.channelDownload,
        'Zikirce (Ses İndirme)',
        channelDescription: 'Kur\'an-ı Kerim ses dosyaları indirme ilerlemesi',
        importance: Importance.low,
        priority: Priority.low,
        showProgress: true,
        maxProgress: total,
        progress: current,
        ongoing: true,
        autoCancel: false,
        onlyAlertOnce: true,
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: false,
        presentBadge: false,
        presentSound: false,
      );
      await plugin.show(
        NotificationIds.audioDownloadNotificationId,
        'Kur\'an Sesleri İndiriliyor (%$percent)',
        '$statusText ($current / $total ayet)',
        NotificationDetails(android: androidDetails, iOS: darwinDetails),
        payload: 'quran_audio_download|progress|$current|$total',
      );
    } catch (e) {
      debugPrint('[LocalNotificationService] showDownloadProgressNotification error: $e');
    }
  }

  static Future<void> showDownloadCompletedNotification(
    FlutterLocalNotificationsPlugin plugin, {
    required int total,
  }) async {
    try {
      const androidDetails = AndroidNotificationDetails(
        NotificationIds.channelDefault,
        'Zikirce (Standart)',
        channelDescription: 'Standart bildirim sesi',
        importance: Importance.defaultImportance,
        priority: Priority.defaultPriority,
        autoCancel: true,
      );
      const darwinDetails = DarwinNotificationDetails(
        presentAlert: true,
        presentBadge: true,
        presentSound: true,
      );
      await plugin.show(
        NotificationIds.audioDownloadNotificationId,
        '✅ Kur\'an Sesleri İndirildi',
        'Toplam $total ayet başarıyla cihazınıza indirildi. Çevrimdışı dinleyebilirsiniz.',
        const NotificationDetails(android: androidDetails, iOS: darwinDetails),
        payload: 'quran_audio_download|completed|$total',
      );
    } catch (e) {
      debugPrint('[LocalNotificationService] showDownloadCompletedNotification error: $e');
    }
  }

  static Future<void> cancelDownloadNotification(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    try {
      await plugin.cancel(NotificationIds.audioDownloadNotificationId);
    } catch (e) {
      debugPrint('[LocalNotificationService] cancelDownloadNotification error: $e');
    }
  }
}
