import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../progress/state/retention_engine.dart';
import '../../../puzzle/state/daily_quest_model.dart';
import '../../world_25d/lobby_dynamic_island.dart';
import '../../world_25d/lobby_island_state.dart';

/// Floating minimal 2.5D-world HUD: Dynamic Island at the top and icon-only
/// circular action buttons at the bottom so the map remains uncluttered.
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
                palette: palette,
                onTap: onOpenRituals,
              ),
              const SizedBox(width: 8),
              _BottomIconButton(
                icon: Icons.format_quote_rounded,
                tooltip: 'Çözülen Sözler',
                palette: palette,
                onTap: onOpenSolvedQuotes,
              ),
              const SizedBox(width: 8),
              _BottomIconButton(
                icon: Icons.storefront_rounded,
                tooltip: 'Atölye',
                palette: palette,
                onTap: onOpenAtelier,
              ),
              if (onOpenChallenge != null) ...[
                const SizedBox(width: 8),
                _BottomIconButton(
                  icon: Icons.sports_kabaddi_rounded,
                  tooltip: 'Arkadaşına Meydan Oku',
                  palette: palette,
                  onTap: onOpenChallenge!,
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

class _BottomIconButton extends StatelessWidget {
  const _BottomIconButton({
    required this.icon,
    required this.tooltip,
    required this.palette,
    required this.onTap,
    this.highlightDot = false,
  });

  final IconData icon;
  final String tooltip;
  final AppPalette palette;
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
              color: palette.surface.withValues(alpha: 0.94),
              shape: BoxShape.circle,
              border: Border.all(color: palette.inkOutline, width: 1.3),
              boxShadow: [
                BoxShadow(
                  color: palette.ink.withValues(alpha: 0.14),
                  offset: const Offset(0, 3),
                  blurRadius: 6,
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Icon(icon, size: 19, color: palette.accent),
                if (highlightDot)
                  Positioned(
                    right: 7,
                    top: 7,
                    child: Container(
                      width: 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: palette.coral,
                        shape: BoxShape.circle,
                        border: Border.all(color: palette.surface, width: 1.2),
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
