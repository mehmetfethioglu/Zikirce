import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/duel_models.dart';

/// Compact live HUD banner showing which letter the opponent is currently on,
/// their live score, and a 27-step progress race bar.
class LiveOpponentBanner extends StatelessWidget {
  const LiveOpponentBanner({
    super.key,
    required this.snapshot,
    required this.myPlayerId,
    required this.myResolvedCount,
    required this.myScore,
  });

  final DuelRoomSnapshot snapshot;
  final String myPlayerId;
  final int myResolvedCount;
  final int myScore;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final opponent = snapshot.opponentFor(myPlayerId);
    if (opponent == null) {
      return Container(
        margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: palette.warmSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.warm),
        ),
        child: Row(
          children: [
            Icon(Icons.hourglass_top_rounded, size: 16, color: palette.warm),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                'Rakip bağlantısı bekleniyor...',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w800,
                  color: palette.ink,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final oppRatio = (opponent.resolvedCount / 27).clamp(0.0, 1.0);
    final myRatio = (myResolvedCount / 27).clamp(0.0, 1.0);
    final statusText = opponent.isFinished
        ? '${opponent.nickname} bitirdi! (${opponent.correctCount}/27)'
        : '${opponent.nickname}: ${opponent.letter} harfinde (${opponent.resolvedCount}/27)';

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 6, 12, 0),
      padding: const EdgeInsets.fromLTRB(10, 7, 10, 7),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.inkOutline, width: 1.2),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              Container(
                width: 26,
                height: 26,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: opponent.isFinished ? palette.accent : palette.coral,
                  shape: BoxShape.circle,
                ),
                child: Text(
                  opponent.isFinished ? '✓' : opponent.letter,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  statusText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Text(
                'Rakip: ${opponent.score} P',
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w900,
                  color: palette.coral,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: myRatio,
                    minHeight: 4.5,
                    backgroundColor: palette.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: oppRatio,
                    minHeight: 4.5,
                    backgroundColor: palette.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(palette.coral),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Summary banner displayed after completing a live duel, updating dynamically
/// if the opponent is still solving remaining letters.
class LiveDuelResultBanner extends StatelessWidget {
  const LiveDuelResultBanner({
    super.key,
    required this.snapshot,
    required this.myPlayerId,
    required this.myEarnedPoints,
  });

  final DuelRoomSnapshot snapshot;
  final String myPlayerId;
  final int myEarnedPoints;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final opponent = snapshot.opponentFor(myPlayerId);
    if (opponent == null) return const SizedBox.shrink();

    if (!opponent.isFinished) {
      return Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        decoration: BoxDecoration(
          color: palette.warmSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.warm),
        ),
        child: Row(
          children: [
            Icon(Icons.sports_kabaddi_rounded, color: palette.coral, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${opponent.nickname} hâlâ ${opponent.letter} harfinde (${opponent.resolvedCount}/27 • ${opponent.score} P)...',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: palette.ink,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final won = myEarnedPoints > opponent.score;
    final tie = myEarnedPoints == opponent.score;
    final bg = won ? palette.accentSoft : (tie ? palette.warmSoft : palette.surfaceMuted);
    final border = won ? palette.accent : (tie ? palette.warm : palette.coral);
    final title = won
        ? 'Canlı Düelloyu Kazandın! ($myEarnedPoints vs ${opponent.score} P)'
        : (tie
            ? 'Berabere! ($myEarnedPoints vs ${opponent.score} P)'
            : '${opponent.nickname} Kazandı (${opponent.score} vs $myEarnedPoints P)');

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: border),
      ),
      child: Row(
        children: [
          Icon(
            won
                ? Icons.emoji_events_rounded
                : (tie ? Icons.handshake_rounded : Icons.sports_score_rounded),
            color: border,
            size: 20,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              title,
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
