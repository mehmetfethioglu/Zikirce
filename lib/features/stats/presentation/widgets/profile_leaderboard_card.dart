import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../data/models/cloud_models.dart';
import '../../../daily_challenge/presentation/screens/daily_challenge_screen.dart';
import '../../../daily_challenge/presentation/widgets/challenge_share_sheet.dart';
import '../../../leaderboard/domain/leaderboard_engine.dart';
import '../../../leaderboard/presentation/widgets/leaderboard_board_content.dart';
import '../../../leaderboard/presentation/widgets/leaderboard_period_banner.dart';
import '../../../leaderboard/presentation/widgets/leaderboard_scope_bar.dart';
import '../../../progress/state/progress_controller.dart';

/// Upgraded Daily/Weekly/All-Time points leaderboard card inside Profil showing
/// ONLY real server entries (podium + rank list) with zero /27 shaming.
class ProfileLeaderboardCard extends ConsumerStatefulWidget {
  const ProfileLeaderboardCard({super.key});

  @override
  ConsumerState<ProfileLeaderboardCard> createState() =>
      _ProfileLeaderboardCardState();
}

class _ProfileLeaderboardCardState
    extends ConsumerState<ProfileLeaderboardCard> {
  String _scope = 'daily';

  String get _headerTitle => switch (_scope) {
        'weekly' => 'Haftalık Sıralama',
        'all' => 'Genel Sıralama',
        _ => 'Günün Sıralaması',
      };

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayKey = TurkishText.dateKey(now);
    final nickname = ref.watch(playerNicknameProvider);
    final ledger = ref.watch(dailySessionLedgerProvider);
    final legacyScore = ref.watch(
      progressControllerProvider.select(
        (s) => s.progress.dailyChallengeScores[todayKey],
      ),
    );
    final legacyTotalScore = ref.watch(
      progressControllerProvider.select(
        (s) => LeaderboardEngine.totalDailyScoreFor(s.progress),
      ),
    );
    final ledgerToday = ledger.todayPoints(todayKey);
    final localTodayPoints = ledgerToday > 0
        ? ledgerToday
        : (legacyScore != null && legacyScore > 0 ? legacyScore : null);
    final weeklyLedger = ledger.weeklyPoints(now);
    final localWeeklyPoints = weeklyLedger > 0 ? weeklyLedger : null;
    final localTotalPoints = math.max(ledger.totalPoints(), legacyTotalScore);
    final localScopePoints = switch (_scope) {
      'weekly' => localWeeklyPoints,
      'all' => localTotalPoints > 0 ? localTotalPoints : null,
      _ => localTodayPoints,
    };

    final asyncBoard = ref.watch(
      scopedLeaderboardProvider((dateKey: todayKey, scope: _scope)),
    );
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
            title: _headerTitle,
            summary: asyncBoard.valueOrNull,
            isLoading: asyncBoard.isLoading,
            onRefresh: () => ref.invalidate(
              scopedLeaderboardProvider((dateKey: todayKey, scope: _scope)),
            ),
            onChallengeCode: () => _openChallengeCode(context),
            palette: palette,
          ),
          const SizedBox(height: 10),
          LeaderboardScopeBar(
            selectedScope: _scope,
            onSelected: (next) {
              if (next != _scope) setState(() => _scope = next);
            },
          ),
          const SizedBox(height: 8),
          LeaderboardPeriodBanner(
            scope: _scope,
            summary: asyncBoard.valueOrNull,
            now: now,
          ),
          const SizedBox(height: 10),
          asyncBoard.when(
            loading: () => LeaderboardBoardContent(
              scope: _scope,
              entries: LeaderboardEngine.buildRealDailyEntries(
                remoteSummary: null,
                playerNickname: nickname,
                localTodayScore: localScopePoints,
                localTotalScore: localTotalPoints,
                scope: _scope,
              ),
              nickname: nickname,
              scopePoints: localScopePoints,
              totalPoints: localTotalPoints,
              emptyMessage: 'Sıralama yükleniyor...',
              onPlayDaily: () => _openDaily(context),
            ),
            error: (_, _) => LeaderboardBoardContent(
              scope: _scope,
              entries: LeaderboardEngine.buildRealDailyEntries(
                remoteSummary: null,
                playerNickname: nickname,
                localTodayScore: localScopePoints,
                localTotalScore: localTotalPoints,
                scope: _scope,
              ),
              nickname: nickname,
              scopePoints: localScopePoints,
              totalPoints: localTotalPoints,
              emptyMessage: 'Çevrimdışı mod — yerel puanın güvende',
              onPlayDaily: () => _openDaily(context),
            ),
            data: (summary) {
              final mergedTotal = math.max(
                localTotalPoints,
                summary?.playerTotalScore ?? 0,
              );
              final mergedScope = switch (_scope) {
                'all' => summary?.playerScore ??
                    summary?.playerTotalScore ??
                    localScopePoints,
                _ => summary?.playerScore ?? localScopePoints,
              };
              final remoteEmpty = summary != null && summary.topEntries.isEmpty;
              final emptyMessage = _scope == 'weekly' && remoteEmpty
                  ? 'Yeni hafta başladı! Bu haftanın tablosuna ilk giren sen ol!'
                  : (mergedScope == null
                      ? 'Bir oturum veya 27 Soru çözerek puan tablosuna ilk giren sen ol!'
                      : 'Puanın kaydedildi');
              return LeaderboardBoardContent(
                scope: _scope,
                entries: LeaderboardEngine.buildRealDailyEntries(
                  remoteSummary: summary,
                  playerNickname: nickname,
                  localTodayScore: mergedScope,
                  localTotalScore: mergedTotal,
                  scope: _scope,
                ),
                nickname: nickname,
                scopePoints: mergedScope,
                totalPoints: mergedTotal,
                emptyMessage: emptyMessage,
                onPlayDaily: () => _openDaily(context),
              );
            },
          ),
        ],
      ),
    );
  }

  void _openDaily(BuildContext context) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const DailyChallengeScreen(),
      ),
    );
  }

  Future<void> _openChallengeCode(BuildContext context) async {
    await showChallengeShareSheet(context);
  }
}

class _HeaderBar extends StatelessWidget {
  const _HeaderBar({
    required this.title,
    required this.summary,
    required this.isLoading,
    required this.onRefresh,
    required this.onChallengeCode,
    required this.palette,
  });

  final String title;
  final DailyLeaderboardSummary? summary;
  final bool isLoading;
  final VoidCallback onRefresh;
  final VoidCallback onChallengeCode;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(Icons.emoji_events_rounded, size: 21, color: palette.inkOutline),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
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
          onPressed: onChallengeCode,
          tooltip: 'Arkadaşına Meydan Oku',
          visualDensity: VisualDensity.compact,
          padding: EdgeInsets.zero,
          constraints: const BoxConstraints(minWidth: 30, minHeight: 30),
          icon: Icon(
            Icons.link_rounded,
            size: 19,
            color: palette.inkOutline,
          ),
        ),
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
