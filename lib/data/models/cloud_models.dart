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
    this.totalScore,
  });

  factory LeaderboardEntry.fromJson(Map<String, dynamic> json) {
    return LeaderboardEntry(
      playerId: (json['playerId'] as String?) ?? '',
      nickname: (json['nickname'] as String?) ?? 'Okur',
      score: (json['score'] as num?)?.toInt() ?? 0,
      elapsedMs: (json['elapsedMs'] as num?)?.toInt() ?? 0,
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      isCurrentPlayer: (json['isCurrentPlayer'] as bool?) ?? false,
      totalScore: (json['totalScore'] as num?)?.toInt(),
    );
  }

  final String playerId;
  final String nickname;
  final int score;
  final int elapsedMs;
  final int rank;
  final bool isCurrentPlayer;
  final int? totalScore;
}

@immutable
class DailyLeaderboardSummary {
  const DailyLeaderboardSummary({
    required this.dateKey,
    required this.totalPlayers,
    required this.topEntries,
    this.scope = 'daily',
    this.weekKey,
    this.weekStartDate,
    this.weekEndDate,
    this.playerRank,
    this.percentile,
    this.playerScore,
    this.playerTotalScore,
  });

  factory DailyLeaderboardSummary.fromJson(Map<String, dynamic> json) {
    final rawTop = (json['topEntries'] as List<dynamic>?) ?? const [];
    return DailyLeaderboardSummary(
      dateKey: (json['dateKey'] as String?) ?? '',
      scope: (json['scope'] as String?) ?? 'daily',
      weekKey: json['weekKey'] as String?,
      weekStartDate: json['weekStartDate'] as String?,
      weekEndDate: json['weekEndDate'] as String?,
      totalPlayers: (json['totalPlayers'] as num?)?.toInt() ?? 0,
      playerRank: (json['playerRank'] as num?)?.toInt(),
      percentile: (json['percentile'] as num?)?.toInt(),
      playerScore: (json['playerScore'] as num?)?.toInt(),
      playerTotalScore: (json['playerTotalScore'] as num?)?.toInt(),
      topEntries: List<LeaderboardEntry>.unmodifiable(
        rawTop.map((e) => LeaderboardEntry.fromJson(e as Map<String, dynamic>)),
      ),
    );
  }

  final String dateKey;
  final String scope;
  final String? weekKey;
  final String? weekStartDate;
  final String? weekEndDate;
  final int totalPlayers;
  final int? playerRank;
  final int? percentile;
  final int? playerScore;
  final int? playerTotalScore;
  final List<LeaderboardEntry> topEntries;
}

enum AuthProviderType {
  google('google', 'Google'),
  apple('apple', 'Apple');

  const AuthProviderType(this.apiName, this.displayLabel);

  final String apiName;
  final String displayLabel;

  static AuthProviderType? fromApiName(String? raw) {
    return switch (raw) {
      'google' => AuthProviderType.google,
      'apple' => AuthProviderType.apple,
      _ => null,
    };
  }
}

@immutable
class LinkedAuthProvider {
  const LinkedAuthProvider({
    required this.provider,
    this.emailHint,
    this.linkedAtMs,
  });

  factory LinkedAuthProvider.fromJson(Map<String, dynamic> json) {
    final provider = AuthProviderType.fromApiName(json['provider'] as String?) ??
        AuthProviderType.google;
    return LinkedAuthProvider(
      provider: provider,
      emailHint: json['emailHint'] as String?,
      linkedAtMs: (json['linkedAt'] as num?)?.toInt(),
    );
  }

  final AuthProviderType provider;
  final String? emailHint;
  final int? linkedAtMs;
}

@immutable
class CloudAccountStatus {
  const CloudAccountStatus({
    this.linkedProviders = const [],
    this.hasRecoveryCode = false,
  });

  factory CloudAccountStatus.fromJson(Map<String, dynamic> json) {
    final rawList = (json['linkedProviders'] as List<dynamic>?) ?? const [];
    return CloudAccountStatus(
      linkedProviders: List<LinkedAuthProvider>.unmodifiable(
        rawList
            .whereType<Map<String, dynamic>>()
            .map(LinkedAuthProvider.fromJson),
      ),
      hasRecoveryCode: (json['hasRecoveryCode'] as bool?) ?? false,
    );
  }

  final List<LinkedAuthProvider> linkedProviders;
  final bool hasRecoveryCode;

  bool isLinked(AuthProviderType provider) =>
      linkedProviders.any((item) => item.provider == provider);

  String? hintFor(AuthProviderType provider) {
    for (final item in linkedProviders) {
      if (item.provider == provider) return item.emailHint;
    }
    return null;
  }
}

enum CloudAuthActionStatus {
  linked,
  restored,
  cancelled,
  notConfigured,
  error,
}

@immutable
class CloudAuthResult {
  const CloudAuthResult({
    required this.status,
    this.message,
    this.provider,
    this.emailHint,
    this.restoredNickname,
    this.restoredProgressJson,
    this.linkedProviders = const [],
  });

  final CloudAuthActionStatus status;
  final String? message;
  final AuthProviderType? provider;
  final String? emailHint;
  final String? restoredNickname;
  final Map<String, dynamic>? restoredProgressJson;
  final List<LinkedAuthProvider> linkedProviders;
}

@immutable
class RecoveryCodeResult {
  const RecoveryCodeResult({
    this.recoveryCode,
    this.createdAtMs,
    this.message,
  });

  bool get isSuccess => recoveryCode != null && recoveryCode!.isNotEmpty;

  final String? recoveryCode;
  final int? createdAtMs;
  final String? message;
}

@immutable
class NicknameClaimResult {
  const NicknameClaimResult({
    required this.ok,
    required this.nickname,
    this.isTaken = false,
    this.message,
  });

  final bool ok;
  final String nickname;
  final bool isTaken;
  final String? message;
}

@immutable
class CloudAccountDeleteResult {
  const CloudAccountDeleteResult({
    required this.ok,
    required this.message,
  });

  final bool ok;
  final String message;
}
