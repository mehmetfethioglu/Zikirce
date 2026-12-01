import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import 'local_notification_channels.dart';
import 'local_notification_special_weekly.dart';

/// Tekil bir gün için 5 vakit "Namazınızı Kıldınız mı?" takip bildirimlerini zamanlar.
Future<void> schedulePrayerQuestionsForDay({
  required FlutterLocalNotificationsPlugin plugin,
  required SharedPreferences prefs,
  required int dayOffset,
  required String dayStr,
  required String todayStr,
  required String? todayFardDate,
  required tz.TZDateTime currentTZNow,
  required NotificationChannelConfig channelConfig,
  required int qOffset,
  required String qCustomTime,
  required tz.TZDateTime Function(String hhmm) parseTZ,
  required tz.TZDateTime tFajr,
  required tz.TZDateTime tSunrise,
  required tz.TZDateTime tDhuhr,
  required tz.TZDateTime tAsr,
  required tz.TZDateTime tMaghrib,
  required tz.TZDateTime tIsha,
}) async {
  final yatsiTarget = qCustomTime.trim().contains(':')
      ? parseTZ(qCustomTime)
      : tIsha.add(Duration(minutes: qOffset));
  final qItems = [
    (name: 'Sabah', entry: tFajr, next: tSunrise, target: tSunrise.subtract(Duration(minutes: qOffset)), minOff: 20, k1: 'ImsakNotificationEnabled', k2: 'SabahNotificationEnabled'),
    (name: 'Öğle', entry: tDhuhr, next: tAsr, target: tAsr.subtract(Duration(minutes: qOffset)), minOff: 60, k1: 'OgleNotificationEnabled', k2: 'OgleNotificationEnabled'),
    (name: 'İkindi', entry: tAsr, next: tMaghrib, target: tMaghrib.subtract(Duration(minutes: qOffset)), minOff: 45, k1: 'IkindiNotificationEnabled', k2: 'IkindiNotificationEnabled'),
    (name: 'Akşam', entry: tMaghrib, next: tIsha, target: tIsha.subtract(Duration(minutes: qOffset)), minOff: 20, k1: 'AksamNotificationEnabled', k2: 'AksamNotificationEnabled'),
    (name: 'Yatsı', entry: tIsha, next: tIsha.add(const Duration(hours: 4)), target: yatsiTarget, minOff: 15, k1: 'YatsiNotificationEnabled', k2: 'YatsiNotificationEnabled'),
  ];

  for (var qIdx = 0; qIdx < qItems.length; qIdx++) {
    final q = qItems[qIdx];
    if (!(prefs.getBool(q.k1) ?? prefs.getBool(q.k2) ?? true)) continue;
    if (dayOffset == 0) {
      final done = (todayFardDate == todayStr &&
              (prefs.getBool('TodayFard_${q.name}') ?? false)) ||
          (prefs.getBool('TodayPrayerAnswered_${todayStr}_${q.name}') ?? false);
      if (done) continue;
    }

    var qTime = q.target;
    final minQTime = q.entry.add(Duration(minutes: q.minOff));
    if (qTime.isBefore(minQTime)) {
      final win = q.next.difference(q.entry).inMinutes;
      if (win <= q.minOff + 10) continue;
      qTime = q.entry.add(
        Duration(minutes: (win * 0.65).round().clamp(q.minOff, win - 10)),
      );
    }
    if (!qTime.isAfter(q.entry) || qTime.isBefore(currentTZNow)) continue;

    const title = 'Namazınızı Kıldınız mı? 🕌';
    await scheduleZonedNotificationWithFallback(
      plugin: plugin,
      id: NotificationIds.baseQuestionNotificationId + (dayOffset * 10) + qIdx,
      title: title,
      body: '${q.name} namazınızı kıldınız mı?',
      scheduledDate: qTime,
      notificationDetails:
          createNotificationDetails(config: channelConfig, title: title),
      payload: 'prayer_question|${q.name}|$dayStr',
    );
  }
}
