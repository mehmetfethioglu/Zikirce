import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../features/namaz_vakitleri/domain/models/religious_calendar_models.dart';
import 'ios_alarmkit_service.dart';
import 'local_notification_channels.dart';
import 'local_notification_daily_and_download.dart';
import 'local_notification_payload_router.dart';
import 'local_notification_prayer_scheduler.dart';
import 'local_notification_seasonal_scheduler.dart';
import 'prayer_times_service.dart';

class LocalNotificationService {
  static final FlutterLocalNotificationsPlugin _notificationsPlugin =
      FlutterLocalNotificationsPlugin();

  static const String channelBulbul = NotificationIds.channelBulbul;
  static const String channelKumru = NotificationIds.channelKumru;
  static const String channelEzan = NotificationIds.channelEzan;
  static const String channelSela = NotificationIds.channelSela;
  static const String channelFeraciye = NotificationIds.channelFeraciye;
  static const String channelDefault = NotificationIds.channelDefault;
  static const String channelSilent = NotificationIds.channelSilent;
  static const String channelQuran = NotificationIds.channelQuran;
  static const String channelDownload = NotificationIds.channelDownload;

  static const int basePrayerNotificationId =
      NotificationIds.basePrayerNotificationId;
  static const int baseQuestionNotificationId =
      NotificationIds.baseQuestionNotificationId;
  static const int baseSpecialWeeklyNotificationId =
      NotificationIds.baseSpecialWeeklyNotificationId;
  static const int dailyKazaReminderNotificationId =
      NotificationIds.dailyKazaReminderNotificationId;
  static const int dailyQuranReminderNotificationId =
      NotificationIds.dailyQuranReminderNotificationId;
  static const int dailyZikirReminderNotificationId =
      NotificationIds.dailyZikirReminderNotificationId;
  static const int audioDownloadNotificationId =
      NotificationIds.audioDownloadNotificationId;

  static StreamController<String> get notificationPayloadTapped =>
      LocalNotificationPayloadRouter.notificationPayloadTapped;
  static StreamController<({String prayerName, String dateStr})>
      get pendingPrayerNotificationTapped =>
          LocalNotificationPayloadRouter.pendingPrayerNotificationTapped;
  static StreamController<int> get pendingFarzNotificationTapped =>
      LocalNotificationPayloadRouter.pendingFarzNotificationTapped;
  static StreamController<String> get pendingSpiritualNotificationTapped =>
      LocalNotificationPayloadRouter.pendingSpiritualNotificationTapped;

  static String? consumeInitialNotificationPayload() =>
      LocalNotificationPayloadRouter.consumeInitialNotificationPayload();

  static ({String prayerName, String dateStr})?
      consumeInitialPrayerNotificationTap() =>
          LocalNotificationPayloadRouter.consumeInitialPrayerNotificationTap();

  static void dispatchNotificationPayload(String? payload) =>
      LocalNotificationPayloadRouter.dispatchNotificationPayload(payload);

  static Future<void> initialize() async {
    try {
      tz.initializeTimeZones();
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
      debugPrint('[LocalNotificationService] Timezone set to: $timeZoneName');
    } catch (e) {
      debugPrint('[LocalNotificationService] Timezone native lookup fallback: $e');
      try {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      } catch (fallbackErr) {
        debugPrint('[LocalNotificationService] Istanbul timezone fallback: $fallbackErr');
        tz.setLocalLocation(tz.local);
      }
    }

    if (Platform.isWindows) {
      debugPrint('[LocalNotificationService] Windows platform detected, notifications plugin skipped.');
      return;
    }

    final initSettings = InitializationSettings(
      android: const AndroidInitializationSettings('@mipmap/ic_launcher'),
      iOS: DarwinInitializationSettings(
        requestAlertPermission: true,
        requestBadgePermission: true,
        requestSoundPermission: true,
        notificationCategories: <DarwinNotificationCategory>[
          DarwinNotificationCategory(
            NotificationIds.darwinLongAudioCategory,
            actions: <DarwinNotificationAction>[
              DarwinNotificationAction.plain(
                'continue_full_audio',
                '▶ Tamamını Dinle',
                options: <DarwinNotificationActionOption>{
                  DarwinNotificationActionOption.foreground,
                },
              ),
            ],
          ),
        ],
      ),
    );

    await _notificationsPlugin.initialize(
      initSettings,
      onDidReceiveNotificationResponse: (response) {
        debugPrint('[Notification] User tapped notification: ${response.payload}');
        dispatchNotificationPayload(response.payload);
      },
    );

    if (Platform.isIOS) {
      await IosAlarmKitService.initialize(dispatchNotificationPayload);
    }

    final androidImpl = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl != null) {
      await androidImpl.requestNotificationsPermission();
      await registerAndroidNotificationChannels(androidImpl);
    }

    try {
      final launchDetails =
          await _notificationsPlugin.getNotificationAppLaunchDetails();
      if (launchDetails?.didNotificationLaunchApp == true) {
        dispatchNotificationPayload(launchDetails?.notificationResponse?.payload);
      }
    } catch (e) {
      debugPrint('[LocalNotificationService] launchDetails error: $e');
    }
  }

  static Future<bool> canScheduleExactNotifications() async {
    final androidImpl = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl == null) return true;
    try {
      return await androidImpl.canScheduleExactNotifications() ?? true;
    } catch (_) {
      return true;
    }
  }

  static Future<bool> requestExactAlarmsPermission() async {
    final androidImpl = _notificationsPlugin
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>();
    if (androidImpl == null) return true;
    try {
      return await androidImpl.requestExactAlarmsPermission() ?? true;
    } catch (_) {
      return false;
    }
  }

  static Future<void> showNotification({
    required int id,
    required String title,
    required String body,
    String? sound,
    String? payload,
  }) =>
      LocalNotificationDailyAndDownload.showNotification(
        plugin: _notificationsPlugin,
        id: id,
        title: title,
        body: body,
        sound: sound,
        payload: payload,
      );

  static Future<void> cancelAllPrayerNotifications() =>
      LocalNotificationPrayerScheduler.cancelAllPrayerNotifications(
        _notificationsPlugin,
      );

  static Future<void> cancelTodayQuestionNotification(String prayerName) =>
      LocalNotificationPrayerScheduler.cancelTodayQuestionNotification(
        _notificationsPlugin,
        prayerName,
      );

  static Future<void> scheduleAllPrayerNotifications(
    PrayerTimings timings, {
    bool force = false,
    String? cityOverride,
  }) =>
      LocalNotificationPrayerScheduler.scheduleAllPrayerNotifications(
        _notificationsPlugin,
        timings,
        force: force,
        cityOverride: cityOverride,
      );

  static Future<void> scheduleQuranDailyReminder({
    required String timeHhmm,
    required bool isEnabled,
  }) =>
      LocalNotificationDailyAndDownload.scheduleQuranDailyReminder(
        plugin: _notificationsPlugin,
        timeHhmm: timeHhmm,
        isEnabled: isEnabled,
      );

  static Future<void> scheduleZikirDailyReminder({
    required String timeHhmm,
    required bool isEnabled,
  }) =>
      LocalNotificationDailyAndDownload.scheduleZikirDailyReminder(
        plugin: _notificationsPlugin,
        timeHhmm: timeHhmm,
        isEnabled: isEnabled,
      );

  static Future<void> scheduleCustomDailyReminder({
    required int id,
    required String timeHhmm,
    required bool isEnabled,
    required int defaultHour,
    required int defaultMinute,
    required String title,
    required String body,
    required String payload,
    required String logLabel,
  }) =>
      LocalNotificationDailyAndDownload.scheduleDailyReminder(
        plugin: _notificationsPlugin,
        id: id,
        timeHhmm: timeHhmm,
        isEnabled: isEnabled,
        defaultHour: defaultHour,
        defaultMinute: defaultMinute,
        title: title,
        body: body,
        payload: payload,
        logLabel: logLabel,
      );

  static Future<void> cancelNotificationById(int id) async {
    if (Platform.isWindows) return;
    try {
      await _notificationsPlugin.cancel(id);
    } catch (e) {
      debugPrint('[LocalNotificationService] cancel($id) error: $e');
    }
  }

  static Future<void> showTestNotification({String? sound}) =>
      LocalNotificationDailyAndDownload.showTestNotification(
        _notificationsPlugin,
        sound: sound,
      );

  static Future<void> showDownloadProgressNotification({
    required int current,
    required int total,
    required String statusText,
  }) =>
      LocalNotificationDailyAndDownload.showDownloadProgressNotification(
        plugin: _notificationsPlugin,
        current: current,
        total: total,
        statusText: statusText,
      );

  static Future<void> showDownloadCompletedNotification({required int total}) =>
      LocalNotificationDailyAndDownload.showDownloadCompletedNotification(
        _notificationsPlugin,
        total: total,
      );

  static Future<void> cancelDownloadNotification() =>
      LocalNotificationDailyAndDownload.cancelDownloadNotification(
        _notificationsPlugin,
      );

  static Future<void> scheduleSeasonalReligiousReminders({
    required List<ReligiousDayEntry> upcomingDays,
    required bool isEnabled,
    bool isTurkish = true,
    PrayerTimings? timings,
  }) async {
    if (Platform.isWindows) return;
    try {
      await LocalNotificationSeasonalScheduler.scheduleReligiousDayReminders(
        plugin: _notificationsPlugin,
        upcomingDays: upcomingDays,
        isEnabled: isEnabled,
        isTurkish: isTurkish,
        timings: timings,
      );
    } catch (e) {
      debugPrint('[LocalNotificationService] seasonal schedule error: $e');
    }
  }

  static Future<void> scheduleRamadanReminders({
    required PrayerTimings timings,
    required bool isSahurEnabled,
    required int sahurMinutesBefore,
    required bool isIftarEnabled,
    required int iftarMinutesBefore,
    bool isTurkish = true,
    String? city,
  }) async {
    if (Platform.isWindows) return;
    try {
      await LocalNotificationSeasonalScheduler.scheduleRamadanTimingReminders(
        plugin: _notificationsPlugin,
        timings: timings,
        isSahurEnabled: isSahurEnabled,
        sahurMinutesBefore: sahurMinutesBefore,
        isIftarEnabled: isIftarEnabled,
        iftarMinutesBefore: iftarMinutesBefore,
        isTurkish: isTurkish,
        city: city,
      );
    } catch (e) {
      debugPrint('[LocalNotificationService] ramadan schedule error: $e');
    }
  }
}
