import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/gamification/services/badge_service.dart';
import '../database/app_database.dart';
import '../database/zikir_seed_data.dart';
import 'data_reconciliation_backup_helper.dart';

/// Açılışta ve yedek sonrası yerel SQLite + SharedPreferences tutarlılığını onaran rutinler.
abstract final class DataReconciliationLocalRepair {
  static Future<void> reconcileZikirsAndLogs(
    AppDatabase db,
    SharedPreferences prefs,
    String? sessionId,
  ) async {
    try {
      await ZikirSeedData.ensureAllDefaultZikirsExist(db);
      final allZikirs = await db.select(db.zikirs).get();
      final logSums = await db.customSelect(
        'SELECT zikir_id, COALESCE(SUM(count), 0) as total_count FROM zikir_logs GROUP BY zikir_id',
        readsFrom: {db.zikirLogs},
      ).get();
      if (logSums.isEmpty && allZikirs.isEmpty) return;

      final zikirMap = {for (final z in allZikirs) z.id: z};
      final logsGrouped = <int, int>{};
      var grandLogsSum = 0;
      for (final row in logSums) {
        final zId = row.read<int>('zikir_id');
        final count = row.read<int>('total_count');
        logsGrouped[zId] = count;
        grandLogsSum += count;
      }

      await db.transaction(
        () => _applyZikirLogReconcile(db, zikirMap, logsGrouped),
      );

      final isDefault = sessionId == null || sessionId == 'default_user';
      final totalKey = isDefault ? 'TotalZikir' : 'TotalZikir_$sessionId';
      final newTotal = max(prefs.getInt(totalKey) ?? 0, grandLogsSum);
      if (newTotal > 0) {
        await prefs.setInt(totalKey, newTotal);
        if (isDefault) await prefs.setInt('TotalZikirCount', newTotal);
      }
    } catch (e) {
      debugPrint('[DataReconciliationService] _reconcileZikirsAndLogs error: $e');
    }
  }

  static Future<void> _applyZikirLogReconcile(
    AppDatabase db,
    Map<int, Zikir> zikirMap,
    Map<int, int> logsGrouped,
  ) async {
    for (final entry in logsGrouped.entries) {
      final zId = entry.key;
      final totalFromLogs = entry.value;
      if (!zikirMap.containsKey(zId)) {
        final seedMatch = (zId > 0 && zId <= ZikirSeedData.defaultZikirs.length)
            ? ZikirSeedData.defaultZikirs[zId - 1]
            : null;
        final name = seedMatch?.name ?? 'Zikir #$zId';
        final arabic = seedMatch?.arabic ?? '';
        final target = seedMatch?.target ?? 33;
        final category = seedMatch?.category ?? 'Genel';
        await db.into(db.zikirs).insert(
              ZikirsCompanion.insert(
                id: Value(zId),
                name: name,
                arabic: Value(arabic.isNotEmpty ? arabic : null),
                target: Value(target),
                currentCount: const Value(0),
                totalCount: Value(totalFromLogs),
                lap: Value(target > 0 ? (totalFromLogs ~/ target) : 0),
                category: Value(category),
                isFavorite: const Value(true),
              ),
              mode: InsertMode.insertOrReplace,
            );
      } else {
        final z = zikirMap[zId]!;
        final effectiveTotal = max(z.totalCount, totalFromLogs);
        if (effectiveTotal != z.totalCount) {
          await (db.update(db.zikirs)..where((t) => t.id.equals(z.id))).write(
            ZikirsCompanion(
              totalCount: Value(effectiveTotal),
              lap: Value(z.target > 0 ? (effectiveTotal ~/ z.target) : z.lap),
            ),
          );
        }
      }
    }
  }

  static Future<void> reconcileKazaPrayers(AppDatabase db) async {
    try {
      const requiredTypes = [
        'Sabah', 'Öğle', 'İkindi', 'Akşam', 'Yatsı', 'Vitir', 'Oruç',
      ];
      final existing = await db.select(db.kazaPrayers).get();
      final existingMap = {for (final k in existing) k.prayerType: k};
      await db.transaction(() async {
        for (final pType in requiredTypes) {
          if (!existingMap.containsKey(pType)) {
            await db.into(db.kazaPrayers).insert(
                  KazaPrayersCompanion.insert(
                    prayerType: pType,
                    totalCount: const Value(0),
                    completedCount: const Value(0),
                  ),
                );
          }
        }
      });

      final updated = await db.select(db.kazaPrayers).get();
      if (updated.every((k) => k.totalCount == 0)) {
        await _recoverZeroKazaDebtsFromBackup(db);
      }
    } catch (e) {
      debugPrint('[DataReconciliationService] _reconcileKazaPrayers error: $e');
    }
  }

  static Future<void> _recoverZeroKazaDebtsFromBackup(AppDatabase db) async {
    debugPrint('[DataReconciliationService] Kaza borçları 0 görünüyor. Yedekten kurtarma deneniyor...');
    final backupData = await findLatestBackupJsonOnDevice();
    if (backupData == null || backupData['KazaPrayers'] is! List) return;

    var recoveredCount = 0;
    for (final item in backupData['KazaPrayers'] as List) {
      if (item is! Map<String, dynamic>) continue;
      final pType = item['PrayerName']?.toString() ??
          item['PrayerType']?.toString() ??
          item['prayerType']?.toString();
      final count = parseReconcileInt(
        item['Count'] ??
            item['TargetCount'] ??
            item['targetCount'] ??
            item['TotalCount'] ??
            item['totalCount'],
        0,
      );
      final comp =
          parseReconcileInt(item['CompletedCount'] ?? item['completedCount'], 0);
      if (pType != null && pType.isNotEmpty && count > 0) {
        await (db.update(db.kazaPrayers)..where((t) => t.prayerType.equals(pType)))
            .write(
          KazaPrayersCompanion(
            totalCount: Value(count),
            completedCount: Value(comp),
          ),
        );
        recoveredCount++;
      }
    }
    debugPrint('[DataReconciliationService] ✅ Kaza borçları yedekten kurtarıldı ($recoveredCount vakit güncellendi).');

    final existingMelts = await db.select(db.kazaMeltLogs).get();
    if (existingMelts.isEmpty && backupData['KazaMeltLogs'] is List) {
      for (final item in backupData['KazaMeltLogs'] as List) {
        if (item is! Map<String, dynamic>) continue;
        final mId = tryParseReconcileInt(item['Id'] ?? item['id']);
        final pType = item['PrayerName']?.toString() ??
            item['PrayerType']?.toString() ??
            item['prayerType']?.toString() ??
            'Sabah';
        final amount = parseReconcileInt(
          item['Count'] ?? item['MeltAmount'] ?? item['meltAmount'],
          1,
        );
        final unix = tryParseReconcileInt(item['Timestamp']);
        final dt = unix != null
            ? DateTime.fromMillisecondsSinceEpoch(unix)
            : DateTime.now();
        await db.into(db.kazaMeltLogs).insert(
              KazaMeltLogsCompanion(
                id: mId != null ? Value(mId) : const Value.absent(),
                prayerType: Value(pType),
                meltAmount: Value(amount),
                timestamp: Value(dt),
              ),
              mode: InsertMode.insertOrReplace,
            );
      }
    }
  }

  static Future<void> reconcileBadges(
    AppDatabase db,
    SharedPreferences prefs,
    String? sessionId,
  ) async {
    try {
      final badges = await BadgeService(db).getBadges();
      final unlockedIds =
          badges.where((b) => b.isUnlocked).map((b) => b.id).toList();
      if (unlockedIds.isNotEmpty) {
        final isDefault = sessionId == null || sessionId == 'default_user';
        final key =
            isDefault ? 'UnlockedBadgeIds' : 'UnlockedBadgeIds_$sessionId';
        await prefs.setStringList(key, unlockedIds);
        if (isDefault) await prefs.setStringList('UnlockedBadgeIds', unlockedIds);
      }
    } catch (e) {
      debugPrint('[DataReconciliationService] _reconcileBadges error: $e');
    }
  }

  static Future<void> reconcileQuranDailyPages(
    AppDatabase db,
    SharedPreferences prefs,
    String? sessionId,
  ) async {
    try {
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final isDefault = sessionId == null || sessionId == 'default_user';
      final todayKey = isDefault
          ? 'TodayReadPages_$todayStr'
          : 'TodayReadPages_${todayStr}_$sessionId';
      final totalKey =
          isDefault ? 'TotalReadQuranPages' : 'TotalReadQuranPages_$sessionId';

      final hatims = await db.select(db.hatims).get();
      var hatimMaxPage = 0;
      var todayHatimPages = 0;
      for (final h in hatims) {
        if (h.completedPages > hatimMaxPage) hatimMaxPage = h.completedPages;
        todayHatimPages += prefs.getInt('HatimTodayPages_${h.id}_$todayStr') ?? 0;
      }

      final backupInfo = await _readBackupQuranPages(now, hatimMaxPage);
      hatimMaxPage = backupInfo.hatimMaxPage;
      var curToday =
          prefs.getInt(todayKey) ?? prefs.getInt('TodayReadPages_$todayStr') ?? 0;
      if (todayHatimPages > 0 && curToday < todayHatimPages) {
        curToday = todayHatimPages;
      }
      if (hatims.length == 1 && todayHatimPages == 0 && curToday > 0) {
        await prefs.setInt(
          'HatimTodayPages_${hatims.first.id}_$todayStr',
          curToday,
        );
        todayHatimPages = curToday;
      }
      if (curToday == todayHatimPages + 5 ||
          (todayHatimPages == 0 && curToday == 5)) {
        curToday = todayHatimPages;
      }
      if (backupInfo.backupTodayPages > curToday) {
        curToday = backupInfo.backupTodayPages;
      }

      await prefs.setInt(todayKey, curToday);
      if (!isDefault) await prefs.setInt('TodayReadPages_$todayStr', curToday);
      await prefs.remove('TodayReadPages');
      await prefs.remove('today_read_pages');
      if (curToday > 0) {
        await prefs.setString('LastReadDate', todayStr);
        await prefs.setString('last_read_date', todayStr);
      }

      final curTotal = prefs.getInt(totalKey) ?? 0;
      final effectiveTotal = max(max(curTotal, backupInfo.backupTotalPages), hatimMaxPage);
      if (effectiveTotal > curTotal) {
        await prefs.setInt(totalKey, effectiveTotal);
        if (isDefault) {
          await prefs.setInt('TotalReadPages_All', effectiveTotal);
          await prefs.setInt('total_read_pages', effectiveTotal);
          await prefs.setInt('TotalReadPages', effectiveTotal);
        }
      }
    } catch (e) {
      debugPrint('[DataReconciliationService] _reconcileQuranDailyPages error: $e');
    }
  }

  static Future<({int backupTotalPages, int backupTodayPages, int hatimMaxPage})>
      _readBackupQuranPages(DateTime now, int initialMaxPage) async {
    var hatimMaxPage = initialMaxPage;
    var backupTotalPages = 0;
    var backupTodayPages = 0;
    final backupData = await findLatestBackupJsonOnDevice();
    if (backupData != null) {
      var fromToday = false;
      if (backupData['BackupDate'] is String) {
        final bDate = DateTime.tryParse(backupData['BackupDate'] as String);
        fromToday = bDate != null &&
            bDate.year == now.year &&
            bDate.month == now.month &&
            bDate.day == now.day;
      }
      if (backupData['AppSettings'] is Map) {
        final s = backupData['AppSettings'] as Map;
        backupTotalPages =
            parseReconcileInt(s['TotalReadPages'] ?? s['total_read_pages'], 0);
        if (fromToday) {
          backupTodayPages =
              parseReconcileInt(s['TodayReadPages'] ?? s['today_read_pages'], 0);
        }
      }
      if (backupData['JuzBookmarks'] is List) {
        for (final b in backupData['JuzBookmarks'] as List) {
          if (b is Map<String, dynamic>) {
            final page = parseReconcileInt(b['Page'] ?? b['page'], 0);
            if (page > hatimMaxPage) hatimMaxPage = page;
          }
        }
      }
    }
    return (
      backupTotalPages: backupTotalPages,
      backupTodayPages: backupTodayPages,
      hatimMaxPage: hatimMaxPage,
    );
  }
}
