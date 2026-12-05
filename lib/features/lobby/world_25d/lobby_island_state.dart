import 'dart:math' as math;
import 'dart:ui' show Offset;

import 'package:flutter/foundation.dart';

import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../domain/medrese_catalog.dart';
import 'town_25d_overlays.dart';
import 'town_map_data.dart';

enum LobbyIslandMode {
  stats,
  landmark,
  walking,
  notice,
}

@immutable
class TownLandmarkTap {
  const TownLandmarkTap({
    required this.anchor,
    required this.isUnlocked,
    this.pack,
    this.spec,
  });

  final TownBuildingAnchor anchor;
  final bool isUnlocked;
  final QuotePack? pack;
  final MedreseSpec? spec;
}

@immutable
class LobbyIslandState {
  const LobbyIslandState._({
    required this.mode,
    this.anchorId,
    this.kind,
    this.title = '',
    this.subtitle = '',
    this.actionLabel = '',
    this.isLocked = false,
    this.pack,
    this.spec,
  });

  const LobbyIslandState.stats() : this._(mode: LobbyIslandMode.stats);

  const LobbyIslandState.landmark({
    required String anchorId,
    required TownLandmarkKind kind,
    required String title,
    required String subtitle,
    required String actionLabel,
    required bool isLocked,
    QuotePack? pack,
    MedreseSpec? spec,
  }) : this._(
          mode: LobbyIslandMode.landmark,
          anchorId: anchorId,
          kind: kind,
          title: title,
          subtitle: subtitle,
          actionLabel: actionLabel,
          isLocked: isLocked,
          pack: pack,
          spec: spec,
        );

  const LobbyIslandState.walking({
    required String anchorId,
    required TownLandmarkKind kind,
    required String title,
    String subtitle = '',
  }) : this._(
          mode: LobbyIslandMode.walking,
          anchorId: anchorId,
          kind: kind,
          title: title,
          subtitle: subtitle,
        );

  const LobbyIslandState.notice({
    required String title,
    String subtitle = '',
  }) : this._(
          mode: LobbyIslandMode.notice,
          title: title,
          subtitle: subtitle,
        );

  final LobbyIslandMode mode;
  final String? anchorId;
  final TownLandmarkKind? kind;
  final String title;
  final String subtitle;
  final String actionLabel;
  final bool isLocked;
  final QuotePack? pack;
  final MedreseSpec? spec;
}

/// Builds the expanded Dynamic Island state for a tapped [TownLandmarkTap].
LobbyIslandState buildLandmarkIslandState({
  required TownLandmarkTap tap,
  required PlayerProgress progress,
  required String todayKey,
  required List<PuzzleLevel> Function(String packId) levelsForPack,
}) {
  final anchor = tap.anchor;
  if (anchor.kind == TownLandmarkKind.daily27) {
    final doneToday = progress.completedDailyDates.contains(todayKey);
    return LobbyIslandState.landmark(
      anchorId: anchor.id,
      kind: TownLandmarkKind.daily27,
      title: 'Balıklıgöl • 27 Soru',
      subtitle: doneToday ? 'Bugünkü meydan okuma tamamlandı' : '27 harflik günlük hikmet turu',
      actionLabel: doneToday ? 'Tekrar' : 'Başla',
      isLocked: false,
    );
  }
  if (anchor.kind == TownLandmarkKind.monument) {
    return LobbyIslandState.landmark(
      anchorId: anchor.id,
      kind: TownLandmarkKind.monument,
      title: 'Göbeklitepe',
      subtitle: 'Şanlıurfa • M.Ö. 9600 • Tarihin Sıfır Noktası',
      actionLabel: 'Gez',
      isLocked: false,
    );
  }
  final pack = tap.pack;
  final spec = tap.spec;
  if (pack == null || spec == null) return const LobbyIslandState.stats();
  final levels = levelsForPack(pack.id);
  final solved = levels.where((l) => progress.completedLevelIds.contains(l.id)).length;
  final subtitle = tap.isUnlocked
      ? '${pack.title} • ${spec.city} (${spec.yearLabel}) • $solved/${levels.length}'
      : '${pack.title} • ${pack.price} Akçe';

  return LobbyIslandState.landmark(
    anchorId: anchor.id,
    kind: TownLandmarkKind.medrese,
    title: spec.name,
    subtitle: subtitle,
    actionLabel: tap.isUnlocked ? 'Gir' : 'Kilidi Aç',
    isLocked: !tap.isUnlocked,
    pack: pack,
    spec: spec,
  );
}

/// Resolves an active [TownBuildingAnchor] into its pack/spec metadata and unlock status.
TownLandmarkTap? resolveTownLandmarkTap({
  required TownBuildingAnchor anchor,
  required TownMapData mapData,
  required List<QuotePack> packs,
  required PlayerProgress progress,
  bool isPlusActive = false,
}) {
  if (anchor.kind != TownLandmarkKind.medrese) {
    return TownLandmarkTap(anchor: anchor, isUnlocked: true);
  }
  final idx = mapData.medreseAnchors.indexWhere((b) => b.id == anchor.id);
  if (idx < 0 || idx >= packs.length) return null;
  final pack = packs[idx];
  return TownLandmarkTap(
    anchor: anchor,
    isUnlocked: isPlusActive || progress.unlockedPackIds.contains(pack.id),
    pack: pack,
    spec: MedreseCatalog.forPack(pack, index: idx),
  );
}

/// Computes active landmarks, unlocked IDs, and semantic hotspots for [TownInteractiveStage].
({
  List<TownBuildingAnchor> landmarks,
  Set<String> unlockedIds,
  List<TownHotspotItem> hotspots,
}) buildTownStageDescriptors({
  required TownMapData mapData,
  required List<QuotePack> packs,
  required PlayerProgress progress,
  bool isPlusActive = false,
}) {
  final medreseAnchors = mapData.medreseAnchors;
  final medreseCount = math.min(packs.length, medreseAnchors.length);
  final landmarks = [
    ...medreseAnchors.take(medreseCount),
    ...mapData.buildings.where((b) => b.kind != TownLandmarkKind.medrese),
  ];
  final unlockedIds = <String>{
    for (var i = 0; i < medreseCount; i++)
      if (isPlusActive || progress.unlockedPackIds.contains(packs[i].id))
        medreseAnchors[i].id,
  };
  final hotspots = [
    for (final a in landmarks)
      TownHotspotItem(
        anchor: a,
        semanticLabel: switch (a.kind) {
          TownLandmarkKind.medrese =>
            resolveTownLandmarkTap(anchor: a, mapData: mapData, packs: packs, progress: progress)
                    ?.spec
                    ?.name ??
                a.id,
          TownLandmarkKind.daily27 => 'Balıklıgöl 27 Soru',
          TownLandmarkKind.monument => 'Göbeklitepe',
        },
      ),
  ];
  return (landmarks: landmarks, unlockedIds: unlockedIds, hotspots: hotspots);
}

/// Computes progressed, completed, and active-pack anchor IDs for Yol A landmark lighting.
({
  Set<String> progressedIds,
  Set<String> completedIds,
  String? activePackAnchorId,
}) computeMedreseAnchorProgress({
  required TownMapData mapData,
  required List<QuotePack> packs,
  required PlayerProgress progress,
  required List<PuzzleLevel> Function(String packId) levelsForPack,
}) {
  final anchors = mapData.medreseAnchors;
  final count = math.min(packs.length, anchors.length);
  final progressedIds = <String>{};
  final completedIds = <String>{};
  String? activeAnchorId;

  for (var i = 0; i < count; i++) {
    final pack = packs[i];
    final anchorId = anchors[i].id;
    if (pack.id == progress.selectedPackId) {
      activeAnchorId = anchorId;
    }
    final levels = levelsForPack(pack.id);
    if (levels.isEmpty) continue;
    final solved = levels.where((l) => progress.completedLevelIds.contains(l.id)).length;
    if (solved >= levels.length) {
      completedIds.add(anchorId);
    } else if (solved > 0) {
      progressedIds.add(anchorId);
    }
  }
  return (
    progressedIds: progressedIds,
    completedIds: completedIds,
    activePackAnchorId: activeAnchorId,
  );
}

/// Coordinates imperative walk & recenter commands from the Dynamic Island to [Town25dWorldView].
class TownWorldController extends ChangeNotifier {
  String? _pendingWalkAnchorId;
  Offset? _pendingWalkPoint;
  bool _pendingRecenter = false;

  void walkToAnchor(String anchorId) {
    _pendingWalkAnchorId = anchorId;
    notifyListeners();
  }

  void walkToPoint(Offset targetNorm) {
    _pendingWalkPoint = targetNorm;
    notifyListeners();
  }

  String? consumeWalkAnchorId() {
    final id = _pendingWalkAnchorId;
    _pendingWalkAnchorId = null;
    return id;
  }

  Offset? consumeWalkPoint() {
    final pt = _pendingWalkPoint;
    _pendingWalkPoint = null;
    return pt;
  }

  void requestRecenter() {
    _pendingRecenter = true;
    notifyListeners();
  }

  bool consumeRecenter() {
    final v = _pendingRecenter;
    _pendingRecenter = false;
    return v;
  }
}
