import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'ios_alarmkit_service.dart';
import 'local_notification_channels.dart';
import 'prayer_times_models.dart';

class SpecialWeeklyPrefs {
  final bool isFeraciyeEnabled;
  final int feraciyeMinutesBefore;
  final String feraciyeCustomTime;
  final String feraciyeSound;
  final bool isThursdaySelaEnabled;
  final int thursdaySelaMinutesBefore;
  final String thursdaySelaCustomTime;
  final String thursdaySelaSound;
  final bool isFridaySelaEnabled;
  final int fridaySelaMinutesBefore;
  final String fridaySelaCustomTime;
  final String fridaySelaSound;

  const SpecialWeeklyPrefs({
    required this.isFeraciyeEnabled,
    required this.feraciyeMinutesBefore,
    required this.feraciyeCustomTime,
    required this.feraciyeSound,
    required this.isThursdaySelaEnabled,
    required this.thursdaySelaMinutesBefore,
    required this.thursdaySelaCustomTime,
    required this.thursdaySelaSound,
    required this.isFridaySelaEnabled,
    required this.fridaySelaMinutesBefore,
    required this.fridaySelaCustomTime,
    required this.fridaySelaSound,
  });

  factory SpecialWeeklyPrefs.fromPrefs(SharedPreferences prefs) {
    return SpecialWeeklyPrefs(
      isFeraciyeEnabled: prefs.getBool('IsFeraciyeEnabled_v2') ?? false,
      feraciyeMinutesBefore: prefs.getInt('FeraciyeMinutesBeforeMaghrib') ?? 15,
      feraciyeCustomTime: prefs.getString('FeraciyeCustomTime') ?? '',
      feraciyeSound: prefs.getString('FeraciyeSound') ?? 'Feraciye Duası',
      isThursdaySelaEnabled: prefs.getBool('IsThursdaySelaEnabled_v2') ?? false,
      thursdaySelaMinutesBefore:
          prefs.getInt('ThursdaySelaMinutesBeforeIsha') ?? 30,
      thursdaySelaCustomTime: prefs.getString('ThursdaySelaCustomTime') ?? '',
      thursdaySelaSound: prefs.getString('ThursdaySelaSound') ?? 'Salâ Sesi',
      isFridaySelaEnabled: prefs.getBool('IsFridaySelaEnabled_v2') ?? false,
      fridaySelaMinutesBefore:
          prefs.getInt('FridaySelaMinutesBeforeDhuhr') ?? 45,
      fridaySelaCustomTime: prefs.getString('FridaySelaCustomTime') ?? '',
      fridaySelaSound: prefs.getString('FridaySelaSound') ?? 'Salâ Sesi',
    );
  }
}

/// exactAllowWhileIdle desteklenmezse inexactAllowWhileIdle ile zamanlanmış bildirimi korur.
Future<void> scheduleZonedNotificationWithFallback({
  required FlutterLocalNotificationsPlugin plugin,
  required int id,
  required String title,
  required String body,
  required tz.TZDateTime scheduledDate,
  required NotificationDetails notificationDetails,
  required String payload,
  DateTimeComponents? matchDateTimeComponents,
}) async {
  try {
    await plugin.zonedSchedule(
      id,
      title,
      body,
      scheduledDate,
      notificationDetails,
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.wallClockTime,
      payload: payload,
      matchDateTimeComponents: matchDateTimeComponents,
    );
  } catch (e) {
    debugPrint(
      '[LocalNotificationService] exactAllowWhileIdle failed ($e), falling back to inexactAllowWhileIdle for id $id',
    );
    try {
      await plugin.zonedSchedule(
        id,
        title,
        body,
        scheduledDate,
        notificationDetails,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        uiLocalNotificationDateInterpretation:
            UILocalNotificationDateInterpretation.wallClockTime,
        payload: payload,
        matchDateTimeComponents: matchDateTimeComponents,
      );
    } catch (e2) {
      debugPrint(
        '[LocalNotificationService] Inexact zonedSchedule also failed: $e2',
      );
    }
  }
}

/// Bir sonraki hedef haftanın günü için kesinlikle gelecekteki TZDateTime'ı hesaplar.
tz.TZDateTime computeNextSpecialWeeklyDateTime({
  required tz.TZDateTime now,
  required int targetWeekday,
  required tz.TZDateTime Function(DateTime date) resolveTargetForDate,
}) {
  final daysUntil = (targetWeekday - now.weekday + 7) % 7;
  var candidateDate = DateTime(now.year, now.month, now.day + daysUntil);
  var candidateTarget = resolveTargetForDate(candidateDate);
  if (!candidateTarget.isAfter(now)) {
    candidateDate = candidateDate.add(const Duration(days: 7));
    candidateTarget = resolveTargetForDate(candidateDate);
  }
  return candidateTarget;
}

tz.TZDateTime _parseHhmmForDate(DateTime date, String hhmm) {
  final clean = hhmm.trim().split(' ').first;
  final parts = clean.split(':');
  if (parts.length < 2) {
    return tz.TZDateTime(tz.local, date.year, date.month, date.day);
  }
  final h = int.tryParse(parts[0].trim()) ?? 0;
  final m = int.tryParse(parts[1].trim()) ?? 0;
  return tz.TZDateTime(tz.local, date.year, date.month, date.day, h, m);
}

class _SpecialWeeklySlotSpec {
  final int slotOffset;
  final int targetWeekday;
  final String customTime;
  final int minutesBefore;
  final String Function(PrayerTimings t) baseTimeSelector;
  final String sound;
  final String title;
  final String customBody;
  final String relativeBody;
  final String payload;

  const _SpecialWeeklySlotSpec({
    required this.slotOffset,
    required this.targetWeekday,
    required this.customTime,
    required this.minutesBefore,
    required this.baseTimeSelector,
    required this.sound,
    required this.title,
    required this.customBody,
    required this.relativeBody,
    required this.payload,
  });
}

List<_SpecialWeeklySlotSpec> _buildEnabledWeeklySpecs(SpecialWeeklyPrefs cfg) {
  return <_SpecialWeeklySlotSpec>[
    if (cfg.isFeraciyeEnabled)
      _SpecialWeeklySlotSpec(
        slotOffset: 0,
        targetWeekday: DateTime.thursday,
        customTime: cfg.feraciyeCustomTime,
        minutesBefore: cfg.feraciyeMinutesBefore,
        baseTimeSelector: (t) => t.maghrib,
        sound: cfg.feraciyeSound,
        title: '🤲 Perşembe Feraciye Duası Vakti',
        customBody:
            'Cuma gecesine girerken okunan mübarek Feraciye Duası vakti girdi. Faziletini okumak ve dinlemek için dokunun.',
        relativeBody:
            'Akşam ezanına ${cfg.feraciyeMinutesBefore} dk kaldı. Mübarek Cuma gecesi Feraciye Duası vakti girdi.',
        payload: 'special_spiritual|feraciye',
      ),
    if (cfg.isThursdaySelaEnabled)
      _SpecialWeeklySlotSpec(
        slotOffset: 1,
        targetWeekday: DateTime.thursday,
        customTime: cfg.thursdaySelaCustomTime,
        minutesBefore: cfg.thursdaySelaMinutesBefore,
        baseTimeSelector: (t) => t.isha,
        sound: cfg.thursdaySelaSound,
        title: '🕌 Cuma Gecesi Salâ Vakti',
        customBody:
            'Mübarek Cuma gecesi salâ vakti girdi. Efendimiz\'e (s.a.v.) salât ü selâm getirmeyi unutmayın.',
        relativeBody:
            'Yatsı ezanına ${cfg.thursdaySelaMinutesBefore} dk kaldı. Mübarek Cuma gecesi salâ vakti girdi.',
        payload: 'special_spiritual|thursday_sela',
      ),
    if (cfg.isFridaySelaEnabled)
      _SpecialWeeklySlotSpec(
        slotOffset: 2,
        targetWeekday: DateTime.friday,
        customTime: cfg.fridaySelaCustomTime,
        minutesBefore: cfg.fridaySelaMinutesBefore,
        baseTimeSelector: (t) => t.dhuhr,
        sound: cfg.fridaySelaSound,
        title: '🕌 Cuma Vakti Salâsı',
        customBody:
            'Mübarek Cuma salâsı vakti girdi. Cum\'anız mübarek olsun, salât ü selâm getirmeyi unutmayın.',
        relativeBody:
            'Cuma ezanına ${cfg.fridaySelaMinutesBefore} dk kaldı. Cuma salâsı vakti girdi, Cum\'anız mübarek olsun.',
        payload: 'special_spiritual|friday_sela',
      ),
  ];
}

tz.TZDateTime _resolveSlotTargetTime({
  required _SpecialWeeklySlotSpec spec,
  required tz.TZDateTime currentTZNow,
  required PrayerTimings Function(DateTime date) resolveTimingsForDate,
}) {
  final hasCustom = spec.customTime.trim().contains(':');
  return computeNextSpecialWeeklyDateTime(
    now: currentTZNow,
    targetWeekday: spec.targetWeekday,
    resolveTargetForDate: (date) {
      if (hasCustom) return _parseHhmmForDate(date, spec.customTime);
      final timings = resolveTimingsForDate(date);
      return _parseHhmmForDate(date, spec.baseTimeSelector(timings))
          .subtract(Duration(minutes: spec.minutesBefore));
    },
  );
}

/// iOS 26+ AlarmKit için haftalık Feraciye ve Salâ alarm isteklerini üretir.
List<IosAlarmKitRequest> buildSpecialWeeklyAlarmKitRequests({
  required SpecialWeeklyPrefs cfg,
  required tz.TZDateTime currentTZNow,
  required PrayerTimings Function(DateTime date) resolveTimingsForDate,
}) {
  final specs = _buildEnabledWeeklySpecs(cfg);
  return specs.map((spec) {
    final targetTime = _resolveSlotTargetTime(
      spec: spec,
      currentTZNow: currentTZNow,
      resolveTimingsForDate: resolveTimingsForDate,
    );
    final channelCfg = resolveNotificationChannelConfig(spec.sound);
    return IosAlarmKitRequest(
      title: spec.title,
      soundFileName: channelCfg.darwinSound ?? 'bulbul.wav',
      payload: spec.payload,
      weekday: spec.targetWeekday,
      hour: targetTime.hour,
      minute: targetTime.minute,
    );
  }).toList();
}

/// Perşembe Feraciye / Salâ ve Cuma Salâsı haftalık tekrarlı özel bildirimlerini planlar.
Future<void> scheduleUpcomingSpecialWeekly({
  required FlutterLocalNotificationsPlugin plugin,
  required SpecialWeeklyPrefs cfg,
  required tz.TZDateTime currentTZNow,
  required PrayerTimings Function(DateTime date) resolveTimingsForDate,
  bool skipBecauseHandledByAlarmKit = false,
}) async {
  if (skipBecauseHandledByAlarmKit) return;
  for (final spec in _buildEnabledWeeklySpecs(cfg)) {
    final hasCustom = spec.customTime.trim().contains(':');
    final targetTime = _resolveSlotTargetTime(
      spec: spec,
      currentTZNow: currentTZNow,
      resolveTimingsForDate: resolveTimingsForDate,
    );
    final details = createNotificationDetails(
      config: resolveNotificationChannelConfig(spec.sound),
      title: spec.title,
    );
    await scheduleZonedNotificationWithFallback(
      plugin: plugin,
      id: NotificationIds.baseSpecialWeeklyNotificationId + spec.slotOffset,
      title: spec.title,
      body: hasCustom ? spec.customBody : spec.relativeBody,
      scheduledDate: targetTime,
      notificationDetails: details,
      payload: spec.payload,
      matchDateTimeComponents: DateTimeComponents.dayOfWeekAndTime,
    );
  }
}
