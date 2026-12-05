import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/daily_challenge_models.dart';
import '../../../progress/state/progress_controller.dart';
import '../../domain/challenge_invite.dart';
import '../../domain/duel_models.dart';
import '../../state/daily_challenge_state.dart';
import 'alphabet_wheel_widget.dart';
import 'daily_leaderboard_card.dart';
import 'live_opponent_banner.dart';

class DailyChallengeSummaryView extends ConsumerWidget {
  const DailyChallengeSummaryView({
    super.key,
    required this.state,
    required this.onReplay,
    required this.onDone,
    this.invite,
    this.liveDuelSnapshot,
    this.myPlayerId,
  });

  final DailyChallengeState state;
  final VoidCallback onReplay;
  final VoidCallback onDone;
  final ChallengeInvite? invite;
  final DuelRoomSnapshot? liveDuelSnapshot;
  final String? myPlayerId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final palette = context.palette;
    final progress = ref.watch(progressControllerProvider.select((s) => s.progress));
    final missed = <(int, DailyQuestionItem)>[
      for (var i = 0; i < state.questions.length; i++)
        if (state.statuses[i] != LetterNodeStatus.correct) (i, state.questions[i]),
    ];

    return Column(
      children: [
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 16, 18, 24),
            children: [
              SizedBox(
                height: 270,
                child: AlphabetWheelWidget(
                  state: state,
                  compactSummaryMode: true,
                ),
              ),
              const SizedBox(height: 14),
              if (liveDuelSnapshot != null) ...[
                LiveDuelResultBanner(
                  snapshot: liveDuelSnapshot!,
                  myPlayerId: myPlayerId ?? '',
                  myEarnedPoints: state.earnedPoints,
                ),
                const SizedBox(height: 12),
              ] else if (invite?.targetScore != null) ...[
                _ChallengeComparisonBanner(
                  earnedPoints: state.earnedPoints,
                  targetScore: invite!.targetScore!,
                ),
                const SizedBox(height: 12),
              ],
              _RewardRow(
                earnedPoints: state.earnedPoints,
                earnedCoins: state.earnedCoins,
                streakDays: progress.streakDays,
                onShare: () => _shareResult(state),
              ),
              const SizedBox(height: 10),
              TactileGameButton(
                expanded: true,
                compact: true,
                color: palette.coral,
                icon: Icons.share_rounded,
                label: 'Arkadaşına Meydan Oku • Paylaş',
                onPressed: () => _shareResult(state),
              ),
              const SizedBox(height: 12),
              DailyLeaderboardCard(
                dateKey: state.dateKey,
                score: state.todayTotalPoints > 0
                    ? state.todayTotalPoints
                    : state.earnedPoints,
                elapsedMs: state.elapsedMs,
              ),
              const SizedBox(height: 18),
              Text(
                missed.isEmpty
                    ? 'Harika! Bu oturumdaki tüm kelimeleri bildin.'
                    : 'Yeni Öğrendiğin Kelimeler (${missed.length})',
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w800,
                  color: palette.ink,
                ),
              ),
              const SizedBox(height: 10),
              for (final (_, item) in missed)
                _MissedWordTile(
                  item: item,
                  isSaved: progress.savedWords.contains(item.target.key),
                  onToggleSave: () => ref
                      .read(progressControllerProvider.notifier)
                      .toggleSavedWord(item.target.key),
                ),
            ],
          ),
        ),
        _SummaryFooterBar(onReplay: onReplay, onDone: onDone),
      ],
    );
  }

  Future<void> _shareResult(DailyChallengeState s) async {
    final emojis = s.statuses.map((st) {
      return switch (st) {
        LetterNodeStatus.correct => '🟩',
        LetterNodeStatus.wrong => '🟥',
        _ => '🟨',
      };
    }).join();
    final inviteCode = ChallengeInvite(
      dateKey: s.dateKey,
      sessionIndex: (s.sessionNumber - 1).clamp(0, 99),
      targetScore: s.earnedPoints,
    );
    final msg =
        'Cühela • 27 Harf, 27 Soru (${s.dateKey})\n+${s.earnedPoints} Puan • ${s.rankTitle} (Oturum #${s.sessionNumber})\n$emojis\nBeni geçebilir misin? Kodu aç: ${inviteCode.toShareUrl()}';
    await SharePlus.instance.share(ShareParams(text: msg));
  }
}

class _ChallengeComparisonBanner extends StatelessWidget {
  const _ChallengeComparisonBanner({
    required this.earnedPoints,
    required this.targetScore,
  });

  final int earnedPoints;
  final int targetScore;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final won = earnedPoints >= targetScore;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: won ? palette.accentSoft : palette.warmSoft,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: won ? palette.accent : palette.warm),
      ),
      child: Row(
        children: [
          Icon(
            won ? Icons.emoji_events_rounded : Icons.sports_score_rounded,
            color: won ? palette.accent : palette.warm,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              won
                  ? 'Meydan okumayı kazandın! ($earnedPoints vs $targetScore Puan)'
                  : 'Hedef $targetScore Puan — Sen $earnedPoints Puan topladın!',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w800,
                color: palette.ink,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RewardRow extends StatelessWidget {
  const _RewardRow({
    required this.earnedPoints,
    required this.earnedCoins,
    required this.streakDays,
    required this.onShare,
  });

  final int earnedPoints;
  final int earnedCoins;
  final int streakDays;
  final VoidCallback onShare;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: palette.accentSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.stars_rounded, size: 16, color: palette.accent),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '+$earnedPoints P',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: palette.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
            decoration: BoxDecoration(
              color: palette.warmSoft,
              borderRadius: BorderRadius.circular(14),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.toll_rounded, size: 16, color: palette.warm),
                const SizedBox(width: 4),
                Flexible(
                  child: Text(
                    '+$earnedCoins',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w800,
                      color: palette.warm,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
          decoration: BoxDecoration(
            color: palette.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.local_fire_department_rounded,
                  size: 16, color: palette.coral),
              const SizedBox(width: 3),
              Text(
                '${streakDays}g',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: palette.ink,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 6),
        IconButton.filledTonal(
          onPressed: onShare,
          icon: const Icon(Icons.share_rounded),
          tooltip: 'Sonucu Paylaş',
        ),
      ],
    );
  }
}

class _MissedWordTile extends StatelessWidget {
  const _MissedWordTile({
    required this.item,
    required this.isSaved,
    required this.onToggleSave,
  });

  final DailyQuestionItem item;
  final bool isSaved;
  final VoidCallback onToggleSave;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Container(
            width: 30,
            height: 30,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: palette.surfaceMuted,
              shape: BoxShape.circle,
            ),
            child: Text(
              item.letter,
              style: TextStyle(
                fontWeight: FontWeight.w800,
                color: palette.ink,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.target.display,
                  style: TextStyle(
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
                  ),
                ),
                Text(
                  item.target.clue,
                  style: TextStyle(fontSize: 12, color: palette.inkMuted),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onToggleSave,
            icon: Icon(
              isSaved ? Icons.bookmark_rounded : Icons.bookmark_border_rounded,
              color: isSaved ? palette.accent : palette.inkMuted,
            ),
            tooltip: isSaved ? 'Defterden çıkar' : 'Deftere kaydet',
          ),
        ],
      ),
    );
  }
}

class _SummaryFooterBar extends StatelessWidget {
  const _SummaryFooterBar({required this.onReplay, required this.onDone});

  final VoidCallback onReplay;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 16),
      decoration: BoxDecoration(
        color: palette.surface,
        border: Border(top: BorderSide(color: palette.border)),
      ),
      child: Row(
        children: [
          OutlinedButton.icon(
            onPressed: onReplay,
            icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
            label: const Text('Yeni Oturum'),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: TactileGameButton(
              expanded: true,
              compact: true,
              color: palette.accent,
              label: 'Lobiye Dön',
              onPressed: onDone,
            ),
          ),
        ],
      ),
    );
  }
}
