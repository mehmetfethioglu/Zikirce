import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../stats/presentation/widgets/player_avatar_widget.dart';
import 'lobby_island_state.dart';
import 'town_map_data.dart';
import 'town_twilight_palette.dart';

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
        _MetricChip(Icons.star_rounded, TownTwilightPalette.emeraldGlow, '${progress.totalStarsEarned}'),
        const SizedBox(width: 10),
        GestureDetector(
          onTap: onOpenAtelier,
          child: _MetricChip(Icons.toll_rounded, TownTwilightPalette.gold, '${progress.coins}'),
        ),
        if (progress.streakDays > 0) ...[
          const SizedBox(width: 10),
          _MetricChip(Icons.local_fire_department_rounded, TownTwilightPalette.coral, '${progress.streakDays}'),
        ],
        const Spacer(),
        InkWell(
          onTap: onOpenQuests,
          borderRadius: BorderRadius.circular(999),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: allDone
                  ? TownTwilightPalette.emerald
                  : TownTwilightPalette.emerald.withValues(alpha: 0.28),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: TownTwilightPalette.emeraldGlow.withValues(alpha: 0.55),
                width: 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.flag_rounded,
                  size: 13,
                  color: allDone ? Colors.white : TownTwilightPalette.goldSoft,
                ),
                const SizedBox(width: 4),
                Text(
                  '$completedQuests/$totalQuests',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w900,
                    color: allDone ? Colors.white : TownTwilightPalette.hudText,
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
      iconBg = const Color(0xFF42C4DC);
    } else if (state.kind == TownLandmarkKind.monument) {
      icon = Icons.temple_hindu_rounded;
      iconBg = TownTwilightPalette.gold;
    } else if (state.isLocked) {
      icon = Icons.lock_rounded;
      iconBg = TownTwilightPalette.hudTextMuted;
    } else {
      icon = Icons.mosque_rounded;
      iconBg = TownTwilightPalette.emeraldGlow;
    }

    return Row(
      children: [
        Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: iconBg.withValues(alpha: 0.18),
            shape: BoxShape.circle,
            border: Border.all(color: iconBg.withValues(alpha: 0.55)),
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
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: TownTwilightPalette.hudText,
                ),
              ),
              if (state.subtitle.isNotEmpty) ...[
                const SizedBox(height: 1),
                Text(
                  state.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w700,
                    color: TownTwilightPalette.hudTextMuted,
                  ),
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
              color: state.isLocked ? TownTwilightPalette.gold : TownTwilightPalette.emerald,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              state.actionLabel,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: state.isLocked ? const Color(0xFF162E35) : Colors.white,
              ),
            ),
          ),
        ),
        const SizedBox(width: 4),
        GestureDetector(
          key: const Key('island_close_button'),
          onTap: onDismiss,
          child: const Padding(
            padding: EdgeInsets.all(5),
            child: Icon(Icons.close_rounded, size: 17, color: TownTwilightPalette.hudTextMuted),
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
          decoration: BoxDecoration(
            color: TownTwilightPalette.emerald.withValues(alpha: 0.25),
            shape: BoxShape.circle,
          ),
          child: const Icon(
            Icons.directions_walk_rounded,
            size: 17,
            color: TownTwilightPalette.goldSoft,
          ),
        ),
        const SizedBox(width: 9),
        Expanded(
          child: Text(
            'Halil yürüyor → ${state.title}',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: TownTwilightPalette.hudText,
            ),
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
          decoration: BoxDecoration(
            color: TownTwilightPalette.gold.withValues(alpha: 0.22),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.auto_awesome_rounded, size: 17, color: TownTwilightPalette.gold),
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
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w900,
                  color: TownTwilightPalette.hudText,
                ),
              ),
              if (state.subtitle.isNotEmpty)
                Text(
                  state.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11.0,
                    fontWeight: FontWeight.w700,
                    color: TownTwilightPalette.hudTextMuted,
                  ),
                ),
            ],
          ),
        ),
        GestureDetector(
          key: const Key('island_close_button'),
          onTap: onDismiss,
          child: const Padding(
            padding: EdgeInsets.all(5),
            child: Icon(Icons.close_rounded, size: 17, color: TownTwilightPalette.hudTextMuted),
          ),
        ),
      ],
    );
  }
}

class _MetricChip extends StatelessWidget {
  const _MetricChip(this.icon, this.iconColor, this.text);
  final IconData icon;
  final Color iconColor;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 3),
          Text(
            text,
            style: const TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: TownTwilightPalette.hudText,
            ),
          ),
        ],
      );
}
