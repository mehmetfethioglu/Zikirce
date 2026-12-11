import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// Günlük oyun ve sıralama hatırlatma yerel bildirim servisi.
abstract interface class ReminderNotificationService {
  Future<void> init();
  Future<void> syncDailyReminder({required bool enabled, required int hour});
  Future<void> cancelAll();
}

class NoopReminderNotificationService implements ReminderNotificationService {
  const NoopReminderNotificationService();

  @override
  Future<void> init() async {}

  @override
  Future<void> syncDailyReminder({
    required bool enabled,
    required int hour,
  }) async {}

  @override
  Future<void> cancelAll() async {}
}

class LocalReminderNotificationService implements ReminderNotificationService {
  LocalReminderNotificationService({FlutterLocalNotificationsPlugin? plugin})
      : _plugin = plugin ?? FlutterLocalNotificationsPlugin();

  static const int dailyReminderId = 1027;
  static const String _channelId = 'cuhela_daily_reminder';
  static const String _channelName = 'Günlük Oyun Hatırlatması';
  static const String _channelDesc =
      'Günlük 27 Soru ve seri hatırlatması (en fazla günde 1 kez)';

  final FlutterLocalNotificationsPlugin _plugin;
  bool _initialized = false;
  bool _tzReady = false;

  bool get _isMobilePlatform =>
      !kIsWeb &&
      (defaultTargetPlatform == TargetPlatform.android ||
          defaultTargetPlatform == TargetPlatform.iOS);

  void _ensureTimezones() {
    if (_tzReady) return;
    tz_data.initializeTimeZones();
    final offsetMs = DateTime.now().timeZoneOffset.inMilliseconds;
    tz.Location resolved = tz.UTC;
    if (offsetMs == 3 * 3600 * 1000 &&
        tz.timeZoneDatabase.locations.containsKey('Europe/Istanbul')) {
      resolved = tz.getLocation('Europe/Istanbul');
    } else {
      for (final loc in tz.timeZoneDatabase.locations.values) {
        if (loc.currentTimeZone.offset == offsetMs) {
          resolved = loc;
          break;
        }
      }
    }
    tz.setLocalLocation(resolved);
    _tzReady = true;
  }

  @override
  Future<void> init() async {
    if (_initialized || !_isMobilePlatform) return;
    try {
      _ensureTimezones();
      const androidInit = AndroidInitializationSettings('@mipmap/ic_launcher');
      const darwinInit = DarwinInitializationSettings(
        requestAlertPermission: false,
        requestBadgePermission: false,
        requestSoundPermission: false,
      );
      const settings = InitializationSettings(
        android: androidInit,
        iOS: darwinInit,
      );
      await _plugin.initialize(settings);
      _initialized = true;
    } catch (error) {
      debugPrint('Reminder notifications init skipped: $error');
    }
  }

  Future<void> _requestPermissionsIfNeeded() async {
    if (defaultTargetPlatform == TargetPlatform.android) {
      final android = _plugin.resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin>();
      await android?.requestNotificationsPermission();
    } else if (defaultTargetPlatform == TargetPlatform.iOS) {
      final ios = _plugin.resolvePlatformSpecificImplementation<
          IOSFlutterLocalNotificationsPlugin>();
      await ios?.requestPermissions(alert: true, badge: true, sound: true);
    }
  }

  tz.TZDateTime _nextInstanceOfHour(int hour) {
    final safeHour = hour.clamp(0, 23);
    final now = tz.TZDateTime.now(tz.local);
    var scheduled = tz.TZDateTime(
      tz.local,
      now.year,
      now.month,
      now.day,
      safeHour,
    );
    if (!scheduled.isAfter(now)) {
      scheduled = scheduled.add(const Duration(days: 1));
    }
    return scheduled;
  }

  @override
  Future<void> syncDailyReminder({
    required bool enabled,
    required int hour,
  }) async {
    if (!_isMobilePlatform) return;
    await init();
    if (!_initialized) return;
    try {
      await _plugin.cancel(dailyReminderId);
      if (!enabled) return;

      await _requestPermissionsIfNeeded();
      final scheduledAt = _nextInstanceOfHour(hour);
      const details = NotificationDetails(
        android: AndroidNotificationDetails(
          _channelId,
          _channelName,
          channelDescription: _channelDesc,
          importance: Importance.defaultImportance,
          priority: Priority.defaultPriority,
        ),
        iOS: DarwinNotificationDetails(),
      );
      await _plugin.zonedSchedule(
        dailyReminderId,
        'Cühela • Günlük Tur Hazır!',
        'Günün 27 Sorusu ve seri ödülün seni bekliyor.',
        scheduledAt,
        details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: DateTimeComponents.time,
      );
    } catch (error) {
      debugPrint('Reminder schedule skipped: $error');
    }
  }

  @override
  Future<void> cancelAll() async {
    if (!_isMobilePlatform || !_initialized) return;
    try {
      await _plugin.cancelAll();
    } catch (error) {
      debugPrint('Reminder cancelAll skipped: $error');
    }
  }
}
