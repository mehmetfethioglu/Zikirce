import 'package:flutter/foundation.dart';

/// Represents a real player entry in the Daily 27 leaderboard.
@immutable
class DivanCompetitor {
  const DivanCompetitor({
    required this.id,
    required this.nickname,
    required this.score,
    required this.rank,
    required this.isCurrentPlayer,
    this.totalScore,
    required this.subtitle,
    this.elapsedMs,
  });

  final String id;
  final String nickname;
  final int score;
  final int rank;
  final bool isCurrentPlayer;
  final int? totalScore;
  final String subtitle;
  final int? elapsedMs;

  bool get isTopThree => rank >= 1 && rank <= 3;
}
