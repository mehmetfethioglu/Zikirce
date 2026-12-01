import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/leaderboard_models.dart';

/// Stepped 3D podium showcasing up to 3 real competitors in Cühela's palette.
class LeaderboardPodium extends StatelessWidget {
  const LeaderboardPodium({
    super.key,
    required this.entries,
    required this.scoreSuffix,
  });

  final List<DivanCompetitor> entries;
  final String scoreSuffix;

  @override
  Widget build(BuildContext context) {
    if (entries.isEmpty) return const SizedBox.shrink();
    final palette = context.palette;
    final first = entries.isNotEmpty ? entries[0] : null;
    final second = entries.length > 1 ? entries[1] : null;
    final third = entries.length > 2 ? entries[2] : null;

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 12, 10, 0),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            palette.surface,
            palette.arenaGold.withValues(alpha: 0.34),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.border, width: 1.3),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Expanded(
            child: second == null
                ? const SizedBox.shrink()
                : _PodiumColumn(
                    entry: second,
                    height: 68,
                    medalColor: palette.inkMuted,
                    scoreSuffix: scoreSuffix,
                  ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: first == null
                ? const SizedBox.shrink()
                : _PodiumColumn(
                    entry: first,
                    height: 92,
                    medalColor: palette.warm,
                    scoreSuffix: scoreSuffix,
                    isCrown: true,
                  ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: third == null
                ? const SizedBox.shrink()
                : _PodiumColumn(
                    entry: third,
                    height: 54,
                    medalColor: palette.coral,
                    scoreSuffix: scoreSuffix,
                  ),
          ),
        ],
      ),
    );
  }
}

class _PodiumColumn extends StatelessWidget {
  const _PodiumColumn({
    required this.entry,
    required this.height,
    required this.medalColor,
    required this.scoreSuffix,
    this.isCrown = false,
  });

  final DivanCompetitor entry;
  final double height;
  final Color medalColor;
  final String scoreSuffix;
  final bool isCrown;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final initial = entry.nickname.trim().isEmpty
        ? 'O'
        : entry.nickname.trim()[0].toUpperCase();

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (isCrown)
          Icon(Icons.workspace_premium_rounded, size: 20, color: palette.warm),
        _PodiumAvatarCircle(
          initial: initial,
          isCrown: isCrown,
          isCurrent: entry.isCurrentPlayer,
          medalColor: medalColor,
          palette: palette,
        ),
        const SizedBox(height: 4),
        Text(
          entry.nickname,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 11.5,
            fontWeight:
                entry.isCurrentPlayer ? FontWeight.w900 : FontWeight.w800,
            color: entry.isCurrentPlayer ? palette.accent : palette.ink,
          ),
        ),
        const SizedBox(height: 2),
        _PodiumScorePill(scoreText: '${entry.score}$scoreSuffix', palette: palette),
        const SizedBox(height: 5),
        _PodiumBlock(
          rank: entry.rank,
          elapsedMs: entry.elapsedMs,
          height: height,
          medalColor: medalColor,
          palette: palette,
        ),
      ],
    );
  }
}

class _PodiumAvatarCircle extends StatelessWidget {
  const _PodiumAvatarCircle({
    required this.initial,
    required this.isCrown,
    required this.isCurrent,
    required this.medalColor,
    required this.palette,
  });

  final String initial;
  final bool isCrown;
  final bool isCurrent;
  final Color medalColor;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final size = isCrown ? 46.0 : 40.0;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isCurrent ? palette.accent : palette.surface,
        border: Border.all(color: medalColor, width: isCrown ? 2.4 : 1.8),
        boxShadow: [
          BoxShadow(
            color: medalColor.withValues(alpha: 0.28),
            blurRadius: 8,
            spreadRadius: 1,
          ),
        ],
      ),
      child: Text(
        initial,
        style: TextStyle(
          fontSize: isCrown ? 17 : 15,
          fontWeight: FontWeight.w900,
          color: isCurrent ? Colors.white : palette.ink,
        ),
      ),
    );
  }
}

class _PodiumScorePill extends StatelessWidget {
  const _PodiumScorePill({required this.scoreText, required this.palette});

  final String scoreText;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border),
      ),
      child: Text(
        scoreText,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          color: palette.ink,
        ),
      ),
    );
  }
}

class _PodiumBlock extends StatelessWidget {
  const _PodiumBlock({
    required this.rank,
    required this.elapsedMs,
    required this.height,
    required this.medalColor,
    required this.palette,
  });

  final int rank;
  final int? elapsedMs;
  final double height;
  final Color medalColor;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      width: double.infinity,
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            medalColor.withValues(alpha: 0.90),
            medalColor.withValues(alpha: 0.55),
          ],
        ),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(14)),
        border: Border(top: BorderSide(color: palette.surface, width: 1.4)),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            '#$rank',
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.w900,
              color: Colors.white,
            ),
          ),
          if (elapsedMs != null)
            Text(
              '${(elapsedMs! / 1000).round()}sn',
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w800,
                color: Colors.white,
              ),
            ),
        ],
      ),
    );
  }
}
