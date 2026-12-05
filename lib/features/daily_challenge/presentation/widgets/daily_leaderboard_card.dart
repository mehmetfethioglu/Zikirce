import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/cloud_models.dart';

class DailyLeaderboardCard extends ConsumerWidget {
  const DailyLeaderboardCard({
    super.key,
    required this.dateKey,
    required this.score,
    required this.elapsedMs,
  });

  final String dateKey;
  final int score;
  final int elapsedMs;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final asyncSummary = ref.watch(
      dailyLeaderboardProvider((
        dateKey: dateKey,
        score: score,
        elapsedMs: elapsedMs,
      )),
    );

    return asyncSummary.when(
      loading: () => const _LeaderboardLoadingBanner(),
      error: (_, _) => const _LeaderboardOfflineBanner(),
      data: (summary) {
        if (summary == null || summary.totalPlayers == 0) {
          return const _LeaderboardOfflineBanner();
        }
        return _LeaderboardLoadedCard(summary: summary);
      },
    );
  }
}

class _LeaderboardLoadingBanner extends StatelessWidget {
  const _LeaderboardLoadingBanner();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 16,
            height: 16,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: palette.accent,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              'Bugünkü sıralama yükleniyor...',
              style: TextStyle(fontSize: 12.5, color: palette.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardOfflineBanner extends StatelessWidget {
  const _LeaderboardOfflineBanner();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Icon(Icons.cloud_off_rounded, size: 17, color: palette.inkMuted),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Çevrimdışı mod — skorun cihazda güvende',
              style: TextStyle(fontSize: 12.5, color: palette.inkMuted),
            ),
          ),
        ],
      ),
    );
  }
}

class _LeaderboardLoadedCard extends StatelessWidget {
  const _LeaderboardLoadedCard({required this.summary});

  final DailyLeaderboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topFive = summary.topEntries.take(5).toList(growable: false);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.arenaGold, palette.arenaGoldDeep],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.inkOutline, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: palette.inkOutline.withValues(alpha: 0.75),
            offset: const Offset(0, 3),
            blurRadius: 0,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(Icons.leaderboard_rounded, size: 19, color: palette.inkOutline),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  'Bugünkü Puan Sıralaması',
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                    color: palette.inkOutline,
                  ),
                ),
              ),
              if (summary.playerRank != null)
                _RankBadge(
                  rank: summary.playerRank!,
                  total: summary.totalPlayers,
                  percentile: summary.percentile,
                ),
            ],
          ),
          if (topFive.isNotEmpty) ...[
            const SizedBox(height: 10),
            for (final entry in topFive) _LeaderboardRowTile(entry: entry),
          ],
        ],
      ),
    );
  }
}

class _RankBadge extends StatelessWidget {
  const _RankBadge({
    required this.rank,
    required this.total,
    required this.percentile,
  });

  final int rank;
  final int total;
  final int? percentile;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final pctLabel = percentile == null ? '' : ' • İlk %$percentile';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: palette.accentSoft,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        '#$rank / $total$pctLabel',
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: palette.accent,
        ),
      ),
    );
  }
}

class _LeaderboardRowTile extends StatelessWidget {
  const _LeaderboardRowTile({required this.entry});

  final LeaderboardEntry entry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final total = entry.totalScore ?? entry.score;
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
      decoration: BoxDecoration(
        color: entry.isCurrentPlayer
            ? palette.surface
            : palette.surface.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: entry.isCurrentPlayer
              ? palette.inkOutline
              : palette.inkOutline.withValues(alpha: 0.25),
          width: entry.isCurrentPlayer ? 1.5 : 1.0,
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: entry.rank <= 3
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: entry.rank == 1
                          ? palette.warm
                          : (entry.rank == 2 ? palette.inkMuted : palette.coral),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      '#${entry.rank}',
                      style: const TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  )
                : Text(
                    '#${entry.rank}',
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w900,
                      color: entry.isCurrentPlayer ? palette.accent : palette.inkMuted,
                    ),
                  ),
          ),
          const SizedBox(width: 6),
          Expanded(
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
          Text(
            '${entry.score} P',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
              color: palette.accent,
            ),
          ),
          const SizedBox(width: 8),
          Text(
            'Toplam $total',
            style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
          ),
        ],
      ),
    );
  }
}
