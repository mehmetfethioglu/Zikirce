import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/gamification/services/badge_service.dart';
import '../database/app_database.dart';
import '../theme/app_theme_keys.dart';
import '../utils/pref_utils.dart';
import 'cloud_sync_payload_codec.dart';

/// .NET MAUI 1:1 uyumlu yedekleme JSON ve ZIP arşivi üreticisi.
class BackupDataCollector {
  BackupDataCollector._();

  static Future<Map<String, dynamic>> collect(AppDatabase db) async {
    final prefs = await SharedPreferences.getInstance();
    final zikirs = await db.select(db.zikirs).get();
    final firstStreak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
    final profile = (await (db.select(db.userProfiles)..limit(1)).get()).firstOrNull;

    final userDisplayName = (profile != null && profile.userName.isNotEmpty && profile.userName != 'Zâkir')
        ? profile.userName
        : PrefUtils.getStringFromKeys(prefs, ['user_display_name', 'UserDisplayName'], profile?.userName ?? 'Zâkir');
    final avatarPath = PrefUtils.getStringFromKeys(prefs, ['UserProfileImage', 'avatar', 'ProfileImagePath'], profile?.avatar ?? '');

    final curDiamonds = PrefUtils.getInt(prefs, 'DiamondCount', 0);
    final curGold = PrefUtils.getInt(prefs, 'GoldCount', firstStreak?.xp ?? 0);

    final zikirMap = await _collectZikirsAndLogs(db, zikirs);
    final userProfileMap = await _buildUserProfileMap(zikirs, firstStreak, userDisplayName, avatarPath);
    final hatimMap = await _collectHatimsAndProgress(db, userDisplayName);
    final exportedBadges = await _collectExportedBadgeIds(db);
    final appSettingsMap = {
      ..._collectCoreSettings(prefs, userDisplayName, exportedBadges, firstStreak),
      ..._collectGoalAndStreakSettings(prefs),
    };
    final prayerAndStudy = await _collectPrayerAndStudyData(db);

    return {
      'AppVersion': '2.0',
      'BackupDate': DateTime.now().toIso8601String(),
      'DeviceName': Platform.operatingSystem,
      ...zikirMap,
      'UserProfile': userProfileMap,
      ...hatimMap,
      'AppSettings': appSettingsMap,
      'UserStreak': _buildUserStreakMap(prefs, firstStreak, curDiamonds, curGold),
      'Gamification': {
        'DiamondCount': curDiamonds,
        'GoldCount': curGold,
        'ShieldCount': firstStreak?.freezeCount ?? 3,
      },
      'CompletedTasks': <Map<String, dynamic>>[],
      ...prayerAndStudy,
    };
  }

  static Future<List<int>?> buildArchiveBytes(
    String jsonContent,
    SharedPreferences prefs,
  ) async {
    final archive = Archive();
    final jsonBytes = utf8.encode(jsonContent);
    archive.addFile(ArchiveFile('metadata.json', jsonBytes.length, jsonBytes));
    archive.addFile(ArchiveFile('backup.json', jsonBytes.length, jsonBytes));

    final avatarPath = PrefUtils.getStringFromKeys(
      prefs,
      ['UserProfileImage', 'avatar', 'ProfileImagePath'],
      '',
    );
    if (avatarPath.isNotEmpty && !avatarPath.startsWith('assets/')) {
      try {
        final avatarFile = File(avatarPath);
        if (avatarFile.existsSync()) {
          final avatarBytes = await avatarFile.readAsBytes();
          if (avatarBytes.isNotEmpty) {
            archive.addFile(
              ArchiveFile('ProfileImage.jpg', avatarBytes.length, avatarBytes),
            );
          }
        }
      } catch (e) {
        debugPrint('[backup_data_collector.dart] suppressed error: $e');
      }
    }

    return ZipEncoder().encode(archive);
  }

  static Future<Map<String, dynamic>> _collectZikirsAndLogs(
    AppDatabase db,
    List<Zikir> zikirs,
  ) async {
    final zikirlerList = zikirs.map((z) => {
      'ZikirId': z.id,
      'ZikirAdi': z.name,
      'ZikirMiktar': z.target,
      'ZikirAciklama': '',
      'ZikirToplam': z.totalCount,
      'TarihUnix': z.createdAt.millisecondsSinceEpoch ~/ 1000,
      'KullaniciKartindaMi': true,
      'CicekGorsel': '',
      'CicekHarf': '',
      'MaxSeyir': z.lap,
      'Sayac': z.currentCount,
      'ArapceMetin': z.arabic ?? '',
      'IsFavorite': z.isFavorite,
      'Kategori': z.category,
    }).toList();

    final zikirLogs = await db.select(db.zikirLogs).get();
    final zikirLogsList = zikirLogs.map((l) => {
      'LogId': l.id,
      'ZikirId': l.zikirId,
      'ZikirAdi': '',
      'CekilenMiktar': l.count,
      'TarihUnix': l.timestamp.millisecondsSinceEpoch ~/ 1000,
    }).toList();

    return {'Zikirler': zikirlerList, 'ZikirLogs': zikirLogsList};
  }

  static Future<Map<String, dynamic>> _buildUserProfileMap(
    List<Zikir> zikirs,
    UserStreak? firstStreak,
    String userDisplayName,
    String avatarPath,
  ) async {
    String avatarBase64 = '';
    if (avatarPath.isNotEmpty && !avatarPath.startsWith('assets/')) {
      try {
        final avatarFile = File(avatarPath);
        if (avatarFile.existsSync()) {
          final size = await avatarFile.length();
          if (size <= CloudSyncPayloadCodec.maxAvatarBase64Bytes) {
            avatarBase64 = base64Encode(await avatarFile.readAsBytes());
          } else {
            debugPrint('[BackupDataCollector] AvatarBase64 skipped: file too large ($size bytes)');
          }
        }
      } catch (e) {
        debugPrint('[backup_data_collector.dart] suppressed error: $e');
      }
    }

    return {
      'DisplayName': userDisplayName,
      'AvatarPath': avatarPath,
      'TotalZikir': zikirs.fold<int>(0, (sum, z) => sum + z.totalCount),
      'CurrentStreak': firstStreak?.currentStreak ?? 0,
      'LastZikirDateUnix': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'AvatarBase64': avatarBase64,
    };
  }

  static Future<Map<String, dynamic>> _collectHatimsAndProgress(
    AppDatabase db,
    String userDisplayName,
  ) async {
    final hatims = await db.select(db.hatims).get();
    final hatimlerList = hatims.map((h) => {
      'HatimId': int.tryParse(h.id.replaceAll(RegExp(r'\D'), '')) ?? 1,
      'HatimAdi': h.title,
      'BaslangicTarihiUnix': h.createdAt.millisecondsSinceEpoch ~/ 1000,
      'BitisTarihiUnix': h.targetDate != null ? (h.targetDate!.millisecondsSinceEpoch ~/ 1000) : null,
      'TamamlanmaTarihiUnix': h.isCompleted ? (DateTime.now().millisecondsSinceEpoch ~/ 1000) : null,
      'CurrentPage': h.completedPages,
      'CurrentCuz': (h.completedPages ~/ 20) + 1,
      'CompletedCuzCount': h.completedPages ~/ 20,
      'IsCompleted': h.isCompleted,
      'IsActive': !h.isCompleted,
      'Type': h.isGroup ? 1 : 0,
      'TrackingType': 0,
      'Status': h.isCompleted ? 2 : 1,
      'ParticipantCount': 1,
      'MyCuzCompletedCount': h.completedPages ~/ 20,
      'OthersCuzCompletedCount': 0,
      'DailyGoal': 20,
      'ReminderEnabled': false,
      'ReminderTimeTicks': null,
      'LastReadDate': DateTime.now().toIso8601String().split('T').first,
      'TodayReadPages': 0,
      'UsedStreakProtections': 0,
    }).toList();

    final hatimProgress = await db.select(db.hatimCuzProgresses).get();
    final cuzProgressList = hatimProgress.map((cp) => {
      'Id': cp.id,
      'HatimId': int.tryParse(cp.hatimId.replaceAll(RegExp(r'\D'), '')) ?? 1,
      'CuzNumber': cp.juzNo,
      'OwnerType': 0,
      'OwnerName': cp.readerName ?? userDisplayName,
      'Status': cp.isCompleted ? 2 : 0,
      'CompletedAtUnix': cp.completedAt != null ? (cp.completedAt!.millisecondsSinceEpoch ~/ 1000) : null,
      'LastPage': cp.juzNo * 20,
    }).toList();

    return {'Hatimler': hatimlerList, 'HatimCuzProgressList': cuzProgressList};
  }

  static Future<List<String>> _collectExportedBadgeIds(AppDatabase db) async {
    final badges = await db.select(db.unlockedBadges).get();
    final ids = badges.map((b) => b.badgeId).toList();
    if (ids.isNotEmpty) return ids;
    try {
      final evaluated = await BadgeService(db).getBadges();
      return evaluated.where((b) => b.isUnlocked).map((b) => b.id).toList();
    } catch (e) {
      debugPrint('[backup_data_collector.dart] suppressed error: $e');
      return ids;
    }
  }

  static Map<String, dynamic> _collectCoreSettings(
    SharedPreferences prefs,
    String userDisplayName,
    List<String> exportedBadgeIds,
    UserStreak? firstStreak,
  ) {
    final now = DateTime.now();
    final todayStr = '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final todayReadPagesVal = PrefUtils.getIntFromKeys(prefs, ['TodayReadPages_$todayStr', 'TodayReadPages', 'today_read_pages'], 0);
    final lastReadDateVal = PrefUtils.getStringFromKeys(prefs, ['LastReadDate', 'last_read_date'], todayReadPagesVal > 0 ? todayStr : '');
    final themeOpt = PrefUtils.getStringFromKeys(prefs, ['AppThemeOption', 'theme_mode'], 'system');

    return {
      'ZikirSoundEnabled': PrefUtils.getBool(prefs, 'sound_enabled', true),
      'ZikirVibrationEnabled': PrefUtils.getBool(prefs, 'vibration_enabled', true),
      'IsAutoBackupEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsAutoLocalBackupEnabled', 'IsAutoBackupEnabled'], false),
      'LastZikirId': PrefUtils.getInt(prefs, 'last_zikir_id', -1),
      'IsStreakReminderEnabled': PrefUtils.getBool(prefs, 'IsStreakReminderEnabled', false),
      'StreakReminderTimeTicks': PrefUtils.getInt(prefs, 'StreakReminderTimeTicks', 0),
      'KuranDailyGoal': PrefUtils.getIntFromKeys(prefs, ['KuranDailyGoal', 'DailyQuranGoal', 'kuran_daily_goal'], 20),
      'DailyQuranGoal': PrefUtils.getIntFromKeys(prefs, ['DailyQuranGoal', 'KuranDailyGoal', 'kuran_daily_goal'], 20),
      'IsReadingReminderEnabled': PrefUtils.getBool(prefs, 'IsReadingReminderEnabled', false),
      'ReadingReminderTimeTicks': PrefUtils.getInt(prefs, 'ReadingReminderTimeTicks', 0),
      'TotalReadPages': PrefUtils.getIntFromKeys(prefs, ['TotalReadPages', 'total_read_pages'], 0),
      'TodayReadPages': todayReadPagesVal,
      'LastReadDate': lastReadDateVal,
      'ReadingStreak': PrefUtils.getIntFromKeys(prefs, ['ReadingStreak', 'reading_streak'], 0),
      'BestReadingStreak': PrefUtils.getIntFromKeys(prefs, ['BestReadingStreak', 'best_reading_streak'], 0),
      'AverageDailyPages': PrefUtils.getIntFromKeys(prefs, ['AverageDailyPages', 'average_daily_pages'], 0),
      'TotalReadingDays': PrefUtils.getIntFromKeys(prefs, ['TotalReadingDays', 'total_reading_days'], 0),
      'SelectedCity': PrefUtils.getStringFromKeys(prefs, ['SelectedCity', 'AppCity', 'selected_city'], 'İstanbul'),
      'UserDisplayName': userDisplayName,
      'SelectedBird': PrefUtils.getStringFromKeys(prefs, ['SelectedBird', 'selected_bird'], 'yeni_bird.json'),
      'QuranArabicFontSize': PrefUtils.getDouble(prefs, 'Quran_ArabicFontSize', 38.0),
      'QuranTurkishFontSize': PrefUtils.getDouble(prefs, 'Quran_TurkishFontSize', 16.0),
      'QuranIsBold': PrefUtils.getBool(prefs, 'Quran_IsBold', false),
      'QuranSelectedFontName': PrefUtils.getString(prefs, 'Quran_SelectedFontName', 'mushaf'),
      'QuranReadingMode': PrefUtils.getInt(prefs, 'Quran_ReadingMode', 0),
      'QuranIsMaskingEnabled': PrefUtils.getBool(prefs, 'Quran_IsMaskingEnabled', false),
      'QuranIsBlurringEnabled': PrefUtils.getBool(prefs, 'Quran_IsBlurringEnabled', false),
      'SelectedDownloadLanguageId': PrefUtils.getInt(prefs, 'SelectedDownloadLanguageId', 5),
      'AppThemeOption': themeOpt,
      'AppThemeOptionInt': AppThemeKeys.toInt(themeOpt),
      'LightSubThemeOption': PrefUtils.getStringFromKeys(prefs, ['LightSubThemeOption', 'light_sub_theme'], 'greenLight'),
      'IsOnboardingCompleted': true,
      'KazaWeeklyTarget': PrefUtils.getInt(prefs, 'kaza_weekly_target', 45),
      'KazaMonthlyTarget': PrefUtils.getInt(prefs, 'kaza_monthly_target', 450),
      'IsGoogleDriveAutoBackupEnabled': PrefUtils.getBool(prefs, 'IsGoogleDriveAutoBackupEnabled', false),
      'UnlockedBadgeIds': exportedBadgeIds,
      'CustomQuranBadgesJson': PrefUtils.getString(prefs, 'CustomQuranBadges_List_v1', ''),
      'DiamondCount': PrefUtils.getInt(prefs, 'DiamondCount', 0),
      'GoldCount': PrefUtils.getInt(prefs, 'GoldCount', firstStreak?.xp ?? 0),
      'KulliyatBookshelfJson': prefs.getString('zikirce_tahrir_bookshelf_v2') ?? '',
      'KulliyatLastBookId': prefs.getString('zikirce_kulliyat_last_book_id') ?? '',
      'KulliyatLastReadMs': prefs.getInt('zikirce_kulliyat_last_read_ms') ?? 0,
      'KulliyatBookmarksJson': prefs.getString('zikirce_book_bookmarks_v1') ?? '',
      'KulliyatHighlightsJson': prefs.getString('zikirce_book_highlights_v1') ?? '',
      'LastReadPage': prefs.getInt('LastReadPage') ?? 1,
      'LastReadPage_UpdatedMs': prefs.getInt('LastReadPage_UpdatedMs') ?? 0,
      'MukabeleLastPage': prefs.getInt('MukabeleLastPage') ?? 1,
      'MukabeleLastJuz': prefs.getInt('MukabeleLastJuz') ?? 1,
      'MukabeleLastUpdatedMs': prefs.getInt('MukabeleLastUpdatedMs') ?? 0,
    };
  }

  static Map<String, dynamic> _collectGoalAndStreakSettings(SharedPreferences prefs) {
    return {
      'ZikirDailyGoal': PrefUtils.getIntFromKeys(prefs, ['ZikirDailyGoal', 'DailyZikirGoal', 'zikir_daily_goal'], 100),
      'DailyZikirGoal': PrefUtils.getIntFromKeys(prefs, ['DailyZikirGoal', 'ZikirDailyGoal', 'zikir_daily_goal'], 100),
      'KazaDailyGoal': PrefUtils.getIntFromKeys(prefs, ['KazaDailyGoal', 'DailyKazaGoal', 'kaza_daily_goal'], 5),
      'DailyKazaGoal': PrefUtils.getIntFromKeys(prefs, ['DailyKazaGoal', 'KazaDailyGoal', 'kaza_daily_goal'], 5),
      'SelectedSurahGoals': PrefUtils.getString(prefs, 'SelectedSurahGoals', ''),
      'IsZikirGoalEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsZikirGoalEnabled', 'IsDailyZikirGoalEnabled'], true),
      'IsDailyZikirGoalEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsDailyZikirGoalEnabled', 'IsZikirGoalEnabled'], true),
      'IsKuranGoalEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsKuranGoalEnabled', 'IsDailyQuranGoalEnabled'], true),
      'IsDailyQuranGoalEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsDailyQuranGoalEnabled', 'IsKuranGoalEnabled'], true),
      'IsEzberGoalEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsEzberGoalEnabled', 'IsHafizlikRepeatGoalEnabled'], false),
      'IsHafizlikRepeatGoalEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsHafizlikRepeatGoalEnabled', 'IsEzberGoalEnabled'], false),
      'IsKazaGoalEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsKazaGoalEnabled', 'IsDailyKazaGoalEnabled'], false),
      'IsDailyKazaGoalEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsDailyKazaGoalEnabled', 'IsKazaGoalEnabled'], false),
      'IsDailyPrayersGoalEnabled': PrefUtils.getBoolFromKeys(prefs, ['IsDailyPrayersGoalEnabled', 'IsPrayersGoalEnabled'], false),
      'EzberDailyGoal': PrefUtils.getIntFromKeys(prefs, ['EzberDailyGoal', 'DailyEzberGoal', 'ezber_daily_goal'], 1),
      'DailyEzberGoal': PrefUtils.getIntFromKeys(prefs, ['DailyEzberGoal', 'EzberDailyGoal', 'ezber_daily_goal'], 1),
      'SurahStreaks': <String, int>{
        'Streak_Waqiah': PrefUtils.getInt(prefs, 'Streak_Waqiah', 0),
        'Streak_Mulk': PrefUtils.getInt(prefs, 'Streak_Mulk', 0),
        'Streak_Naba': PrefUtils.getInt(prefs, 'Streak_Naba', 0),
        'Streak_Sleep': PrefUtils.getInt(prefs, 'Streak_Sleep', 0),
      },
      'BestSurahStreaks': <String, int>{
        'BestStreak_Waqiah': PrefUtils.getInt(prefs, 'BestStreak_Waqiah', 0),
        'BestStreak_Mulk': PrefUtils.getInt(prefs, 'BestStreak_Mulk', 0),
        'BestStreak_Naba': PrefUtils.getInt(prefs, 'BestStreak_Naba', 0),
        'BestStreak_Sleep': PrefUtils.getInt(prefs, 'BestStreak_Sleep', 0),
      },
      'LastReadDates': <String, String>{
        'LastReadDate_Waqiah': PrefUtils.getString(prefs, 'LastReadDate_Waqiah', ''),
        'LastReadDate_Mulk': PrefUtils.getString(prefs, 'LastReadDate_Mulk', ''),
        'LastReadDate_Naba': PrefUtils.getString(prefs, 'LastReadDate_Naba', ''),
        'LastReadDate_Sleep': PrefUtils.getString(prefs, 'LastReadDate_Sleep', ''),
      },
    };
  }

  static Map<String, dynamic> _buildUserStreakMap(
    SharedPreferences prefs,
    UserStreak? firstStreak,
    int curDiamonds,
    int curGold,
  ) {
    return {
      'CurrentStreak': firstStreak?.currentStreak ?? 0,
      'LongestStreak': firstStreak?.bestStreak ?? 0,
      'LastActiveDateUnix': DateTime.now().millisecondsSinceEpoch ~/ 1000,
      'TotalActiveDays': firstStreak?.totalDays ?? 0,
      'ShieldCount': firstStreak?.freezeCount ?? 3,
      'UsedShieldCount': 0,
      'KuranPagesReadCounter': 0,
      'OverflowBadgeCount': curGold,
      'DiamondCount': curDiamonds,
      'GoldCount': curGold,
      'UnlockedBirds': PrefUtils.getString(prefs, 'UnlockedBirds', 'yeni_bird.json'),
      'ZikirProtectionCount': firstStreak?.freezeCount ?? 3,
      'KuranProtectionCount': 0,
      'ZikirUsedProtectionCount': 0,
      'KuranUsedProtectionCount': 0,
    };
  }

  static Future<Map<String, dynamic>> _collectPrayerAndStudyData(AppDatabase db) async {
    final kazaPrayers = await db.select(db.kazaPrayers).get();
    final prayerLogs = await db.select(db.prayerAnswerLogs).get();
    final kazaMelts = await db.select(db.kazaMeltLogs).get();
    final plans = await db.select(db.memorizationPlans).get();
    final bookmarks = await db.select(db.juzBookmarks).get();
    final gapDays = await db.select(db.streakGapDays).get();
    final streakHistories = await db.select(db.userStreakHistories).get();

    return {
      'KazaPrayers': kazaPrayers.map((kp) => {
        'PrayerType': kp.prayerType, 'prayerType': kp.prayerType,
        'CompletedCount': kp.completedCount, 'completedCount': kp.completedCount,
        'TargetCount': kp.totalCount, 'TotalCount': kp.totalCount, 'totalCount': kp.totalCount,
      }).toList(),
      'PrayerAnswerLogs': prayerLogs.map((pl) => {
        'Date': pl.dateStr, 'DateStr': pl.dateStr, 'dateStr': pl.dateStr,
        'PrayerName': pl.prayerType, 'PrayerType': pl.prayerType, 'prayerType': pl.prayerType,
        'Answer': pl.isPerformed ? 'Evet' : 'Hayır',
        'IsPerformed': pl.isPerformed, 'isPerformed': pl.isPerformed,
        'Timestamp': DateTime.now().millisecondsSinceEpoch,
      }).toList(),
      'KazaMeltLogs': kazaMelts.map((km) => {
        'Id': km.id, 'Date': km.timestamp.toIso8601String(),
        'Amount': km.meltAmount, 'Type': km.prayerType,
      }).toList(),
      'MemorizationPlans': plans.map((p) => {
        'PageId': p.pageId, 'SurahId': p.surahId ?? 0,
        'ScheduledReviewDateUnix': p.scheduledReviewDate.millisecondsSinceEpoch ~/ 1000,
        'State': p.state, 'TimesReviewed': p.timesReviewed,
      }).toList(),
      'JuzBookmarks': bookmarks.map((b) => {
        'JuzNumber': b.juzNo, 'Page': b.lastPage,
        'CreatedAtUnix': b.updatedAt.millisecondsSinceEpoch ~/ 1000,
      }).toList(),
      'StreakGapDays': gapDays.map((g) => {
        'MissedDateUnix': DateTime.tryParse(g.dateStr) != null
            ? (DateTime.parse(g.dateStr).millisecondsSinceEpoch ~/ 1000) : 0,
        'StreakType': 0, 'RepairStatus': g.isRepaired ? 1 : 0,
        'RepairedAtUnix': null, 'UsedShieldType': null, 'CompletedTaskId': null,
      }).toList(),
      'UserStreakHistories': streakHistories.map((sh) => {
        'ActivityDateUnix': DateTime.tryParse(sh.dateStr) != null
            ? (DateTime.parse(sh.dateStr).millisecondsSinceEpoch ~/ 1000) : 0,
        'StreakType': 0, 'IsCompleted': true,
      }).toList(),
    };
  }
}
