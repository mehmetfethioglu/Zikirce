import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../models/badge_models.dart';
import '../models/user_rank.dart';
import '../services/badge_service.dart';
import '../services/custom_badge_service.dart';
import '../services/daily_streak_service.dart';
import '../services/golden_day_service.dart';
import 'gamification_bird_provider.dart';
import 'gamification_models.dart';
import 'gamification_refresh_triggers.dart';
import 'gamification_streak_repair_mixin.dart';
import 'gamification_surah_actions_mixin.dart';

export 'gamification_bird_provider.dart';
export 'gamification_models.dart';
export 'gamification_refresh_triggers.dart';

final userStreakStreamProvider = StreamProvider<UserStreak?>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.userStreaks).watchSingleOrNull();
});

final userProfileStreamProvider = StreamProvider<UserProfile?>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.userProfiles).watchSingleOrNull();
});

final unlockedBadgesStreamProvider = StreamProvider<List<UnlockedBadge>>((ref) {
  final db = ref.watch(databaseProvider);
  return db.select(db.unlockedBadges).watch();
});

final badgeServiceProvider = Provider<BadgeService>((ref) {
  final db = ref.watch(databaseProvider);
  return BadgeService(db);
});

final diamondCountProvider = FutureProvider<int>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  final db = ref.watch(databaseProvider);
  final prefs = await SharedPreferences.getInstance();
  final activeSession = ref.watch(activeSessionProvider);
  final isDefault = activeSession.id == UserSession.defaultSessionId;
  final dKey = isDefault ? 'DiamondCount' : 'DiamondCount_${activeSession.id}';

  final streak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
  if (streak != null && streak.freezeCount > 10) {
    final effectiveDiamonds = max(streak.freezeCount, prefs.getInt(dKey) ?? 0);
    await prefs.setInt(dKey, effectiveDiamonds);
    if (isDefault) await prefs.setInt('DiamondCount', effectiveDiamonds);
    await (db.update(db.userStreaks)..where((t) => t.id.equals(streak.id))).write(
      const UserStreaksCompanion(freezeCount: Value(3)),
    );
    return effectiveDiamonds;
  }

  return prefs.getInt(dKey) ??
      (isDefault ? (prefs.getInt('DiamondCount') ?? 0) : 0);
});

final goldCountProvider = FutureProvider<int>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  final db = ref.watch(databaseProvider);
  final prefs = await SharedPreferences.getInstance();
  final activeSession = ref.watch(activeSessionProvider);
  final isDefault = activeSession.id == UserSession.defaultSessionId;
  final gKey = isDefault ? 'GoldCount' : 'GoldCount_${activeSession.id}';

  final streak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
  final prefGold = prefs.getInt(gKey) ?? (isDefault ? prefs.getInt('GoldCount') : null);
  final effectiveGold = max(prefGold ?? 0, streak?.xp ?? 0);

  if (prefGold != effectiveGold) {
    await prefs.setInt(gKey, effectiveGold);
    if (isDefault) await prefs.setInt('GoldCount', effectiveGold);
  }
  if (streak != null && streak.xp != effectiveGold) {
    await (db.update(db.userStreaks)..where((t) => t.id.equals(streak.id))).write(
      UserStreaksCompanion(xp: Value(effectiveGold)),
    );
  }
  return effectiveGold;
});

final shieldCountProvider = StreamProvider<int>((ref) {
  ref.watch(badgeRefreshTriggerProvider);
  final db = ref.watch(databaseProvider);
  return db
      .select(db.userStreaks)
      .watchSingleOrNull()
      .map((streak) => streak?.freezeCount ?? 3);
});

final unrepairedGapDaysProvider = FutureProvider<List<StreakGapDay>>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  return DailyStreakService.getUnrepairedGapDays(ref.watch(databaseProvider));
});

final hasRepairableStreakProvider = FutureProvider<bool>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  return DailyStreakService.hasRepairableHistoricalStreak(ref.watch(databaseProvider));
});

final shieldedDatesStreamProvider = StreamProvider<Set<String>>((ref) {
  ref.watch(badgeRefreshTriggerProvider);
  final db = ref.watch(databaseProvider);
  return db.select(db.streakGapDays).watch().asyncMap((_) {
    return DailyStreakService.getShieldedDates(db);
  }).handleError((error, _) {
    debugPrint('[shieldedDatesStreamProvider] Error loading shielded dates: $error');
    return <String>{};
  });
});

final streakRecoveryPowerProvider = FutureProvider<StreakRecoveryPower>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  final db = ref.watch(databaseProvider);
  final streak = (await (db.select(db.userStreaks)..limit(1)).get()).firstOrNull;
  final unrepaired = await DailyStreakService.getUnrepairedGapDays(db);
  final diamonds = await ref.watch(diamondCountProvider.future);
  final gold = await ref.watch(goldCountProvider.future);

  final shields = streak?.freezeCount ?? 0;
  final totalShieldPower =
      shields + (diamonds ~/ 5) + (((diamonds % 5) * 5 + gold) ~/ 25);
  final totalGaps = unrepaired.isNotEmpty
      ? unrepaired.length
      : ((streak != null && streak.bestStreak > streak.currentStreak) ? 1 : 0);

  return StreakRecoveryPower(
    availableShields: shields,
    availableDiamonds: diamonds,
    availableGold: gold,
    totalAffordableDays: min(totalGaps, totalShieldPower),
    totalUnrepairedDays: totalGaps,
  );
});

final dailyGoalsStatusProvider = FutureProvider<DailyGoalsStatus>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  ref.watch(dailyGoalsRefreshTriggerProvider);
  final db = ref.watch(databaseProvider);
  final activeSession = ref.watch(activeSessionProvider);
  return GoldenDayService.checkGoldenDayStatus(db, null, activeSession.id);
});

final allBadgesProvider = FutureProvider<List<Badge>>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  ref.watch(unlockedBadgesStreamProvider);
  final activeSession = ref.watch(activeSessionProvider);
  return ref.watch(badgeServiceProvider).getBadges(activeSession.id);
});

final customBadgesProvider = FutureProvider<List<CustomQuranBadge>>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  return CustomBadgeService.getCustomBadges(ref.watch(activeSessionProvider).id);
});

class GamificationNotifier extends StateNotifier<void>
    with GamificationStreakRepairMixin, GamificationSurahActionsMixin {
  @override
  final Ref ref;

  GamificationNotifier(this.ref) : super(null);

  Future<bool> unlockBadgeWithDiamonds(Badge badge) async {
    if (badge.isUnlocked || badge.unlockCost <= 0) return false;

    final db = ref.read(databaseProvider);
    final prefs = await SharedPreferences.getInstance();
    final curDiamonds =
        prefs.getInt(sKey('DiamondCount')) ?? (prefs.getInt('DiamondCount') ?? 0);
    if (curDiamonds < badge.unlockCost) return false;

    final newDiamonds = curDiamonds - badge.unlockCost;
    await prefs.setInt(sKey('DiamondCount'), newDiamonds);
    if (isDefaultSession) await prefs.setInt('DiamondCount', newDiamonds);

    await db.into(db.unlockedBadges).insertOnConflictUpdate(
      UnlockedBadgesCompanion(
        badgeId: Value(badge.id),
        unlockedAt: Value(DateTime.now()),
        category: Value(badge.category),
      ),
    );

    final levelVal = int.tryParse(badge.id.replaceAll('rank_', ''));
    if (levelVal != null) {
      final allRanks = UserRank.getAllRanks();
      final rank = allRanks.firstWhere(
        (r) => r.level.value == levelVal,
        orElse: () => allRanks.first,
      );
      final curUnlockedBirds =
          prefs.getString(sKey('UnlockedBirds')) ?? (prefs.getString('UnlockedBirds') ?? '');
      final set = curUnlockedBirds.split(',').where((s) => s.isNotEmpty).toSet()
        ..add(rank.birdAnimationFile);
      await prefs.setString(sKey('UnlockedBirds'), set.join(','));
      if (isDefaultSession) await prefs.setString('UnlockedBirds', set.join(','));

      await ref.read(selectedBirdItemProvider.notifier).selectBird(
        BirdSelectionItem(
          name: rank.name,
          fileName: rank.birdAnimationFile,
          badge: rank.badge,
        ),
      );
    }

    ref.read(badgeRefreshTriggerProvider.notifier).state++;
    return true;
  }
}

final surahStreaksProvider = FutureProvider<SurahStreaksData>((ref) async {
  ref.watch(badgeRefreshTriggerProvider);
  final activeSession = ref.watch(activeSessionProvider);
  final isDefault = activeSession.id == UserSession.defaultSessionId;
  final sfx = isDefault ? '' : '_${activeSession.id}';
  final prefs = await SharedPreferences.getInstance();

  final now = DateTime.now();
  final todayStr =
      '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  final yesterday = now.subtract(const Duration(days: 1));
  final yesterdayStr =
      '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';

  int getVal(String key) =>
      prefs.getInt('$key$sfx') ?? (isDefault ? prefs.getInt(key) ?? 0 : 0);

  int getActiveStreak(String baseKey) {
    final lastDate = prefs.getString('LastDate_Streak_$baseKey$sfx') ??
        (isDefault ? prefs.getString('LastDate_Streak_$baseKey') : null);
    return (lastDate == todayStr || lastDate == yesterdayStr)
        ? getVal('Streak_$baseKey')
        : 0;
  }

  int getRealReadCount(String baseKey) => max(
        getVal('ReadCount_$baseKey'),
        max(getVal('Streak_$baseKey'), getVal('BestStreak_$baseKey')),
      );

  return SurahStreaksData(
    waqiahStreak: getActiveStreak('Waqiah'),
    mulkStreak: getActiveStreak('Mulk'),
    nabaStreak: getActiveStreak('Naba'),
    yasinStreak: getActiveStreak('Yasin'),
    fetihStreak: getActiveStreak('Fetih'),
    rahmanStreak: getActiveStreak('Rahman'),
    kehfStreak: getActiveStreak('Kehf'),
    sleepStreak: getActiveStreak('Sleep'),
    waqiahReadCount: getRealReadCount('Waqiah'),
    mulkReadCount: getRealReadCount('Mulk'),
    nabaReadCount: getRealReadCount('Naba'),
    yasinReadCount: getRealReadCount('Yasin'),
    fetihReadCount: getRealReadCount('Fetih'),
    rahmanReadCount: getRealReadCount('Rahman'),
    kehfReadCount: getRealReadCount('Kehf'),
    sleepReadCount: getRealReadCount('Sleep'),
  );
});

final gamificationNotifierProvider = Provider<GamificationNotifier>((ref) {
  return GamificationNotifier(ref);
});
