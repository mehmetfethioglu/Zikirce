import 'dart:convert';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/namaz_vakitleri/data/spiritual_season_tracker_storage.dart';
import '../../features/namaz_vakitleri/domain/models/religious_calendar_models.dart';
import '../database/app_database.dart';
import '../theme/app_theme_keys.dart';
import '../utils/pref_utils.dart';
import 'google_drive_auth_helper.dart';

class GoogleDriveSettingsRestorer {
  final GoogleDriveBackupPrefsHelper sp;

  const GoogleDriveSettingsRestorer({required this.sp});

  Future<void> restorePreTableSettings({
    required Map<String, dynamic> data,
    required AppDatabase db,
    required SharedPreferences prefs,
  }) async {
    try {
      final appSettings = data['AppSettings'] ?? data['appSettings'];
      if (appSettings is! Map<String, dynamic>) return;
      await _restoreAppearanceAndReading(appSettings, prefs);
      await _restoreStatsAndStreaks(appSettings, prefs);
      await _restoreUnlockedBadges(appSettings, db, prefs);
    } catch (e) {
      debugPrint('[GoogleDrive] AppSettings restore warning: $e');
    }
  }

  Future<void> _restoreAppearanceAndReading(
    Map<String, dynamic> s,
    SharedPreferences prefs,
  ) async {
    if (s.containsKey('AppThemeOption') || s.containsKey('theme_mode')) {
      final val = AppThemeKeys.normalize(s['AppThemeOption'] ?? s['theme_mode']);
      await sp.setInt(prefs, 'AppThemeOption', AppThemeKeys.toInt(val));
      await sp.setString(prefs, 'theme_mode', val);
      await sp.setString(prefs, 'AppThemeOption_str', val);
    }
    if (s.containsKey('LightSubThemeOption') ||
        s.containsKey('light_sub_theme')) {
      final subVal = AppThemeKeys.normalizeSubTheme(
          s['LightSubThemeOption'] ?? s['light_sub_theme']);
      await sp.setInt(
          prefs, 'LightSubThemeOption', AppThemeKeys.subThemeToInt(subVal));
      await sp.setString(prefs, 'light_sub_theme', subVal);
      await sp.setString(prefs, 'LightSubThemeOption_str', subVal);
    }
    if (s.containsKey('QuranArabicFontSize')) {
      await sp.setDouble(prefs, 'quran_arabic_font_size',
          GoogleDriveBackupPrefsHelper.parseDouble(s['QuranArabicFontSize'], 38.0));
    }
    if (s.containsKey('QuranTurkishFontSize')) {
      await sp.setDouble(prefs, 'quran_turkish_font_size',
          GoogleDriveBackupPrefsHelper.parseDouble(s['QuranTurkishFontSize'], 16.0));
    }
    if (s['QuranSelectedFontName'] != null) {
      await sp.setString(
          prefs, 'quran_selected_font_name', s['QuranSelectedFontName'].toString());
    }
    if (s.containsKey('QuranIsBold')) {
      await sp.setBool(prefs, 'quran_is_bold',
          GoogleDriveBackupPrefsHelper.parseBool(s['QuranIsBold'], false));
    }
    if (s.containsKey('QuranReadingMode')) {
      await sp.setInt(prefs, 'quran_reading_mode',
          GoogleDriveBackupPrefsHelper.parseInt(s['QuranReadingMode'], 0));
    }
    if (s['UserDisplayName'] != null &&
        s['UserDisplayName'].toString().isNotEmpty) {
      final name = s['UserDisplayName'].toString();
      await sp.setString(prefs, 'user_display_name', name);
      await sp.setString(prefs, 'UserDisplayName', name);
    }
    if (s['SelectedCity'] != null) {
      final city = s['SelectedCity'].toString();
      await sp.setString(prefs, 'selected_city', city);
      await sp.setString(prefs, 'SelectedCity', city);
      await sp.setString(prefs, 'AppCity', city);
    }
    if (s['SelectedBird'] != null && s['SelectedBird'].toString().isNotEmpty) {
      final bird = s['SelectedBird'].toString();
      await sp.setString(prefs, 'selected_bird', bird);
      await sp.setString(prefs, 'SelectedBird', bird);
    }
    if (s.containsKey('ZikirSoundEnabled')) {
      await sp.setBool(prefs, 'sound_enabled',
          GoogleDriveBackupPrefsHelper.parseBool(s['ZikirSoundEnabled'], true));
    }
    if (s.containsKey('ZikirVibrationEnabled')) {
      await sp.setBool(prefs, 'vibration_enabled',
          GoogleDriveBackupPrefsHelper.parseBool(s['ZikirVibrationEnabled'], true));
    }
  }

  Future<void> _restoreStatsAndStreaks(
    Map<String, dynamic> s,
    SharedPreferences prefs,
  ) async {
    await _restoreDailyGoalTriplet(s, prefs, 'ZikirDailyGoal', 'DailyZikirGoal', 'zikir_daily_goal', 100);
    await _restoreDailyGoalTriplet(s, prefs, 'KuranDailyGoal', 'DailyQuranGoal', 'kuran_daily_goal', 20);
    await _restoreDailyGoalTriplet(s, prefs, 'KazaDailyGoal', 'DailyKazaGoal', 'kaza_daily_goal', 5);
    await _restoreDailyGoalTriplet(s, prefs, 'EzberDailyGoal', 'DailyEzberGoal', 'ezber_daily_goal', 1);

    if (s.containsKey('TotalReadPages')) {
      final val = GoogleDriveBackupPrefsHelper.parseInt(s['TotalReadPages'], 0);
      await sp.setInt(prefs, 'total_read_pages', val);
      await sp.setInt(prefs, 'TotalReadPages', val);
      await sp.setInt(prefs, 'TotalReadQuranPages', val);
    }
    if (s.containsKey('TodayReadPages') || s.containsKey('today_read_pages')) {
      final val = GoogleDriveBackupPrefsHelper.parseInt(
          s['TodayReadPages'] ?? s['today_read_pages'], 0);
      final lastRead = s['LastReadDate']?.toString() ??
          s['last_read_date']?.toString() ??
          '';
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      if (val > 0 && (lastRead.isEmpty || lastRead.startsWith(todayStr))) {
        await sp.setInt(prefs, 'TodayReadPages_$todayStr', val);
        await sp.setInt(prefs, 'TodayReadPages', val);
        await sp.setInt(prefs, 'today_read_pages', val);
      }
    }
    if (s['LastReadDate'] != null) {
      final lr = s['LastReadDate'].toString();
      await sp.setString(prefs, 'last_read_date', lr);
      await sp.setString(prefs, 'LastReadDate', lr);
    }
    if (s.containsKey('ReadingStreak')) {
      await sp.setInt(prefs, 'reading_streak',
          GoogleDriveBackupPrefsHelper.parseInt(s['ReadingStreak'], 0));
    }
    if (s.containsKey('BestReadingStreak')) {
      await sp.setInt(prefs, 'best_reading_streak',
          GoogleDriveBackupPrefsHelper.parseInt(s['BestReadingStreak'], 0));
    }
    if (s.containsKey('TotalReadingDays')) {
      await sp.setInt(prefs, 'total_reading_days',
          GoogleDriveBackupPrefsHelper.parseInt(s['TotalReadingDays'], 0));
    }
    await _restoreIntMapPref(s, prefs, 'SurahStreaks');
    await _restoreIntMapPref(s, prefs, 'BestSurahStreaks');
    if (s['LastReadDates'] is Map) {
      for (final e in (s['LastReadDates'] as Map).entries) {
        await sp.setString(prefs, e.key.toString(), e.value.toString());
      }
      await sp.setString(prefs, 'LastReadDates', jsonEncode(s['LastReadDates']));
    }
  }

  Future<void> _restoreUnlockedBadges(
    Map<String, dynamic> s,
    AppDatabase db,
    SharedPreferences prefs,
  ) async {
    if (s['UnlockedBadgeIds'] is! List) return;
    final badgeIds = <String>[];
    for (final bId in (s['UnlockedBadgeIds'] as List)) {
      if (bId != null && bId.toString().isNotEmpty) {
        badgeIds.add(bId.toString());
        await db.into(db.unlockedBadges).insert(
          UnlockedBadgesCompanion(
            badgeId: Value(bId.toString()),
            category: const Value('General'),
            unlockedAt: Value(DateTime.now()),
          ),
          mode: InsertMode.insertOrReplace,
        );
      }
    }
    await prefs.setStringList(sp.sKey('UnlockedBadgeIds'), badgeIds);
    if (sp.isDefaultSession) {
      await prefs.setStringList('UnlockedBadgeIds', badgeIds);
    }
  }

  Future<void> restorePostTableSettings({
    required Map<String, dynamic> data,
    required SharedPreferences prefs,
  }) async {
    try {
      final settings =
          (data['AppSettings'] ?? data['settings']) as Map<String, dynamic>?;
      if (settings == null) return;
      await _restoreDailyGoalTriplet(settings, prefs, 'ZikirDailyGoal', 'DailyZikirGoal', 'zikir_daily_goal', 100);
      await _restoreDailyGoalTriplet(settings, prefs, 'KuranDailyGoal', 'DailyQuranGoal', 'kuran_daily_goal', 20);
      await _restoreDailyGoalTriplet(settings, prefs, 'EzberDailyGoal', 'DailyEzberGoal', 'ezber_daily_goal', 1);
      await _restoreDailyGoalTriplet(settings, prefs, 'KazaDailyGoal', 'DailyKazaGoal', 'kaza_daily_goal', 5);
      await _restoreBoolPair(settings, prefs, 'IsZikirGoalEnabled', 'IsDailyZikirGoalEnabled', true);
      await _restoreBoolPair(settings, prefs, 'IsKuranGoalEnabled', 'IsDailyQuranGoalEnabled', true);
      await _restoreBoolPair(settings, prefs, 'IsEzberGoalEnabled', 'IsHafizlikRepeatGoalEnabled', false);
      await _restoreBoolPair(settings, prefs, 'IsKazaGoalEnabled', 'IsDailyKazaGoalEnabled', false);
      await _restoreBoolPair(settings, prefs, 'IsDailyPrayersGoalEnabled', 'IsPrayersGoalEnabled', false);
      if (settings.containsKey('KazaWeeklyTarget') || settings.containsKey('kaza_weekly_target')) {
        final v = GoogleDriveBackupPrefsHelper.parseInt(
            settings['KazaWeeklyTarget'] ?? settings['kaza_weekly_target'], 45);
        await sp.setInt(prefs, 'KazaWeeklyTarget', v);
        await sp.setInt(prefs, 'kaza_weekly_target', v);
      }
      if (settings.containsKey('KazaMonthlyTarget') || settings.containsKey('kaza_monthly_target')) {
        final v = GoogleDriveBackupPrefsHelper.parseInt(
            settings['KazaMonthlyTarget'] ?? settings['kaza_monthly_target'], 450);
        await sp.setInt(prefs, 'KazaMonthlyTarget', v);
        await sp.setInt(prefs, 'kaza_monthly_target', v);
      }
      if (settings.containsKey('SelectedSurahGoals')) {
        await sp.setString(
            prefs, 'SelectedSurahGoals', settings['SelectedSurahGoals'].toString());
      }
      await _restoreIntMapPref(settings, prefs, 'SurahStreaks', writeJson: false);
      await _restoreIntMapPref(settings, prefs, 'BestSurahStreaks', writeJson: false);
      if (settings['LastReadDates'] is Map) {
        for (final e in (settings['LastReadDates'] as Map).entries) {
          await sp.setString(prefs, e.key.toString(), e.value.toString());
        }
      }
      if (settings.containsKey('Quran_ArabicFontSize')) {
        await sp.setDouble(prefs, 'Quran_ArabicFontSize',
            GoogleDriveBackupPrefsHelper.parseDouble(settings['Quran_ArabicFontSize'], 38.0));
      }
      if (settings.containsKey('Quran_TurkishFontSize')) {
        await sp.setDouble(prefs, 'Quran_TurkishFontSize',
            GoogleDriveBackupPrefsHelper.parseDouble(settings['Quran_TurkishFontSize'], 16.0));
      }
      if (settings.containsKey('Quran_SelectedFontName')) {
        await sp.setString(prefs, 'Quran_SelectedFontName',
            settings['Quran_SelectedFontName'].toString());
      }
      if (settings.containsKey('CustomQuranBadgesJson')) {
        await sp.setString(prefs, 'CustomQuranBadges_List_v1',
            settings['CustomQuranBadgesJson'].toString());
      }
      await _restoreSpiritualSeasonSettings(settings);
    } catch (e) {
      debugPrint('[GoogleDrive] AppSettings restore warning: $e');
    }
  }

  Future<void> _restoreSpiritualSeasonSettings(
    Map<String, dynamic> settings,
  ) async {
    final raw = settings['SpiritualSeasonSettings'];
    if (raw is! Map) return;
    final map = Map<String, dynamic>.from(raw);
    final sessionId = (sp.sessionId == null || sp.sessionId!.isEmpty)
        ? 'default_user'
        : sp.sessionId!;
    final local = await SpiritualSeasonTrackerStorage.load(sessionId);

    final cloudFasts = (map['VoluntaryFastDates'] is List)
        ? (map['VoluntaryFastDates'] as List).map((e) => e.toString()).toSet()
        : const <String>{};
    final cloudChecklist = (map['ThreeMonthsChecklist'] is List)
        ? (map['ThreeMonthsChecklist'] as List).map((e) => e.toString()).toSet()
        : const <String>{};

    final mergedLogs = Map<String, RamadanDayLog>.from(local.ramadanLogs);
    if (map['RamadanDayLogs'] is Map) {
      for (final e in (map['RamadanDayLogs'] as Map).entries) {
        if (e.value is Map) {
          final cloudLog =
              RamadanDayLog.fromJson(Map<String, dynamic>.from(e.value as Map));
          final prev = mergedLogs[e.key.toString()];
          if (prev == null) {
            mergedLogs[e.key.toString()] = cloudLog;
          } else {
            mergedLogs[e.key.toString()] = RamadanDayLog(
              dateStr: prev.dateStr.isNotEmpty ? prev.dateStr : cloudLog.dateStr,
              fastStatus: prev.fastStatus != RamadanFastStatus.none
                  ? prev.fastStatus
                  : cloudLog.fastStatus,
              teravihDone: prev.teravihDone || cloudLog.teravihDone,
              mukabeleDone: prev.mukabeleDone || cloudLog.mukabeleDone,
              sadaqaDone: prev.sadaqaDone || cloudLog.sadaqaDone,
            );
          }
        }
      }
    }

    final merged = SpiritualSeasonPreferences(
      hijriOffsetDays: GoogleDriveBackupPrefsHelper.parseInt(
        map['HijriDateOffsetDays'],
        local.hijriOffsetDays,
      ).clamp(-1, 1),
      isReligiousDayRemindersEnabled: GoogleDriveBackupPrefsHelper.parseBool(
        map['ReligiousDayRemindersEnabled'],
        local.isReligiousDayRemindersEnabled,
      ),
      isSahurReminderEnabled: GoogleDriveBackupPrefsHelper.parseBool(
        map['RamadanSahurReminderEnabled'],
        local.isSahurReminderEnabled,
      ),
      sahurMinutesBefore: GoogleDriveBackupPrefsHelper.parseInt(
        map['RamadanSahurMinutesBefore'],
        local.sahurMinutesBefore,
      ),
      isIftarReminderEnabled: GoogleDriveBackupPrefsHelper.parseBool(
        map['RamadanIftarReminderEnabled'],
        local.isIftarReminderEnabled,
      ),
      iftarMinutesBefore: GoogleDriveBackupPrefsHelper.parseInt(
        map['RamadanIftarMinutesBefore'],
        local.iftarMinutesBefore,
      ),
      voluntaryFastDates: {...local.voluntaryFastDates, ...cloudFasts},
      threeMonthsChecklistIds: {
        ...local.threeMonthsChecklistIds,
        ...cloudChecklist,
      },
      ramadanLogs: mergedLogs,
      fitrePersonCount: GoogleDriveBackupPrefsHelper.parseInt(
        map['FitrePersonCount'],
        local.fitrePersonCount,
      ).clamp(1, 50),
      fitreDailyAmount: GoogleDriveBackupPrefsHelper.parseDouble(
        map['FitreDailyAmount'],
        local.fitreDailyAmount,
      ).clamp(1.0, 100000.0),
    );
    await SpiritualSeasonTrackerStorage.save(sessionId, merged);
  }

  Future<void> _restoreDailyGoalTriplet(
    Map<String, dynamic> s,
    SharedPreferences prefs,
    String k1,
    String k2,
    String k3,
    int fallback,
  ) async {
    if (!s.containsKey(k1) && !s.containsKey(k2) && !s.containsKey(k3)) return;
    final val = GoogleDriveBackupPrefsHelper.parseInt(
        s[k1] ?? s[k2] ?? s[k3], fallback);
    await sp.setInt(prefs, k1, val);
    await sp.setInt(prefs, k2, val);
    await sp.setInt(prefs, k3, val);
  }

  Future<void> _restoreBoolPair(
    Map<String, dynamic> s,
    SharedPreferences prefs,
    String k1,
    String k2,
    bool fallback,
  ) async {
    if (!s.containsKey(k1) && !s.containsKey(k2)) return;
    final val = GoogleDriveBackupPrefsHelper.parseBool(s[k1] ?? s[k2], fallback);
    await sp.setBool(prefs, k1, val);
    await sp.setBool(prefs, k2, val);
  }

  Future<void> _restoreIntMapPref(
    Map<String, dynamic> s,
    SharedPreferences prefs,
    String mapKey, {
    bool writeJson = true,
  }) async {
    if (s[mapKey] is! Map) return;
    for (final e in (s[mapKey] as Map).entries) {
      await sp.setInt(
          prefs, e.key.toString(), GoogleDriveBackupPrefsHelper.parseInt(e.value, 0));
    }
    if (writeJson) await sp.setString(prefs, mapKey, jsonEncode(s[mapKey]));
  }

  Future<void> reconcileTotalZikirPref(
    AppDatabase db,
    SharedPreferences prefs,
  ) async {
    final allZikirs = await db.select(db.zikirs).get();
    final allLogs = await db.select(db.zikirLogs).get();
    final zikirsTotal = allZikirs.fold<int>(0, (sum, z) => sum + z.totalCount);
    final logsTotal = allLogs.fold<int>(0, (sum, l) => sum + l.count);
    final curTotal = PrefUtils.getInt(prefs, sp.sKey('TotalZikir'), 0);
    await sp.setInt(prefs, 'TotalZikir', max(max(zikirsTotal, logsTotal), curTotal));
  }
}
