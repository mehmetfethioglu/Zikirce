import 'package:flutter/foundation.dart';

enum DuelRoomStatus { waiting, countdown, playing, finished }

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
  const DuelRoomSnapshot({
    required this.roomCode,
    required this.dateKey,
    required this.seed,
    required this.status,
    required this.createdAtMs,
    required this.serverNowMs,
    required this.players,
    this.startsAtMs,
  });

  factory DuelRoomSnapshot.fromJson(Map<String, dynamic> json) {
    final rawStatus = (json['status'] as String?) ?? 'waiting';
    final status = switch (rawStatus) {
      'countdown' => DuelRoomStatus.countdown,
      'playing' => DuelRoomStatus.playing,
      'finished' => DuelRoomStatus.finished,
      _ => DuelRoomStatus.waiting,
    };
    final rawPlayers = (json['players'] as List<dynamic>?) ?? const [];
    return DuelRoomSnapshot(
      roomCode: (json['roomCode'] as String?) ?? '',
      dateKey: (json['dateKey'] as String?) ?? '',
      seed: (json['seed'] as num?)?.toInt() ?? 0,
      status: status,
      createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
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
  final int? startsAtMs;
  final int serverNowMs;
  final List<DuelPlayerProgress> players;

  String shareUrl() => 'https://cuhela-api.kilerce.workers.dev/d/$roomCode';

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
        if (uri.pathSegments.length >= 2 &&
            uri.pathSegments.first.toLowerCase() == 'd') {
          text = uri.pathSegments[1];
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
