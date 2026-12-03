import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/namaz_vakitleri/services/ramadan_imsakiye_service.dart';
import '../../features/namaz_vakitleri/services/religious_calendar_service.dart';
import 'prayer_times_models.dart';
import 'widget_prayer_reflection_catalog.dart';
import 'widget_seasonal_timetable_builder.dart';

/// Dini Günler, Üç Aylar ve Ramazan ana ekran widget verilerini senkronize eder.
abstract final class WidgetSeasonalSyncHelper {
  static int _readVoluntaryFastCount(SharedPreferences prefs) {
    final activeSession = prefs.getString('active_session_id');
    if (activeSession != null && activeSession.isNotEmpty) {
      final active = prefs.getStringList('VoluntaryFastDates_$activeSession');
      if (active != null) return active.length;
    }
    final fallback = prefs.getStringList('VoluntaryFastDates_default_user');
    if (fallback != null) return fallback.length;
    for (final key in prefs.getKeys()) {
      if (key.startsWith('VoluntaryFastDates_')) {
        return (prefs.getStringList(key) ?? const []).length;
      }
    }
    return 0;
  }

  static Future<void> syncSeasonalData({
    required String city,
    required PrayerTimings timings,
    bool isTurkish = true,
    DateTime? nowOverride,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final offset = (prefs.getInt('HijriDateOffsetDays') ?? 0).clamp(-1, 1);
      final now = nowOverride ?? DateTime.now();
      final overview = ReligiousCalendarService.getOverview(
        now,
        hijriOffsetDays: offset,
      );
      final countdown = RamadanImsakiyeService.computeCountdown(timings, now);

      final nextDay = overview.nextReligiousDay;
      final hijriStr = overview.hijriDate.format(isTurkish: isTurkish);
      final gregStr = WidgetSeasonalTimetableBuilder.fullGregorianDate(
        now,
        isTurkish,
      );
      final modeStr = overview.seasonKind.name;
      final nextDateStr =
          WidgetSeasonalTimetableBuilder.shortDate(nextDay.date, isTurkish);
      final tm = overview.threeMonthsStatus;
      final ram = overview.ramadanStatus;
      final tmPct = (tm.progress * 100).round();
      final fastCount = _readVoluntaryFastCount(prefs);

      final tmLabel = tm.isActive
          ? (isTurkish
              ? 'Üç Aylar ${tm.dayInSeason}/${tm.totalSeasonDays}. Gün'
              : '3 Months Day ${tm.dayInSeason}/${tm.totalSeasonDays}')
          : (isTurkish
              ? 'Üç Aylara ${tm.daysUntilStart} Gün'
              : '${tm.daysUntilStart}d to 3 Months');
      final ramLabel = ram.isActive
          ? (isTurkish
              ? 'Ramazan ${ram.currentDay}. Gün'
              : 'Ramadan Day ${ram.currentDay}')
          : (isTurkish
              ? 'Ramazan\'a ${ram.daysUntilStart} Gün'
              : '${ram.daysUntilStart}d to Ramadan');

      final threeDayJson = jsonEncode(
        WidgetSeasonalTimetableBuilder.buildThreeDayRows(
          city: city,
          now: now,
          todayTimings: timings,
          hijriOffsetDays: offset,
          isRamadan: ram.isActive,
          ramadanCurrentDay: ram.currentDay,
          kadirDate: ram.kadirDate,
          isTurkish: isTurkish,
        ),
      );
      final hijriMonthJson = jsonEncode(
        WidgetSeasonalTimetableBuilder.buildHijriMonthSchedule(
          city: city,
          now: now,
          hijriOffsetDays: offset,
          todayTimings: timings,
          isTurkish: isTurkish,
        ),
      );
      final upcoming3Json = jsonEncode(
        WidgetSeasonalTimetableBuilder.buildUpcomingReligiousDays(
          now: now,
          hijriOffsetDays: offset,
          isTurkish: isTurkish,
          count: 3,
        ),
      );
      final fullMonthJson = jsonEncode(
        WidgetSeasonalTimetableBuilder.buildFullMonthImsakiye(
          city: city,
          now: now,
          todayTimings: timings,
          hijriOffsetDays: offset,
          isRamadan: ram.isActive,
          ramadanStart: ram.startDate,
          ramadanTotalDays: ram.totalDays,
          kadirDate: ram.kadirDate,
          isTurkish: isTurkish,
        ),
      );
      final isSeasonal = tm.isActive || ram.isActive;
      final reflectionsJson = jsonEncode(
        WidgetPrayerReflectionCatalog.buildDailySlotReflections(
          now: now,
          isTurkish: isTurkish,
          isSeasonal: isSeasonal,
        ),
      );
      final activeReflection = WidgetPrayerReflectionCatalog.currentReflection(
        timings: timings,
        now: now,
        isTurkish: isTurkish,
        isSeasonal: isSeasonal,
      );

      final combinedNextTitle = overview.combinedNextTitle(isTurkish);

      final payload = <String, dynamic>{
        'SeasonalMode': modeStr,
        'NextSpecialDayTitle': combinedNextTitle,
        'NextSpecialDayEmoji': nextDay.emoji,
        'NextSpecialDayDate': nextDateStr,
        'NextSpecialDayDaysLeft': overview.daysUntilNextReligiousDay,
        'HijriDisplayDate': hijriStr,
        'GregorianDisplayDate': gregStr,
        'HijriOffsetDays': offset,
        'ThreeMonthsActive': tm.isActive,
        'ThreeMonthsStageIndex': tm.currentMonthIndex,
        'ThreeMonthsProgress': tmPct,
        'ThreeMonthsDayLabel': tmLabel,
        'VoluntaryFastCount': fastCount,
        'RamadanActive': ram.isActive,
        'RamadanCurrentDay': ram.currentDay,
        'RamadanTotalDays': ram.totalDays,
        'RamadanDayLabel': ramLabel,
        'RamadanDaysUntil': ram.daysUntilStart,
        'RamadanImsak': countdown.imsakTime,
        'RamadanIftar': countdown.iftarTime,
        'SeasonalImsakiye3DayJson': threeDayJson,
        'HijriMonthScheduleJson': hijriMonthJson,
        'FullMonthImsakiyeJson': fullMonthJson,
        'UpcomingReligiousDaysJson': upcoming3Json,
        'PrayerSlotReflectionsJson': reflectionsJson,
        'CurrentPrayerReflectionText': activeReflection.text,
        'CurrentPrayerReflectionSource': activeReflection.source,
        'CurrentPrayerReflectionSlot': activeReflection.slotLabel,
        'City': city,
      };

      final strData = <String, String>{
        'SeasonalWidgetData': jsonEncode(payload),
        'SeasonalMode': modeStr,
        'NextSpecialDayTitle': combinedNextTitle,
        'NextSpecialDayEmoji': nextDay.emoji,
        'NextSpecialDayDate': nextDateStr,
        'HijriDisplayDate': hijriStr,
        'GregorianDisplayDate': gregStr,
        'ThreeMonthsDayLabel': tmLabel,
        'RamadanDayLabel': ramLabel,
        'RamadanImsak': countdown.imsakTime,
        'RamadanIftar': countdown.iftarTime,
        'SeasonalImsakiye3DayJson': threeDayJson,
        'HijriMonthScheduleJson': hijriMonthJson,
        'FullMonthImsakiyeJson': fullMonthJson,
        'UpcomingReligiousDaysJson': upcoming3Json,
        'PrayerSlotReflectionsJson': reflectionsJson,
        'CurrentPrayerReflectionText': activeReflection.text,
        'CurrentPrayerReflectionSource': activeReflection.source,
        'CurrentPrayerReflectionSlot': activeReflection.slotLabel,
      };
      final intData = <String, int>{
        'NextSpecialDayDaysLeft': overview.daysUntilNextReligiousDay,
        'HijriOffsetDays': offset,
        'ThreeMonthsStageIndex': tm.currentMonthIndex,
        'ThreeMonthsProgress': tmPct,
        'VoluntaryFastCount': fastCount,
        'RamadanCurrentDay': ram.currentDay,
        'RamadanTotalDays': ram.totalDays,
        'RamadanDaysUntil': ram.daysUntilStart,
      };
      final boolData = <String, bool>{
        'ThreeMonthsActive': tm.isActive,
        'RamadanActive': ram.isActive,
      };

      for (final e in strData.entries) {
        await prefs.setString(e.key, e.value);
      }
      for (final e in intData.entries) {
        await prefs.setInt(e.key, e.value);
      }
      for (final e in boolData.entries) {
        await prefs.setBool(e.key, e.value);
      }

      if (Platform.isAndroid || Platform.isIOS) {
        await _pushToNativeWidgetStore(strData, intData, boolData);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[WidgetSeasonalSyncHelper] syncSeasonalData error: $e');
      }
    }
  }

  static Future<void> _pushToNativeWidgetStore(
    Map<String, String> strData,
    Map<String, int> intData,
    Map<String, bool> boolData,
  ) async {
    try {
      for (final e in strData.entries) {
        await HomeWidget.saveWidgetData<String>(e.key, e.value);
      }
      for (final e in intData.entries) {
        await HomeWidget.saveWidgetData<int>(e.key, e.value);
      }
      for (final e in boolData.entries) {
        await HomeWidget.saveWidgetData<bool>(e.key, e.value);
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[WidgetSeasonalSyncHelper] HomeWidget error: $e');
      }
    }
  }
}
