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
    this.runnerTelemetry,
  });

  final String nickname;
  final PlayerProgress progress;
  final int completedQuests;
  final int totalQuests;
  final AppPalette palette;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenQuests;
  final VoidCallback onOpenAtelier;
  final LobbyRunnerTelemetry? runnerTelemetry;

  @override
  Widget build(BuildContext context) {
    final allDone = completedQuests == totalQuests;
    final t = runnerTelemetry;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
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
        ),
        if (t != null) ...[
          const SizedBox(height: 6),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(
              color: TownTwilightPalette.hudSurface,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(
                color: TownTwilightPalette.hudBorder.withValues(alpha: 0.55),
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _MiniStat('Menzil', '${t.distanceMeters}m', TownTwilightPalette.gold),
                  const SizedBox(width: 12),
                  _MiniStat('Koşu', '${t.remainingRunSeconds}s', TownTwilightPalette.goldSoft),
                  const SizedBox(width: 12),
                  _MiniStat(
                    'Oturum',
                    t.sessionBonusSeconds >= t.maxSessionBonusSeconds
                        ? '+${t.sessionBonusSeconds}s Maks'
                        : '+${t.sessionBonusSeconds}s',
                    TownTwilightPalette.emeraldGlow,
                  ),
                ],
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class RunnerLiveIslandContent extends StatelessWidget {
  const RunnerLiveIslandContent({super.key, required this.telemetry});

  final LobbyRunnerTelemetry telemetry;

  @override
  Widget build(BuildContext context) {
    final approaching = telemetry.isSanctuaryApproaching;
    final statusText = approaching
        ? 'Medrese Kapısı Göründü — Sığın!'
        : '${telemetry.warningText} • ${telemetry.metersToNextPredator}m → ${telemetry.nextPredatorName}';
    final badgeColor = approaching ? TownTwilightPalette.gold : TownTwilightPalette.coral;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _MiniStat('Menzil', '${telemetry.distanceMeters}m', TownTwilightPalette.gold),
              const SizedBox(width: 14),
              _MiniStat(
                'Koşu',
                '${telemetry.remainingRunSeconds}s',
                telemetry.isLowTime ? TownTwilightPalette.coral : TownTwilightPalette.goldSoft,
              ),
              const SizedBox(width: 14),
              _MiniStat(
                'Oturum',
                '+${telemetry.sessionBonusSeconds}s',
                TownTwilightPalette.emeraldGlow,
              ),
            ],
          ),
        ),
        const SizedBox(height: 5),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: badgeColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: badgeColor.withValues(alpha: 0.65), width: 1.0),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                approaching ? Icons.mosque_rounded : Icons.warning_amber_rounded,
                size: 13,
                color: badgeColor,
              ),
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: TownTwilightPalette.hudText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat(this.label, this.value, this.color);

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          '$label ',
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: TownTwilightPalette.hudTextMuted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: color,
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
