import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../features/namaz_vakitleri/domain/models/religious_calendar_models.dart';
import 'local_notification_channels.dart';
import 'local_notification_special_weekly.dart';
import 'prayer_times_models.dart';

/// Dini günler, kandiller, sahur ve iftar yerel bildirim planlayıcısı.
abstract final class LocalNotificationSeasonalScheduler {
  static Future<void> scheduleReligiousDayReminders({
    required FlutterLocalNotificationsPlugin plugin,
    required List<ReligiousDayEntry> upcomingDays,
    required bool isEnabled,
    required bool isTurkish,
  }) async {
    for (int i = 0; i < 40; i++) {
      try {
        await plugin.cancel(
          NotificationIds.baseSeasonalReligiousDayNotificationId + i,
        );
      } catch (e) {
        debugPrint('[SeasonalScheduler] cancel error: $e');
      }
    }
    if (!isEnabled) return;

    final config = resolveNotificationChannelConfig('Bülbül Sesi');
    final now = tz.TZDateTime.now(tz.local);
    final entries = upcomingDays.take(Platform.isIOS ? 3 : 10).toList();
    int offset = 0;

    for (final entry in entries) {
      final eveDate = entry.date.subtract(const Duration(days: 1));
      final eveTrigger = tz.TZDateTime(
        tz.local,
        eveDate.year,
        eveDate.month,
        eveDate.day,
        19,
        0,
      );
      if (eveTrigger.isAfter(now)) {
        final eveTitle = isTurkish
            ? '${entry.emoji} Yarın ${entry.titleTr}'
            : '${entry.emoji} Tomorrow: ${entry.titleEn}';
        await scheduleZonedNotificationWithFallback(
          plugin: plugin,
          id: NotificationIds.baseSeasonalReligiousDayNotificationId + offset,
          title: eveTitle,
          body: entry.summary(isTurkish),
          scheduledDate: eveTrigger,
          notificationDetails: createNotificationDetails(
            config: config,
            title: eveTitle,
          ),
          payload: 'namaz|0',
        );
      }
      offset++;

      final dayTrigger = tz.TZDateTime(
        tz.local,
        entry.date.year,
        entry.date.month,
        entry.date.day,
        9,
        0,
      );
      if (dayTrigger.isAfter(now)) {
        final dayTitle = '${entry.emoji} ${entry.greeting(isTurkish)}';
        await scheduleZonedNotificationWithFallback(
          plugin: plugin,
          id: NotificationIds.baseSeasonalReligiousDayNotificationId + offset,
          title: dayTitle,
          body: entry.summary(isTurkish),
          scheduledDate: dayTrigger,
          notificationDetails: createNotificationDetails(
            config: config,
            title: dayTitle,
          ),
          payload: 'namaz|0',
        );
      }
      offset++;
    }
  }

  static Future<void> scheduleRamadanTimingReminders({
    required FlutterLocalNotificationsPlugin plugin,
    required PrayerTimings timings,
    required bool isSahurEnabled,
    required int sahurMinutesBefore,
    required bool isIftarEnabled,
    required int iftarMinutesBefore,
    required bool isTurkish,
  }) async {
    for (final id in const [
      NotificationIds.ramadanSahurNotificationId,
      NotificationIds.ramadanIftarNotificationId,
    ]) {
      try {
        await plugin.cancel(id);
      } catch (e) {
        debugPrint('[SeasonalScheduler] ramadan cancel error: $e');
      }
    }

    final config = resolveNotificationChannelConfig('Bülbül Sesi');
    final now = tz.TZDateTime.now(tz.local);
    if (isSahurEnabled) {
      final target = _nextOccurrenceBefore(
        now: now,
        hhmm: timings.fajr,
        minutesBefore: sahurMinutesBefore,
      );
      if (target != null) {
        final title = isTurkish
            ? '🌙 Sahur / İmsak Hatırlatması'
            : '🌙 Suhoor Reminder';
        final body = isTurkish
            ? 'İmsak vaktine ($sahurMinutesBefore dk) yaklaşıldı (${timings.fajr}).'
            : '$sahurMinutesBefore min left before Suhoor (${timings.fajr}).';
        await scheduleZonedNotificationWithFallback(
          plugin: plugin,
          id: NotificationIds.ramadanSahurNotificationId,
          title: title,
          body: body,
          scheduledDate: target,
          notificationDetails: createNotificationDetails(
            config: config,
            title: title,
          ),
          payload: 'namaz|2',
        );
      }
    }

    if (isIftarEnabled) {
      final target = _nextOccurrenceBefore(
        now: now,
        hhmm: timings.maghrib,
        minutesBefore: iftarMinutesBefore,
      );
      if (target != null) {
        final title = isTurkish
            ? '🌅 İftar Vakti Yaklaşıyor'
            : '🌅 Iftar Approaching';
        final body = isTurkish
            ? 'İftara $iftarMinutesBefore dakika kaldı (${timings.maghrib}).'
            : '$iftarMinutesBefore min left until Iftar (${timings.maghrib}).';
        await scheduleZonedNotificationWithFallback(
          plugin: plugin,
          id: NotificationIds.ramadanIftarNotificationId,
          title: title,
          body: body,
          scheduledDate: target,
          notificationDetails: createNotificationDetails(
            config: config,
            title: title,
          ),
          payload: 'namaz|2',
        );
      }
    }
  }

  static tz.TZDateTime? _nextOccurrenceBefore({
    required tz.TZDateTime now,
    required String hhmm,
    required int minutesBefore,
  }) {
    final parts = hhmm.trim().split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null) return null;

    var candidate = tz.TZDateTime(tz.local, now.year, now.month, now.day, h, m)
        .subtract(Duration(minutes: minutesBefore));
    if (!candidate.isAfter(now)) {
      candidate = candidate.add(const Duration(days: 1));
    }
    return candidate;
  }
}
