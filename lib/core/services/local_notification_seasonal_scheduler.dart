import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/timezone.dart' as tz;
import '../../features/namaz_vakitleri/domain/models/religious_calendar_models.dart';
import 'local_notification_channels.dart';
import 'local_notification_special_weekly.dart';
import 'prayer_times_service.dart';

/// Dini günler, kandiller, sahur ve iftar yerel bildirim planlayıcısı.
abstract final class LocalNotificationSeasonalScheduler {
  static Future<void> scheduleReligiousDayReminders({
    required FlutterLocalNotificationsPlugin plugin,
    required List<ReligiousDayEntry> upcomingDays,
    required bool isEnabled,
    required bool isTurkish,
    PrayerTimings? timings,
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

    final prefs = await SharedPreferences.getInstance();
    final soundSetting = prefs.getString('SelectedCongratulationSound') ??
        prefs.getString('SelectedReminderSound') ??
        kDefaultNotificationSound;
    final config = resolveNotificationChannelConfig(soundSetting);
    final now = tz.TZDateTime.now(tz.local);
    final entries = upcomingDays.take(Platform.isIOS ? 6 : 12).toList();
    final maghribHm = _parseHourMinute(timings?.maghrib ?? '');
    int offset = 0;

    for (final entry in entries) {
      final eveDate = entry.date.subtract(const Duration(days: 1));
      final eveHour = entry.startsAtMaghrib && maghribHm != null ? maghribHm.$1 : 19;
      final eveMinute = entry.startsAtMaghrib && maghribHm != null ? maghribHm.$2 : 0;
      final eveTrigger = tz.TZDateTime(
        tz.local,
        eveDate.year,
        eveDate.month,
        eveDate.day,
        eveHour,
        eveMinute,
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
    String? city,
  }) async {
    for (int i = 0; i < 20; i++) {
      try {
        await plugin.cancel(NotificationIds.ramadanSahurNotificationId + i);
      } catch (e) {
        debugPrint('[SeasonalScheduler] ramadan cancel error: $e');
      }
    }
    if (!isSahurEnabled && !isIftarEnabled) return;

    final prefs = await SharedPreferences.getInstance();
    final soundSetting = prefs.getString('SelectedReminderSound') ??
        prefs.getString('SelectedPrayerSound') ??
        kDefaultNotificationSound;
    final config = resolveNotificationChannelConfig(soundSetting);
    final now = tz.TZDateTime.now(tz.local);
    final refDate = DateTime(now.year, now.month, now.day);
    final daysToSchedule = Platform.isIOS ? 5 : 7;

    for (int dayOffset = 0; dayOffset < daysToSchedule; dayOffset++) {
      final day = refDate.add(Duration(days: dayOffset));
      final dayTimings = (dayOffset == 0 || city == null || city.isEmpty)
          ? timings
          : PrayerTimesService.calculateCalibratedPrayerTimesForDate(
              city: city,
              targetDate: day,
              referenceTodayTimings: timings,
              referenceDate: refDate,
            );

      if (isSahurEnabled) {
        final target = _triggerBeforeOnDate(
          date: day,
          now: now,
          hhmm: dayTimings.fajr,
          minutesBefore: sahurMinutesBefore,
        );
        if (target != null) {
          final title = isTurkish
              ? '🌙 Sahur / İmsak Hatırlatması'
              : '🌙 Suhoor Reminder';
          final body = isTurkish
              ? 'İmsak vaktine ($sahurMinutesBefore dk) yaklaşıldı (${dayTimings.fajr}).'
              : '$sahurMinutesBefore min left before Suhoor (${dayTimings.fajr}).';
          await scheduleZonedNotificationWithFallback(
            plugin: plugin,
            id: NotificationIds.ramadanSahurNotificationId + dayOffset,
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
        final target = _triggerBeforeOnDate(
          date: day,
          now: now,
          hhmm: dayTimings.maghrib,
          minutesBefore: iftarMinutesBefore,
        );
        if (target != null) {
          final title = isTurkish
              ? '🌅 İftar Vakti Yaklaşıyor'
              : '🌅 Iftar Approaching';
          final body = isTurkish
              ? 'İftara $iftarMinutesBefore dakika kaldı (${dayTimings.maghrib}).'
              : '$iftarMinutesBefore min left until Iftar (${dayTimings.maghrib}).';
          await scheduleZonedNotificationWithFallback(
            plugin: plugin,
            id: NotificationIds.ramadanSahurNotificationId + 10 + dayOffset,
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
  }

  static (int, int)? _parseHourMinute(String hhmm) {
    final clean = hhmm.trim().split(' ').first;
    final parts = clean.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null) return null;
    return (h, m);
  }

  static tz.TZDateTime? _triggerBeforeOnDate({
    required DateTime date,
    required tz.TZDateTime now,
    required String hhmm,
    required int minutesBefore,
  }) {
    final hm = _parseHourMinute(hhmm);
    if (hm == null) return null;
    final candidate = tz.TZDateTime(
      tz.local,
      date.year,
      date.month,
      date.day,
      hm.$1,
      hm.$2,
    ).subtract(Duration(minutes: minutesBefore));
    return candidate.isAfter(now) ? candidate : null;
  }
}
