import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../stats/presentation/widgets/player_avatar_widget.dart';
import 'lobby_island_state.dart';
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
