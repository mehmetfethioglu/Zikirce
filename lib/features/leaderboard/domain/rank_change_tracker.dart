import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../core/providers/core_providers.dart';
import '../../../data/models/cloud_models.dart';

/// Represents a player's improvement (or initial placement) on the daily leaderboard.
@immutable
class RankChangeEvent {
  const RankChangeEvent({
    required this.dateKey,
    required this.previousRank,
    required this.newRank,
    required this.totalPlayers,
    required this.playerScore,
    required this.playerNickname,
    required this.surroundingEntries,
    this.percentile,
  });

  final String dateKey;
  final int? previousRank;
  final int newRank;
  final int totalPlayers;
  final int playerScore;
  final int? percentile;
  final String playerNickname;
  final List<LeaderboardEntry> surroundingEntries;

  bool get isFirstEntry => previousRank == null;

  int get delta => previousRank == null ? 0 : (previousRank! - newRank);
}

/// Persists the player's latest known daily rank in [SharedPreferences]
/// and emits a [RankChangeEvent] whenever their rank improves.
class RankChangeTracker {
  const RankChangeTracker(this._prefs);

  final SharedPreferences _prefs;

  static String storageKeyFor(String dateKey) => 'cuhela_last_daily_rank_$dateKey';

  Future<RankChangeEvent?> recordAndDetectChange(
    DailyLeaderboardSummary? summary,
  ) async {
    if (summary == null) return null;
    final newRank = summary.playerRank;
    if (newRank == null || newRank <= 0 || summary.totalPlayers <= 0) {
      return null;
    }

    final key = storageKeyFor(summary.dateKey);
    final prevRank = _prefs.getInt(key);
    await _prefs.setInt(key, newRank);

    if (prevRank != null && newRank >= prevRank) {
      return null;
    }

    LeaderboardEntry? selfEntry;
    for (final entry in summary.topEntries) {
      if (entry.isCurrentPlayer || entry.rank == newRank) {
        selfEntry = entry;
        break;
      }
    }

    final sorted = [...summary.topEntries]
      ..sort((a, b) => a.rank.compareTo(b.rank));
    final surrounding = _pickSurroundingEntries(sorted, newRank);

    return RankChangeEvent(
      dateKey: summary.dateKey,
      previousRank: prevRank,
      newRank: newRank,
      totalPlayers: summary.totalPlayers,
      playerScore: summary.playerTotalScore ??
          summary.playerScore ??
          selfEntry?.totalScore ??
          selfEntry?.score ??
          0,
      percentile: summary.percentile,
      playerNickname: selfEntry?.nickname ?? 'Sen',
      surroundingEntries: surrounding,
    );
  }

  List<LeaderboardEntry> _pickSurroundingEntries(
    List<LeaderboardEntry> sorted,
    int targetRank,
  ) {
    if (sorted.length <= 4) {
      return List<LeaderboardEntry>.unmodifiable(sorted);
    }
    var anchorIndex = sorted.indexWhere((e) => e.rank >= targetRank);
    if (anchorIndex < 0) anchorIndex = sorted.length - 1;
    final start = (anchorIndex - 1).clamp(0, sorted.length - 4);
    final end = (start + 4).clamp(0, sorted.length);
    return List<LeaderboardEntry>.unmodifiable(sorted.sublist(start, end));
  }
}

final rankChangeTrackerProvider = Provider<RankChangeTracker>((ref) {
  return RankChangeTracker(ref.watch(sharedPreferencesProvider));
});
