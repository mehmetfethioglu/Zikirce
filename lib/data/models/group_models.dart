import 'package:flutter/foundation.dart';

@immutable
class StudyGroupMember {
  const StudyGroupMember({
    required this.playerId,
    required this.nickname,
    required this.weeklyScore,
    required this.rank,
    required this.isCurrentPlayer,
  });

  factory StudyGroupMember.fromJson(Map<String, dynamic> json) {
    return StudyGroupMember(
      playerId: (json['playerId'] as String?) ?? '',
      nickname: (json['nickname'] as String?) ?? 'Okur',
      weeklyScore: (json['weeklyScore'] as num?)?.toInt() ?? 0,
      rank: (json['rank'] as num?)?.toInt() ?? 0,
      isCurrentPlayer: (json['isCurrentPlayer'] as bool?) ?? false,
    );
  }

  final String playerId;
  final String nickname;
  final int weeklyScore;
  final int rank;
  final bool isCurrentPlayer;
}

@immutable
class StudyGroupSummary {
  const StudyGroupSummary({
    required this.groupCode,
    required this.name,
    required this.memberCount,
    required this.maxMembers,
    required this.isOwner,
    required this.entries,
  });

  factory StudyGroupSummary.fromJson(Map<String, dynamic> json) {
    final rawEntries = (json['entries'] as List<dynamic>?) ?? const [];
    return StudyGroupSummary(
      groupCode: (json['groupCode'] as String?) ?? '',
      name: (json['name'] as String?) ?? 'Ders Halkası',
      memberCount: (json['memberCount'] as num?)?.toInt() ?? rawEntries.length,
      maxMembers: (json['maxMembers'] as num?)?.toInt() ?? 30,
      isOwner: (json['isOwner'] as bool?) ?? false,
      entries: List<StudyGroupMember>.unmodifiable(
        rawEntries
            .whereType<Map<String, dynamic>>()
            .map(StudyGroupMember.fromJson),
      ),
    );
  }

  final String groupCode;
  final String name;
  final int memberCount;
  final int maxMembers;
  final bool isOwner;
  final List<StudyGroupMember> entries;
}

@immutable
class StudyGroupActionResult {
  const StudyGroupActionResult({
    required this.ok,
    required this.message,
    this.groupCode,
    this.groupName,
  });

  final bool ok;
  final String message;
  final String? groupCode;
  final String? groupName;
}
