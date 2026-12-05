import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../progress/state/retention_engine.dart';
import '../../../puzzle/state/daily_quest_model.dart';
import '../../world_25d/lobby_dynamic_island.dart';
import '../../world_25d/lobby_island_state.dart';
import '../../world_25d/town_twilight_palette.dart';

/// Floating minimal 2.5D-world HUD: petroleum-glass Dynamic Island at the top
/// and icon-only circular action buttons (+ harvest pill when loot awaits) at the bottom.
class IsometricHomeHud extends StatelessWidget {
  const IsometricHomeHud({
    super.key,
    required this.nickname,
    required this.progress,
    required this.todayKey,
    required this.islandState,
    required this.onAvatarTap,
    required this.onOpenQuests,
    required this.onOpenAtelier,
    required this.onOpenRituals,
    required this.onOpenSolvedQuotes,
    this.onOpenChallenge,
    required this.onIslandAction,
    required this.onIslandDismiss,
    this.pendingLootCount = 0,
    this.onSweepHarvest,
  });

  final String nickname;
  final PlayerProgress progress;
  final String todayKey;
  final LobbyIslandState islandState;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenQuests;
  final VoidCallback onOpenAtelier;
  final VoidCallback onOpenRituals;
  final VoidCallback onOpenSolvedQuotes;
  final VoidCallback? onOpenChallenge;
  final VoidCallback onIslandAction;
  final VoidCallback onIslandDismiss;
  final int pendingLootCount;
  final VoidCallback? onSweepHarvest;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final quests = DailyQuestItem.fromProgress(progress, todayKey);
    final completedQuests = quests.where((q) => q.isCompleted).length;
    final chestReady = RetentionEngine.canClaimChestToday(progress, todayKey);

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: LobbyDynamicIsland(
            islandState: islandState,
            nickname: nickname,
            progress: progress,
            completedQuests: completedQuests,
            totalQuests: quests.length,
            palette: palette,
            onAvatarTap: onAvatarTap,
            onOpenQuests: onOpenQuests,
            onOpenAtelier: onOpenAtelier,
            onActionTap: onIslandAction,
            onDismiss: onIslandDismiss,
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
          child: Row(
            children: [
              _BottomIconButton(
                icon: Icons.inventory_2_rounded,
                tooltip: 'Sandık',
                highlightDot: chestReady,
                onTap: onOpenRituals,
              ),
              const SizedBox(width: 8),
              _BottomIconButton(
                icon: Icons.format_quote_rounded,
                tooltip: 'Çözülen Sözler',
                onTap: onOpenSolvedQuotes,
              ),
              const SizedBox(width: 8),
              _BottomIconButton(
                icon: Icons.storefront_rounded,
                tooltip: 'Atölye',
                onTap: onOpenAtelier,
              ),
              if (onOpenChallenge != null) ...[
                const SizedBox(width: 8),
                _BottomIconButton(
                  icon: Icons.sports_kabaddi_rounded,
                  tooltip: 'Arkadaşına Meydan Oku',
                  onTap: onOpenChallenge!,
                ),
              ],
              if (pendingLootCount > 0 && onSweepHarvest != null) ...[
                const SizedBox(width: 8),
                _HarvestSweepPill(
                  count: pendingLootCount,
                  onTap: onSweepHarvest!,
                ),
              ],
              const Spacer(),
            ],
          ),
        ),
      ],
    );
  }
}

class _HarvestSweepPill extends StatelessWidget {
  const _HarvestSweepPill({
    required this.count,
    required this.onTap,
  });

  final int count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Bereket Hasadını Topla',
      child: Semantics(
        button: true,
        label: 'Bereket Hasadını Topla',
        child: GestureDetector(
          key: const Key('lobby_harvest_pill'),
          onTap: onTap,
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [Color(0xFF28555F), Color(0xFF19373F)],
              ),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: TownTwilightPalette.gold, width: 1.4),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x55E7A84E),
                  blurRadius: 10,
                  offset: Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.toll_rounded,
                  size: 16,
                  color: TownTwilightPalette.gold,
                ),
                const SizedBox(width: 5),
                Text(
                  '$count',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: TownTwilightPalette.goldSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomIconButton extends StatelessWidget {
  const _BottomIconButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
    this.highlightDot = false,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;
  final bool highlightDot;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Semantics(
        button: true,
        label: tooltip,
        child: GestureDetector(
          onTap: onTap,
          child: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: TownTwilightPalette.hudSurface,
              shape: BoxShape.circle,
              border: Border.all(
                color: TownTwilightPalette.gold.withValues(alpha: 0.45),
                width: 1.3,
              ),
              boxShadow: const [
                BoxShadow(
                  color: Color(0x55091518),
                  offset: Offset(0, 3),
                  blurRadius: 8,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 19, color: TownTwilightPalette.goldSoft),
                if (highlightDot)
                  Positioned(
                    right: 7,
                    top: 7,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: TownTwilightPalette.coral,
                        shape: BoxShape.circle,
                        border: Border.all(color: TownTwilightPalette.hudSurface, width: 1.2),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
