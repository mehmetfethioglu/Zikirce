import 'package:flutter/foundation.dart';

enum LeagueCohortZone { promotion, safe, demotion }

@immutable
class WeeklyLeagueMember {
  const WeeklyLeagueMember({
    required this.playerId,
    required this.nickname,
    required this.weeklyScore,
    required this.rank,
    required this.isCurrentPlayer,
    required this.zone,
  });

  factory WeeklyLeagueMember.fromJson(Map<String, dynamic> json) {
    final zoneRaw = (json['zone'] as String?) ?? 'safe';
    final zone = switch (zoneRaw) {
      'promotion' => LeagueCohortZone.promotion,
      'demotion' => LeagueCohortZone.demotion,
      _ => LeagueCohortZone.safe,
    };
    return WeeklyLeagueMember(
      playerId: (json['playerId'] as String?) ?? '',
      nickname: (json['nickname'] as String?) ?? 'Okur',
      weeklyScore: (json['weeklyScore'] as num?)?.toInt() ?? 0,
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      isCurrentPlayer: (json['isCurrentPlayer'] as bool?) ?? false,
      zone: zone,
    );
  }

  final String playerId;
  final String nickname;
  final int weeklyScore;
  final int rank;
  final bool isCurrentPlayer;
  final LeagueCohortZone zone;
}

@immutable
class WeeklyLeagueLastResult {
  const WeeklyLeagueLastResult({
    required this.weekKey,
    required this.outcome,
    required this.rank,
    required this.tier,
  });

  factory WeeklyLeagueLastResult.fromJson(Map<String, dynamic> json) {
    return WeeklyLeagueLastResult(
      weekKey: (json['weekKey'] as String?) ?? '',
      outcome: (json['outcome'] as String?) ?? 'stayed',
      rank: (json['rank'] as num?)?.toInt() ?? 1,
      tier: (json['tier'] as num?)?.toInt() ?? 0,
    );
  }

  final String weekKey;
  final String outcome;
  final int rank;
  final int tier;
}

@immutable
class WeeklyLeagueSummary {
  const WeeklyLeagueSummary({
    required this.weekKey,
    required this.tier,
    required this.tierName,
    required this.cohortId,
    required this.cohortSize,
    required this.maxCohortSize,
    required this.promotionCount,
    required this.demotionCount,
    required this.entries,
    this.playerRank,
    this.lastWeekResult,
  });

  factory WeeklyLeagueSummary.fromJson(Map<String, dynamic> json) {
    final rawEntries = (json['entries'] as List<dynamic>?) ?? const [];
    final rawLast = json['lastWeekResult'];
    return WeeklyLeagueSummary(
      weekKey: (json['weekKey'] as String?) ?? '',
      tier: (json['tier'] as num?)?.toInt() ?? 0,
      tierName: (json['tierName'] as String?) ?? 'Çırak Ligi',
      cohortId: (json['cohortId'] as num?)?.toInt() ?? 1,
      cohortSize: (json['cohortSize'] as num?)?.toInt() ?? 0,
      maxCohortSize: (json['maxCohortSize'] as num?)?.toInt() ?? 20,
      promotionCount: (json['promotionCount'] as num?)?.toInt() ?? 0,
      demotionCount: (json['demotionCount'] as num?)?.toInt() ?? 0,
      playerRank: (json['playerRank'] as num?)?.toInt(),
      lastWeekResult: rawLast is Map<String, dynamic>
          ? WeeklyLeagueLastResult.fromJson(rawLast)
          : null,
      entries: List<WeeklyLeagueMember>.unmodifiable(
        rawEntries.map((e) => WeeklyLeagueMember.fromJson(e as Map<String, dynamic>)),
      ),
    );
  }

  final String weekKey;
  final int tier;
  final String tierName;
  final int cohortId;
  final int cohortSize;
  final int maxCohortSize;
  final int promotionCount;
  final int demotionCount;
  final int? playerRank;
  final WeeklyLeagueLastResult? lastWeekResult;
  final List<WeeklyLeagueMember> entries;
}
