import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/gamification/services/badge_service.dart';
import '../../features/namaz_vakitleri/data/spiritual_season_tracker_storage.dart';
import '../database/app_database.dart';
import '../theme/app_theme_keys.dart';
import '../utils/pref_utils.dart';
import 'google_drive_auth_helper.dart';

Future<Map<String, dynamic>> exportGoogleDriveAppSettings({
  required AppDatabase db,
  required GoogleDriveBackupPrefsHelper sp,
  required SharedPreferences prefs,
  required String sfx,
  required String todayStr,
  required String userDisplayName,
  required List<Hatim> hatims,
  required List<UnlockedBadge> badges,
  required int curDiamonds,
  required int curGold,
}) async {
  final todayReadPagesVal = PrefUtils.getIntFromKeys(prefs, [
    'TodayReadPages_$todayStr',
    'TodayReadPages_$todayStr$sfx',
    'TodayReadPages',
    'today_read_pages$sfx',
    'today_read_pages',
  ], 0);
  final lastReadDateVal = PrefUtils.getStringFromKeys(prefs, [
    'last_read_date$sfx',
    'LastReadDate$sfx',
    'last_read_date',
    'LastReadDate',
  ], todayReadPagesVal > 0 ? todayStr : '');

  final hatimTodayPagesMap = <String, int>{};
  final hatimLastReadDatesMap = <String, String>{};
  for (final h in hatims) {
    final hToday = prefs.getInt('HatimTodayPages_${h.id}_$todayStr') ?? 0;
    if (hToday > 0) hatimTodayPagesMap[h.id] = hToday;
    final lastRead = prefs.getString('HatimLastReadDate_${h.id}');
    if (lastRead != null && lastRead.isNotEmpty) {
      hatimLastReadDatesMap[h.id] = lastRead;
    }
  }

  var exportedBadgeIds = badges.map((b) => b.badgeId).toList();
  if (exportedBadgeIds.isEmpty) {
    try {
      final evaluated = await BadgeService(db).getBadges();
      exportedBadgeIds =
          evaluated.where((b) => b.isUnlocked).map((b) => b.id).toList();
    } catch (e) {
      debugPrint('[google_drive_settings_exporter.dart] suppressed error: $e');
    }
  }

  final seasonSessionId = (sp.sessionId == null || sp.sessionId!.isEmpty)
      ? 'default_user'
      : sp.sessionId!;
  final seasonPrefs = await SpiritualSeasonTrackerStorage.load(seasonSessionId);

  final map = <String, dynamic>{
    ..._exportReadingAndAppearance(prefs: prefs, sp: sp, sfx: sfx, userDisplayName: userDisplayName, todayStr: todayStr, todayReadPagesVal: todayReadPagesVal, lastReadDateVal: lastReadDateVal, hatimTodayPagesMap: hatimTodayPagesMap, hatimLastReadDatesMap: hatimLastReadDatesMap),
    ..._exportGoalsAndStreaks(prefs: prefs, sp: sp, sfx: sfx),
    'UnlockedBadgeIds': exportedBadgeIds,
    'CustomQuranBadgesJson':
        PrefUtils.getString(prefs, sp.sKey('CustomQuranBadges_List_v1'), ''),
    'DiamondCount': curDiamonds,
    'GoldCount': curGold,
    'KulliyatBookshelfJson':
        prefs.getString('zikirce_tahrir_bookshelf_v2') ?? '',
    'KulliyatLastBookId': prefs.getString('zikirce_kulliyat_last_book_id') ?? '',
    'KulliyatLastReadMs': prefs.getInt('zikirce_kulliyat_last_read_ms') ?? 0,
    'KulliyatBookmarksJson':
        prefs.getString('zikirce_book_bookmarks_v1') ?? '',
    'KulliyatHighlightsJson':
        prefs.getString('zikirce_book_highlights_v1') ?? '',
    'LastReadPage': prefs.getInt('LastReadPage') ?? 1,
    'LastReadPage_UpdatedMs': prefs.getInt('LastReadPage_UpdatedMs') ?? 0,
    'MukabeleLastPage': prefs.getInt('MukabeleLastPage') ?? 1,
    'MukabeleLastJuz': prefs.getInt('MukabeleLastJuz') ?? 1,
    'MukabeleLastUpdatedMs': prefs.getInt('MukabeleLastUpdatedMs') ?? 0,
    'SpiritualSeasonSettings': {
      'HijriDateOffsetDays': seasonPrefs.hijriOffsetDays,
      'ReligiousDayRemindersEnabled': seasonPrefs.isReligiousDayRemindersEnabled,
      'RamadanSahurReminderEnabled': seasonPrefs.isSahurReminderEnabled,
      'RamadanSahurMinutesBefore': seasonPrefs.sahurMinutesBefore,
      'RamadanIftarReminderEnabled': seasonPrefs.isIftarReminderEnabled,
      'RamadanIftarMinutesBefore': seasonPrefs.iftarMinutesBefore,
      'VoluntaryFastDates': seasonPrefs.voluntaryFastDates.toList(),
      'ThreeMonthsChecklist': seasonPrefs.threeMonthsChecklistIds.toList(),
      'RamadanDayLogs': {
        for (final entry in seasonPrefs.ramadanLogs.entries)
          entry.key: entry.value.toJson(),
      },
      'FitrePersonCount': seasonPrefs.fitrePersonCount,
      'FitreDailyAmount': seasonPrefs.fitreDailyAmount,
    },
  };
  for (final entry in hatimTodayPagesMap.entries) {
    map['HatimTodayPages_${entry.key}_$todayStr'] = entry.value;
  }
  for (final entry in hatimLastReadDatesMap.entries) {
    map['HatimLastReadDate_${entry.key}'] = entry.value;
  }
  return map;
}

Map<String, dynamic> _exportReadingAndAppearance({
  required SharedPreferences prefs,
  required GoogleDriveBackupPrefsHelper sp,
  required String sfx,
  required String userDisplayName,
  required String todayStr,
  required int todayReadPagesVal,
  required String lastReadDateVal,
  required Map<String, int> hatimTodayPagesMap,
  required Map<String, String> hatimLastReadDatesMap,
}) =>
    {
      'ZikirSoundEnabled': PrefUtils.getBool(prefs, sp.sKey('sound_enabled'), true),
      'ZikirVibrationEnabled':
          PrefUtils.getBool(prefs, sp.sKey('vibration_enabled'), true),
      'IsAutoBackupEnabled': PrefUtils.getBool(
          prefs, sp.sKey(GoogleDriveAuthHelper.autoBackupEnabledKey), false),
      'LastZikirId': PrefUtils.getInt(prefs, sp.sKey('last_zikir_id'), -1),
      'IsStreakReminderEnabled': false,
      'StreakReminderTimeTicks': 0,
      'IsReadingReminderEnabled': false,
      'ReadingReminderTimeTicks': 0,
      'TotalReadPages': PrefUtils.getIntFromKeys(
          prefs, ['total_read_pages$sfx', 'TotalReadPages$sfx', 'total_read_pages'], 0),
      'TodayReadPages': todayReadPagesVal,
      'TodayReadPages_$todayStr': todayReadPagesVal,
      'HatimTodayPages': hatimTodayPagesMap,
      'HatimTodayPages_$todayStr': hatimTodayPagesMap,
      'HatimLastReadDates': hatimLastReadDatesMap,
      'LastReadDate': lastReadDateVal,
      'ReadingStreak': PrefUtils.getIntFromKeys(
          prefs, ['reading_streak$sfx', 'ReadingStreak$sfx', 'reading_streak'], 0),
      'BestReadingStreak': PrefUtils.getIntFromKeys(
          prefs, ['best_reading_streak$sfx', 'BestReadingStreak$sfx', 'best_reading_streak'], 0),
      'AverageDailyPages': PrefUtils.getIntFromKeys(
          prefs, ['average_daily_pages$sfx', 'AverageDailyPages$sfx', 'average_daily_pages'], 0),
      'TotalReadingDays': PrefUtils.getIntFromKeys(
          prefs, ['total_reading_days$sfx', 'TotalReadingDays$sfx', 'total_reading_days'], 0),
      'SelectedCity': PrefUtils.getStringFromKeys(
          prefs, [sp.sKey('SelectedCity'), sp.sKey('selected_city'), 'SelectedCity', 'AppCity', 'selected_city'], 'İstanbul'),
      'UserDisplayName': userDisplayName,
      'SelectedBird': PrefUtils.getStringFromKeys(
          prefs, ['selected_bird$sfx', 'SelectedBird$sfx', 'selected_bird'], 'yeni_bird.json'),
      'QuranArabicFontSize':
          PrefUtils.getDouble(prefs, sp.sKey('quran_arabic_font_size'), 38.0),
      'QuranTurkishFontSize':
          PrefUtils.getDouble(prefs, sp.sKey('quran_turkish_font_size'), 16.0),
      'QuranIsBold': PrefUtils.getBool(prefs, sp.sKey('quran_is_bold'), false),
      'QuranSelectedFontName': PrefUtils.getString(
          prefs, sp.sKey('quran_selected_font_name'), 'mushaf'),
      'QuranReadingMode':
          PrefUtils.getInt(prefs, sp.sKey('quran_reading_mode'), 0),
      'QuranIsMaskingEnabled': false,
      'QuranIsBlurringEnabled': false,
      'SelectedDownloadLanguageId': 5,
      'AppThemeOption':
          PrefUtils.getString(prefs, sp.sKey('AppThemeOption'), 'system'),
      'AppThemeOptionInt': AppThemeKeys.toInt(
          PrefUtils.getString(prefs, sp.sKey('AppThemeOption'), 'system')),
      'LightSubThemeOption': PrefUtils.getString(
          prefs, sp.sKey('LightSubThemeOption'), 'greenLight'),
      'IsOnboardingCompleted': true,
      'IsGoogleDriveAutoBackupEnabled': PrefUtils.getBool(
          prefs, sp.sKey(GoogleDriveAuthHelper.autoBackupEnabledKey), false),
    };

Map<String, dynamic> _exportGoalsAndStreaks({
  required SharedPreferences prefs,
  required GoogleDriveBackupPrefsHelper sp,
  required String sfx,
}) =>
    {
      'KuranDailyGoal': PrefUtils.getIntFromKeys(
          prefs, ['kuran_daily_goal$sfx', 'DailyQuranGoal$sfx', 'KuranDailyGoal$sfx', 'kuran_daily_goal'], 20),
      'DailyQuranGoal': PrefUtils.getIntFromKeys(
          prefs, ['DailyQuranGoal$sfx', 'KuranDailyGoal$sfx', 'kuran_daily_goal$sfx', 'DailyQuranGoal'], 20),
      'KazaWeeklyTarget':
          PrefUtils.getInt(prefs, sp.sKey('kaza_weekly_target'), 45),
      'KazaMonthlyTarget':
          PrefUtils.getInt(prefs, sp.sKey('kaza_monthly_target'), 450),
      'ZikirDailyGoal': PrefUtils.getIntFromKeys(
          prefs, ['zikir_daily_goal$sfx', 'DailyZikirGoal$sfx', 'ZikirDailyGoal$sfx', 'zikir_daily_goal'], 100),
      'DailyZikirGoal': PrefUtils.getIntFromKeys(
          prefs, ['DailyZikirGoal$sfx', 'ZikirDailyGoal$sfx', 'zikir_daily_goal$sfx', 'DailyZikirGoal'], 100),
      'KazaDailyGoal': PrefUtils.getIntFromKeys(
          prefs, ['kaza_daily_goal$sfx', 'DailyKazaGoal$sfx', 'KazaDailyGoal$sfx', 'kaza_daily_goal'], 5),
      'DailyKazaGoal': PrefUtils.getIntFromKeys(
          prefs, ['DailyKazaGoal$sfx', 'KazaDailyGoal$sfx', 'kaza_daily_goal$sfx', 'DailyKazaGoal'], 5),
      'SelectedSurahGoals':
          PrefUtils.getString(prefs, sp.sKey('SelectedSurahGoals'), ''),
      'IsZikirGoalEnabled': PrefUtils.getBoolFromKeys(
          prefs, ['IsDailyZikirGoalEnabled$sfx', 'IsZikirGoalEnabled$sfx', 'IsDailyZikirGoalEnabled'], true),
      'IsDailyZikirGoalEnabled': PrefUtils.getBoolFromKeys(
          prefs, ['IsDailyZikirGoalEnabled$sfx', 'IsZikirGoalEnabled$sfx', 'IsDailyZikirGoalEnabled'], true),
      'IsKuranGoalEnabled': PrefUtils.getBoolFromKeys(
          prefs, ['IsDailyQuranGoalEnabled$sfx', 'IsKuranGoalEnabled$sfx', 'IsDailyQuranGoalEnabled'], true),
      'IsDailyQuranGoalEnabled': PrefUtils.getBoolFromKeys(
          prefs, ['IsDailyQuranGoalEnabled$sfx', 'IsKuranGoalEnabled$sfx', 'IsDailyQuranGoalEnabled'], true),
      'IsEzberGoalEnabled': PrefUtils.getBoolFromKeys(
          prefs, ['IsHafizlikRepeatGoalEnabled$sfx', 'IsEzberGoalEnabled$sfx', 'IsHafizlikRepeatGoalEnabled'], false),
      'IsHafizlikRepeatGoalEnabled': PrefUtils.getBoolFromKeys(
          prefs, ['IsHafizlikRepeatGoalEnabled$sfx', 'IsEzberGoalEnabled$sfx', 'IsHafizlikRepeatGoalEnabled'], false),
      'IsKazaGoalEnabled': PrefUtils.getBoolFromKeys(
          prefs, ['IsDailyKazaGoalEnabled$sfx', 'IsKazaGoalEnabled$sfx', 'IsDailyKazaGoalEnabled'], false),
      'IsDailyKazaGoalEnabled': PrefUtils.getBoolFromKeys(
          prefs, ['IsDailyKazaGoalEnabled$sfx', 'IsKazaGoalEnabled$sfx', 'IsDailyKazaGoalEnabled'], false),
      'IsDailyPrayersGoalEnabled': PrefUtils.getBoolFromKeys(
          prefs, ['IsDailyPrayersGoalEnabled$sfx', 'IsPrayersGoalEnabled$sfx', 'IsDailyPrayersGoalEnabled'], false),
      'EzberDailyGoal': PrefUtils.getIntFromKeys(
          prefs, ['ezber_daily_goal$sfx', 'DailyEzberGoal$sfx', 'EzberDailyGoal$sfx', 'ezber_daily_goal'], 1),
      'DailyEzberGoal': PrefUtils.getIntFromKeys(
          prefs, ['DailyEzberGoal$sfx', 'EzberDailyGoal$sfx', 'ezber_daily_goal$sfx', 'DailyEzberGoal'], 1),
      'SurahStreaks': <String, int>{
        'Streak_Waqiah': PrefUtils.getInt(prefs, sp.sKey('Streak_Waqiah'), 0),
        'Streak_Mulk': PrefUtils.getInt(prefs, sp.sKey('Streak_Mulk'), 0),
        'Streak_Naba': PrefUtils.getInt(prefs, sp.sKey('Streak_Naba'), 0),
        'Streak_Sleep': PrefUtils.getInt(prefs, sp.sKey('Streak_Sleep'), 0),
      },
      'BestSurahStreaks': <String, int>{
        'BestStreak_Waqiah':
            PrefUtils.getInt(prefs, sp.sKey('BestStreak_Waqiah'), 0),
        'BestStreak_Mulk':
            PrefUtils.getInt(prefs, sp.sKey('BestStreak_Mulk'), 0),
        'BestStreak_Naba':
            PrefUtils.getInt(prefs, sp.sKey('BestStreak_Naba'), 0),
        'BestStreak_Sleep':
            PrefUtils.getInt(prefs, sp.sKey('BestStreak_Sleep'), 0),
      },
      'LastReadDates': <String, String>{
        'LastReadDate_Waqiah':
            PrefUtils.getString(prefs, sp.sKey('LastReadDate_Waqiah'), ''),
        'LastReadDate_Mulk':
            PrefUtils.getString(prefs, sp.sKey('LastReadDate_Mulk'), ''),
        'LastReadDate_Naba':
            PrefUtils.getString(prefs, sp.sKey('LastReadDate_Naba'), ''),
        'LastReadDate_Sleep':
            PrefUtils.getString(prefs, sp.sKey('LastReadDate_Sleep'), ''),
      },
    };
