import 'package:flutter/material.dart';

import '../../../../core/widgets/session_audio_controls.dart';
import '../../state/session_controller.dart';
import '../../state/session_state.dart';
import 'quote_guess_cards.dart';
import 'session_arena_backdrop.dart';
import 'session_power_orb.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';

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

    return SessionArenaBackdrop(
      child: SafeArea(
        child: Column(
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
                      onSpeakClue: () =>
                          controller.speakMeaning(activeBlank.wordKey),
                      onSubmitGuess: controller.submitBlankGuess,
                    )
                  else
                    QuoteSolvedBanner(
                      quote: slot.quote,
                      isLast: qIdx + 1 >= totalQuotes,
                      onShare: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) =>
                              QuoteShareStudioScreen(level: slot.quote),
                        ),
                      ),
                      onNext: controller.nextQuoteOrSummary,
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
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
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
      child: Row(
        children: [
          SessionHeaderOrb(
            onPressed: onExitRequested,
            icon: Icons.arrow_back_rounded,
            tooltip: 'Oturumdan çık',
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Vecize Tahmin Oyunu',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFFFFFDF8),
                  ),
                ),
                Text(
                  '$packTitle • ${qIdx + 1} / $totalQuotes vecize',
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF6E2B3),
                  ),
                ),
              ],
            ),
          ),
          _QuoteStepDots(total: totalQuotes, current: qIdx),
          const SizedBox(width: 8),
          const SessionAudioButton.arenaOrb(size: 38),
        ],
      ),
    );
  }
}

class _QuoteStepDots extends StatelessWidget {
  const _QuoteStepDots({
    required this.total,
    required this.current,
  });

  final int total;
  final int current;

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
            color: done
                ? const Color(0xFF3E8E7E)
                : (active
                    ? const Color(0xFFE7A84E)
                    : const Color(0xFFF6E2B3).withValues(alpha: 0.28)),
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
    this.onSpeakClue,
  });

  final QuoteBlankQuestion blank;
  final bool showClue;
  final VoidCallback onToggleClue;
  final void Function(String key) onSubmitGuess;
  final VoidCallback? onSpeakClue;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BlankHintStrip(
          blank: blank,
          showClue: showClue,
          onToggleClue: onToggleClue,
          onSpeakClue: onSpeakClue,
        ),
        const SizedBox(height: 14),
        Text(
          'Boşluğa uygun kelimeyi seç:',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w800,
            color: const Color(0xFFF6E2B3).withValues(alpha: 0.90),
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
    this.onSpeakClue,
  });

  final QuoteBlankQuestion blank;
  final bool showClue;
  final VoidCallback onToggleClue;
  final VoidCallback? onSpeakClue;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: const Color(0xFF1B363E).withValues(alpha: 0.84),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: const Color(0xFFF6E2B3).withValues(alpha: 0.28),
        ),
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
                color: blank.wasFoundOnBoard
                    ? const Color(0xFF7BE0C3)
                    : const Color(0xFFE7A84E),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  blank.wasFoundOnBoard
                      ? 'Bu kelimeyi tahtada buldun (${blank.display[0]}...)'
                      : 'Lügat ipucu ile doğru kelimeyi tahmin et',
                  style: const TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFFFFFDF8),
                  ),
                ),
              ),
              TextButton(
                onPressed: onToggleClue,
                style: TextButton.styleFrom(
                  foregroundColor: const Color(0xFFF6E2B3),
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
                child: Text(showClue ? 'Gizle' : 'İpucunu Gör'),
              ),
            ],
          ),
          if (showClue) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                Expanded(
                  child: Text(
                    blank.clue,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontStyle: FontStyle.italic,
                      color: const Color(0xFFF6E2B3).withValues(alpha: 0.88),
                    ),
                  ),
                ),
                if (onSpeakClue != null)
                  IconButton(
                    constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
                    padding: EdgeInsets.zero,
                    tooltip: 'Anlamı dinle',
                    onPressed: onSpeakClue,
                    icon: const Icon(Icons.volume_up_rounded, size: 18, color: Color(0xFFF6E2B3)),
                  ),
              ],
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
    final gradient = isWrong
        ? const [Color(0xFF203D46), Color(0xFF162E35)]
        : (option.wasFoundOnBoard
            ? const [Color(0xFFE6F7F2), Color(0xFFBFECE0)]
            : const [Color(0xFFFFFDF8), Color(0xFFF6E2B3)]);
    final bevelColor = isWrong
        ? const Color(0xFF0E1F24)
        : (option.wasFoundOnBoard
            ? const Color(0xFF2C6B5E)
            : const Color(0xFFC4A56A));
    final borderColor = isWrong
        ? const Color(0xFFD96C2C).withValues(alpha: 0.45)
        : const Color(0xFFFFFDF8);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: gradient,
          ),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: borderColor,
            width: isWrong ? 1.1 : 1.5,
          ),
          boxShadow: isWrong
              ? null
              : [
                  BoxShadow(
                    color: bevelColor,
                    offset: const Offset(0, 3.5),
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
                fontWeight: FontWeight.w900,
                decoration: isWrong ? TextDecoration.lineThrough : null,
                color: isWrong
                    ? const Color(0xFFF6E2B3).withValues(alpha: 0.45)
                    : const Color(0xFF1B363E),
              ),
            ),
            if (option.wasFoundOnBoard && !isWrong) ...[
              const SizedBox(height: 2),
              const Text(
                '✦ Tahtada bulundu',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF274C56),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
