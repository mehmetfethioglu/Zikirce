import 'package:flutter/foundation.dart';

/// 27 Soru meydan okuma daveti / derin bağlantı modeli.
@immutable
class ChallengeInvite {
  const ChallengeInvite({
    required this.dateKey,
    this.sessionIndex = 0,
    this.targetScore,
    this.customSeed,
    this.duelRoomCode,
  });

  final String dateKey;
  final int sessionIndex;
  final int? targetScore;
  final int? customSeed;
  final String? duelRoomCode;

  String toShortCode() {
    final compact = dateKey.replaceAll('-', '');
    if (targetScore != null && targetScore! > 0) {
      return '$compact-$sessionIndex-$targetScore';
    }
    return '$compact-$sessionIndex';
  }

  String toDisplayCode() => 'CUHELA-${toShortCode()}';

  String toShareUrl() =>
      'https://mehmetfethioglu.github.io/cuhela/duello/?davet=${toShortCode()}';

  String toDeepLink() => 'cuhela://challenge/${toShortCode()}';

  /// `https://.../duello/?davet=CODE`, `https://.../c/CODE`,
  /// `cuhela://challenge/CODE`, `CUHELA-CODE` veya `YYYYMMDD-S[-SCORE]`
  /// biçimlerini çözümler.
  static ChallengeInvite? tryParse(String raw) {
    var text = raw.trim();
    if (text.isEmpty) return null;

    final uri = Uri.tryParse(text);
    if (uri != null && uri.scheme.isNotEmpty) {
      final queryInvite = uri.queryParameters['davet'];
      if (queryInvite != null && queryInvite.trim().isNotEmpty) {
        text = queryInvite.trim();
      } else if (uri.scheme == 'cuhela' && uri.pathSegments.isNotEmpty) {
        text = uri.pathSegments.last;
      } else if (uri.pathSegments.length >= 2 && uri.pathSegments.first == 'c') {
        text = uri.pathSegments[1];
      } else if (uri.pathSegments.isNotEmpty) {
        text = uri.pathSegments.last;
      }
    }

    text = text.toUpperCase();
    if (text.startsWith('CUHELA-')) {
      text = text.substring('CUHELA-'.length);
    }

    final match = RegExp(r'^(\d{8})-(\d{1,2})(?:-(\d{1,6}))?$').firstMatch(text);
    if (match == null) return null;

    final d = match.group(1)!;
    final yyyy = d.substring(0, 4);
    final mm = d.substring(4, 6);
    final dd = d.substring(6, 8);
    final dateKey = '$yyyy-$mm-$dd';
    final parsed = DateTime.tryParse(dateKey);
    if (parsed == null ||
        parsed.year != int.parse(yyyy) ||
        parsed.month != int.parse(mm) ||
        parsed.day != int.parse(dd)) {
      return null;
    }

    final sessionIdx = int.parse(match.group(2)!).clamp(0, 99);
    final rawTarget = match.group(3);
    final targetScore = rawTarget == null ? null : int.parse(rawTarget);
    return ChallengeInvite(
      dateKey: dateKey,
      sessionIndex: sessionIdx,
      targetScore: targetScore,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is ChallengeInvite &&
      other.dateKey == dateKey &&
      other.sessionIndex == sessionIndex &&
      other.targetScore == targetScore &&
      other.customSeed == customSeed &&
      other.duelRoomCode == duelRoomCode;

  @override
  int get hashCode =>
      Object.hash(dateKey, sessionIndex, targetScore, customSeed, duelRoomCode);
}

@immutable
class DailyChallengeLaunchArgs {
  const DailyChallengeLaunchArgs({this.invite});

  final ChallengeInvite? invite;

  @override
  bool operator ==(Object other) =>
      other is DailyChallengeLaunchArgs && other.invite == invite;

  @override
  int get hashCode => invite.hashCode;
}
