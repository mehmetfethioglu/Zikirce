/// Role inside the user's Hafızlık Refik / Hoca companion circle.
enum HifzRefikRole {
  refik('Refik (Ders Arkadaşı)', '🤝'),
  hoca('Hoca / Dinleyici', '🎓'),
  talebe('Talebe', '📖');

  final String label;
  final String emoji;

  const HifzRefikRole(this.label, this.emoji);

  static HifzRefikRole fromName(String? raw) {
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return HifzRefikRole.refik;
  }
}

/// Resolution status of a cross-companion recitation check-in (Arz).
enum HifzArzStatus {
  pending('Dinletme Bekliyor'),
  approved('Onaylandı ✓'),
  needsReview('Tekrar Gerekli');

  final String label;

  const HifzArzStatus(this.label);

  static HifzArzStatus fromName(String? raw) {
    for (final v in values) {
      if (v.name == raw) return v;
    }
    return HifzArzStatus.pending;
  }
}

/// Companion profile synced via QR/link or added manually.
class HifzRefikMember {
  final String id;
  final String name;
  final HifzRefikRole role;
  final int currentPage;
  final int memorizedCount;
  final int streakDays;
  final int retentionPercent;
  final DateTime lastSyncedAt;
  final String inviteCode;

  const HifzRefikMember({
    required this.id,
    required this.name,
    required this.role,
    this.currentPage = 1,
    this.memorizedCount = 0,
    this.streakDays = 0,
    this.retentionPercent = 100,
    required this.lastSyncedAt,
    this.inviteCode = '',
  });

  HifzRefikMember copyWith({
    String? name,
    HifzRefikRole? role,
    int? currentPage,
    int? memorizedCount,
    int? streakDays,
    int? retentionPercent,
    DateTime? lastSyncedAt,
    String? inviteCode,
  }) {
    return HifzRefikMember(
      id: id,
      name: name ?? this.name,
      role: role ?? this.role,
      currentPage: currentPage ?? this.currentPage,
      memorizedCount: memorizedCount ?? this.memorizedCount,
      streakDays: streakDays ?? this.streakDays,
      retentionPercent: retentionPercent ?? this.retentionPercent,
      lastSyncedAt: lastSyncedAt ?? this.lastSyncedAt,
      inviteCode: inviteCode ?? this.inviteCode,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'role': role.name,
        'currentPage': currentPage,
        'memorizedCount': memorizedCount,
        'streakDays': streakDays,
        'retentionPercent': retentionPercent,
        'lastSyncedAt': lastSyncedAt.toIso8601String(),
        'inviteCode': inviteCode,
      };

  factory HifzRefikMember.fromJson(Map<String, dynamic> json) {
    return HifzRefikMember(
      id: json['id']?.toString() ?? 'refik_0',
      name: json['name']?.toString() ?? 'Refik',
      role: HifzRefikRole.fromName(json['role']?.toString()),
      currentPage: (json['currentPage'] as num?)?.toInt() ?? 1,
      memorizedCount: (json['memorizedCount'] as num?)?.toInt() ?? 0,
      streakDays: (json['streakDays'] as num?)?.toInt() ?? 0,
      retentionPercent: (json['retentionPercent'] as num?)?.toInt() ?? 100,
      lastSyncedAt: DateTime.tryParse(json['lastSyncedAt']?.toString() ?? '') ?? DateTime.now(),
      inviteCode: json['inviteCode']?.toString() ?? '',
    );
  }
}

/// Logged Arz (recitation submission / approval) between user and a companion.
class HifzArzSession {
  final String id;
  final String refikId;
  final String refikName;
  final int pageNumber;
  final String stageLabel;
  final double? accuracyPercent;
  final HifzArzStatus status;
  final String note;
  final String? audioPath;
  final DateTime createdAt;

  const HifzArzSession({
    required this.id,
    required this.refikId,
    required this.refikName,
    required this.pageNumber,
    required this.stageLabel,
    this.accuracyPercent,
    this.status = HifzArzStatus.pending,
    this.note = '',
    this.audioPath,
    required this.createdAt,
  });

  HifzArzSession copyWith({
    HifzArzStatus? status,
    String? note,
  }) {
    return HifzArzSession(
      id: id,
      refikId: refikId,
      refikName: refikName,
      pageNumber: pageNumber,
      stageLabel: stageLabel,
      accuracyPercent: accuracyPercent,
      status: status ?? this.status,
      note: note ?? this.note,
      audioPath: audioPath,
      createdAt: createdAt,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'refikId': refikId,
        'refikName': refikName,
        'pageNumber': pageNumber,
        'stageLabel': stageLabel,
        'accuracyPercent': accuracyPercent,
        'status': status.name,
        'note': note,
        'audioPath': audioPath,
        'createdAt': createdAt.toIso8601String(),
      };

  factory HifzArzSession.fromJson(Map<String, dynamic> json) {
    return HifzArzSession(
      id: json['id']?.toString() ?? 'arz_0',
      refikId: json['refikId']?.toString() ?? '',
      refikName: json['refikName']?.toString() ?? 'Refik',
      pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 582,
      stageLabel: json['stageLabel']?.toString() ?? 'Ham',
      accuracyPercent: (json['accuracyPercent'] as num?)?.toDouble(),
      status: HifzArzStatus.fromName(json['status']?.toString()),
      note: json['note']?.toString() ?? '',
      audioPath: json['audioPath']?.toString(),
      createdAt: DateTime.tryParse(json['createdAt']?.toString() ?? '') ?? DateTime.now(),
    );
  }
}

/// Persisted session-scoped state for Refik Circle & Arz tracking.
class HifzRefikState {
  final String myDisplayName;
  final List<HifzRefikMember> members;
  final List<HifzArzSession> arzHistory;

  const HifzRefikState({
    this.myDisplayName = 'Hafız Adayı',
    this.members = const [],
    this.arzHistory = const [],
  });

  HifzRefikState copyWith({
    String? myDisplayName,
    List<HifzRefikMember>? members,
    List<HifzArzSession>? arzHistory,
  }) {
    return HifzRefikState(
      myDisplayName: myDisplayName ?? this.myDisplayName,
      members: members ?? this.members,
      arzHistory: arzHistory ?? this.arzHistory,
    );
  }

  Map<String, dynamic> toJson() => {
        'myDisplayName': myDisplayName,
        'members': members.map((m) => m.toJson()).toList(),
        'arzHistory': arzHistory.map((s) => s.toJson()).toList(),
      };

  factory HifzRefikState.fromJson(Map<String, dynamic> json) {
    final rawMembers = json['members'] as List? ?? const [];
    final rawHistory = json['arzHistory'] as List? ?? const [];
    return HifzRefikState(
      myDisplayName: json['myDisplayName']?.toString() ?? 'Hafız Adayı',
      members: rawMembers
          .whereType<Map<String, dynamic>>()
          .map(HifzRefikMember.fromJson)
          .toList(),
      arzHistory: rawHistory
          .whereType<Map<String, dynamic>>()
          .map(HifzArzSession.fromJson)
          .toList(),
    );
  }
}

/// Encodes and parses `zikirce://refik?...` invites and Turkish Arz reports.
abstract final class HifzRefikCodec {
  static final RegExp _uriExtractRegex = RegExp(r'zikirce://refik\?[^\s]+');

  static String buildInviteUri({
    required String name,
    required HifzRefikRole role,
    required int currentPage,
    required int memorizedCount,
    required int streakDays,
    required int retentionPercent,
  }) {
    final cleanName = name.trim().isEmpty ? 'Hafız Adayı' : name.trim();
    return Uri(
      scheme: 'zikirce',
      host: 'refik',
      queryParameters: {
        'n': cleanName,
        'r': role.name,
        'p': currentPage.clamp(1, 604).toString(),
        'm': memorizedCount.clamp(0, 604).toString(),
        's': streakDays.clamp(0, 9999).toString(),
        'h': retentionPercent.clamp(0, 100).toString(),
      },
    ).toString();
  }

  static HifzRefikMember? parseInviteInput(String rawInput) {
    final match = _uriExtractRegex.firstMatch(rawInput.trim());
    if (match == null) return null;
    final uri = Uri.tryParse(match.group(0)!);
    if (uri == null || uri.host.toLowerCase() != 'refik') return null;

    final name = (uri.queryParameters['n'] ?? '').trim();
    if (name.isEmpty) return null;

    final role = HifzRefikRole.fromName(uri.queryParameters['r']);
    final currentPage = (int.tryParse(uri.queryParameters['p'] ?? '') ?? 1).clamp(1, 604);
    final memorized = (int.tryParse(uri.queryParameters['m'] ?? '') ?? 0).clamp(0, 604);
    final streak = (int.tryParse(uri.queryParameters['s'] ?? '') ?? 0).clamp(0, 9999);
    final retention = (int.tryParse(uri.queryParameters['h'] ?? '') ?? 100).clamp(0, 100);
    final idSlug = name.toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');

    return HifzRefikMember(
      id: 'refik_${idSlug}_${role.name}',
      name: name,
      role: role,
      currentPage: currentPage,
      memorizedCount: memorized,
      streakDays: streak,
      retentionPercent: retention,
      lastSyncedAt: DateTime.now(),
      inviteCode: uri.toString(),
    );
  }

  static String buildArzShareText({
    required String senderName,
    required String refikName,
    required int pageNumber,
    required String stageLabel,
    double? accuracyPercent,
    String? note,
  }) {
    final buf = StringBuffer()
      ..writeln('Selâmün aleyküm $refikName,')
      ..writeln('$senderName tarafından hafızlık dersi dinletme (Arz) bildirimi:')
      ..writeln('📖 Sayfa: $pageNumber ($stageLabel kademesi)');
    if (accuracyPercent != null) {
      buf.writeln('🎯 Dijital Hoca İsabeti: %${accuracyPercent.round()}');
    }
    if (note != null && note.trim().isNotEmpty) {
      buf.writeln('📝 Not: ${note.trim()}');
    }
    buf.write('Zikirce Refik Halkası üzerinden onaylayabilirsiniz.');
    return buf.toString();
  }
}
