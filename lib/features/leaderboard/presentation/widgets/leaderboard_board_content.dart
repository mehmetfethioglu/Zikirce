import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/leaderboard_models.dart';
import 'leaderboard_podium.dart';
import 'leaderboard_rank_row.dart';
import 'leaderboard_scope_bar.dart';

/// Podium, rank rows and current-player summary footer for [ProfileLeaderboardCard].
class LeaderboardBoardContent extends StatelessWidget {
  const LeaderboardBoardContent({
    super.key,
    required this.scope,
    required this.entries,
    required this.nickname,
    required this.scopePoints,
    required this.totalPoints,
    required this.emptyMessage,
    required this.onPlayDaily,
  });

  final String scope;
  final List<DivanCompetitor> entries;
  final String nickname;
  final int? scopePoints;
  final int totalPoints;
  final String emptyMessage;
  final VoidCallback onPlayDaily;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final podium = entries.take(3).toList(growable: false);
    final rest = entries.skip(3).take(7).toList(growable: false);
    final displayPoints = scopePoints ?? 0;
    final encouragement = entries.isEmpty
        ? emptyMessage
        : buildRankEncouragementText(
            entries: entries,
            displayTodayPoints: displayPoints,
            scope: scope,
          );
    final footerTitle = switch (scope) {
      'weekly' => displayPoints > 0
          ? '$nickname • Bu Hafta $displayPoints Puan'
          : '$nickname • Bu hafta henüz puan yok',
      'all' => (displayPoints > 0 || totalPoints > 0)
          ? '$nickname • Toplam ${math.max(displayPoints, totalPoints)} Puan'
          : '$nickname • İlk puanını kazan',
      _ => displayPoints > 0
          ? '$nickname • $displayPoints Puan'
          : (totalPoints > 0
              ? '$nickname • Toplam $totalPoints Puan'
              : '$nickname • İlk puanını kazan'),
    };

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (podium.isNotEmpty) ...[
          LeaderboardPodium(entries: podium, scoreSuffix: ' P'),
          const SizedBox(height: 10),
        ],
        if (rest.isNotEmpty) ...[
          for (final entry in rest)
            LeaderboardRankRow(entry: entry, scoreSuffix: ' P'),
          const SizedBox(height: 4),
        ],
        Container(
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: palette.surface,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.inkOutline, width: 1.3),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      footerTitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w900,
                        color: palette.ink,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      encouragement,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              TactileGameButton(
                compact: true,
                color: palette.coral,
                label: displayPoints > 0 ? 'Yeni Oturum' : 'Yarış',
                onPressed: onPlayDaily,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
