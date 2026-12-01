import 'package:flutter/foundation.dart';

import '../../../core/utils/streak_calculator.dart';
import '../../../data/models/player_progress.dart';
import '../../../data/models/puzzle_level.dart';

@immutable
class DailyChestReward {
  const DailyChestReward({
    required this.dayNumber,
    required this.coins,
    required this.grantsFreeze,
  });

  final int dayNumber;
  final int coins;
  final bool grantsFreeze;
}

@immutable
class DivanLeagueSummary {
  const DivanLeagueSummary({
    required this.tierIndex,
    required this.leagueName,
    required this.weeklyScore,
    required this.nextLeagueName,
    required this.pointsToPromote,
    required this.progressRatio,
    required this.inPromotionZone,
  });

  final int tierIndex;
  final String leagueName;
  final int weeklyScore;
  final String? nextLeagueName;
  final int pointsToPromote;
  final double progressRatio;
  final bool inPromotionZone;
}

/// Pure domain rules for daily chest calendar, single-quote habit loop,
/// bonus word jar, Divan leagues, lantern status and weekly featured Medrese.
abstract final class RetentionEngine {
  static const List<int> chestCoinsByDay = [15, 20, 30, 35, 45, 60, 100];
  static const int bonusJarCapacity = 5;
  static const int bonusJarRewardCoins = 25;

  static int nextChestDay(PlayerProgress progress, String todayKey) {
    final last = progress.lastChestClaimDate;
    if (last == null) return 1;
    if (last == todayKey) {
      return progress.dailyChestStreak.clamp(1, 7);
    }
    final lastDate = DateTime.tryParse(last);
    final todayDate = DateTime.tryParse(todayKey);
    if (lastDate == null || todayDate == null) return 1;
    final diff = todayDate.difference(lastDate).inDays;
    if (diff == 1) {
      return (progress.dailyChestStreak % 7) + 1;
    }
    return 1;
  }

  static bool canClaimChestToday(PlayerProgress progress, String todayKey) {
    return progress.lastChestClaimDate != todayKey;
  }

  static (PlayerProgress, DailyChestReward)? claimDailyChest(
    PlayerProgress progress,
    String todayKey,
  ) {
    if (!canClaimChestToday(progress, todayKey)) return null;
    final day = nextChestDay(progress, todayKey);
    final coins = chestCoinsByDay[(day - 1).clamp(0, 6)];
    final grantsFreeze = day == 7;
    final updated = progress.copyWith(
      coins: progress.coins + coins,
      dailyChestStreak: day,
      lastChestClaimDate: todayKey,
      streakFreezeCount: progress.streakFreezeCount + (grantsFreeze ? 1 : 0),
    );
    return (
      updated,
      DailyChestReward(
        dayNumber: day,
        coins: coins,
        grantsFreeze: grantsFreeze,
      ),
    );
  }

  static PlayerProgress completeDailySingleQuote({
    required PlayerProgress progress,
    required String todayKey,
    required Set<String> solvedWordKeys,
    int rewardCoins = 30,
  }) {
    final (nextStreak, freezeLeft) = StreakCalculator.computeNext(
      lastDateStr: progress.lastDailyDate,
      todayStr: todayKey,
      currentStreak: progress.streakDays,
      freezeCount: progress.streakFreezeCount,
    );
    final firstTimeToday = !progress.completedDailyQuoteDates.contains(todayKey);
    final coinDelta = firstTimeToday ? rewardCoins : 5;
    return progress.copyWith(
      coins: progress.coins + coinDelta,
      streakDays: nextStreak,
      streakFreezeCount: freezeLeft,
      lastDailyDate: todayKey,
      completedDailyQuoteDates: {...progress.completedDailyQuoteDates, todayKey},
      discoveredWords: {...progress.discoveredWords, ...solvedWordKeys},
      dailyQuotesCompleted: progress.dailyQuotesCompleted + 1,
      dailyQuestDate: todayKey,
    );
  }

  static (PlayerProgress, int jarBonusCoins) addBonusWordsToJar(
    PlayerProgress progress,
    int bonusWordsAdded,
  ) {
    if (bonusWordsAdded <= 0) return (progress, 0);
    final total = progress.bonusJarCount + bonusWordsAdded;
    final bursts = total ~/ bonusJarCapacity;
    final remainder = total % bonusJarCapacity;
    final bonusCoins = bursts * bonusJarRewardCoins;
    final updated = progress.copyWith(
      bonusJarCount: remainder,
      coins: progress.coins + bonusCoins,
    );
    return (updated, bonusCoins);
  }

  static DivanLeagueSummary leagueFor(PlayerProgress progress) {
    final dailyBest = progress.dailyChallengeScores.values.fold<int>(
      0,
      (prev, s) => s + prev,
    );
    final weeklyScore = (progress.totalStarsEarned * 12) +
        (progress.completedDailyQuoteDates.length * 25) +
        (dailyBest * 4) +
        (progress.sessionsCompleted * 15);

    const tiers = [
      (0, 'Çırak Ligi', 120, 'Kâtip Ligi'),
      (120, 'Kâtip Ligi', 320, 'Müderris Ligi'),
      (320, 'Müderris Ligi', 650, 'Divan Ligi'),
      (650, 'Divan Ligi', 1100, 'Allâme Ligi'),
    ];

    for (var i = 0; i < tiers.length; i++) {
      final (minPts, name, nextPts, nextName) = tiers[i];
      if (weeklyScore < nextPts) {
        final span = nextPts - minPts;
        final ratio = ((weeklyScore - minPts) / span).clamp(0.0, 1.0);
        return DivanLeagueSummary(
          tierIndex: i,
          leagueName: name,
          weeklyScore: weeklyScore,
          nextLeagueName: nextName,
          pointsToPromote: nextPts - weeklyScore,
          progressRatio: ratio,
          inPromotionZone: ratio >= 0.65,
        );
      }
    }

    return DivanLeagueSummary(
      tierIndex: 4,
      leagueName: 'Allâme Ligi',
      weeklyScore: weeklyScore,
      nextLeagueName: null,
      pointsToPromote: 0,
      progressRatio: 1.0,
      inPromotionZone: true,
    );
  }

  static QuotePack? weeklyFeaturedPack(List<QuotePack> packs, DateTime now) {
    if (packs.isEmpty) return null;
    final dayOfYear = now.difference(DateTime(now.year, 1, 1)).inDays;
    final weekIndex = dayOfYear ~/ 7;
    return packs[weekIndex % packs.length];
  }

  static bool isLanternLitToday(PlayerProgress progress, String todayKey) {
    return progress.completedDailyQuoteDates.contains(todayKey) ||
        progress.completedDailyDates.contains(todayKey) ||
        progress.lastChestClaimDate == todayKey ||
        progress.lastQuickReviewBonusDate == todayKey;
  }
}
