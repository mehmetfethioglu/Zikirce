import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../services/daily_streak_service.dart';
import 'gamification_refresh_triggers.dart';

/// Currency balances and streak gap repair operations for [GamificationNotifier].
mixin GamificationStreakRepairMixin on StateNotifier<void> {
  Ref get ref;

  String sKey(String base) {
    final activeSession = ref.read(activeSessionProvider);
    return activeSession.id != UserSession.defaultSessionId
        ? '${base}_${activeSession.id}'
        : base;
  }

  bool get isDefaultSession =>
      ref.read(activeSessionProvider).id == UserSession.defaultSessionId;

  /// Converts Gold to Diamonds (5 Gold = 1 Diamond)
  Future<bool> convertGoldToDiamonds(int goldToSpend) async {
    if (goldToSpend < 5) return false;
    final diamondsToGet = goldToSpend ~/ 5;
    final exactGoldCost = diamondsToGet * 5;

    final db = ref.read(databaseProvider);
    final prefs = await SharedPreferences.getInstance();
    final curGold = prefs.getInt(sKey('GoldCount')) ?? (prefs.getInt('GoldCount') ?? 0);
    final curDiamonds =
        prefs.getInt(sKey('DiamondCount')) ?? (prefs.getInt('DiamondCount') ?? 0);
    if (curGold < exactGoldCost) return false;

    final newGold = curGold - exactGoldCost;
    final newDiamonds = curDiamonds + diamondsToGet;
    await _persistBalances(db, prefs, gold: newGold, diamonds: newDiamonds);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
    return true;
  }

  /// Buys Streak Shields using Diamonds (5 Diamonds = 1 Shield)
  Future<bool> buyShieldWithDiamonds(int shieldCount) async {
    if (shieldCount <= 0) return false;
    final diamondCost = shieldCount * 5;

    final db = ref.read(databaseProvider);
    final prefs = await SharedPreferences.getInstance();
    final curDiamonds =
        prefs.getInt(sKey('DiamondCount')) ?? (prefs.getInt('DiamondCount') ?? 0);
    if (curDiamonds < diamondCost) return false;

    final newDiamonds = curDiamonds - diamondCost;
    await _persistBalances(db, prefs, diamonds: newDiamonds);

    final streak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
    if (streak != null) {
      await (db.update(db.userStreaks)..where((t) => t.id.equals(streak.id))).write(
        UserStreaksCompanion(freezeCount: Value(streak.freezeCount + shieldCount)),
      );
    }

    ref.read(badgeRefreshTriggerProvider.notifier).state++;
    return true;
  }

  Future<StreakRepairResult> repairNextGapDay() async {
    final db = ref.read(databaseProvider);
    final result = await DailyStreakService.repairNextGapDay(db);
    if (result.success) ref.read(badgeRefreshTriggerProvider.notifier).state++;
    return result;
  }

  Future<StreakRepairResult> repairGapDaysBatch(int countToRepair) async {
    final db = ref.read(databaseProvider);
    final result =
        await DailyStreakService.repairGapDaysBatch(db, countToRepair: countToRepair);
    if (result.success) ref.read(badgeRefreshTriggerProvider.notifier).state++;
    return result;
  }

  /// Flexibly repairs up to [countToRepair] gap days using available shields,
  /// and optionally auto-converting diamonds (5 💎 = 1 🛡️) and gold (25 🪙 = 1 🛡️).
  Future<StreakRepairResult> repairGapDaysFlexible({
    required int countToRepair,
    bool useDiamonds = true,
    bool useGold = true,
  }) async {
    final db = ref.read(databaseProvider);
    final prefs = await SharedPreferences.getInstance();
    final streak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
    int totalAvailableShields = streak?.freezeCount ?? 0;

    if (totalAvailableShields < countToRepair) {
      totalAvailableShields += await _acquireExtraShields(
        db: db,
        prefs: prefs,
        streak: streak,
        neededShields: countToRepair - totalAvailableShields,
        useDiamonds: useDiamonds,
        useGold: useGold,
      );
    }

    final actualToRepair = min(countToRepair, totalAvailableShields);
    if (actualToRepair <= 0) {
      return const StreakRepairResult(
        success: false,
        message: 'Yetersiz kalkan, elmas veya altın!',
      );
    }

    final result =
        await DailyStreakService.repairGapDaysBatch(db, countToRepair: actualToRepair);
    if (result.success) ref.read(badgeRefreshTriggerProvider.notifier).state++;
    return result;
  }

  Future<int> _acquireExtraShields({
    required AppDatabase db,
    required SharedPreferences prefs,
    required UserStreak? streak,
    required int neededShields,
    required bool useDiamonds,
    required bool useGold,
  }) async {
    int curDiamonds =
        prefs.getInt(sKey('DiamondCount')) ?? (prefs.getInt('DiamondCount') ?? 0);
    int curGold = prefs.getInt(sKey('GoldCount')) ?? (prefs.getInt('GoldCount') ?? 0);

    final neededDiamonds = neededShields * 5;
    if (useGold && curDiamonds < neededDiamonds && curGold >= 5) {
      final goldToSpend = min(curGold, (neededDiamonds - curDiamonds) * 5);
      final diamondsFromGold = goldToSpend ~/ 5;
      final exactGoldCost = diamondsFromGold * 5;
      if (exactGoldCost > 0) {
        curGold -= exactGoldCost;
        curDiamonds += diamondsFromGold;
        await _persistBalances(db, prefs, gold: curGold, diamonds: curDiamonds);
      }
    }

    if (!useDiamonds || curDiamonds < 5) return 0;
    final shieldsCanBuy = min(neededShields, curDiamonds ~/ 5);
    if (shieldsCanBuy <= 0) return 0;

    curDiamonds -= shieldsCanBuy * 5;
    await _persistBalances(db, prefs, diamonds: curDiamonds);
    if (streak != null) {
      await (db.update(db.userStreaks)..where((t) => t.id.equals(streak.id))).write(
        UserStreaksCompanion(freezeCount: Value(streak.freezeCount + shieldsCanBuy)),
      );
    }
    return shieldsCanBuy;
  }

  Future<bool> useStreakShield() async {
    final db = ref.read(databaseProvider);
    final streak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
    if (streak != null && streak.freezeCount > 0) {
      await (db.update(db.userStreaks)..where((t) => t.id.equals(streak.id))).write(
        UserStreaksCompanion(
          freezeCount: Value(streak.freezeCount - 1),
          lastFreezeDate: Value(DateTime.now().toIso8601String().split('T').first),
        ),
      );
      ref.read(badgeRefreshTriggerProvider.notifier).state++;
      return true;
    }
    return false;
  }

  Future<void> addDiamonds(int amount) async {
    final prefs = await SharedPreferences.getInstance();
    final cur = prefs.getInt(sKey('DiamondCount')) ?? (prefs.getInt('DiamondCount') ?? 0);
    final newCount = cur + amount;
    await prefs.setInt(sKey('DiamondCount'), newCount);
    if (isDefaultSession) await prefs.setInt('DiamondCount', newCount);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<void> addGold(int amount) async {
    final db = ref.read(databaseProvider);
    final prefs = await SharedPreferences.getInstance();
    final streak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
    final cur = prefs.getInt(sKey('GoldCount')) ?? (prefs.getInt('GoldCount') ?? 0);
    final newCount = max(cur, streak?.xp ?? 0) + amount;
    await _persistBalances(db, prefs, gold: newCount);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<bool> spendGold(int amount) async {
    if (amount <= 0) return true;
    final db = ref.read(databaseProvider);
    final prefs = await SharedPreferences.getInstance();
    final streak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
    final prefGold = prefs.getInt(sKey('GoldCount')) ??
        (isDefaultSession ? (prefs.getInt('GoldCount') ?? 0) : 0);
    final effectiveGold = max(prefGold, streak?.xp ?? 0);
    if (effectiveGold < amount) return false;

    await _persistBalances(db, prefs, gold: effectiveGold - amount);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
    return true;
  }

  Future<bool> spendDiamonds(int amount) async {
    if (amount <= 0) return true;
    final prefs = await SharedPreferences.getInstance();
    final curDiamonds = prefs.getInt(sKey('DiamondCount')) ??
        (isDefaultSession ? (prefs.getInt('DiamondCount') ?? 0) : 0);
    if (curDiamonds < amount) return false;

    final newDiamonds = curDiamonds - amount;
    await prefs.setInt(sKey('DiamondCount'), newDiamonds);
    if (isDefaultSession) await prefs.setInt('DiamondCount', newDiamonds);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
    return true;
  }

  Future<void> _persistBalances(
    AppDatabase db,
    SharedPreferences prefs, {
    int? gold,
    int? diamonds,
  }) async {
    if (gold != null) {
      await prefs.setInt(sKey('GoldCount'), gold);
      if (isDefaultSession) await prefs.setInt('GoldCount', gold);
      final streak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
      if (streak != null) {
        await (db.update(db.userStreaks)..where((t) => t.id.equals(streak.id))).write(
          UserStreaksCompanion(xp: Value(gold)),
        );
      }
    }
    if (diamonds != null) {
      await prefs.setInt(sKey('DiamondCount'), diamonds);
      if (isDefaultSession) await prefs.setInt('DiamondCount', diamonds);
    }
  }
}
