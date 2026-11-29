import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';
import '../../state/session_controller.dart';
import '../../state/session_state.dart';
import 'quote_guess_cards.dart';

class QuoteGuessStageView extends StatelessWidget {
  const QuoteGuessStageView({
    super.key,
    required this.state,
    required this.controller,
    required this.onExitRequested,
  });

  final MultiQuoteSessionState state;
  final SessionController controller;
  final VoidCallback onExitRequested;

  @override
  Widget build(BuildContext context) {
    final totalQuotes = state.session.quotes.length;
    final qIdx = state.currentQuoteIndex;
    final slot = state.session.quotes[qIdx];
    final activeBlank = state.currentBlankQuestion;

    return Column(
      children: [
        _GuessHeader(
          packTitle: state.session.pack.title,
          qIdx: qIdx,
          totalQuotes: totalQuotes,
          onExitRequested: onExitRequested,
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
            children: [
              EditorialQuoteCard(
                quote: slot.quote,
                blanks: state.currentQuoteQuestions,
                activeBlankIndex: state.currentBlankIndex,
                onTapBlank: controller.selectBlank,
              ),
              const SizedBox(height: 16),
              if (!state.isCurrentQuoteResolved && activeBlank != null)
                _BlankQuestionSection(
                  blank: activeBlank,
                  showClue: state.showCluePeek,
                  onToggleClue: controller.toggleCluePeek,
                  onSubmitGuess: controller.submitBlankGuess,
                )
              else
                QuoteSolvedBanner(
                  quote: slot.quote,
                  isLast: qIdx + 1 >= totalQuotes,
                  onShare: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => QuoteShareStudioScreen(level: slot.quote),
                    ),
                  ),
                  onNext: controller.nextQuoteOrSummary,
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _GuessHeader extends StatelessWidget {
  const _GuessHeader({
    required this.packTitle,
    required this.qIdx,
    required this.totalQuotes,
    required this.onExitRequested,
  });

  final String packTitle;
  final int qIdx;
  final int totalQuotes;
  final VoidCallback onExitRequested;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return CurvedArenaHeader(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 20),
      curveHeight: 16,
      child: Row(
        children: [
          GameKeycapButton(
            onPressed: onExitRequested,
            icon: Icons.arrow_back_rounded,
            tooltip: 'Oturumdan çık',
            size: 40,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Vecize Tahmin Oyunu',
                  style: TextStyle(
                    fontSize: 15.5,
                    fontWeight: FontWeight.w900,
                    color: palette.inkOutline,
                  ),
                ),
                Text(
                  '$packTitle • ${qIdx + 1} / $totalQuotes vecize',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: palette.inkOutline.withValues(alpha: 0.78),
                  ),
                ),
              ],
            ),
          ),
          _QuoteStepDots(total: totalQuotes, current: qIdx, palette: palette),
        ],
      ),
    );
  }
}

class _QuoteStepDots extends StatelessWidget {
  const _QuoteStepDots({
    required this.total,
    required this.current,
    required this.palette,
  });

  final int total;
  final int current;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(total, (i) {
        final active = i == current;
        final done = i < current;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          width: active ? 20 : 8,
          height: 8,
          margin: const EdgeInsets.only(left: 4),
          decoration: BoxDecoration(
            color: done || active ? palette.accent : palette.border,
            borderRadius: BorderRadius.circular(999),
          ),
        );
      }),
    );
  }
}

class _BlankQuestionSection extends StatelessWidget {
  const _BlankQuestionSection({
    required this.blank,
    required this.showClue,
    required this.onToggleClue,
    required this.onSubmitGuess,
  });

  final QuoteBlankQuestion blank;
  final bool showClue;
  final VoidCallback onToggleClue;
  final void Function(String key) onSubmitGuess;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BlankHintStrip(
          blank: blank,
          showClue: showClue,
          onToggleClue: onToggleClue,
        ),
        const SizedBox(height: 14),
        Text(
          'Boşluğa uygun kelimeyi seç:',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w700,
            color: palette.inkMuted,
          ),
        ),
        const SizedBox(height: 10),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 10,
          crossAxisSpacing: 10,
          childAspectRatio: 2.35,
          children: [
            for (final opt in blank.options)
              _OptionTile(
                option: opt,
                isWrong: blank.wrongTriedKeys.contains(opt.wordKey),
                onTap: blank.wrongTriedKeys.contains(opt.wordKey)
                    ? null
                    : () => onSubmitGuess(opt.wordKey),
              ),
          ],
        ),
      ],
    );
  }
}

class _BlankHintStrip extends StatelessWidget {
  const _BlankHintStrip({
    required this.blank,
    required this.showClue,
    required this.onToggleClue,
  });

  final QuoteBlankQuestion blank;
  final bool showClue;
  final VoidCallback onToggleClue;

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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                blank.wasFoundOnBoard
                    ? Icons.verified_rounded
                    : Icons.menu_book_rounded,
                size: 16,
                color: blank.wasFoundOnBoard ? palette.accent : palette.warm,
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  blank.wasFoundOnBoard
                      ? 'Bu kelimeyi tahtada buldun (${blank.display[0]}...)'
                      : 'Lügat ipucu ile doğru kelimeyi tahmin et',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: palette.ink,
                  ),
                ),
              ),
              TextButton(
                onPressed: onToggleClue,
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(showClue ? 'Gizle' : 'İpucunu Gör'),
              ),
            ],
          ),
          if (showClue) ...[
            const SizedBox(height: 6),
            Text(
              blank.clue,
              style: TextStyle(
                fontSize: 13.5,
                fontStyle: FontStyle.italic,
                color: palette.inkMuted,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _OptionTile extends StatelessWidget {
  const _OptionTile({
    required this.option,
    required this.isWrong,
    required this.onTap,
  });

  final QuoteBlankOption option;
  final bool isWrong;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final borderColor = isWrong
        ? palette.coral.withValues(alpha: 0.45)
        : palette.inkOutline;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: isWrong
              ? palette.surfaceMuted
              : (option.wasFoundOnBoard ? palette.accentSoft : palette.surface),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: isWrong ? 1.2 : 1.5,
          ),
          boxShadow: isWrong
              ? null
              : [
                  BoxShadow(
                    color: borderColor.withValues(alpha: 0.75),
                    offset: const Offset(0, 2.5),
                    blurRadius: 0,
                  ),
                ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              option.display,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w800,
                decoration: isWrong ? TextDecoration.lineThrough : null,
                color: isWrong ? palette.inkMuted : palette.ink,
              ),
            ),
            if (option.wasFoundOnBoard && !isWrong) ...[
              const SizedBox(height: 2),
              Text(
                '✦ Tahtada bulundu',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: palette.accent,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
