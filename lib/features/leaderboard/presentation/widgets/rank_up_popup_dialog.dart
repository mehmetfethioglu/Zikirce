import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/cloud_models.dart';
import '../../domain/rank_change_tracker.dart';

/// Shows an animated leaderboard rank-climb popup when the player climbs ranks.
Future<void> showRankUpPopup(
  BuildContext context, {
  required RankChangeEvent event,
}) {
  return showModernPopup<void>(
    context: context,
    maxWidth: 380,
    builder: (_) => RankUpPopupDialog(event: event),
  );
}

/// Animated Yol A petroleum-glass & gold popup celebrating a daily rank rise.
class RankUpPopupDialog extends StatefulWidget {
  const RankUpPopupDialog({super.key, required this.event});

  final RankChangeEvent event;

  @override
  State<RankUpPopupDialog> createState() => _RankUpPopupDialogState();
}

class _RankUpPopupDialogState extends State<RankUpPopupDialog>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _progress;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..forward();
    _progress = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOutCubic,
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final event = widget.event;
    final startRank = event.previousRank ??
        math.min(event.totalPlayers, event.newRank + 3);
    final titleText = event.isFirstEntry
        ? 'Günün Sıralamasına Girdin!'
        : 'Sıralamada Yükseldin!';
    final deltaText =
        event.delta > 0 ? '+${event.delta} Sıra' : 'Yeni Sıralama';
    final topPercent = event.percentile != null &&
            event.percentile! > 0 &&
            event.percentile! < 100
        ? ' • İlk %${100 - event.percentile!}'
        : '';

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF10232A), Color(0xFF18353E)],
        ),
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFF2B94B), width: 1.6),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66060F13),
            blurRadius: 24,
            offset: Offset(0, 12),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(20, 22, 20, 18),
      child: AnimatedBuilder(
        animation: _progress,
        builder: (context, _) {
          final t = _progress.value;
          final currentRank = IntTween(
            begin: startRank,
            end: event.newRank,
          ).transform(t);
          return SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _TrophyEmblem(scaleProgress: t),
                const SizedBox(height: 10),
                Text(
                  titleText,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFF8F4EA),
                  ),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    Text(
                      '#$currentRank',
                      style: const TextStyle(
                        fontSize: 40,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -1,
                        color: Color(0xFFF2B94B),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      key: const Key('rank_up_delta_badge'),
                      padding: const EdgeInsets.symmetric(
                        horizontal: 11,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0x2E43B581),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(color: const Color(0xFF43B581)),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.trending_up_rounded,
                            size: 16,
                            color: Color(0xFF7CE7B1),
                          ),
                          const SizedBox(width: 4),
                          Text(
                            deltaText,
                            style: const TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF7CE7B1),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: const Color(0x1FFFFFFF),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    '${event.playerScore} Puan • ${event.totalPlayers} Oyuncu$topPercent',
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFFD0E3E7),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                _AnimatedRankLadder(
                  event: event,
                  progress: t,
                ),
                const SizedBox(height: 16),
                TactileGameButton(
                  expanded: true,
                  color: const Color(0xFFF2B94B),
                  foregroundColor: const Color(0xFF10232A),
                  icon: Icons.auto_awesome_rounded,
                  label: 'Harika!',
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

class _TrophyEmblem extends StatelessWidget {
  const _TrophyEmblem({required this.scaleProgress});

  final double scaleProgress;

  @override
  Widget build(BuildContext context) {
    final popScale = 0.85 + 0.15 * scaleProgress;
    return Transform.scale(
      scale: popScale,
      child: Container(
        width: 58,
        height: 58,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFF6C860), Color(0xFFD8921F)],
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFF2B94B).withValues(alpha: 0.38 * scaleProgress),
              blurRadius: 18,
              spreadRadius: 2,
            ),
          ],
        ),
        child: const Icon(
          Icons.emoji_events_rounded,
          color: Color(0xFF10232A),
          size: 32,
        ),
      ),
    );
  }
}

class _AnimatedRankLadder extends StatelessWidget {
  const _AnimatedRankLadder({
    required this.event,
    required this.progress,
  });

  final RankChangeEvent event;
  final double progress;

  @override
  Widget build(BuildContext context) {
    final rivals = event.surroundingEntries
        .where((e) => !e.isCurrentPlayer && e.rank != event.newRank)
        .toList(growable: false);
    final overtakenRival = rivals.cast<LeaderboardEntry?>().firstWhere(
          (e) => e != null && e.rank >= event.newRank,
          orElse: () => rivals.isNotEmpty ? rivals.last : null,
        );
    final leaderRival = rivals.cast<LeaderboardEntry?>().firstWhere(
          (e) => e != null && e.rank < event.newRank,
          orElse: () => null,
        );

    final playerSlideY = 26.0 * (1.0 - progress);
    final rivalSlideY = -22.0 * (1.0 - progress);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: const Color(0x550A171C),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0x33F2B94B)),
      ),
      child: Column(
        children: [
          if (leaderRival != null) ...[
            _LadderRow(
              rank: leaderRival.rank,
              nickname: leaderRival.nickname,
              score: leaderRival.totalScore ?? leaderRival.score,
              isHighlighted: false,
            ),
            const SizedBox(height: 6),
          ],
          Transform.translate(
            offset: Offset(0, playerSlideY),
            child: _LadderRow(
              key: const Key('rank_up_player_row'),
              rank: event.newRank,
              nickname: event.playerNickname,
              score: event.playerScore,
              isHighlighted: true,
            ),
          ),
          if (overtakenRival != null) ...[
            const SizedBox(height: 6),
            Transform.translate(
              offset: Offset(0, rivalSlideY),
              child: Opacity(
                opacity: 0.72 + 0.14 * (1.0 - progress),
                child: _LadderRow(
                  rank: overtakenRival.rank > event.newRank
                      ? overtakenRival.rank
                      : event.newRank + 1,
                  nickname: overtakenRival.nickname,
                  score: overtakenRival.totalScore ?? overtakenRival.score,
                  isHighlighted: false,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _LadderRow extends StatelessWidget {
  const _LadderRow({
    super.key,
    required this.rank,
    required this.nickname,
    required this.score,
    required this.isHighlighted,
  });

  final int rank;
  final String nickname;
  final int score;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: isHighlighted
            ? const Color(0x33F2B94B)
            : const Color(0x14FFFFFF),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: isHighlighted
              ? const Color(0xFFF2B94B)
              : const Color(0x1FFFFFFF),
        ),
      ),
      child: Row(
        children: [
          SizedBox(
            width: 34,
            child: Text(
              '#$rank',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: isHighlighted
                    ? const Color(0xFFF2B94B)
                    : const Color(0xFF9EB6BC),
              ),
            ),
          ),
          Expanded(
            child: Text(
              nickname,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: isHighlighted ? FontWeight.w900 : FontWeight.w600,
                color: isHighlighted
                    ? const Color(0xFFFDF8EC)
                    : const Color(0xFFC5D8DC),
              ),
            ),
          ),
          Text(
            '$score P',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: isHighlighted
                  ? const Color(0xFFF2B94B)
                  : const Color(0xFF9EB6BC),
            ),
          ),
        ],
      ),
    );
  }
}
