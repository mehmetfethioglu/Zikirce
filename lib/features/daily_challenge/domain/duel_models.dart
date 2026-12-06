import 'package:flutter/foundation.dart';

enum DuelRoomStatus { waiting, countdown, playing, finished, expired }

@immutable
class DuelPlayerProgress {
  const DuelPlayerProgress({
    required this.playerId,
    required this.publicId,
    required this.nickname,
    required this.activeIndex,
    required this.letter,
    required this.resolvedCount,
    required this.correctCount,
    required this.score,
    required this.isFinished,
    this.finishedAtMs,
    this.updatedAtMs = 0,
  });

  factory DuelPlayerProgress.fromJson(Map<String, dynamic> json) {
    return DuelPlayerProgress(
      playerId: (json['playerId'] as String?) ?? '',
      publicId: (json['publicId'] as String?) ?? '',
      nickname: (json['nickname'] as String?) ?? 'Okur',
      activeIndex: (json['activeIndex'] as num?)?.toInt() ?? 0,
      letter: (json['letter'] as String?) ?? 'A',
      resolvedCount: (json['resolvedCount'] as num?)?.toInt() ?? 0,
      correctCount: (json['correctCount'] as num?)?.toInt() ?? 0,
      score: (json['score'] as num?)?.toInt() ?? 0,
      isFinished: (json['isFinished'] as bool?) ?? false,
      finishedAtMs: (json['finishedAtMs'] as num?)?.toInt(),
      updatedAtMs: (json['updatedAtMs'] as num?)?.toInt() ?? 0,
    );
  }

  final String playerId;
  final String publicId;
  final String nickname;
  final int activeIndex;
  final String letter;
  final int resolvedCount;
  final int correctCount;
  final int score;
  final bool isFinished;
  final int? finishedAtMs;
  final int updatedAtMs;
}

@immutable
class DuelRoomSnapshot {
  static const int waitingTtlMs = 60 * 1000;

  const DuelRoomSnapshot({
    required this.roomCode,
    required this.dateKey,
    required this.seed,
    required this.status,
    required this.createdAtMs,
    required this.serverNowMs,
    required this.players,
    this.expiresAtMs,
    this.startsAtMs,
  });

  factory DuelRoomSnapshot.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] as String?) ?? 'waiting';
    final status = switch (rawStatus) {
      'countdown' => DuelRoomStatus.countdown,
      'playing' => DuelRoomStatus.playing,
      'finished' => DuelRoomStatus.finished,
      'expired' => DuelRoomStatus.expired,
      _ => DuelRoomStatus.waiting,
    };
    final createdAtMs = (json['createdAtMs'] as num?)?.toInt() ?? 0;
    final rawExpires = (json['expiresAtMs'] as num?)?.toInt();
    final rawPlayers = (json['players'] as List<dynamic>?) ?? const [];
    return DuelRoomSnapshot(
      roomCode: (json['roomCode'] as String?) ?? '',
      dateKey: (json['dateKey'] as String?) ?? '',
      seed: (json['seed'] as num?)?.toInt() ?? 0,
      status: status,
      createdAtMs: createdAtMs,
      expiresAtMs: rawExpires ?? (createdAtMs > 0 ? createdAtMs + waitingTtlMs : null),
      startsAtMs: (json['startsAtMs'] as num?)?.toInt(),
      serverNowMs: (json['serverNowMs'] as num?)?.toInt() ?? 0,
      players: rawPlayers
          .whereType<Map<String, dynamic>>()
          .map(DuelPlayerProgress.fromJson)
          .toList(growable: false),
    );
  }

  final String roomCode;
  final String dateKey;
  final int seed;
  final DuelRoomStatus status;
  final int createdAtMs;
  final int? expiresAtMs;
  final int? startsAtMs;
  final int serverNowMs;
  final List<DuelPlayerProgress> players;

  String shareUrl() =>
      'https://mehmetfethioglu.github.io/cuhela/duello/?kod=$roomCode';

  int get initialWaitRemainingMs {
    if (status == DuelRoomStatus.expired) return 0;
    if (createdAtMs <= 0 && expiresAtMs == null) return waitingTtlMs;
    final target = expiresAtMs ?? (createdAtMs + waitingTtlMs);
    return (target - serverNowMs).clamp(0, waitingTtlMs);
  }

  int get initialCountdownRemainingMs {
    if (startsAtMs == null) return 0;
    final delta = startsAtMs! - serverNowMs;
    return delta > 0 ? delta : 0;
  }

  DuelPlayerProgress? meFor(String myPlayerId) {
    for (final p in players) {
      if (p.playerId == myPlayerId) return p;
    }
    return players.isNotEmpty ? players.first : null;
  }

  DuelPlayerProgress? opponentFor(String myPlayerId) {
    for (final p in players) {
      if (p.playerId != myPlayerId) return p;
    }
    return null;
  }
}

/// Parses live duel links/codes such as:
/// - `https://mehmetfethioglu.github.io/cuhela/duello/?kod=K7M4P9`
/// - `https://cuhela-api.kilerce.workers.dev/d/K7M4P9`
/// - `cuhela://duel/K7M4P9`
/// - `DUEL-K7M4P9`
/// - `K7M4P9`
abstract final class DuelRoomLink {
  static final RegExp _codeRe = RegExp(r'^[A-HJ-NP-Z2-9]{6}$');

  static String? tryParse(String raw) {
    var text = raw.trim();
    if (text.isEmpty) return null;

    final uri = Uri.tryParse(text);
    if (uri != null && uri.scheme.isNotEmpty) {
      final scheme = uri.scheme.toLowerCase();
      if (scheme == 'cuhela') {
        if (uri.host.toLowerCase() != 'duel' || uri.pathSegments.isEmpty) {
          return null;
        }
        text = uri.pathSegments.last;
      } else if (scheme == 'http' || scheme == 'https') {
        final queryCode = uri.queryParameters['kod'] ??
            uri.queryParameters['k'] ??
            uri.queryParameters['code'];
        final segments = uri.pathSegments
            .where((s) => s.isNotEmpty)
            .map((s) => s.toLowerCase())
            .toList(growable: false);
        if (queryCode != null && queryCode.trim().isNotEmpty) {
          text = queryCode.trim();
        } else if (segments.length >= 2 &&
            (segments.first == 'd' || segments.contains('duello'))) {
          text = uri.pathSegments.where((s) => s.isNotEmpty).last;
        } else {
          return null;
        }
      }
    }

    text = text.toUpperCase();
    if (text.startsWith('DUEL-')) {
      text = text.substring('DUEL-'.length);
    }

    if (!_codeRe.hasMatch(text)) return null;
    return text;
  }
}
