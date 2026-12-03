import 'dart:math' as math;

import '../../../data/models/cloud_models.dart';
import '../../../data/models/player_progress.dart';
import '../../progress/state/retention_engine.dart';
import 'leaderboard_models.dart';

/// Real-only leaderboard & weekly Divan League calendar utilities.
/// Never synthesizes fictional/bot competitors.
abstract final class LeaderboardEngine {
  static String isoWeekKey(DateTime now) {
    final normalized = DateTime(now.year, now.month, now.day);
    final thursday = normalized.add(Duration(days: 4 - normalized.weekday));
    final firstDay = DateTime(thursday.year, 1, 1);
    final weekNumber = ((thursday.difference(firstDay).inDays) ~/ 7) + 1;
    return '${thursday.year}-W${weekNumber.toString().padLeft(2, '0')}';
  }

  static Duration timeUntilWeekEnd(DateTime now) {
    final daysUntilSunday = DateTime.sunday - now.weekday;
    final sundayEnd = DateTime(
      now.year,
      now.month,
      now.day + daysUntilSunday,
      23,
      59,
      59,
    );
    final diff = sundayEnd.difference(now);
    return diff.isNegative ? Duration.zero : diff;
  }

  static String formatRemaining(Duration d) {
    if (d.inDays >= 1) {
      final hrs = d.inHours % 24;
      return '${d.inDays}g ${hrs}s kaldı';
    }
    if (d.inHours >= 1) {
      final mins = d.inMinutes % 60;
      return '${d.inHours}s ${mins}dk kaldı';
    }
    return '${math.max(1, d.inMinutes)}dk kaldı';
  }

  static int weeklyScoreFor(PlayerProgress progress) {
    final base = RetentionEngine.leagueFor(progress).weeklyScore;
    final streakBonus = math.min(progress.streakDays, 10) * 5;
    return base + streakBonus;
  }

  static int totalDailyScoreFor(PlayerProgress progress) {
    return progress.dailyChallengeScores.values.fold<int>(0, (s, v) => s + v);
  }

  /// Maps real server entries or the player's own local score when offline.
  /// Returns an empty list if neither remote entries nor a local score exist.
  static List<DivanCompetitor> buildRealDailyEntries({
    required DailyLeaderboardSummary? remoteSummary,
    required String playerNickname,
    required int? localTodayScore,
    int? localTotalScore,
  }) {
    if (remoteSummary != null && remoteSummary.topEntries.isNotEmpty) {
      final sorted = List<LeaderboardEntry>.from(remoteSummary.topEntries)
        ..sort((a, b) => a.rank.compareTo(b.rank));
      return sorted
          .map(
            (e) => DivanCompetitor(
              id: e.playerId,
              nickname: e.nickname,
              score: e.score,
              rank: e.rank,
              isCurrentPlayer: e.isCurrentPlayer,
              totalScore: e.totalScore ??
                  (e.isCurrentPlayer ? localTotalScore : null) ??
                  e.score,
              subtitle: e.isCurrentPlayer ? 'Bugünkü sıran' : '27 Soru Puanı',
              elapsedMs: e.elapsedMs,
            ),
          )
          .toList(growable: false);
    }

    if (localTodayScore != null) {
      return [
        DivanCompetitor(
          id: 'local_player',
          nickname: playerNickname,
          score: localTodayScore,
          rank: 1,
          isCurrentPlayer: true,
          totalScore: localTotalScore ?? localTodayScore,
          subtitle: 'Bugünkü puanın',
        ),
      ];
    }

    return const [];
  }
}
