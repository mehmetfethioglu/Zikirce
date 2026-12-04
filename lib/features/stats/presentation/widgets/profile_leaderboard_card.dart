import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/cloud_models.dart';
import '../../../daily_challenge/domain/challenge_invite.dart';
import '../../../daily_challenge/presentation/screens/daily_challenge_screen.dart';
import '../../../daily_challenge/presentation/widgets/challenge_code_dialog.dart';
import '../../../leaderboard/domain/leaderboard_engine.dart';
import '../../../leaderboard/domain/leaderboard_models.dart';
import '../../../leaderboard/presentation/widgets/leaderboard_podium.dart';
import '../../../leaderboard/presentation/widgets/leaderboard_rank_row.dart';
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
    final todayKey = TurkishText.dateKey(DateTime.now());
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
    final localTodayPoints =
        ledgerToday > 0 ? ledgerToday : (legacyScore != null && legacyScore > 0 ? legacyScore : null);
    final localTotalPoints = math.max(ledger.totalPoints(), legacyTotalScore);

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
          const SizedBox(height: 12),
          asyncBoard.when(
            loading: () => _RealBoardContent(
              entries: LeaderboardEngine.buildRealDailyEntries(
                remoteSummary: null,
                playerNickname: nickname,
                localTodayScore: localTodayPoints,
                localTotalScore: localTotalPoints,
              ),
              nickname: nickname,
              todayPoints: localTodayPoints,
              totalPoints: localTotalPoints,
              emptyMessage: 'Sıralama yükleniyor...',
              onPlayDaily: () => _openDaily(context),
            ),
            error: (_, _) => _RealBoardContent(
              entries: LeaderboardEngine.buildRealDailyEntries(
                remoteSummary: null,
                playerNickname: nickname,
                localTodayScore: localTodayPoints,
                localTotalScore: localTotalPoints,
              ),
              nickname: nickname,
              todayPoints: localTodayPoints,
              totalPoints: localTotalPoints,
              emptyMessage: 'Çevrimdışı mod — yerel puanın güvende',
              onPlayDaily: () => _openDaily(context),
            ),
            data: (summary) {
              final mergedTotal = math.max(
                localTotalPoints,
                summary?.playerTotalScore ?? 0,
              );
              final mergedToday = summary?.playerScore ?? localTodayPoints;
              return _RealBoardContent(
                entries: LeaderboardEngine.buildRealDailyEntries(
                  remoteSummary: summary,
                  playerNickname: nickname,
                  localTodayScore: mergedToday,
                  localTotalScore: mergedTotal,
                ),
                nickname: nickname,
                todayPoints: mergedToday,
                totalPoints: mergedTotal,
                emptyMessage: mergedToday == null
                    ? 'Bir oturum veya 27 Soru çözerek puan tablosuna ilk giren sen ol!'
                    : 'Bugünkü puanın kaydedildi',
                onPlayDaily: () => _openDaily(context),
              );
            },
          ),
        ],
      ),
    );
  }

  void _openDaily(BuildContext context, {ChallengeInvite? invite}) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => DailyChallengeScreen(invite: invite),
      ),
    );
  }

  Future<void> _openChallengeCode(BuildContext context) async {
    final invite = await showChallengeCodeDialog(context);
    if (invite != null && context.mounted) {
      _openDaily(context, invite: invite);
    }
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
          tooltip: 'Meydan Oku Kodu',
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

class _RealBoardContent extends StatelessWidget {
  const _RealBoardContent({
    required this.entries,
    required this.nickname,
    required this.todayPoints,
    required this.totalPoints,
    required this.emptyMessage,
    required this.onPlayDaily,
  });

  final List<DivanCompetitor> entries;
  final String nickname;
  final int? todayPoints;
  final int totalPoints;
  final String emptyMessage;
  final VoidCallback onPlayDaily;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final podium = entries.take(3).toList(growable: false);
    final rest = entries.skip(3).take(7).toList(growable: false);
    final displayToday = todayPoints ?? 0;
    final encouragement = entries.isEmpty
        ? emptyMessage
        : buildRankEncouragementText(
            entries: entries,
            displayTodayPoints: displayToday,
          );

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
                      displayToday > 0
                          ? '$nickname • $displayToday Puan'
                          : (totalPoints > 0
                              ? '$nickname • Toplam $totalPoints Puan'
                              : '$nickname • İlk puanını kazan'),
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
                label: displayToday > 0 ? 'Yeni Oturum' : 'Yarış',
                onPressed: onPlayDaily,
              ),
            ],
          ),
        ),
      ],
    );
  }
}
