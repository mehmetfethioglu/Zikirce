import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/cloud_models.dart';
import '../../../daily_challenge/presentation/screens/daily_challenge_screen.dart';
import '../../../leaderboard/domain/leaderboard_engine.dart';
import '../../../leaderboard/domain/leaderboard_models.dart';
import '../../../leaderboard/presentation/widgets/leaderboard_podium.dart';
import '../../../leaderboard/presentation/widgets/leaderboard_rank_row.dart';
import '../../../progress/state/progress_controller.dart';

/// Upgraded Daily 27 leaderboard card inside Profil showing ONLY real server
/// entries (podium + rank list) or honest offline/empty state.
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
          _HeaderBar(
            summary: asyncBoard.valueOrNull,
            isLoading: asyncBoard.isLoading,
            onRefresh: () => ref.invalidate(todayLeaderboardProvider(todayKey)),
            palette: palette,
          ),
          const SizedBox(height: 12),
          asyncBoard.when(
            loading: () => _RealBoardContent(
              entries: LeaderboardEngine.buildRealDailyEntries(
                remoteSummary: null,
                playerNickname: nickname,
                localTodayScore: todayScore,
              ),
              nickname: nickname,
              todayScore: todayScore,
              emptyMessage: 'Günün sıralaması yükleniyor...',
              onPlayDaily: () => _openDaily(context),
            ),
            error: (_, _) => _RealBoardContent(
              entries: LeaderboardEngine.buildRealDailyEntries(
                remoteSummary: null,
                playerNickname: nickname,
                localTodayScore: todayScore,
              ),
              nickname: nickname,
              todayScore: todayScore,
              emptyMessage: 'Çevrimdışı mod — yerel skorun güvende',
              onPlayDaily: () => _openDaily(context),
            ),
            data: (summary) => _RealBoardContent(
              entries: LeaderboardEngine.buildRealDailyEntries(
                remoteSummary: summary,
                playerNickname: nickname,
                localTodayScore: todayScore,
              ),
              nickname: nickname,
              todayScore: todayScore,
              emptyMessage: todayScore == null
                  ? 'Bugünün 27 sorusunu çözerek gerçek sıralamaya ilk giren sen ol!'
                  : 'Bugünkü skorun kaydedildi',
              onPlayDaily: () => _openDaily(context),
            ),
          ),
        ],
      ),
    );
  }

  void _openDaily(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => const DailyChallengeScreen()),
    );
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({
    required this.summary,
    required this.isLoading,
    required this.onRefresh,
    required this.palette,
  });

  final DailyLeaderboardSummary? summary;
  final bool isLoading;
  final VoidCallback onRefresh;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.emoji_events_rounded, size: 21, color: palette.inkOutline),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Günün Sıralaması',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: palette.inkOutline,
            ),
          ),
        ),
        if (summary?.playerRank != null)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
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
        const SizedBox(width: 4),
        IconButton(
          onPressed: isLoading ? null : onRefresh,
          tooltip: 'Sıralamayı yenile',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
          icon: Icon(
            Icons.refresh_rounded,
            size: 19,
            color: palette.inkOutline,
          ),
        ),
      ],
    );
  }
}

class _RealBoardContent extends StatelessWidget {
  const _RealBoardContent({
    required this.entries,
    required this.nickname,
    required this.todayScore,
    required this.emptyMessage,
    required this.onPlayDaily,
  });

  final List<DivanCompetitor> entries;
  final String nickname;
  final int? todayScore;
  final String emptyMessage;
  final VoidCallback onPlayDaily;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final podium = entries.take(3).toList(growable: false);
    final rest = entries.skip(3).take(7).toList(growable: false);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (podium.isNotEmpty) ...[
          LeaderboardPodium(entries: podium, scoreSuffix: '/27'),
          const SizedBox(height: 10),
        ],
        if (rest.isNotEmpty) ...[
          for (final entry in rest)
            LeaderboardRankRow(entry: entry, scoreSuffix: '/27'),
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
                      todayScore == null
                          ? '$nickname • Henüz skor yok'
                          : '$nickname • $todayScore / 27',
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
                      entries.isEmpty
                          ? emptyMessage
                          : 'Gerçek günlük sıralama • 27 Soru',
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
        ),
      ],
    );
  }
}
