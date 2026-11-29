import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/cloud_models.dart';
import '../../../daily_challenge/presentation/screens/daily_challenge_screen.dart';
import '../../../progress/state/progress_controller.dart';

class ProfileLeaderboardCard extends ConsumerWidget {
  const ProfileLeaderboardCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final todayKey = TurkishText.dateKey(DateTime.now());
    final nickname = ref.watch(playerNicknameProvider);
    final todayScore = ref.watch(
      progressControllerProvider.select(
        (s) => s.progress.dailyChallengeScores[todayKey],
      ),
    );
    final asyncBoard = ref.watch(todayLeaderboardProvider(todayKey));

    return asyncBoard.when(
      loading: () => _LeaderboardContainer(
        child: _LocalScoreRow(
          nickname: nickname,
          todayScore: todayScore,
          subtitle: 'Günün sıralaması yükleniyor...',
          onPlayDaily: () => _openDaily(context),
        ),
      ),
      error: (_, _) => _LeaderboardContainer(
        child: _LocalScoreRow(
          nickname: nickname,
          todayScore: todayScore,
          subtitle: 'Çevrimdışı mod — yerel skorun güvende',
          onPlayDaily: () => _openDaily(context),
        ),
      ),
      data: (summary) {
        if (summary == null || summary.topEntries.isEmpty) {
          return _LeaderboardContainer(
            child: _LocalScoreRow(
              nickname: nickname,
              todayScore: todayScore,
              subtitle: todayScore == null
                  ? 'Bugünün 27 sorusunu çözerek sıralamaya gir!'
                  : 'Bugünkü skorun kaydedildi',
              onPlayDaily: () => _openDaily(context),
            ),
          );
        }
        return _LeaderboardContainer(
          summary: summary,
          child: _RemoteEntriesList(summary: summary),
        );
      },
    );
  }

  void _openDaily(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DailyChallengeScreen()),
    );
  }
}

class _LeaderboardContainer extends StatelessWidget {
  const _LeaderboardContainer({required this.child, this.summary});

  final Widget child;
  final DailyLeaderboardSummary? summary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [palette.arenaGold, palette.arenaGoldDeep],
        ),
        borderRadius: BorderRadius.circular(22),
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
              Icon(
                Icons.leaderboard_rounded,
                size: 20,
                color: palette.inkOutline,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Günün Sıralaması',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: palette.inkOutline,
                  ),
                ),
              ),
              if (summary?.playerRank != null)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: palette.surface,
                    borderRadius: BorderRadius.circular(999),
                    border: Border.all(color: palette.inkOutline, width: 1.2),
                  ),
                  child: Text(
                    '#${summary!.playerRank} / ${summary!.totalPlayers}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: palette.accent,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _RemoteEntriesList extends StatelessWidget {
  const _RemoteEntriesList({required this.summary});

  final DailyLeaderboardSummary summary;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final top = summary.topEntries.take(5).toList(growable: false);
    return Column(
      children: [
        for (final entry in top)
          Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: entry.isCurrentPlayer
                  ? palette.surface
                  : palette.surface.withValues(alpha: 0.86),
              borderRadius: BorderRadius.circular(13),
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
                  width: 30,
                  child: Text(
                    entry.rank <= 3 ? '${entry.rank}.' : '#${entry.rank}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: entry.rank == 1
                          ? palette.coral
                          : (entry.isCurrentPlayer
                              ? palette.accent
                              : palette.inkMuted),
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    entry.nickname,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: entry.isCurrentPlayer
                          ? FontWeight.w900
                          : FontWeight.w700,
                      color: palette.ink,
                    ),
                  ),
                ),
                Text(
                  '${entry.score}/27',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    color: palette.accent,
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _LocalScoreRow extends StatelessWidget {
  const _LocalScoreRow({
    required this.nickname,
    required this.todayScore,
    required this.subtitle,
    required this.onPlayDaily,
  });

  final String nickname;
  final int? todayScore;
  final String subtitle;
  final VoidCallback onPlayDaily;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.inkOutline, width: 1.4),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  todayScore == null
                      ? '$nickname • Henüz skor yok'
                      : '$nickname • $todayScore / 27',
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: palette.ink,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          TactileGameButton(
            compact: true,
            color: palette.coral,
            label: todayScore == null ? 'Yarış' : 'Tekrar',
            onPressed: onPlayDaily,
          ),
        ],
      ),
    );
  }
}
