import 'package:flutter/foundation.dart';

@immutable
class CorpusManifest {
  const CorpusManifest({
    required this.version,
    required this.file,
    required this.sha256,
    required this.sizeBytes,
    required this.packCount,
    required this.quoteCount,
    required this.updatedAt,
  });

  factory CorpusManifest.fromJson(Map<String, dynamic> json) {
    return CorpusManifest(
      version: (json['version'] as num?)?.toInt() ?? 0,
      file: (json['file'] as String?) ?? '',
      sha256: (json['sha256'] as String?) ?? '',
      sizeBytes: (json['sizeBytes'] as num?)?.toInt() ?? 0,
      packCount: (json['packCount'] as num?)?.toInt() ?? 0,
      quoteCount: (json['quoteCount'] as num?)?.toInt() ?? 0,
      updatedAt: (json['updatedAt'] as String?) ?? '',
    );
  }

  final int version;
  final String file;
  final String sha256;
  final int sizeBytes;
  final int packCount;
  final int quoteCount;
  final String updatedAt;
}

enum CorpusUpdateStatus { upToDate, updated, skippedCooldown, offlineOrError }

@immutable
class CorpusUpdateResult {
  const CorpusUpdateResult({
    required this.status,
    required this.activeVersion,
    this.message,
  });

  final CorpusUpdateStatus status;
  final int activeVersion;
  final String? message;
}

@immutable
class CloudIdentity {
  const CloudIdentity({
    required this.playerId,
    required this.secretToken,
    required this.nickname,
  });

  final String playerId;
  final String secretToken;
  final String nickname;
}

enum CloudSyncStatus { synced, cloudNewer, offlineOrError, disabled }

@immutable
class CloudSyncResult {
  const CloudSyncResult({
    required this.status,
    this.updatedAtMs,
    this.cloudProgressJson,
    this.cloudNickname,
    this.message,
  });

  final CloudSyncStatus status;
  final int? updatedAtMs;
  final Map<String, dynamic>? cloudProgressJson;
  final String? cloudNickname;
  final String? message;
}

@immutable
class LeaderboardEntry {
  const LeaderboardEntry({
    required this.playerId,
    required this.nickname,
    required this.score,
    required this.elapsedMs,
    required this.rank,
    required this.isCurrentPlayer,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      playerId: (json['playerId'] as String?) ?? '',
      nickname: (json['nickname'] as String?) ?? 'Okur',
      score: (json['score'] as num?)?.toInt() ?? 0,
      elapsedMs: (json['elapsedMs'] as num?)?.toInt() ?? 0,
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      isCurrentPlayer: (json['isCurrentPlayer'] as bool?) ?? false,
    );
  }

  final String playerId;
  final String nickname;
  final int score;
  final int elapsedMs;
  final int rank;
  final bool isCurrentPlayer;
}

@immutable
class DailyLeaderboardSummary {
  const DailyLeaderboardSummary({
    required this.dateKey,
    required this.totalPlayers,
    required this.topEntries,
    this.playerRank,
    this.percentile,
    this.playerScore,
  });

  factory DailyLeaderboardSummary.fromJson(Map<String, dynamic> json) {
    final rawTop = (json['topEntries'] as List<dynamic>?) ?? const [];
    return DailyLeaderboardSummary(
      dateKey: (json['dateKey'] as String?) ?? '',
      totalPlayers: (json['totalPlayers'] as num?)?.toInt() ?? 0,
      playerRank: (json['playerRank'] as num?)?.toInt(),
      percentile: (json['percentile'] as num?)?.toInt(),
      playerScore: (json['playerScore'] as num?)?.toInt(),
      topEntries: List<LeaderboardEntry>.unmodifiable(
        rawTop.map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>)),
      ),
    );
  }

  final String dateKey;
  final int totalPlayers;
  final int? playerRank;
  final int? percentile;
  final int? playerScore;
  final List<LeaderboardEntry> topEntries;
}
