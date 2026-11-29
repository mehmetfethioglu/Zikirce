import 'package:flutter/material.dart';

import '../../../data/models/player_progress.dart';

@immutable
class AchievementBadge {
  const AchievementBadge({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.unlocked,
    required this.progressText,
  });

  final String id;
  final String title;
  final String subtitle;
  final IconData icon;
  final bool unlocked;
  final String progressText;
}

@immutable
class PlayerRankSummary {
  const PlayerRankSummary({
    required this.levelNumber,
    required this.rankTitle,
    required this.nextRankTitle,
    required this.progressRatio,
    required this.starsNeeded,
    required this.bestDailyScore,
  });

  final int levelNumber;
  final String rankTitle;
  final String? nextRankTitle;
  final double progressRatio;
  final int starsNeeded;
  final int bestDailyScore;
}

abstract final class ProfileEvaluator {
  static PlayerRankSummary rankFor(PlayerProgress progress) {
    final stars = progress.totalStarsEarned;
    final levelNumber = 1 + (stars ~/ 3);
    final bestDaily = progress.dailyChallengeScores.values.fold<int>(
      0,
      (prev, s) => s > prev ? s : prev,
    );

    const tiers = [
      (0, 'Mübtedî', 5, 'Kâtip'),
      (5, 'Kâtip', 20, 'Edip'),
      (20, 'Edip', 50, 'Mütefekkir'),
      (50, 'Mütefekkir', 100, 'Allâme'),
    ];

    for (final (minStar, title, nextStar, nextTitle) in tiers) {
      if (stars < nextStar) {
        final span = nextStar - minStar;
        return PlayerRankSummary(
          levelNumber: levelNumber,
          rankTitle: title,
          nextRankTitle: nextTitle,
          progressRatio: ((stars - minStar) / span).clamp(0.0, 1.0),
          starsNeeded: nextStar - stars,
          bestDailyScore: bestDaily,
        );
      }
    }

    return PlayerRankSummary(
      levelNumber: levelNumber,
      rankTitle: 'Allâme',
      nextRankTitle: null,
      progressRatio: 1.0,
      starsNeeded: 0,
      bestDailyScore: bestDaily,
    );
  }

  static List<AchievementBadge> badgesFor(PlayerProgress progress) {
    final bestDaily = progress.dailyChallengeScores.values.fold<int>(
      0,
      (prev, s) => s > prev ? s : prev,
    );
    final quoteCount = progress.completedLevelIds.length;

    return [
      AchievementBadge(
        id: 'first_session',
        title: 'İlk Adım',
        subtitle: 'İlk oturumunu tamamla',
        icon: Icons.flag_rounded,
        unlocked: progress.sessionsCompleted >= 1,
        progressText: '${progress.sessionsCompleted.clamp(0, 1)}/1',
      ),
      AchievementBadge(
        id: 'ten_quotes',
        title: 'Söz Avcısı',
        subtitle: '10 vecize aç',
        icon: Icons.auto_stories_rounded,
        unlocked: quoteCount >= 10,
        progressText: '${quoteCount.clamp(0, 10)}/10',
      ),
      AchievementBadge(
        id: 'fifty_quotes',
        title: 'Külliyat Yolcusu',
        subtitle: '50 vecize aç',
        icon: Icons.explore_rounded,
        unlocked: quoteCount >= 50,
        progressText: '${quoteCount.clamp(0, 50)}/50',
      ),
      AchievementBadge(
        id: 'combo_master',
        title: 'Akış Ustası',
        subtitle: '3x kombo yakala',
        icon: Icons.bolt_rounded,
        unlocked: progress.bestCombo >= 3,
        progressText: '${progress.bestCombo.clamp(0, 3)}/3',
      ),
      AchievementBadge(
        id: 'daily_20',
        title: '27 Soru Mütefekkiri',
        subtitle: 'Günlük çarkta 20+ bil',
        icon: Icons.donut_large_rounded,
        unlocked: bestDaily >= 20,
        progressText: '${bestDaily.clamp(0, 20)}/20',
      ),
      AchievementBadge(
        id: 'daily_27',
        title: '27’de 27 Allâme',
        subtitle: 'Tüm 27 harfi doğru bil',
        icon: Icons.workspace_premium_rounded,
        unlocked: bestDaily >= 27,
        progressText: '${bestDaily.clamp(0, 27)}/27',
      ),
      AchievementBadge(
        id: 'streak_7',
        title: 'İstikrar Alevi',
        subtitle: '7 günlük seri yap',
        icon: Icons.local_fire_department_rounded,
        unlocked: progress.streakDays >= 7,
        progressText: '${progress.streakDays.clamp(0, 7)}/7',
      ),
      AchievementBadge(
        id: 'lexicon_25',
        title: 'Kelime Kâşifi',
        subtitle: '25 lügat kelimesi keşfet',
        icon: Icons.menu_book_rounded,
        unlocked: progress.discoveredWords.length >= 25,
        progressText: '${progress.discoveredWords.length.clamp(0, 25)}/25',
      ),
    ];
  }
}
