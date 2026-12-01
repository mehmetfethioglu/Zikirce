import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/leaderboard_models.dart';

/// Tactile competitor row card for real Daily 27 entries inside Profil.
class LeaderboardRankRow extends StatelessWidget {
  const LeaderboardRankRow({
    super.key,
    required this.entry,
    required this.scoreSuffix,
  });

  final DivanCompetitor entry;
  final String scoreSuffix;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final initial = entry.nickname.trim().isEmpty
        ? 'O'
        : entry.nickname.trim()[0].toUpperCase();

    return Container(
      margin: const EdgeInsets.only(bottom: 7),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: entry.isCurrentPlayer ? palette.accentSoft : palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: entry.isCurrentPlayer
              ? palette.accent
              : palette.border.withValues(alpha: 0.75),
          width: entry.isCurrentPlayer ? 1.6 : 1.0,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 30,
            child: Text(
              '#${entry.rank}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: entry.isCurrentPlayer ? palette.accent : palette.inkMuted,
              ),
            ),
          ),
          CircleAvatar(
            radius: 14,
            backgroundColor:
                entry.isCurrentPlayer ? palette.accent : palette.surfaceMuted,
            child: Text(
              initial,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w900,
                color: entry.isCurrentPlayer ? Colors.white : palette.ink,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(child: _RowIdentityColumn(entry: entry, palette: palette)),
          const SizedBox(width: 8),
          _RowScoreColumn(
            scoreText: '${entry.score}$scoreSuffix',
            elapsedMs: entry.elapsedMs,
            isCurrent: entry.isCurrentPlayer,
            palette: palette,
          ),
        ],
      ),
    );
  }
}

class _RowIdentityColumn extends StatelessWidget {
  const _RowIdentityColumn({required this.entry, required this.palette});

  final DivanCompetitor entry;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                entry.nickname,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13,
                  fontWeight:
                      entry.isCurrentPlayer ? FontWeight.w900 : FontWeight.w700,
                  color: palette.ink,
                ),
              ),
            ),
            if (entry.isCurrentPlayer) ...[
              const SizedBox(width: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
                decoration: BoxDecoration(
                  color: palette.accent,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: const Text(
                  'SEN',
                  style: TextStyle(
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ],
        ),
        Text(
          entry.subtitle,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(fontSize: 10.5, color: palette.inkMuted),
        ),
      ],
    );
  }
}

class _RowScoreColumn extends StatelessWidget {
  const _RowScoreColumn({
    required this.scoreText,
    required this.elapsedMs,
    required this.isCurrent,
    required this.palette,
  });

  final String scoreText;
  final int? elapsedMs;
  final bool isCurrent;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Text(
          scoreText,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w900,
            color: isCurrent ? palette.accent : palette.ink,
          ),
        ),
        if (elapsedMs != null)
          Text(
            '${(elapsedMs! / 1000).round()}sn',
            style: TextStyle(fontSize: 10, color: palette.inkMuted),
          ),
      ],
    );
  }
}
