import 'package:flutter/material.dart';

import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../domain/medrese_catalog.dart';
import '../../world_25d/lobby_island_state.dart';
import '../../world_25d/town_25d_world_view.dart';
import '../../world_25d/town_loot_models.dart';

/// Full-bleed 2.5D Şanlıurfa/Harran Medrese journey world delegating to
/// [Town25dWorldView] while preserving the public lobby contract.
class IsometricJourneyWorld extends StatelessWidget {
  const IsometricJourneyWorld({
    super.key,
    required this.packs,
    required this.progress,
    required this.nickname,
    required this.onSelectPack,
    required this.onEnterMedrese,
    required this.onLockedMedreseTap,
    this.worldController,
    this.selectedAnchorId,
    this.daily27Completed = false,
    this.isPlusActive = false,
    this.progressedAnchorIds = const {},
    this.completedAnchorIds = const {},
    this.activePackAnchorId,
    this.lootDrops = const [],
    this.onCheckHarvestAt,
    this.onLandmarkTap,
    this.onWalkStarted,
    this.onWalkEnded,
    this.onEnterDaily27,
    this.onClearSelection,
  });

  final List<QuotePack> packs;
  final PlayerProgress progress;
  final String nickname;
  final Future<void> Function(String packId) onSelectPack;
  final Future<void> Function(QuotePack pack) onEnterMedrese;
  final void Function(QuotePack pack, MedreseSpec spec) onLockedMedreseTap;
  final TownWorldController? worldController;
  final String? selectedAnchorId;
  final bool daily27Completed;
  final bool isPlusActive;
  final Set<String> progressedAnchorIds;
  final Set<String> completedAnchorIds;
  final String? activePackAnchorId;
  final List<TownLootDrop> lootDrops;
  final Future<TownLootCollectionResult> Function(Offset halilNorm)? onCheckHarvestAt;
  final ValueChanged<TownLandmarkTap>? onLandmarkTap;
  final ValueChanged<String>? onWalkStarted;
  final void Function({String? arrivalNotice})? onWalkEnded;
  final Future<void> Function()? onEnterDaily27;
  final VoidCallback? onClearSelection;

  @override
  Widget build(BuildContext context) {
    return Town25dWorldView(
      packs: packs,
      progress: progress,
      nickname: nickname,
      onSelectPack: onSelectPack,
      onEnterMedrese: onEnterMedrese,
      onLockedMedreseTap: onLockedMedreseTap,
      worldController: worldController,
      selectedAnchorId: selectedAnchorId,
      daily27Completed: daily27Completed,
      isPlusActive: isPlusActive,
      progressedAnchorIds: progressedAnchorIds,
      completedAnchorIds: completedAnchorIds,
      activePackAnchorId: activePackAnchorId,
      lootDrops: lootDrops,
      onCheckHarvestAt: onCheckHarvestAt,
      onLandmarkTap: onLandmarkTap,
      onWalkStarted: onWalkStarted,
      onWalkEnded: onWalkEnded,
      onEnterDaily27: onEnterDaily27,
      onClearSelection: onClearSelection,
    );
  }
}
