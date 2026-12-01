import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../services/data_reconciliation_service.dart';
import '../services/widget_sync_service.dart';
import '../utils/pref_utils.dart';
import 'backup_settings_restorer.dart';

/// Restores serialized backup maps into Drift tables and reconciles aggregates.
class BackupDataRestorer {
  BackupDataRestorer._();

  static Future<int> restoreFromDataMap(
    Map<String, dynamic> data,
    AppDatabase db,
  ) async {
    int totalRestored = 0;
    final prefs = await SharedPreferences.getInstance();

    await db.transaction(() async {
      totalRestored += await _restoreZikirs(data, db);
      totalRestored += await _restoreZikirLogs(data, db);
      totalRestored += await _restoreUserProfile(data, db, prefs);
      totalRestored += await _restoreUserStreak(data, db, prefs);
      totalRestored += await _restoreHatimsAndCuz(data, db);
      totalRestored += await _restoreKazaAndPrayerLogs(data, db);
      totalRestored += await _restorePlansAndBookmarks(data, db);

      final settings = (data['AppSettings'] ?? data['settings']) as Map<String, dynamic>?;
      if (settings != null) {
        await BackupSettingsRestorer.restore(settings, db, prefs);
      }
    });

    final allZikirs = await db.select(db.zikirs).get();
    final allLogs = await db.select(db.zikirLogs).get();
    final zikirsTotal = allZikirs.fold<int>(0, (sum, z) => sum + z.totalCount);
    final logsTotal = allLogs.fold<int>(0, (sum, l) => sum + l.count);
    final curTotal = PrefUtils.getInt(prefs, 'TotalZikir', 0);
    await prefs.setInt('TotalZikir', max(max(zikirsTotal, logsTotal), curTotal));

    await DataReconciliationService.reconcileAll(db);
    await WidgetSyncService.syncAll(db);
    return totalRestored;
  }

  static Future<int> _restoreZikirs(Map<String, dynamic> data, AppDatabase db) async {
    final list = (data['Zikirler'] ?? data['zikirs']) as List<dynamic>?;
    if (list == null || list.isEmpty) return 0;
    await db.delete(db.zikirs).go();
    int count = 0;
    for (final item in list) {
      if (item is Map<String, dynamic>) {
        await db.into(db.zikirs).insert(
          ZikirsCompanion.insert(
            name: (item['ZikirAdi'] ?? item['name'] ?? 'Zikir').toString(),
            arabic: Value((item['ArapceMetin'] ?? item['arabic'])?.toString()),
            target: Value(BackupParseHelper.parseInt(item['ZikirMiktar'] ?? item['target'], 33)),
            currentCount: Value(BackupParseHelper.parseInt(item['Sayac'] ?? item['currentCount'], 0)),
            totalCount: Value(BackupParseHelper.parseInt(item['ZikirToplam'] ?? item['totalCount'], 0)),
            lap: Value(BackupParseHelper.parseInt(item['MaxSeyir'] ?? item['lap'], 0)),
            isFavorite: Value(BackupParseHelper.parseBool(item['IsFavorite'] ?? item['isFavorite'], false)),
            category: Value((item['Kategori'] ?? item['category'] ?? 'Genel').toString()),
          ),
        );
        count++;
      }
    }
    return count;
  }

  static Future<int> _restoreZikirLogs(Map<String, dynamic> data, AppDatabase db) async {
    final logsList = (data['ZikirLogs'] ?? data['zikir_logs']) as List<dynamic>?;
    if (logsList == null || logsList.isEmpty) return 0;
    await db.delete(db.zikirLogs).go();
    int count = 0;
    for (final item in logsList) {
      if (item is Map<String, dynamic>) {
        final unix = BackupParseHelper.tryParseInt(item['TarihUnix'] ?? item['timestamp']);
        final dt = unix != null
            ? DateTime.fromMillisecondsSinceEpoch(unix > 100000000000 ? unix : unix * 1000)
            : DateTime.now();
        final dateStr = '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

        await db.into(db.zikirLogs).insert(
          ZikirLogsCompanion.insert(
            zikirId: BackupParseHelper.parseInt(item['ZikirId'] ?? item['zikirId'], 1),
            count: BackupParseHelper.parseInt(item['CekilenMiktar'] ?? item['count'], 1),
            dateStr: dateStr,
            timestamp: Value(dt),
          ),
        );
        count++;
      }
    }
    return count;
  }

  static Future<int> _restoreUserProfile(
    Map<String, dynamic> data,
    AppDatabase db,
    SharedPreferences prefs,
  ) async {
    final userProfile = (data['UserProfile'] ?? data['user_profile']) as Map<String, dynamic>?;
    if (userProfile == null) return 0;

    final displayName = (userProfile['DisplayName'] ?? userProfile['userName'] ?? 'Zâkir').toString();
    var avatarPath = (userProfile['AvatarPath'] ?? userProfile['avatar'] ?? '').toString();
    final avatarBase64 = userProfile['AvatarBase64']?.toString() ?? '';

    if (avatarBase64.isNotEmpty) {
      try {
        final appDocDir = await getApplicationDocumentsDirectory();
        final newAvatarFile = File('${appDocDir.path}/profile_${DateTime.now().millisecondsSinceEpoch}.jpg');
        await newAvatarFile.writeAsBytes(base64Decode(avatarBase64));
        avatarPath = newAvatarFile.path;
      } catch (e) {
        debugPrint('[backup_data_restorer.dart] suppressed error: $e');
      }
    }

    final totalZikirVal = BackupParseHelper.parseInt(userProfile['TotalZikir'] ?? userProfile['totalZikir'], 0);
    if (totalZikirVal > 0) await prefs.setInt('TotalZikir', totalZikirVal);
    await prefs.setString('user_display_name', displayName);
    await prefs.setString('UserDisplayName', displayName);
    if (avatarPath.isNotEmpty) await prefs.setString('UserProfileImage', avatarPath);

    await db.delete(db.userProfiles).go();
    await db.into(db.userProfiles).insert(
      UserProfilesCompanion.insert(
        userName: Value(displayName),
        avatar: Value(avatarPath),
      ),
    );
    return 1;
  }

  static Future<int> _restoreUserStreak(
    Map<String, dynamic> data,
    AppDatabase db,
    SharedPreferences prefs,
  ) async {
    final streakMap = (data['UserStreak'] ?? data['streak'] ?? data['user_streak']) as Map<String, dynamic>?;
    if (streakMap == null) return 0;

    final currentStreak = BackupParseHelper.parseInt(streakMap['CurrentStreak'] ?? streakMap['currentStreak'], 0);
    final longestStreak = BackupParseHelper.parseInt(streakMap['LongestStreak'] ?? streakMap['bestStreak'], 0);
    final totalDays = BackupParseHelper.parseInt(streakMap['TotalActiveDays'] ?? streakMap['totalDays'], 0);
    final shields = BackupParseHelper.parseInt(streakMap['ShieldCount'] ?? streakMap['freezeCount'] ?? streakMap['ZikirProtectionCount'], 2);
    final overflowCoins = BackupParseHelper.parseInt(streakMap['OverflowBadgeCount'] ?? streakMap['xp'], 0);
    final unlockedBirds = streakMap['UnlockedBirds']?.toString() ?? '';

    final remoteDiamonds = int.tryParse(
      streakMap['DiamondCount']?.toString() ??
      (data['AppSettings'] is Map ? data['AppSettings']['DiamondCount']?.toString() : null) ??
      (data['Gamification'] is Map ? data['Gamification']['DiamondCount']?.toString() : null) ??
      '',
    );
    final remoteGold = int.tryParse(
      streakMap['GoldCount']?.toString() ??
      streakMap['OverflowBadgeCount']?.toString() ??
      (data['AppSettings'] is Map ? data['AppSettings']['GoldCount']?.toString() : null) ??
      (data['Gamification'] is Map ? data['Gamification']['GoldCount']?.toString() : null) ??
      '',
    );

    final finalDiamonds = max(PrefUtils.getInt(prefs, 'DiamondCount', 0), remoteDiamonds ?? 0);
    final finalGold = max(PrefUtils.getInt(prefs, 'GoldCount', 0), remoteGold ?? overflowCoins);

    await db.delete(db.userStreaks).go();
    await db.into(db.userStreaks).insert(
      UserStreaksCompanion.insert(
        currentStreak: Value(currentStreak),
        bestStreak: Value(longestStreak),
        totalDays: Value(totalDays),
        freezeCount: Value(shields),
        xp: Value(finalGold),
      ),
    );

    if (finalDiamonds > 0) await prefs.setInt('DiamondCount', finalDiamonds);
    if (finalGold > 0) await prefs.setInt('GoldCount', finalGold);
    if (unlockedBirds.isNotEmpty) await prefs.setString('UnlockedBirds', unlockedBirds);
    return 1;
  }

  static Future<int> _restoreHatimsAndCuz(Map<String, dynamic> data, AppDatabase db) async {
    int count = 0;
    final hatimlerList = (data['Hatimler'] ?? data['hatims']) as List<dynamic>?;
    if (hatimlerList != null && hatimlerList.isNotEmpty) {
      await db.delete(db.hatims).go();
      for (final item in hatimlerList) {
        if (item is Map<String, dynamic>) {
          await db.into(db.hatims).insert(
            HatimsCompanion.insert(
              id: (item['HatimId'] ?? item['id'] ?? '1').toString(),
              title: (item['HatimAdi'] ?? item['title'] ?? 'Hatim').toString(),
              completedPages: Value(BackupParseHelper.parseInt(item['CurrentPage'] ?? item['completedPages'], 0)),
              isCompleted: Value(BackupParseHelper.parseBool(item['IsCompleted'] ?? item['isCompleted'], false)),
              isGroup: Value(BackupParseHelper.parseInt(item['Type'] ?? (item['isGroup'] == true ? 1 : 0), 0) == 1),
            ),
          );
          count++;
        }
      }
    }

    final cuzList = (data['HatimCuzProgressList'] ?? data['cuz_progress']) as List<dynamic>?;
    if (cuzList != null && cuzList.isNotEmpty) {
      await db.delete(db.hatimCuzProgresses).go();
      for (final item in cuzList) {
        if (item is Map<String, dynamic>) {
          final status = BackupParseHelper.parseInt(item['Status'], 0);
          await db.into(db.hatimCuzProgresses).insert(
            HatimCuzProgressesCompanion.insert(
              hatimId: (item['HatimId'] ?? '1').toString(),
              juzNo: BackupParseHelper.parseInt(item['CuzNumber'] ?? item['juzNo'], 1),
              isCompleted: Value(status == 2 || BackupParseHelper.parseBool(item['isCompleted'], false)),
              readerName: Value(item['OwnerName']?.toString()),
            ),
          );
          count++;
        }
      }
    }
    return count;
  }

  static Future<int> _restoreKazaAndPrayerLogs(Map<String, dynamic> data, AppDatabase db) async {
    int count = 0;
    final kazaList = (data['KazaPrayers'] ?? data['kaza']) as List<dynamic>?;
    if (kazaList != null && kazaList.isNotEmpty) {
      await db.delete(db.kazaPrayers).go();
      for (final item in kazaList) {
        if (item is Map<String, dynamic>) {
          await db.into(db.kazaPrayers).insert(
            KazaPrayersCompanion.insert(
              prayerType: (item['PrayerName'] ?? item['PrayerType'] ?? item['prayerType'] ?? 'Sabah').toString(),
              totalCount: Value(BackupParseHelper.parseInt(item['Count'] ?? item['TargetCount'] ?? item['targetCount'] ?? item['TotalCount'] ?? item['totalCount'], 0)),
              completedCount: Value(BackupParseHelper.parseInt(item['CompletedCount'] ?? item['completedCount'], 0)),
            ),
          );
          count++;
        }
      }
    }

    final prayerLogsList = (data['PrayerAnswerLogs'] ?? data['prayer_logs']) as List<dynamic>?;
    if (prayerLogsList != null && prayerLogsList.isNotEmpty) {
      await db.delete(db.prayerAnswerLogs).go();
      for (final item in prayerLogsList) {
        if (item is Map<String, dynamic>) {
          final dateStr = (item['Date'] ?? item['dateStr'] ?? '').toString();
          final prayerName = (item['PrayerName'] ?? item['prayerType'] ?? '').toString();
          final answer = item['Answer']?.toString() ?? '';
          final isPerformed = answer == 'Evet' || answer == 'Kıldım' || BackupParseHelper.parseBool(item['isPerformed'], false);
          if (dateStr.isNotEmpty && prayerName.isNotEmpty) {
            await db.into(db.prayerAnswerLogs).insert(
              PrayerAnswerLogsCompanion.insert(prayerType: prayerName, dateStr: dateStr, isPerformed: isPerformed),
            );
            count++;
          }
        }
      }
    }
    return count;
  }

  static Future<int> _restorePlansAndBookmarks(Map<String, dynamic> data, AppDatabase db) async {
    int count = 0;
    final plansList = (data['MemorizationPlans'] ?? data['memorization_plans']) as List<dynamic>?;
    if (plansList != null && plansList.isNotEmpty) {
      await db.delete(db.memorizationPlans).go();
      for (final item in plansList) {
        if (item is Map<String, dynamic>) {
          final unix = BackupParseHelper.tryParseInt(item['ScheduledReviewDateUnix'] ?? item['scheduledReviewDate']);
          final dt = unix != null
              ? DateTime.fromMillisecondsSinceEpoch(unix > 100000000000 ? unix : unix * 1000)
              : DateTime.now();
          await db.into(db.memorizationPlans).insertOnConflictUpdate(
            MemorizationPlansCompanion.insert(
              pageId: Value(BackupParseHelper.parseInt(item['PageId'] ?? item['pageId'], 1)),
              surahId: Value(BackupParseHelper.tryParseInt(item['SurahId'] ?? item['surahId'])),
              scheduledReviewDate: dt,
              state: Value(BackupParseHelper.parseInt(item['State'] ?? item['state'], 0)),
              timesReviewed: Value(BackupParseHelper.parseInt(item['TimesReviewed'] ?? item['timesReviewed'], 0)),
            ),
          );
          count++;
        }
      }
    }

    final bookmarksList = data['JuzBookmarks'] as List<dynamic>?;
    if (bookmarksList != null && bookmarksList.isNotEmpty) {
      await db.delete(db.juzBookmarks).go();
      for (final item in bookmarksList) {
        if (item is Map<String, dynamic>) {
          await db.into(db.juzBookmarks).insertOnConflictUpdate(
            JuzBookmarksCompanion.insert(
              juzNo: Value(BackupParseHelper.parseInt(item['JuzNumber'], 1)),
              lastPage: Value(BackupParseHelper.parseInt(item['Page'], 1)),
            ),
          );
          count++;
        }
      }
    }
    return count;
  }
}
