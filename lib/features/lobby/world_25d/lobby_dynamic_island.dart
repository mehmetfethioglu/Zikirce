import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import 'lobby_island_state.dart';
import 'lobby_island_views.dart';
import 'town_twilight_palette.dart';

/// Top floating petroleum-glass strip acting as an Apple-style Dynamic Island:
/// shows player metrics at rest and morphs to display greetings or notices.
class LobbyDynamicIsland extends StatelessWidget {
  const LobbyDynamicIsland({
    super.key,
    required this.islandState,
    required this.nickname,
    required this.progress,
    required this.completedQuests,
    required this.totalQuests,
    required this.palette,
    required this.onAvatarTap,
    required this.onOpenQuests,
    required this.onOpenAtelier,
    required this.onActionTap,
    required this.onDismiss,
    this.runnerTelemetry,
    this.isRunActive = false,
  });

  final LobbyIslandState islandState;
  final String nickname;
  final PlayerProgress progress;
  final int completedQuests;
  final int totalQuests;
  final AppPalette palette;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenQuests;
  final VoidCallback onOpenAtelier;
  final VoidCallback onActionTap;
  final VoidCallback onDismiss;
  final LobbyRunnerTelemetry? runnerTelemetry;
  final bool isRunActive;

  @override
  Widget build(BuildContext context) {
    final isRunning = isRunActive && runnerTelemetry != null;
    final isExpanded = isRunning ||
        islandState.mode == LobbyIslandMode.notice ||
        runnerTelemetry != null;
    final radius = isExpanded ? 22.0 : 999.0;

    return AnimatedSize(
      duration: const Duration(milliseconds: 240),
      curve: Curves.easeOutCubic,
      alignment: Alignment.topCenter,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        padding: EdgeInsets.symmetric(
          horizontal: isExpanded ? 14 : 10,
          vertical: isExpanded ? 9 : 7,
        ),
        decoration: BoxDecoration(
          color: TownTwilightPalette.hudBg,
          borderRadius: BorderRadius.circular(radius),
          border: Border.all(
            color: (runnerTelemetry?.isLowTime ?? false)
                ? TownTwilightPalette.coral
                : TownTwilightPalette.hudBorder,
            width: 1.4,
          ),
          boxShadow: const [
            BoxShadow(
              color: Color(0x66091518),
              offset: Offset(0, 6),
              blurRadius: 16,
            ),
          ],
        ),
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: isRunning
              ? RunnerLiveIslandContent(
                  key: const ValueKey('island_running'),
                  telemetry: runnerTelemetry!,
                )
              : switch (islandState.mode) {
                  LobbyIslandMode.running || LobbyIslandMode.stats =>
                    StatsIslandContent(
                      key: const ValueKey('island_stats'),
                      nickname: nickname,
                      progress: progress,
                      completedQuests: completedQuests,
                      totalQuests: totalQuests,
                      palette: palette,
                      onAvatarTap: onAvatarTap,
                      onOpenQuests: onOpenQuests,
                      onOpenAtelier: onOpenAtelier,
                      runnerTelemetry: runnerTelemetry,
                    ),
                  LobbyIslandMode.notice => NoticeIslandContent(
                      key: ValueKey('island_notice_${islandState.title}'),
                      state: islandState,
                      palette: palette,
                      onDismiss: onDismiss,
                    ),
                },
        ),
      ),
    );
  }
}
