import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../data/models/player_progress.dart';
import '../../../data/models/puzzle_level.dart';
import 'medrese_specs_data.dart';

/// 23 distinct historical architectural silhouettes across the Islamic scholarly tradition.
enum MedreseArchStyle {
  courtyardArch,
  tripleMinaret,
  seljukPortal,
  closedDome,
  carvedGate,
  turquoiseDome,
  tiledIwan,
  flutedMinaret,
  twinTurquoiseMinarets,
  octagonalDrum,
  erzurumTwinTower,
  observatoryTower,
  conicalKumbet,
  earlyOttomanU,
  emeraldVault,
  samarkandPishtaqs,
  spiralMinaret,
  eightDomes,
  shifaCourtyard,
  sinanGrandDome,
  mountainCitadel,
  neoOttomanFacade,
  modernGlassDome,
}

@immutable
class MedreseSpec {
  const MedreseSpec({
    required this.orderNumber,
    required this.packId,
    required this.name,
    required this.shortName,
    required this.city,
    required this.year,
    required this.yearLabel,
    required this.eraCode,
    required this.eraLabel,
    required this.archStyle,
    required this.primaryAccent,
    required this.secondaryAccent,
    required this.description,
  });

  final int orderNumber;
  final String packId;
  final String name;
  final String shortName;
  final String city;
  final int year;
  final String yearLabel;
  final String eraCode;
  final String eraLabel;
  final MedreseArchStyle archStyle;
  final Color primaryAccent;
  final Color secondaryAccent;
  final String description;
}

@immutable
class MedreseSessionNodeData {
  const MedreseSessionNodeData({
    required this.sessionIndex,
    required this.sessionNumber,
    required this.sessionKey,
    required this.anchorQuoteId,
    required this.quoteIds,
    required this.completedQuotes,
    required this.totalQuotes,
    required this.earnedStars,
    required this.unlocked,
    required this.isCurrent,
  });

  final int sessionIndex;
  final int sessionNumber;
  final String sessionKey;
  final int anchorQuoteId;
  final List<int> quoteIds;
  final int completedQuotes;
  final int totalQuotes;
  final int earnedStars;
  final bool unlocked;
  final bool isCurrent;
}

/// OCP registry mapping all 23 corpus packs systematically and chronologically
/// from 859 to modern era across 4 scholarly periods.
abstract final class MedreseCatalog {
  static List<MedreseSpec> get allSpecs => kHistoricalMedreseSpecs;

  static final Map<String, MedreseSpec> _byPackId = {
    for (final spec in kHistoricalMedreseSpecs) spec.packId: spec,
  };

  static MedreseSpec forPack(QuotePack pack, {int index = 0}) {
    final hit = _byPackId[pack.id];
    if (hit != null) return hit;
    final safeIdx = index < 0 ? 0 : index % kHistoricalMedreseSpecs.length;
    return kHistoricalMedreseSpecs[safeIdx];
  }

  static MedreseSpec? byPackId(String packId) => _byPackId[packId];

  static List<MedreseSessionNodeData> buildSessions({
    required QuotePack pack,
    required List<PuzzleLevel> packLevels,
    required PlayerProgress progress,
    int maxSessions = 20,
  }) {
    if (packLevels.isEmpty) return const [];
    final chunkSize = progress.selectedSessionQuoteCount.clamp(3, 6);
    final rawChunks = <List<PuzzleLevel>>[];
    for (var i = 0; i < packLevels.length; i += chunkSize) {
      final end = math.min(i + chunkSize, packLevels.length);
      rawChunks.add(packLevels.sublist(i, end));
      if (rawChunks.length >= maxSessions) break;
    }

    final provisional = <_ProvisionalSession>[];
    for (var i = 0; i < rawChunks.length; i++) {
      final chunk = rawChunks[i];
      final key = '${pack.id}:$i';
      final done =
          chunk.where((l) => progress.completedLevelIds.contains(l.id)).length;
      final savedStars = progress.sessionStars[key];
      final fallbackStars = done == 0
          ? 0
          : (done >= chunk.length ? 3 : (done * 2 >= chunk.length ? 2 : 1));
      final stars = (savedStars ?? fallbackStars).clamp(0, 3);
      provisional.add(
        _ProvisionalSession(
          index: i,
          key: key,
          chunk: chunk,
          done: done,
          stars: stars,
        ),
      );
    }

    var currentIdx = 0;
    final unlockedFlags = List<bool>.filled(provisional.length, false);
    for (var i = 0; i < provisional.length; i++) {
      final prev = i == 0 ? null : provisional[i - 1];
      final unlocked = i == 0 ||
          (unlockedFlags[i - 1] &&
              prev != null &&
              (prev.stars > 0 || prev.done > 0));
      unlockedFlags[i] = unlocked;
      if (unlocked && provisional[i].stars < 3) {
        currentIdx = i;
      } else if (unlocked && i == provisional.length - 1) {
        currentIdx = i;
      }
    }
    for (var i = 0; i < provisional.length; i++) {
      if (unlockedFlags[i] &&
          provisional[i].stars == 0 &&
          provisional[i].done == 0) {
        currentIdx = i;
        break;
      }
    }

    return [
      for (var i = 0; i < provisional.length; i++)
        MedreseSessionNodeData(
          sessionIndex: i,
          sessionNumber: i + 1,
          sessionKey: provisional[i].key,
          anchorQuoteId: provisional[i].chunk.first.id,
          quoteIds:
              provisional[i].chunk.map((l) => l.id).toList(growable: false),
          completedQuotes: provisional[i].done,
          totalQuotes: provisional[i].chunk.length,
          earnedStars: provisional[i].stars,
          unlocked: unlockedFlags[i],
          isCurrent: i == currentIdx,
        ),
    ];
  }
}

class _ProvisionalSession {
  const _ProvisionalSession({
    required this.index,
    required this.key,
    required this.chunk,
    required this.done,
    required this.stars,
  });

  final int index;
  final String key;
  final List<PuzzleLevel> chunk;
  final int done;
  final int stars;
}
