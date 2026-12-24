import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import '../../features/namaz_vakitleri/data/farz_32_data.dart';
import 'ios_alarmkit_service.dart';
import 'local_notification_channels.dart';
import 'local_notification_question_scheduler.dart';
import 'local_notification_special_weekly.dart';
import 'prayer_times_service.dart';

/// 5 günlük namaz vakti ve 32 Farz bildirimlerini zamanlar.
abstract final class LocalNotificationPrayerScheduler {
  static String? _lastScheduledSignature;
  static DateTime? _lastScheduledTime;
  static bool _isScheduling = false;
  static const String _scheduleSchemaVersion = 'v10_ios26_alarmkit_and_phrase_clips';

  static Future<void> ensureTimezoneInitialized() async {
    try {
      if (tz.local.name != 'UTC' && tz.local.name != 'Etc/UTC') return;
    } catch (e) {
      debugPrint('[local_notification_service.dart] suppressed error: $e');
    }
    try {
      tz.initializeTimeZones();
      final timeZoneName = await FlutterTimezone.getLocalTimezone();
      tz.setLocalLocation(tz.getLocation(timeZoneName));
    } catch (_) {
      try {
        tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
      } catch (e) {
        debugPrint('[local_notification_service.dart] suppressed error: $e');
      }
    }
  }

  static Future<void> cancelAllPrayerNotifications(
    FlutterLocalNotificationsPlugin plugin,
  ) async {
    if (Platform.isIOS) {
      await IosAlarmKitService.cancelAllAlarms();
    }
    try {
      final pending = await plugin.pendingNotificationRequests();
      if (pending.isNotEmpty) {
        final toCancel = pending
            .map((p) => p.id)
            .where((id) =>
                (id >= NotificationIds.basePrayerNotificationId &&
                    id < NotificationIds.basePrayerNotificationId + 100) ||
                (id >= NotificationIds.baseQuestionNotificationId &&
                    id < NotificationIds.baseQuestionNotificationId + 100) ||
                (id >= NotificationIds.baseSpecialWeeklyNotificationId &&
                    id <
                        NotificationIds.baseSpecialWeeklyNotificationId + 100) ||
                id == NotificationIds.dailyKazaReminderNotificationId)
            .toList();
        await Future.wait(toCancel.map((id) => plugin.cancel(id)));
        return;
      }
    } catch (e) {
      debugPrint('[local_notification_service.dart] suppressed error: $e');
    }

    try {
      await Future.wait(<Future<void>>[
        for (int i = 0; i < 70; i++)
          plugin.cancel(NotificationIds.basePrayerNotificationId + i),
        for (int i = 0; i < 70; i++)
          plugin.cancel(NotificationIds.baseQuestionNotificationId + i),
        for (int i = 0; i < 50; i++)
          plugin.cancel(NotificationIds.baseSpecialWeeklyNotificationId + i),
        plugin.cancel(NotificationIds.dailyKazaReminderNotificationId),
      ]);
    } catch (e) {
      debugPrint('[LocalNotificationService] cancelAllPrayerNotifications error: $e');
    }
  }

  static Future<void> cancelTodayQuestionNotification(
    FlutterLocalNotificationsPlugin plugin,
    String prayerName,
  ) async {
    const questionIndexMap = {
      'Sabah': 0,
      'İmsak': 0,
      'Öğle': 1,
      'İkindi': 2,
      'Akşam': 3,
      'Yatsı': 4,
    };
    final idx = questionIndexMap[prayerName];
    if (idx != null) {
      final id = NotificationIds.baseQuestionNotificationId + idx;
      await plugin.cancel(id);
      debugPrint('[LocalNotificationService] Smart cancellation: Cancelled question notification for $prayerName (id: $id)');
    }
  }

  static String _resolveActiveCity(SharedPreferences prefs) {
    final activeSessionId = prefs.getString('ActiveSessionId');
    if (activeSessionId != null &&
        activeSessionId.isNotEmpty &&
        activeSessionId != 'default_user') {
      final sessionCity = prefs.getString('SelectedCity_$activeSessionId') ??
          prefs.getString('AppCity_$activeSessionId') ??
          prefs.getString('selected_city_$activeSessionId');
      if (sessionCity != null && sessionCity.isNotEmpty) return sessionCity;
    }
    return prefs.getString('SelectedCity') ??
        prefs.getString('AppCity') ??
        prefs.getString('selected_city') ??
        'İstanbul';
  }

  static Future<void> scheduleAllPrayerNotifications(
    FlutterLocalNotificationsPlugin plugin,
    PrayerTimings timings, {
    bool force = false,
    String? cityOverride,
  }) async {
    if (_isScheduling) return;
    _isScheduling = true;
    try {
      await ensureTimezoneInitialized();
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final prefs = await SharedPreferences.getInstance();
      final city = (cityOverride != null && cityOverride.isNotEmpty)
          ? cityOverride
          : _resolveActiveCity(prefs);
      if (prefs.getString('SelectedCity') != city) {
        await prefs.setString('SelectedCity', city);
      }

      var effectiveToday = timings;
      if (timings.date.isNotEmpty && timings.date != todayStr) {
        try {
          effectiveToday = await PrayerTimesService.getPrayerTimes(city: city);
        } catch (_) {
          effectiveToday =
              PrayerTimesService.calculateOfflinePrayerTimes(city, now);
        }
      }

      final weeklyCfg = SpecialWeeklyPrefs.fromPrefs(prefs);
      final savedSchema = prefs.getString('LastPrayerScheduleSchemaVersion');
      final schemaUpgrade = savedSchema != _scheduleSchemaVersion;
      final signature =
          '${_scheduleSchemaVersion}_${city}_${effectiveToday.date}_${effectiveToday.fajr}_${effectiveToday.dhuhr}_${effectiveToday.asr}_${effectiveToday.isha}_${todayStr}_${weeklyCfg.isFeraciyeEnabled}_${weeklyCfg.feraciyeMinutesBefore}_${weeklyCfg.feraciyeCustomTime}_${weeklyCfg.feraciyeSound}_${weeklyCfg.isThursdaySelaEnabled}_${weeklyCfg.thursdaySelaMinutesBefore}_${weeklyCfg.thursdaySelaCustomTime}_${weeklyCfg.thursdaySelaSound}_${weeklyCfg.isFridaySelaEnabled}_${weeklyCfg.fridaySelaMinutesBefore}_${weeklyCfg.fridaySelaCustomTime}_${weeklyCfg.fridaySelaSound}';

      if (!force &&
          !schemaUpgrade &&
          _lastScheduledSignature == signature &&
          _lastScheduledTime != null &&
          now.difference(_lastScheduledTime!) < const Duration(minutes: 30)) {
        return;
      }
      _lastScheduledSignature = signature;
      _lastScheduledTime = now;
      if (schemaUpgrade) {
        await prefs.setString(
          'LastPrayerScheduleSchemaVersion',
          _scheduleSchemaVersion,
        );
      }

      await cancelAllPrayerNotifications(plugin);
      if (!(prefs.getBool('IsNamazReminderEnabled') ?? true)) return;

      await _scheduleFiveDayWindow(
        plugin: plugin,
        prefs: prefs,
        now: now,
        todayStr: todayStr,
        city: city,
        effectiveToday: effectiveToday,
        weeklyCfg: weeklyCfg,
      );
    } catch (e) {
      debugPrint(
        '[LocalNotificationService] scheduleAllPrayerNotifications error: $e',
      );
    } finally {
      _isScheduling = false;
    }
  }

  static Future<void> _scheduleFiveDayWindow({
    required FlutterLocalNotificationsPlugin plugin,
    required SharedPreferences prefs,
    required DateTime now,
    required String todayStr,
    required String city,
    required PrayerTimings effectiveToday,
    required SpecialWeeklyPrefs weeklyCfg,
  }) async {
    final soundSetting = prefs.getString('SelectedPrayerSound') ??
        prefs.getString('SelectedReminderSound') ??
        kDefaultNotificationSound;
    final channelConfig = resolveNotificationChannelConfig(soundSetting);
    final isQuestionEnabled =
        prefs.getBool('KazaQuestionNotificationEnabled') ?? true;
    final qMinutesBeforeEnd =
        prefs.getInt('KazaQuestionMinutesBeforeEnd') ?? 45;
    final qCustomTime = prefs.getString('KazaQuestionCustomTime') ?? '';

    final lastScheduledDay = prefs.getString('FarzNotificationLastScheduledDay');
    var baseFarzIdx = prefs.getInt('FarzNotificationCurrentIndex') ?? 0;
    if (lastScheduledDay != null && lastScheduledDay != todayStr) {
      final lastDayCount = prefs.getInt('FarzNotificationDaySlotsCount') ?? 5;
      baseFarzIdx = (baseFarzIdx + lastDayCount) % kFarz32List.length;
      await prefs.setInt('FarzNotificationCurrentIndex', baseFarzIdx);
    }
    await prefs.setString('FarzNotificationLastScheduledDay', todayStr);

    var globalFarzStep = 0;
    final daysLimit = Platform.isIOS ? 4 : 5;
    final currentTZNow = tz.TZDateTime.now(tz.local);
    final todayFardDate = prefs.getString('TodayFardDate');
    final rangeTimings = await PrayerTimesService.getPrayerTimesRange(
      city: city,
      startDate: now,
      days: daysLimit,
      referenceTodayTimings: effectiveToday,
    );

    tz.TZDateTime parseTZForDate(DateTime date, String hhmm) {
      final clean = hhmm.trim().split(' ').first;
      final parts = clean.split(':');
      if (parts.length < 2) {
        return tz.TZDateTime.fromMillisecondsSinceEpoch(tz.local, 0);
      }
      final h = int.tryParse(parts[0].trim()) ?? 0;
      final m = int.tryParse(parts[1].trim()) ?? 0;
      return tz.TZDateTime(tz.local, date.year, date.month, date.day, h, m);
    }

    PrayerTimings resolveDayTimings(DateTime targetDate) {
      final offset = DateTime(targetDate.year, targetDate.month, targetDate.day)
          .difference(DateTime(now.year, now.month, now.day))
          .inDays;
      final raw = (offset >= 0 && offset < rangeTimings.length)
          ? rangeTimings[offset]
          : PrayerTimesService.calculateCalibratedPrayerTimesForDate(
              city: city,
              targetDate: targetDate,
              referenceTodayTimings: effectiveToday,
              referenceDate: now,
            );
      final tDhuhr = parseTZForDate(targetDate, raw.dhuhr);
      final tAsr = parseTZForDate(targetDate, raw.asr);
      if (tAsr.difference(tDhuhr).inMinutes < 90) {
        final safe = PrayerTimesService.calculateOfflinePrayerTimes(city, targetDate);
        return PrayerTimings(
          fajr: raw.fajr,
          sunrise: raw.sunrise,
          dhuhr: raw.dhuhr,
          asr: safe.asr,
          maghrib: safe.maghrib,
          isha: safe.isha,
          date: raw.date,
          hijriDay: raw.hijriDay,
          hijriMonth: raw.hijriMonth,
          hijriYear: raw.hijriYear,
        );
      }
      return raw;
    }

    var alarmKitWeeklyHandled = false;
    var alarmKitEzanDays = 0;
    if (Platform.isIOS && await IosAlarmKitService.isSupported()) {
      final alarmRequests = buildSpecialWeeklyAlarmKitRequests(
        cfg: weeklyCfg,
        currentTZNow: currentTZNow,
        resolveTimingsForDate: resolveDayTimings,
      );
      final weeklyCount = alarmRequests.length;
      if (channelConfig.channelId == NotificationIds.channelEzan) {
        alarmRequests.addAll(
          _collectEzanAlarmKitRequests(
            prefs: prefs,
            now: now,
            currentTZNow: currentTZNow,
            baseFarzIdx: baseFarzIdx,
            resolveDayTimings: resolveDayTimings,
            parseTZForDate: parseTZForDate,
          ),
        );
      }
      if (alarmRequests.isEmpty) {
        await IosAlarmKitService.cancelAllAlarms();
      } else if (await IosAlarmKitService.scheduleLongSpiritualAlarms(
        alarmRequests,
      )) {
        alarmKitWeeklyHandled = weeklyCount > 0;
        if (alarmRequests.length > weeklyCount) {
          alarmKitEzanDays = 2;
        }
      }
    }

    await scheduleUpcomingSpecialWeekly(
      plugin: plugin,
      cfg: weeklyCfg,
      currentTZNow: currentTZNow,
      resolveTimingsForDate: resolveDayTimings,
      skipBecauseHandledByAlarmKit: alarmKitWeeklyHandled,
    );

    for (var dayOffset = 0; dayOffset < daysLimit; dayOffset++) {
      final targetDate = now.add(Duration(days: dayOffset));
      final dayStr =
          '${targetDate.year}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';
      final dayTimings = resolveDayTimings(targetDate);

      tz.TZDateTime parseTZ(String hhmm) => parseTZForDate(targetDate, hhmm);

      final tFajr = parseTZ(dayTimings.fajr);
      final tSunrise = parseTZ(dayTimings.sunrise);
      final tDhuhr = parseTZ(dayTimings.dhuhr);
      final tAsr = parseTZ(dayTimings.asr);
      final tMaghrib = parseTZ(dayTimings.maghrib);
      final tIsha = parseTZ(dayTimings.isha);

      if (dayOffset >= alarmKitEzanDays) {
        globalFarzStep = await _schedulePrayerEntriesForDay(
          plugin: plugin,
          prefs: prefs,
          dayOffset: dayOffset,
          currentTZNow: currentTZNow,
          channelConfig: channelConfig,
          baseFarzIdx: baseFarzIdx,
          globalFarzStep: globalFarzStep,
          parseTZ: parseTZ,
          tFajr: tFajr,
          tSunrise: tSunrise,
          tDhuhr: tDhuhr,
          tAsr: tAsr,
          tMaghrib: tMaghrib,
          tIsha: tIsha,
        );
      } else {
        globalFarzStep += 6;
      }

      if (isQuestionEnabled) {
        await schedulePrayerQuestionsForDay(
          plugin: plugin,
          prefs: prefs,
          dayOffset: dayOffset,
          dayStr: dayStr,
          todayStr: todayStr,
          todayFardDate: todayFardDate,
          currentTZNow: currentTZNow,
          channelConfig: channelConfig,
          qOffset: qMinutesBeforeEnd.clamp(5, 180),
          qCustomTime: qCustomTime,
          parseTZ: parseTZ,
          tFajr: tFajr,
          tSunrise: tSunrise,
          tDhuhr: tDhuhr,
          tAsr: tAsr,
          tMaghrib: tMaghrib,
          tIsha: tIsha,
        );
      }
    }

    await prefs.setInt(
      'FarzNotificationDaySlotsCount',
      globalFarzStep.clamp(1, 42),
    );
  }

  static Future<int> _schedulePrayerEntriesForDay({
    required FlutterLocalNotificationsPlugin plugin,
    required SharedPreferences prefs,
    required int dayOffset,
    required tz.TZDateTime currentTZNow,
    required NotificationChannelConfig channelConfig,
    required int baseFarzIdx,
    required int globalFarzStep,
    required tz.TZDateTime Function(String hhmm) parseTZ,
    required tz.TZDateTime tFajr,
    required tz.TZDateTime tSunrise,
    required tz.TZDateTime tDhuhr,
    required tz.TZDateTime tAsr,
    required tz.TZDateTime tMaghrib,
    required tz.TZDateTime tIsha,
  }) async {
    final items = [
      (name: 'İmsak', time: tFajr, prefKey: 'ImsakNotificationEnabled'),
      (name: 'Güneş', time: tSunrise, prefKey: 'GunesNotificationEnabled'),
      (name: 'Öğle', time: tDhuhr, prefKey: 'OgleNotificationEnabled'),
      (name: 'İkindi', time: tAsr, prefKey: 'IkindiNotificationEnabled'),
      (name: 'Akşam', time: tMaghrib, prefKey: 'AksamNotificationEnabled'),
      (name: 'Yatsı', time: tIsha, prefKey: 'YatsiNotificationEnabled'),
    ];
    var step = globalFarzStep;
    for (var pIdx = 0; pIdx < items.length; pIdx++) {
      final item = items[pIdx];
      final enabled = prefs.getBool(item.prefKey) ??
          prefs.getBool('${item.name}NotificationEnabled') ??
          true;
      if (!enabled) continue;
      final customStr = prefs.getString('PrayerCustomTime_${item.name}') ?? '';
      final offsetMins = prefs.getInt('PrayerOffset_${item.name}') ?? 0;
      final targetTime = customStr.trim().contains(':')
          ? parseTZ(customStr)
          : (offsetMins > 0
              ? item.time.subtract(Duration(minutes: offsetMins))
              : item.time);
      if (targetTime.isBefore(currentTZNow)) continue;

      final farz = kFarz32List[(baseFarzIdx + step) % kFarz32List.length];
      step++;
      final title = (customStr.trim().isEmpty && offsetMins > 0)
          ? '${item.name} Vaktine $offsetMins Dk Kaldı 🕌 • 32 Farz (#${farz.id})'
          : '${item.name} Vakti Girdi 🕌 • 32 Farz (#${farz.id})';
      await scheduleZonedNotificationWithFallback(
        plugin: plugin,
        id: NotificationIds.basePrayerNotificationId + (dayOffset * 10) + pIdx,
        title: title,
        body: '${farz.title}: ${farz.notificationSummary}',
        scheduledDate: targetTime,
        notificationDetails:
            createNotificationDetails(config: channelConfig, title: title),
        payload: 'prayer_time|${item.name}|${farz.id}',
      );
    }
    return step;
  }

  static List<IosAlarmKitRequest> _collectEzanAlarmKitRequests({
    required SharedPreferences prefs,
    required DateTime now,
    required tz.TZDateTime currentTZNow,
    required int baseFarzIdx,
    required PrayerTimings Function(DateTime date) resolveDayTimings,
    required tz.TZDateTime Function(DateTime date, String hhmm) parseTZForDate,
  }) {
    final result = <IosAlarmKitRequest>[];
    var step = 0;
    for (var dayOffset = 0; dayOffset < 2; dayOffset++) {
      final targetDate = now.add(Duration(days: dayOffset));
      final dayTimings = resolveDayTimings(targetDate);
      final items = [
        (name: 'İmsak', hhmm: dayTimings.fajr, prefKey: 'ImsakNotificationEnabled'),
        (name: 'Güneş', hhmm: dayTimings.sunrise, prefKey: 'GunesNotificationEnabled'),
        (name: 'Öğle', hhmm: dayTimings.dhuhr, prefKey: 'OgleNotificationEnabled'),
        (name: 'İkindi', hhmm: dayTimings.asr, prefKey: 'IkindiNotificationEnabled'),
        (name: 'Akşam', hhmm: dayTimings.maghrib, prefKey: 'AksamNotificationEnabled'),
        (name: 'Yatsı', hhmm: dayTimings.isha, prefKey: 'YatsiNotificationEnabled'),
      ];
      for (final item in items) {
        final enabled = prefs.getBool(item.prefKey) ??
            prefs.getBool('${item.name}NotificationEnabled') ??
            true;
        if (!enabled) continue;
        final customStr = prefs.getString('PrayerCustomTime_${item.name}') ?? '';
        final offsetMins = prefs.getInt('PrayerOffset_${item.name}') ?? 0;
        final baseTime = parseTZForDate(targetDate, item.hhmm);
        final targetTime = customStr.trim().contains(':')
            ? parseTZForDate(targetDate, customStr)
            : (offsetMins > 0
                ? baseTime.subtract(Duration(minutes: offsetMins))
                : baseTime);
        if (!targetTime.isAfter(currentTZNow)) continue;

        final farz = kFarz32List[(baseFarzIdx + step) % kFarz32List.length];
        step++;
        final title = (customStr.trim().isEmpty && offsetMins > 0)
            ? '${item.name} Vaktine $offsetMins Dk Kaldı 🕌'
            : '${item.name} Vakti Girdi 🕌';
        result.add(
          IosAlarmKitRequest(
            title: title,
            soundFileName: 'ezan.wav',
            payload: 'prayer_time|${item.name}|${farz.id}',
            epochMillis: targetTime.millisecondsSinceEpoch,
            stopLabel: 'Durdur',
            openLabel: '32 Farzı Oku',
          ),
        );
      }
    }
    return result;
  }
}
