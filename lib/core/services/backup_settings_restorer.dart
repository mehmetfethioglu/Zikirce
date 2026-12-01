import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../theme/app_theme_keys.dart';

/// Shared value parsers used across backup restoration modules.
class BackupParseHelper {
  BackupParseHelper._();

  static int parseInt(dynamic value, [int defaultValue = 0]) {
    if (value == null) return defaultValue;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final parsed = int.tryParse(value.trim());
      if (parsed != null) return parsed;
      final dParsed = double.tryParse(value.trim());
      if (dParsed != null) return dParsed.toInt();
    }
    return defaultValue;
  }

  static int? tryParseInt(dynamic value) {
    if (value == null) return null;
    if (value is int) return value;
    if (value is num) return value.toInt();
    if (value is String) {
      final trimmed = value.trim();
      if (trimmed.isEmpty) return null;
      final parsed = int.tryParse(trimmed);
      if (parsed != null) return parsed;
      final dParsed = double.tryParse(trimmed);
      if (dParsed != null) return dParsed.toInt();
    }
    return null;
  }

  static double parseDouble(dynamic value, [double defaultValue = 0.0]) {
    if (value == null) return defaultValue;
    if (value is double) return value;
    if (value is num) return value.toDouble();
    if (value is String) return double.tryParse(value.trim()) ?? defaultValue;
    return defaultValue;
  }

  static bool parseBool(dynamic value, [bool defaultValue = false]) {
    if (value == null) return defaultValue;
    if (value is bool) return value;
    if (value is num) return value != 0;
    if (value is String) {
      final lower = value.toLowerCase().trim();
      if (lower == 'true' || lower == '1' || lower == 'yes') return true;
      if (lower == 'false' || lower == '0' || lower == 'no') return false;
    }
    return defaultValue;
  }
}

/// Restores `AppSettings` map values into SharedPreferences and badge tables.
class BackupSettingsRestorer {
  BackupSettingsRestorer._();

  static Future<void> restore(
    Map<String, dynamic> settings,
    AppDatabase db,
    SharedPreferences prefs,
  ) async {
    await _restoreGoalPrefs(settings, prefs);
    await _restoreQuranAndThemePrefs(settings, prefs);
    await _restoreBadgesAndKulliyat(settings, db, prefs);
  }

  static Future<void> _restoreGoalPrefs(
    Map<String, dynamic> settings,
    SharedPreferences prefs,
  ) async {
    await _syncIntAliases(settings, prefs, ['ZikirDailyGoal', 'DailyZikirGoal', 'zikir_daily_goal'], 100);
    await _syncIntAliases(settings, prefs, ['KuranDailyGoal', 'DailyQuranGoal', 'kuran_daily_goal'], 20);
    await _syncIntAliases(settings, prefs, ['EzberDailyGoal', 'DailyEzberGoal', 'ezber_daily_goal'], 1);
    await _syncIntAliases(settings, prefs, ['KazaDailyGoal', 'DailyKazaGoal', 'kaza_daily_goal'], 5);
    await _syncIntAliases(settings, prefs, ['KazaWeeklyTarget', 'kaza_weekly_target'], 45);
    await _syncIntAliases(settings, prefs, ['KazaMonthlyTarget', 'kaza_monthly_target'], 450);

    await _syncBoolAliases(settings, prefs, ['IsZikirGoalEnabled', 'IsDailyZikirGoalEnabled'], true);
    await _syncBoolAliases(settings, prefs, ['IsKuranGoalEnabled', 'IsDailyQuranGoalEnabled'], true);
    await _syncBoolAliases(settings, prefs, ['IsEzberGoalEnabled', 'IsHafizlikRepeatGoalEnabled'], false);
    await _syncBoolAliases(settings, prefs, ['IsKazaGoalEnabled', 'IsDailyKazaGoalEnabled'], false);
    await _syncBoolAliases(settings, prefs, ['IsDailyPrayersGoalEnabled', 'IsPrayersGoalEnabled'], false);

    if (settings.containsKey('SelectedSurahGoals')) {
      await prefs.setString('SelectedSurahGoals', settings['SelectedSurahGoals'].toString());
    }
    for (final key in ['SurahStreaks', 'BestSurahStreaks']) {
      if (settings[key] is Map) {
        for (final e in (settings[key] as Map).entries) {
          await prefs.setInt(e.key.toString(), BackupParseHelper.parseInt(e.value, 0));
        }
      }
    }
    if (settings['LastReadDates'] is Map) {
      for (final e in (settings['LastReadDates'] as Map).entries) {
        await prefs.setString(e.key.toString(), e.value.toString());
      }
    }
  }

  static Future<void> _restoreQuranAndThemePrefs(
    Map<String, dynamic> settings,
    SharedPreferences prefs,
  ) async {
    if (settings.containsKey('Quran_ArabicFontSize')) {
      await prefs.setDouble('Quran_ArabicFontSize', BackupParseHelper.parseDouble(settings['Quran_ArabicFontSize'], 38.0));
    }
    if (settings.containsKey('Quran_TurkishFontSize')) {
      await prefs.setDouble('Quran_TurkishFontSize', BackupParseHelper.parseDouble(settings['Quran_TurkishFontSize'], 16.0));
    }
    if (settings.containsKey('Quran_SelectedFontName')) {
      await prefs.setString('Quran_SelectedFontName', settings['Quran_SelectedFontName'].toString());
    }
    if (settings.containsKey('AppThemeOption') || settings.containsKey('theme_mode')) {
      final themeVal = AppThemeKeys.normalize(settings['AppThemeOption'] ?? settings['theme_mode']);
      await prefs.setString('AppThemeOption', themeVal);
      await prefs.setString('theme_mode', themeVal);
    }
    if (settings.containsKey('LightSubThemeOption') || settings.containsKey('light_sub_theme')) {
      final subVal = AppThemeKeys.normalizeSubTheme(settings['LightSubThemeOption'] ?? settings['light_sub_theme']);
      await prefs.setString('LightSubThemeOption', subVal);
      await prefs.setString('light_sub_theme', subVal);
    }
    if (settings.containsKey('TodayReadPages') || settings.containsKey('today_read_pages')) {
      final val = BackupParseHelper.parseInt(settings['TodayReadPages'] ?? settings['today_read_pages'], 0);
      final lastRead = settings['LastReadDate']?.toString() ?? settings['last_read_date']?.toString() ?? '';
      final now = DateTime.now();
      final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      if (val > 0 && (lastRead.isEmpty || lastRead.startsWith(todayStr))) {
        await prefs.setInt('TodayReadPages_$todayStr', val);
        await prefs.setInt('TodayReadPages', val);
        await prefs.setInt('today_read_pages', val);
      }
    }
  }

  static Future<void> _restoreBadgesAndKulliyat(
    Map<String, dynamic> settings,
    AppDatabase db,
    SharedPreferences prefs,
  ) async {
    if (settings.containsKey('UnlockedBadgeIds') && settings['UnlockedBadgeIds'] is List) {
      final List<String> badgeIds = [];
      for (final bId in (settings['UnlockedBadgeIds'] as List)) {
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
      await prefs.setStringList('UnlockedBadgeIds', badgeIds);
    }
    if (settings.containsKey('CustomQuranBadgesJson')) {
      await prefs.setString('CustomQuranBadges_List_v1', settings['CustomQuranBadgesJson'].toString());
    }
    for (final pair in const [
      ('KulliyatBookshelfJson', 'zikirce_tahrir_bookshelf_v2'),
      ('KulliyatLastBookId', 'zikirce_kulliyat_last_book_id'),
      ('KulliyatBookmarksJson', 'zikirce_book_bookmarks_v1'),
      ('KulliyatHighlightsJson', 'zikirce_book_highlights_v1'),
    ]) {
      final raw = settings[pair.$1];
      if (raw is String && raw.isNotEmpty) {
        await prefs.setString(pair.$2, raw);
      }
    }
    if (settings.containsKey('KulliyatLastReadMs')) {
      await prefs.setInt('zikirce_kulliyat_last_read_ms', BackupParseHelper.parseInt(settings['KulliyatLastReadMs'], 0));
    }
    if (settings.containsKey('LastReadPage')) {
      await prefs.setInt('LastReadPage', BackupParseHelper.parseInt(settings['LastReadPage'], 1).clamp(1, 605));
    }
    if (settings.containsKey('MukabeleLastPage')) {
      final mukP = BackupParseHelper.parseInt(settings['MukabeleLastPage'], 1).clamp(1, 605);
      await prefs.setInt('MukabeleLastPage', mukP);
      await prefs.setInt('MukabeleLastJuz', BackupParseHelper.parseInt(settings['MukabeleLastJuz'], ((mukP - 1) ~/ 20) + 1));
    }
  }

  static Future<void> _syncIntAliases(
    Map<String, dynamic> settings,
    SharedPreferences prefs,
    List<String> keys,
    int fallback,
  ) async {
    if (!keys.any(settings.containsKey)) return;
    dynamic raw;
    for (final k in keys) {
      raw ??= settings[k];
    }
    final val = BackupParseHelper.parseInt(raw, fallback);
    for (final k in keys) {
      await prefs.setInt(k, val);
    }
  }

  static Future<void> _syncBoolAliases(
    Map<String, dynamic> settings,
    SharedPreferences prefs,
    List<String> keys,
    bool fallback,
  ) async {
    if (!keys.any(settings.containsKey)) return;
    dynamic raw;
    for (final k in keys) {
      raw ??= settings[k];
    }
    final val = BackupParseHelper.parseBool(raw, fallback);
    for (final k in keys) {
      await prefs.setBool(k, val);
    }
  }
}
