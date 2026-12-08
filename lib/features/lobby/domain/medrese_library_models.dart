import 'dart:convert';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import '../../../data/models/player_progress.dart';
import '../../../data/models/puzzle_level.dart';
import 'medrese_catalog.dart';

/// Single session book standing on an Eser shelf in the 3D Medrese Library.
@immutable
class MedreseLibraryBookDto {
  const MedreseLibraryBookDto({
    required this.sessionIndex,
    required this.sessionNumber,
    required this.sessionKey,
    required this.completedQuotes,
    required this.totalQuotes,
    required this.earnedStars,
    required this.unlocked,
    required this.isCurrent,
  });

  final int sessionIndex;
  final int sessionNumber;
  final String sessionKey;
  final int completedQuotes;
  final int totalQuotes;
  final int earnedStars;
  final bool unlocked;
  final bool isCurrent;

  Map<String, dynamic> toJson() => {
        'sessionIndex': sessionIndex,
        'sessionNumber': sessionNumber,
        'sessionKey': sessionKey,
        'completedQuotes': completedQuotes,
        'totalQuotes': totalQuotes,
        'earnedStars': earnedStars,
        'unlocked': unlocked,
        'isCurrent': isCurrent,
      };
}

/// Single historical Eser shelf holding all of its session books.
@immutable
class MedreseLibraryShelfDto {
  const MedreseLibraryShelfDto({
    required this.packId,
    required this.title,
    required this.medreseShortName,
    required this.medreseName,
    required this.city,
    required this.yearLabel,
    required this.accentHex,
    required this.unlocked,
    required this.price,
    required this.earnedStars,
    required this.maxStars,
    required this.books,
  });

  final String packId;
  final String title;
  final String medreseShortName;
  final String medreseName;
  final String city;
  final String yearLabel;
  final String accentHex;
  final bool unlocked;
  final int price;
  final int earnedStars;
  final int maxStars;
  final List<MedreseLibraryBookDto> books;

  MedreseLibraryBookDto? get currentBook =>
      books.where((b) => b.isCurrent).firstOrNull ?? books.firstOrNull;

  Map<String, dynamic> toJson() => {
        'packId': packId,
        'title': title,
        'medreseShortName': medreseShortName,
        'medreseName': medreseName,
        'city': city,
        'yearLabel': yearLabel,
        'accentHex': accentHex,
        'unlocked': unlocked,
        'price': price,
        'earnedStars': earnedStars,
        'maxStars': maxStars,
        'books': [for (final b in books) b.toJson()],
      };
}

/// Complete 23-shelf state synchronized between Flutter and Three.js WebGL2.
@immutable
class MedreseLibraryPayload {
  const MedreseLibraryPayload({
    required this.focusedPackId,
    required this.runnerBonusSeconds,
    required this.shelves,
  });

  final String focusedPackId;
  final int runnerBonusSeconds;
  final List<MedreseLibraryShelfDto> shelves;

  int shelfIndexOf(String packId) {
    final idx = shelves.indexWhere((s) => s.packId == packId);
    return idx < 0 ? 0 : idx;
  }

  MedreseLibraryShelfDto? shelfById(String packId) =>
      shelves.where((s) => s.packId == packId).firstOrNull ?? shelves.firstOrNull;

  Map<String, dynamic> toJson() => {
        'focusedPackId': focusedPackId,
        'runnerBonusSeconds': runnerBonusSeconds,
        'shelves': [for (final s in shelves) s.toJson()],
      };

  String toJsonString() => jsonEncode(toJson());

  /// Maps all packs -> Eser shelves and sessions -> books using SSOT catalog.
  factory MedreseLibraryPayload.fromState({
    required List<QuotePack> packs,
    required PlayerProgress progress,
    required bool isPlusActive,
    required List<PuzzleLevel> Function(String packId) levelsForPack,
    required String focusedPackId,
    required int runnerBonusSeconds,
  }) {
    final shelves = <MedreseLibraryShelfDto>[];
    for (var i = 0; i < packs.length; i++) {
      final pack = packs[i];
      final spec = MedreseCatalog.forPack(pack, index: i);
      final sessions = MedreseCatalog.buildSessions(
        pack: pack,
        packLevels: levelsForPack(pack.id),
        progress: progress,
      );
      final unlocked =
          isPlusActive || pack.price == 0 || progress.unlockedPackIds.contains(pack.id);
      final earnedStars = sessions.fold<int>(0, (sum, n) => sum + n.earnedStars);
      final maxStars = math.max(3, sessions.length * 3);
      final rgbHex =
          (spec.primaryAccent.toARGB32() & 0xFFFFFF).toRadixString(16).padLeft(6, '0');

      shelves.add(
        MedreseLibraryShelfDto(
          packId: pack.id,
          title: pack.title,
          medreseShortName: spec.shortName,
          medreseName: spec.name,
          city: spec.city,
          yearLabel: spec.yearLabel,
          accentHex: '#$rgbHex',
          unlocked: unlocked,
          price: pack.price,
          earnedStars: earnedStars,
          maxStars: maxStars,
          books: [
            for (final n in sessions)
              MedreseLibraryBookDto(
                sessionIndex: n.sessionIndex,
                sessionNumber: n.sessionNumber,
                sessionKey: n.sessionKey,
                completedQuotes: n.completedQuotes,
                totalQuotes: n.totalQuotes,
                earnedStars: n.earnedStars,
                unlocked: unlocked && n.unlocked,
                isCurrent: unlocked && n.isCurrent,
              ),
          ],
        ),
      );
    }

    return MedreseLibraryPayload(
      focusedPackId: focusedPackId,
      runnerBonusSeconds: runnerBonusSeconds,
      shelves: shelves,
    );
  }
}

enum MedreseLibraryBridgeAction {
  shelfFocused,
  bookSelected,
  lockedShelfTapped,
  lockedBookTapped,
}

/// Interactive event posted from Three.js when user scrolls shelves or taps books.
@immutable
class MedreseLibraryBridgeEvent {
  const MedreseLibraryBridgeEvent({
    required this.action,
    required this.packId,
    this.sessionIndex,
    this.sessionNumber,
    this.sessionKey,
  });

  final MedreseLibraryBridgeAction action;
  final String packId;
  final int? sessionIndex;
  final int? sessionNumber;
  final String? sessionKey;

  static MedreseLibraryBridgeEvent? tryFromMap(Map<String, dynamic> decoded) {
    final packId = decoded['packId']?.toString();
    if (packId == null || packId.isEmpty) return null;
    final action = switch (decoded['action']?.toString()) {
      'shelfFocused' => MedreseLibraryBridgeAction.shelfFocused,
      'bookSelected' => MedreseLibraryBridgeAction.bookSelected,
      'lockedShelfTapped' => MedreseLibraryBridgeAction.lockedShelfTapped,
      'lockedBookTapped' => MedreseLibraryBridgeAction.lockedBookTapped,
      _ => null,
    };
    if (action == null) return null;
    return MedreseLibraryBridgeEvent(
      action: action,
      packId: packId,
      sessionIndex: _parseInt(decoded['sessionIndex']),
      sessionNumber: _parseInt(decoded['sessionNumber']),
      sessionKey: decoded['sessionKey']?.toString(),
    );
  }

  static int? _parseInt(Object? raw) {
    if (raw == null) return null;
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    return int.tryParse(raw.toString());
  }
}
