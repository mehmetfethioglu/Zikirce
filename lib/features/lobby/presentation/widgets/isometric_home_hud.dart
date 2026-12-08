import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../progress/state/retention_engine.dart';
import '../../../puzzle/state/daily_quest_model.dart';
import '../../world_25d/lobby_dynamic_island.dart';
import '../../world_25d/lobby_island_state.dart';
import '../../world_25d/town_twilight_palette.dart';

/// Floating minimal HUD framing the Runner lobby world:
/// petroleum-glass Dynamic Island at top + icon-only circular action buttons at bottom.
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
    this.onOpenMedreses,
    this.onOpenLeaderboard,
    this.onOpenSettings,
    this.runnerTelemetry,
    this.isRunActive = false,
    required this.onIslandAction,
    required this.onIslandDismiss,
    this.showBottomActions = true,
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
  final VoidCallback? onOpenMedreses;
  final VoidCallback? onOpenLeaderboard;
  final VoidCallback? onOpenSettings;
  final LobbyRunnerTelemetry? runnerTelemetry;
  final bool isRunActive;
  final VoidCallback onIslandAction;
  final VoidCallback onIslandDismiss;
  final bool showBottomActions;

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
            runnerTelemetry: runnerTelemetry,
            isRunActive: isRunActive,
            onActionTap: onIslandAction,
            onDismiss: onIslandDismiss,
          ),
        ),
        if (showBottomActions)
          Padding(
            padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _BottomIconButton(
                  icon: Icons.inventory_2_rounded,
                  tooltip: 'Sandık',
                  highlightDot: chestReady,
                  onTap: onOpenRituals,
                ),
                _BottomIconButton(
                  icon: Icons.format_quote_rounded,
                  tooltip: 'Çözülen Sözler',
                  onTap: onOpenSolvedQuotes,
                ),
                _BottomIconButton(
                  icon: Icons.storefront_rounded,
                  tooltip: 'Atölye',
                  onTap: onOpenAtelier,
                ),
                if (onOpenMedreses != null)
                  _BottomIconButton(
                    icon: Icons.mosque_rounded,
                    tooltip: 'Medreseler',
                    onTap: onOpenMedreses!,
                  ),
                if (onOpenChallenge != null)
                  _BottomIconButton(
                    icon: Icons.sports_kabaddi_rounded,
                    tooltip: 'Arkadaşına Meydan Oku',
                    onTap: onOpenChallenge!,
                  ),
                if (onOpenLeaderboard != null)
                  _BottomIconButton(
                    icon: Icons.leaderboard_rounded,
                    tooltip: 'Sıralama',
                    onTap: onOpenLeaderboard!,
                  ),
                if (onOpenSettings != null)
                  _BottomIconButton(
                    icon: Icons.settings_rounded,
                    tooltip: 'Ayarlar',
                    onTap: onOpenSettings!,
                  ),
              ],
            ),
          )
        else
          const SizedBox.shrink(),
      ],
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
            width: 38,
            height: 38,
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
