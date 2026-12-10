import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/ezber/data/hifz_widget_sync_service.dart';
import '../../features/kuran/data/islamic_bookshelf_entities.dart';
import '../database/app_database.dart';
import '../utils/pref_utils.dart';
import '../utils/hijri_calendar.dart';
import 'core_sync_hooks.dart';
import 'prayer_times_service.dart';
import 'widget_kulliyat_sync_helper.dart';
import 'widget_seasonal_sync_helper.dart';

class WidgetSyncService {
  static const String appGroupId = 'group.com.akarworks.zikirce';
  static bool _isAppGroupInitialized = false;

  static Future<void> _ensureInitialized() async {
    if (!_isAppGroupInitialized && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await HomeWidget.setAppGroupId(appGroupId);
        _isAppGroupInitialized = true;
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[WidgetSyncService] setAppGroupId error: $e');
        }
      }
    }
  }

  static const List<String> widgetProviderNames = [
    'PrayerTimesWidgetProvider',
    'PrayerTimesMiniWidgetProvider',
    'PrayerCountdownWidgetProvider',
    'PrayerDigitalClockWidgetProvider',
    'PrayerAnalogClockWidgetProvider',
    'DailyVerseWidgetProvider',
    'PrayerKazaWidgetProvider',
    'KalpSagligiWidgetProvider',
    'ZikirCounterWidgetProvider',
    'PrayerNextWidgetProvider',
    'StreakWidgetProvider',
    'KazaQuickWidgetProvider',
    'PrayerMiniWidgetProvider',
    'KulliyatWidgetProvider',
    'ReligiousDaysWidgetProvider',
    'RamadanCountdownWidgetProvider',
    'HafizlikWidgetProvider',
  ];

  static const List<String> iosWidgetKinds = [
    'PrayerTimesWidget',
    'PrayerTimesMiniWidget',
    'PrayerCountdownWidget',
    'PrayerDigitalClockWidget',
    'PrayerAnalogClockWidget',
    'PrayerNextWidget',
    'PrayerMiniWidget',
    'HijriCalendarWidget',
    'PrayerKazaWidget',
    'KazaQuickWidget',
    'KalpSagligiWidget',
    'ZikirCounterWidget',
    'StreakWidget',
    'KulliyatWidget',
    'ReligiousDaysWidget',
    'RamadanCountdownWidget',
    'HafizlikWidget',
  ];

  /// Synchronize prayer times for a city and push to all widgets
  static Future<void> syncPrayerTimes({
    required String city,
    required PrayerTimings timings,
    String? language,
    String? sessionId,
  }) async {
    try {
      await _ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      final hijriOffset = (prefs.getInt('HijriDateOffsetDays') ?? 0).clamp(-1, 1);
      final now = DateTime.now();
      final targetDate = DateTime.tryParse(timings.date) ?? now;
      final hijri = HijriDate.fromGregorian(targetDate, offsetDays: hijriOffset);
      final preferOfficial = hijriOffset != 0 ||
          HijriDate.isInOfficialDiyanetRange(
            targetDate,
            offsetDays: hijriOffset,
          );

      final hDay = (!preferOfficial &&
              timings.hijriDay != null &&
              timings.hijriDay!.isNotEmpty)
          ? timings.hijriDay!
          : hijri.day.toString();
      final hMonth = (!preferOfficial &&
              timings.hijriMonth != null &&
              timings.hijriMonth!.isNotEmpty)
          ? HijriDate.translateMonth(timings.hijriMonth!)
          : hijri.monthName;
      final hYear = (!preferOfficial &&
              timings.hijriYear != null &&
              timings.hijriYear!.isNotEmpty)
          ? timings.hijriYear!
          : hijri.year.toString();

      // Pre-compute 7-day schedule directly from cached Monthly Diyanet API Calendar
      // so iOS/Android widgets use exact official times at midnight rollover without opening the app.
      final rangeTimings = await PrayerTimesService.getPrayerTimesRange(
        city: city,
        startDate: now,
        days: 8,
        referenceTodayTimings: timings,
      );

      final Map<String, Map<String, String>> scheduleMap = {};
      for (final dayPt in rangeTimings) {
        scheduleMap[dayPt.date] = {
          'Imsak': dayPt.fajr,
          'Gunes': dayPt.sunrise,
          'Ogle': dayPt.dhuhr,
          'Ikindi': dayPt.asr,
          'Aksam': dayPt.maghrib,
          'Yatsi': dayPt.isha,
        };
      }

      final jsonMap = {
        'Imsak': timings.fajr,
        'Gunes': timings.sunrise,
        'Ogle': timings.dhuhr,
        'Ikindi': timings.asr,
        'Aksam': timings.maghrib,
        'Yatsi': timings.isha,
        'HijriDay': hDay,
        'HijriMonth': hMonth,
        'HijriYear': hYear,
        'Date': timings.date,
        'Schedule': scheduleMap,
      };

      final jsonStr = jsonEncode(jsonMap);

      // Persist to standard SharedPreferences
      final isDefault = sessionId == null || sessionId == 'default_user';
      final sfx = isDefault ? '' : '_$sessionId';

      await prefs.setString('SelectedCity$sfx', city);
      if (isDefault) {
        await prefs.setString('SelectedCity', city);
      }
      await prefs.setString('CachedPrayerTimes_$city', jsonStr);
      await WidgetSeasonalSyncHelper.syncSeasonalData(
        city: city,
        timings: timings,
        isTurkish: (language ?? 'tr').toLowerCase() != 'en',
      );

      if (Platform.isAndroid || Platform.isIOS) {
        try {
          await HomeWidget.saveWidgetData<String>('SelectedCity', city);
          await HomeWidget.saveWidgetData<String>('CachedPrayerTimes_$city', jsonStr);
          await HomeWidget.saveWidgetData<String>('PrayerTimesJson', jsonStr);
          if (language != null) {
            await HomeWidget.saveWidgetData<String>('AppLanguage', language);
          }
          await triggerWidgetUpdate();
        } catch (e) {
          if (kDebugMode) {
            debugPrint('[WidgetSyncService] HomeWidget channel error: $e');
          }
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[WidgetSyncService] syncPrayerTimes error: $e');
      }
    }
  }

  /// Synchronize dhikr statistics and streak state
  static Future<void> syncDhikrAndStreak({
    int todayDhikr = 0,
    int currentStreak = 0,
    bool isGoldCompleted = false,
    int zikirDailyGoal = 100,
    List<int>? weeklyCounts,
    List<String>? activeDatesInWeek,
  }) async {
    try {
      await _ensureInitialized();
      await HomeWidget.saveWidgetData<int>('TodayZikirCount', todayDhikr);
      await HomeWidget.saveWidgetData<int>('CurrentStreak', currentStreak);
      await HomeWidget.saveWidgetData<bool>('IsTodayGoldCompleted', isGoldCompleted);
      await HomeWidget.saveWidgetData<int>('ZikirDailyGoal', zikirDailyGoal);

      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('TodayZikirCount', todayDhikr);
      await prefs.setInt('CurrentStreak', currentStreak);
      await prefs.setBool('IsTodayGoldCompleted', isGoldCompleted);
      await prefs.setInt('ZikirDailyGoal', zikirDailyGoal);

      if (weeklyCounts != null && weeklyCounts.isNotEmpty) {
        final weeklyStr = weeklyCounts.join(',');
        await HomeWidget.saveWidgetData<String>('WeeklyDhikrCounts', weeklyStr);
        await prefs.setString('WeeklyDhikrCounts', weeklyStr);
      }

      if (activeDatesInWeek != null) {
        final activeDatesStr = activeDatesInWeek.join(',');
        await HomeWidget.saveWidgetData<String>('ActiveDatesInWeek', activeDatesStr);
        await prefs.setString('ActiveDatesInWeek', activeDatesStr);
      }

      await triggerWidgetUpdate();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[WidgetSyncService] syncDhikrAndStreak error: $e');
      }
    }
  }

  /// Synchronize kaza prayer debts
  static Future<void> syncKazaCounts(
    Map<String, int> kazaCounts, {
    String? lastCompletedDate,
  }) async {
    try {
      await _ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      for (final entry in kazaCounts.entries) {
        final key = 'KazaCount_${entry.key}';
        await HomeWidget.saveWidgetData<int>(key, entry.value);
        await prefs.setInt(key, entry.value);
      }
      if (lastCompletedDate != null && lastCompletedDate.isNotEmpty) {
        await HomeWidget.saveWidgetData<String>('KazaLastCompletedDate', lastCompletedDate);
        await prefs.setString('KazaLastCompletedDate', lastCompletedDate);
      }

      await triggerWidgetUpdate();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[WidgetSyncService] syncKazaCounts error: $e');
      }
    }
  }

  /// Synchronize today's fard prayer completion checkmarks
  static Future<void> syncFardTicks(Map<String, bool> fardTicks) async {
    try {
      await _ensureInitialized();
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      await HomeWidget.saveWidgetData<String>('TodayFardDate', todayStr);
      await prefs.setString('TodayFardDate', todayStr);
      for (final entry in fardTicks.entries) {
        final key = 'TodayFard_${entry.key}';
        await HomeWidget.saveWidgetData<bool>(key, entry.value);
        await prefs.setBool(key, entry.value);
      }

      await triggerWidgetUpdate();
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[WidgetSyncService] syncFardTicks error: $e');
      }
    }
  }

  /// Synchronizes Külliyat bookshelf state, active book reading progress, and annotations to Home Screen Widgets
  static Future<void> syncKulliyatFromPrefs([List<IslamicShelfBook>? currentBooks]) {
    return WidgetKulliyatSyncHelper.syncKulliyatFromPrefs(
      currentBooks: currentBooks,
      onEnsureInitialized: _ensureInitialized,
      onTriggerWidgetUpdate: triggerWidgetUpdate,
    );
  }

  /// Synchronizes full app state from SQLite database and current settings
  static Future<void> syncAll(AppDatabase db, {String? sessionId}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final isDefault = sessionId == null || sessionId == 'default_user';
      final sfx = isDefault ? '' : '_$sessionId';

      final city = PrefUtils.getStringFromKeys(
        prefs,
        ['SelectedCity$sfx', 'AppCity$sfx', 'selected_city$sfx', 'SelectedCity', 'AppCity', 'selected_city'],
        'İstanbul',
      );
      final lang = PrefUtils.getStringFromKeys(
        prefs,
        ['app_language$sfx', 'SelectedLanguage$sfx', 'AppLanguage$sfx', 'app_language', 'SelectedLanguage', 'AppLanguage'],
        'tr',
      );

      // 1. Prayer times
      final timings = await PrayerTimesService.getPrayerTimes(city: city);
      await syncPrayerTimes(city: city, timings: timings, language: lang, sessionId: sessionId);

      // 2. Dhikr & Streak
      final streak = await (db.select(db.userStreaks)..limit(1)).getSingleOrNull();
      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final todayLogs = await (db.select(db.zikirLogs)..where((t) => t.dateStr.equals(todayStr))).get();
      final todayDhikr = todayLogs.fold<int>(0, (sum, item) => sum + item.count);

      // Calculate last 7 days for the Heart Health curve and active dates
      final weeklyCounts = <int>[];
      final activeDates = <String>[];
      for (int i = 6; i >= 0; i--) {
        final targetDate = now.subtract(Duration(days: i));
        final dStr = '${targetDate.year}-${targetDate.month.toString().padLeft(2, '0')}-${targetDate.day.toString().padLeft(2, '0')}';
        final dayLogs = await (db.select(db.zikirLogs)..where((t) => t.dateStr.equals(dStr))).get();
        final daySum = dayLogs.fold<int>(0, (s, l) => s + l.count);
        weeklyCounts.add(daySum);
        if (daySum > 0) {
          activeDates.add(dStr);
        }
      }

      final isGold = PrefUtils.getBool(prefs, 'IsTodayGoldCompleted$sfx', false) || (isDefault && PrefUtils.getBool(prefs, 'IsTodayGoldCompleted', false));
      final dailyGoal = PrefUtils.getIntFromKeys(prefs, ['ZikirDailyGoal$sfx', 'DailyZikirGoal$sfx', 'zikir_daily_goal$sfx', 'ZikirDailyGoal'], 100);

      await syncDhikrAndStreak(
        todayDhikr: todayDhikr,
        currentStreak: streak?.currentStreak ?? 0,
        isGoldCompleted: isGold,
        zikirDailyGoal: dailyGoal,
        weeklyCounts: weeklyCounts,
        activeDatesInWeek: activeDates,
      );

      // 3. Kaza
      final kazas = await db.select(db.kazaPrayers).get();
      final kazaMap = <String, int>{
        'Sabah': 0, 'Öğle': 0, 'İkindi': 0, 'Akşam': 0, 'Yatsı': 0, 'Vitir': 0,
      };
      for (final k in kazas) {
        final remaining = k.totalCount.clamp(0, 999999);
        kazaMap[k.prayerType] = remaining;
      }
      final kazaLastDate = prefs.getString('KazaLastCompletedDate');
      await syncKazaCounts(kazaMap, lastCompletedDate: kazaLastDate);

      // 4. Külliyat Bookshelf & Reading Progress
      await syncKulliyatFromPrefs();

      // 4b. Hafızlık Rahlesi Widget
      await HifzWidgetSyncService.syncFromDb(db, sessionId: sessionId);

      // 5. Background auto backup (debounced)
      CoreSyncHooks.triggerAutoBackup(db, sessionId: sessionId);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[WidgetSyncService] syncAll error: $e');
      }
    }
  }

  /// Triggers update broadcast to all registered native widgets
  static Future<void> triggerWidgetUpdate() async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await _ensureInitialized();
      if (Platform.isAndroid) {
        for (final name in widgetProviderNames) {
          await HomeWidget.updateWidget(
            name: name,
            androidName: name,
          );
        }
      } else if (Platform.isIOS) {
        for (final kind in iosWidgetKinds) {
          await HomeWidget.updateWidget(
            name: kind,
            iOSName: kind,
          );
        }
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[WidgetSyncService] triggerWidgetUpdate error: $e');
      }
    }
  }
}

