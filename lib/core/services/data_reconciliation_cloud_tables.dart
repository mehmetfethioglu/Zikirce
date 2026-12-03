import 'dart:math';
import 'package:drift/drift.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../database/zikir_seed_data.dart';
import '../utils/pref_utils.dart';
import 'data_reconciliation_backup_helper.dart';
import 'data_reconciliation_local_repair.dart';

/// Uzak bulut JSON verisindeki Zikir, Kaza, Seri ve Rozet tablolarını birleştiren yardımcılar.
abstract final class DataReconciliationCloudTables {
  static Future<void> mergeZikirsAndLogs(
    AppDatabase db,
    SharedPreferences prefs,
    Map<String, dynamic> remoteData,
    String? sessionId,
  ) async {
    await ZikirSeedData.ensureAllDefaultZikirsExist(db);
    final localZikirs = await db.select(db.zikirs).get();
    final zikirMap = {for (final z in localZikirs) z.id: z};
    final byCanonical = {
      for (final z in localZikirs) ZikirSeedData.canonicalZikirKey(z.name): z,
    };

    final remoteZikirs = remoteData['Zikirler'] ?? remoteData['zikirler'];
    if (remoteZikirs is List) {
      await _upsertRemoteZikirs(db, remoteZikirs, zikirMap, byCanonical);
    }

    final remoteLogs = remoteData['ZikirLogs'] ?? remoteData['zikirLogs'];
    if (remoteLogs is List) {
      await _insertMissingRemoteLogs(db, remoteLogs);
    }

    await DataReconciliationLocalRepair.reconcileZikirsAndLogs(
      db,
      prefs,
      sessionId,
    );
  }

  static Future<void> _upsertRemoteZikirs(
    AppDatabase db,
    List<dynamic> remoteZikirs,
    Map<int, Zikir> zikirMap,
    Map<String, Zikir> byCanonical,
  ) async {
    for (final item in remoteZikirs) {
      if (item is! Map<String, dynamic>) continue;
      final zId = tryParseReconcileInt(item['ZikirId'] ?? item['id']);
      final zName = (item['ZikirAdi'] ?? item['name'] ?? 'Zikir').toString();
      final zArabic = item['ArapceMetin'] ?? item['arabic'];
      final zTarget = parseReconcileInt(item['ZikirMiktar'] ?? item['target'], 33);
      final zCount = parseReconcileInt(item['Sayac'] ?? item['currentCount'], 0);
      final zTotal = parseReconcileInt(item['ZikirToplam'] ?? item['totalCount'], 0);
      final zLap = parseReconcileInt(item['MaxSeyir'] ?? item['lap'], 0);
      final zFav = item['IsFavorite'] == true ||
          item['isFavorite'] == true ||
          item['IsFavorite'] == 1;
      final zCat = (item['Kategori'] ?? item['category'] ?? 'Genel').toString();
      final zSound =
          (item['ZikirAciklama'] ?? item['soundEffect'] ?? 'bulbul').toString();
      final unix = tryParseReconcileInt(item['TarihUnix']);
      final createdAt = unix != null
          ? DateTime.fromMillisecondsSinceEpoch(unix * 1000)
          : DateTime.now();
      final lastUnix =
          tryParseReconcileInt(item['SonPratikUnix'] ?? item['lastPracticedUnix']);
      final remoteLast = lastUnix != null
          ? DateTime.fromMillisecondsSinceEpoch(lastUnix * 1000)
          : null;

      final matched = byCanonical[ZikirSeedData.canonicalZikirKey(zName)] ??
          (zId != null ? zikirMap[zId] : null);
      if (matched != null) {
        final localSec = matched.lastPracticed != null
            ? matched.lastPracticed!.millisecondsSinceEpoch ~/ 1000
            : 0;
        final remoteSec = lastUnix ?? 0;
        final remoteNewer = (remoteSec > localSec) ||
            (zTotal > matched.totalCount) ||
            (zTotal == matched.totalCount && zCount > matched.currentCount);
        final delta = (localSec > remoteSec && matched.currentCount > 0)
            ? matched.currentCount
            : 0;
        final effTotal = (localSec > remoteSec && zTotal > matched.totalCount)
            ? (zTotal + delta)
            : max(matched.totalCount, zTotal);
        final effCount = remoteNewer ? (zCount + delta) : matched.currentCount;
        final effLap = remoteNewer
            ? zLap
            : (matched.target > 0 ? (effTotal ~/ matched.target) : matched.lap);
        final effLast = (localSec > remoteSec)
            ? matched.lastPracticed
            : (remoteLast ?? matched.lastPracticed);
        await (db.update(db.zikirs)..where((t) => t.id.equals(matched.id))).write(
          ZikirsCompanion(
            target: Value(max(matched.target, zTarget)),
            currentCount: Value(effCount),
            totalCount: Value(effTotal),
            lap: Value(effLap),
            lastPracticed: effLast != null ? Value(effLast) : const Value.absent(),
            isFavorite: Value(matched.isFavorite || zFav),
            category: matched.category == 'Genel' && zCat != 'Genel'
                ? Value(zCat)
                : const Value.absent(),
          ),
        );
      } else if (zId != null) {
        await db.into(db.zikirs).insert(
              ZikirsCompanion.insert(
                id: Value(zId),
                name: zName,
                arabic: Value(zArabic?.toString()),
                target: Value(zTarget),
                currentCount: Value(zCount),
                totalCount: Value(zTotal),
                lap: Value(zLap),
                category: Value(zCat),
                soundEffect: Value(zSound),
                isFavorite: Value(zFav),
                createdAt: Value(createdAt),
                lastPracticed: Value(remoteLast),
              ),
              mode: InsertMode.insertOrIgnore,
            );
      }
    }
  }

  static Future<void> _insertMissingRemoteLogs(
    AppDatabase db,
    List<dynamic> remoteLogs,
  ) async {
    final localLogs = await db.select(db.zikirLogs).get();
    final localKeys = <String>{
      for (final l in localLogs)
        '${l.zikirId}_${l.count}_${l.dateStr}_${l.timestamp.millisecondsSinceEpoch ~/ 1000}',
    };
    for (final item in remoteLogs) {
      if (item is! Map<String, dynamic>) continue;
      final zId = parseReconcileInt(item['ZikirId'] ?? item['zikirId'], 1);
      final count = parseReconcileInt(item['CekilenMiktar'] ?? item['count'], 0);
      final unix = tryParseReconcileInt(
        item['TarihUnix'] ?? item['timestamp'] ?? item['Timestamp'],
      );
      final dt = unix != null
          ? DateTime.fromMillisecondsSinceEpoch(unix * 1000)
          : DateTime.fromMillisecondsSinceEpoch(0);
      final sec = dt.millisecondsSinceEpoch ~/ 1000;
      final dateStr = (item['dateStr'] ??
              '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}')
          .toString();
      final key = '${zId}_${count}_${dateStr}_$sec';
      if (!localKeys.contains(key) && count > 0) {
        localKeys.add(key);
        await db.into(db.zikirLogs).insert(
              ZikirLogsCompanion.insert(
                zikirId: zId,
                count: count,
                dateStr: dateStr,
                timestamp: Value(dt),
              ),
            );
      }
    }
  }

  static Future<void> mergeKazaAndMelts(
    AppDatabase db,
    Map<String, dynamic> remoteData,
  ) async {
    final remoteKaza = remoteData['KazaPrayers'] ?? remoteData['kazaPrayers'];
    if (remoteKaza is List) {
      final kazaMap = {
        for (final k in await db.select(db.kazaPrayers).get()) k.prayerType: k,
      };
      for (final item in remoteKaza) {
        if (item is! Map<String, dynamic>) continue;
        final pType = (item['PrayerType'] ?? item['prayerType'] ?? '').toString();
        final total = parseReconcileInt(item['TotalCount'] ?? item['totalCount'], 0);
        final comp = parseReconcileInt(item['CompletedCount'] ?? item['completedCount'], 0);
        if (kazaMap.containsKey(pType)) {
          final l = kazaMap[pType]!;
          await (db.update(db.kazaPrayers)..where((t) => t.id.equals(l.id))).write(
            KazaPrayersCompanion(
              totalCount: Value(max(l.totalCount, total)),
              completedCount: Value(max(l.completedCount, comp)),
            ),
          );
        }
      }
    }

    final remoteMelts = remoteData['KazaMeltLogs'] ?? remoteData['kazaMeltLogs'];
    if (remoteMelts is List) {
      final meltKeys = {
        for (final m in await db.select(db.kazaMeltLogs).get())
          '${m.prayerType}_${m.timestamp.millisecondsSinceEpoch ~/ 1000}',
      };
      for (final item in remoteMelts) {
        if (item is! Map<String, dynamic>) continue;
        final pType = (item['PrayerType'] ?? item['prayerType'] ?? '').toString();
        final amount = parseReconcileInt(item['MeltAmount'] ?? item['meltAmount'], 0);
        final unix = tryParseReconcileInt(item['TarihUnix']);
        final dt = unix != null
            ? DateTime.fromMillisecondsSinceEpoch(unix * 1000)
            : DateTime.now();
        final key = '${pType}_${dt.millisecondsSinceEpoch ~/ 1000}';
        if (!meltKeys.contains(key) && amount > 0) {
          meltKeys.add(key);
          await db.into(db.kazaMeltLogs).insert(
                KazaMeltLogsCompanion.insert(
                  prayerType: pType,
                  meltAmount: amount,
                  timestamp: Value(dt),
                ),
              );
        }
      }
    }
  }

  static Future<void> mergeStreaksEconomyAndBadges(
    AppDatabase db,
    SharedPreferences prefs,
    Map<String, dynamic> remoteData,
    dynamic appSettings,
    String? sessionId,
  ) async {
    final userStreakRaw = remoteData['UserStreak'] ?? remoteData['userStreak'];
    final userStreaksList = remoteData['UserStreaks'] ?? remoteData['userStreaks'];
    final rStreak = (userStreakRaw is Map<String, dynamic>)
        ? userStreakRaw
        : (userStreaksList is List && userStreaksList.isNotEmpty
            ? userStreaksList.first as Map<String, dynamic>
            : null);
    if (rStreak != null) {
      final localStreaks = await db.select(db.userStreaks).get();
      if (localStreaks.isNotEmpty) {
        final l = localStreaks.first;
        await (db.update(db.userStreaks)..where((t) => t.id.equals(l.id))).write(
          UserStreaksCompanion(
            currentStreak: Value(max(l.currentStreak, parseReconcileInt(rStreak['CurrentStreak'] ?? rStreak['currentStreak'], 0))),
            bestStreak: Value(max(l.bestStreak, parseReconcileInt(rStreak['BestStreak'] ?? rStreak['bestStreak'] ?? rStreak['LongestStreak'], 0))),
            totalDays: Value(max(l.totalDays, parseReconcileInt(rStreak['TotalDays'] ?? rStreak['totalDays'] ?? rStreak['TotalActiveDays'], 0))),
            freezeCount: Value(max(l.freezeCount, parseReconcileInt(rStreak['ShieldCount'] ?? rStreak['freezeCount'], 3))),
          ),
        );
      }
    }

    final isDefault = sessionId == null || sessionId == 'default_user';
    final sfx = isDefault ? '' : '_$sessionId';
    final curDiamonds = PrefUtils.getIntFromKeys(prefs, ['DiamondCount$sfx', 'DiamondCount'], 0);
    final curGold = PrefUtils.getIntFromKeys(prefs, ['GoldCount$sfx', 'GoldCount'], 0);
    final remoteDiamonds = tryParseReconcileInt(
      rStreak?['DiamondCount'] ??
          (appSettings is Map ? appSettings['DiamondCount'] : null) ??
          (remoteData['Gamification'] is Map ? remoteData['Gamification']['DiamondCount'] : null),
    );
    final remoteGold = tryParseReconcileInt(
      rStreak?['GoldCount'] ??
          rStreak?['OverflowBadgeCount'] ??
          (appSettings is Map ? appSettings['GoldCount'] : null) ??
          (remoteData['Gamification'] is Map ? remoteData['Gamification']['GoldCount'] : null),
    );
    final finalDiamonds = max(curDiamonds, remoteDiamonds ?? 0);
    final finalGold = max(curGold, remoteGold ?? 0);
    if (finalDiamonds > 0) {
      await prefs.setInt('DiamondCount$sfx', finalDiamonds);
      if (isDefault) await prefs.setInt('DiamondCount', finalDiamonds);
    }
    if (finalGold > 0) {
      await prefs.setInt('GoldCount$sfx', finalGold);
      if (isDefault) await prefs.setInt('GoldCount', finalGold);
      final localStreaks = await db.select(db.userStreaks).get();
      if (localStreaks.isNotEmpty) {
        await (db.update(db.userStreaks)..where((t) => t.id.equals(localStreaks.first.id)))
            .write(UserStreaksCompanion(xp: Value(finalGold)));
      }
    }

    final remoteBadges = remoteData['UnlockedBadges'] ?? remoteData['unlockedBadges'];
    if (remoteBadges is List) {
      final badgeKeys = {for (final b in await db.select(db.unlockedBadges).get()) b.badgeId};
      for (final item in remoteBadges) {
        if (item is! Map<String, dynamic>) continue;
        final bId = (item['BadgeId'] ?? item['badgeId'] ?? '').toString();
        final cat = (item['Category'] ?? item['category'] ?? 'General').toString();
        final unix = tryParseReconcileInt(item['TarihUnix']);
        final dt = unix != null ? DateTime.fromMillisecondsSinceEpoch(unix * 1000) : DateTime.now();
        if (bId.isNotEmpty && !badgeKeys.contains(bId)) {
          badgeKeys.add(bId);
          await db.into(db.unlockedBadges).insert(
                UnlockedBadgesCompanion.insert(badgeId: bId, category: Value(cat), unlockedAt: Value(dt)),
                mode: InsertMode.insertOrIgnore,
              );
        }
      }
    }
  }
}
