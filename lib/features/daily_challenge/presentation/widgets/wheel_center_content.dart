import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/theme/app_theme.dart';
import '../../state/daily_challenge_state.dart';

class WheelCenterContent extends StatelessWidget {
  const WheelCenterContent({
    super.key,
    required this.state,
    required this.compact,
  });

  final DailyChallengeState state;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    if (state.isFinished) {
      return _FinishedCenter(state: state, palette: palette, compact: compact);
    }
    if (state.isRevealing && state.revealedAnswerDisplay != null) {
      return _RevealCenter(state: state, palette: palette);
    }
    return _QuestionCenter(state: state, palette: palette);
  }
}

class _FinishedCenter extends StatelessWidget {
  const _FinishedCenter({
    required this.state,
    required this.palette,
    required this.compact,
  });

  final DailyChallengeState state;
  final AppPalette palette;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(
          Icons.check_circle_rounded,
          size: compact ? 34 : 44,
          color: palette.accent,
        ),
        const SizedBox(height: 6),
        Text(
          '+${state.earnedPoints} P',
          style: TextStyle(
            fontFamily: AppTheme.serifFamily,
            fontSize: compact ? 22 : 26,
            fontWeight: FontWeight.w800,
            color: palette.ink,
          ),
        ),
        Text(
          'Puan • ${state.rankTitle}',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: palette.accent,
          ),
        ),
      ],
    );
  }
}

class _RevealCenter extends StatelessWidget {
  const _RevealCenter({required this.state, required this.palette});

  final DailyChallengeState state;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final ok = state.revealedWasCorrect ?? false;
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: ok ? palette.accent : palette.danger,
            borderRadius: BorderRadius.circular(999),
          ),
          child: Text(
            state.revealedAnswerDisplay!,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        if (state.revealedMeaning != null) ...[
          const SizedBox(height: 8),
          Text(
            state.revealedMeaning!,
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 11.5,
              color: palette.inkMuted,
              height: 1.3,
            ),
          ),
        ],
      ],
    );
  }
}

class _QuestionCenter extends StatelessWidget {
  const _QuestionCenter({required this.state, required this.palette});

  final DailyChallengeState state;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final q = state.activeQuestion;
    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 34,
              height: 34,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: palette.ink,
              ),
              child: Text(
                q.letter,
                style: TextStyle(
                  color: palette.canvas,
                  fontSize: 16,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
            if (state.lap >= 2) ...[
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: palette.warmSoft,
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  '2. Tur',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: palette.warm,
                  ),
                ),
              ),
            ],
          ],
        ),
        Flexible(
          child: Center(
            child: Text(
              q.target.clue,
              textAlign: TextAlign.center,
              maxLines: 4,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: AppTheme.serifFamily,
                fontSize: 15,
                height: 1.35,
                fontWeight: FontWeight.w600,
                color: palette.ink,
              ),
            ),
          ),
        ),
        Text(
          state.isNarratingClue
              ? '${state.activeIndex + 1} / 27  •  Dinle...'
              : '${state.activeIndex + 1} / 27  •  ${state.remainingSeconds.ceil()}s',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
            color: palette.inkMuted,
          ),
        ),
      ],
    );
  }
}
