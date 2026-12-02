import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../stats/presentation/widgets/player_avatar_widget.dart';
import 'lobby_island_state.dart';
import 'town_map_data.dart';

class StatsIslandContent extends StatelessWidget {
  const StatsIslandContent({
    super.key,
    required this.nickname,
    required this.progress,
    required this.completedQuests,
    required this.totalQuests,
    required this.palette,
    required this.onAvatarTap,
    required this.onOpenQuests,
    required this.onOpenAtelier,
  });

  final String nickname;
  final PlayerProgress progress;
  final int completedQuests;
  final int totalQuests;
  final AppPalette palette;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenQuests;
  final VoidCallback onOpenAtelier;

  @override
  Widget build(BuildContext context) {
    final allDone = completedQuests == totalQuests;
    return Row(
      children: [
        Semantics(
          button: true,
          label: 'Profili aç',
          child: GestureDetector(
            key: const Key('lobby_profile_avatar'),
            onTap: onAvatarTap,
            child: PlayerAvatarWidget(nickname: nickname, progress: progress, size: 32),
          ),
        ),
        const SizedBox(width: 8),
        _MetricChip(Icons.star_rounded, palette.accent, '${progress.totalStarsEarned}', palette),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: onOpenAtelier,
          child: _MetricChip(Icons.toll_rounded, palette.warm, '${progress.coins}', palette),
        ),
        if (progress.streakDays > 0) ...[
          const SizedBox(width: 10),
          _MetricChip(Icons.local_fire_department_rounded, palette.coral, '${progress.streakDays}', palette),
        ],
        const Spacer(),
        InkWell(
          onTap: onOpenQuests,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: allDone ? palette.accent : palette.accentSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.flag_rounded, size: 13, color: allDone ? Colors.white : palette.accent),
                const SizedBox(width: 4),
                Text(
                  '$completedQuests/$totalQuests',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: allDone ? Colors.white : palette.accent,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class LandmarkIslandContent extends StatelessWidget {
  const LandmarkIslandContent({
    super.key,
    required this.state,
    required this.palette,
    required this.onActionTap,
    required this.onDismiss,
  });

  final LobbyIslandState state;
  final AppPalette palette;
  final VoidCallback onActionTap;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final IconData icon;
    final Color iconBg;
    if (state.kind == TownLandmarkKind.daily27) {
      icon = Icons.water_rounded;
      iconBg = const Color(0xFF1F7A8C);
    } else if (state.kind == TownLandmarkKind.monument) {
      icon = Icons.temple_hindu_rounded;
      iconBg = const Color(0xFF8C6239);
    } else if (state.isLocked) {
      icon = Icons.lock_rounded;
      iconBg = palette.inkMuted;
    } else {
      icon = Icons.mosque_rounded;
      iconBg = state.spec?.primaryAccent ?? palette.accent;
    }

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconBg.withValues(alpha: 0.14),
            shape: BoxShape.circle,
            border: Border.all(color: iconBg.withValues(alpha: 0.4)),
          ),
          child: Icon(icon, size: 18, color: iconBg),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w900, color: palette.ink),
              ),
              if (state.subtitle.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  state.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.0, fontWeight: FontWeight.w700, color: palette.inkMuted),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(width: 8),
        GestureDetector(
          key: const Key('island_action_button'),
          onTap: onActionTap,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 7),
            decoration: BoxDecoration(
              color: state.isLocked ? palette.warm : palette.accent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              state.actionLabel,
              style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w900, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          key: const Key('island_close_button'),
          onTap: onDismiss,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Icon(Icons.close_rounded, size: 17, color: palette.inkMuted),
          ),
        ),
      ],
    );
  }
}

class WalkingIslandContent extends StatelessWidget {
  const WalkingIslandContent({super.key, required this.state, required this.palette});

  final LobbyIslandState state;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 30,
          height: 30,
          decoration: BoxDecoration(color: palette.accentSoft, shape: BoxShape.circle),
          child: Icon(Icons.directions_walk_rounded, size: 17, color: palette.accent),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            'Halil yürüyor → ${state.title}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800, color: palette.ink),
          ),
        ),
      ],
    );
  }
}

class NoticeIslandContent extends StatelessWidget {
  const NoticeIslandContent({
    super.key,
    required this.state,
    required this.palette,
    required this.onDismiss,
  });

  final LobbyIslandState state;
  final AppPalette palette;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(color: palette.warm.withValues(alpha: 0.16), shape: BoxShape.circle),
          child: Icon(Icons.auto_awesome_rounded, size: 17, color: palette.warm),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                state.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: palette.ink),
              ),
              if (state.subtitle.isNotEmpty)
                Text(
                  state.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11.0, fontWeight: FontWeight.w700, color: palette.inkMuted),
                ),
            ],
          ),
        ),
        GestureDetector(
          key: const Key('island_close_button'),
          onTap: onDismiss,
          child: Padding(
            padding: const EdgeInsets.all(5),
            child: Icon(Icons.close_rounded, size: 17, color: palette.inkMuted),
          ),
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip(this.icon, this.iconColor, this.text, this.palette);
  final IconData icon;
  final Color iconColor;
  final String text;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 3),
          Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: palette.ink)),
        ],
      );
}
