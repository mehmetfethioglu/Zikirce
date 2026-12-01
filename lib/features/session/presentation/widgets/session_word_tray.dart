import 'package:flutter/material.dart';

import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import 'cuhela_mini_mascot.dart';

/// Bottom recessed glass word progress tray flanked by a reactive mini companion
/// and a luminous counter orb in Cuhela's petroleum-emerald-gold palette.
class SessionWordTray extends StatelessWidget {
  const SessionWordTray({
    super.key,
    required this.words,
    required this.foundWords,
    required this.hintedCells,
    required this.spotlightWordKey,
    required this.isComboHot,
    required this.isUrgent,
    required this.onSelectWord,
  });

  final List<PlacedWord> words;
  final Set<String> foundWords;
  final Set<String> hintedCells;
  final String? spotlightWordKey;
  final bool isComboHot;
  final bool isUrgent;
  final void Function(String wordKey) onSelectWord;

  @override
  Widget build(BuildContext context) {
    final foundCount =
        words.where((w) => foundWords.contains(w.word)).length;

    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 4, 12, 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          CuhelaMiniMascot(
            isComboHot: isComboHot,
            isUrgent: isUrgent,
            hasProgress: foundCount > 0,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Container(
              constraints: const BoxConstraints(minHeight: 54, maxHeight: 74),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF1B363E).withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: const Color(0xFFF6E2B3).withValues(alpha: 0.28),
                  width: 1.3,
                ),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x450E1F24),
                    offset: Offset(0, 3),
                    blurRadius: 6,
                  ),
                ],
              ),
              child: SingleChildScrollView(
                child: Center(
                  child: Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 8,
                    runSpacing: 5,
                    children: [
                      for (final w in words)
                        _MaskedWordChip(
                          word: w,
                          isSolved: foundWords.contains(w.word),
                          isSpotlight: spotlightWordKey == w.word,
                          hintedCells: hintedCells,
                          onTap: () => onSelectWord(w.word),
                        ),
                    ],
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          _GlassCounterOrb(
            foundCount: foundCount,
            totalCount: words.length,
            isUrgent: isUrgent,
          ),
        ],
      ),
    );
  }
}

class _MaskedWordChip extends StatelessWidget {
  const _MaskedWordChip({
    required this.word,
    required this.isSolved,
    required this.isSpotlight,
    required this.hintedCells,
    required this.onTap,
  });

  final PlacedWord word;
  final bool isSolved;
  final bool isSpotlight;
  final Set<String> hintedCells;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
        decoration: BoxDecoration(
          color: isSpotlight
              ? const Color(0xFFF6E2B3).withValues(alpha: 0.16)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSpotlight
                ? const Color(0xFFE7A84E)
                : const Color(0xFFF6E2B3).withValues(alpha: 0.10),
            width: isSpotlight ? 1.2 : 0.8,
          ),
        ),
        child: isSolved
            ? _SolvedWordBadge(display: word.display)
            : _MaskedWordText(word: word, hintedCells: hintedCells),
      ),
    );
  }
}

class _SolvedWordBadge extends StatelessWidget {
  const _SolvedWordBadge({required this.display});

  final String display;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.check_rounded,
          size: 12,
          color: Color(0xFF7BE0C3),
        ),
        const SizedBox(width: 2),
        Text(
          display,
          style: const TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w900,
            color: Color(0xFF7BE0C3),
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }
}

class _MaskedWordText extends StatelessWidget {
  const _MaskedWordText({
    required this.word,
    required this.hintedCells,
  });

  final PlacedWord word;
  final Set<String> hintedCells;

  @override
  Widget build(BuildContext context) {
    final cells = word.cells;
    final chars = word.display.split('');
    final spans = <TextSpan>[];
    for (var i = 0; i < cells.length && i < chars.length; i++) {
      final (r, c) = cells[i];
      final hinted = hintedCells.contains(PlayerProgress.cellKey(r, c));
      spans.add(
        TextSpan(
          text: hinted ? chars[i] : '•',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.8,
            color: hinted
                ? const Color(0xFFE7A84E)
                : const Color(0xFFF6E2B3).withValues(alpha: 0.82),
          ),
        ),
      );
    }
    return RichText(text: TextSpan(children: spans));
  }
}

class _GlassCounterOrb extends StatelessWidget {
  const _GlassCounterOrb({
    required this.foundCount,
    required this.totalCount,
    required this.isUrgent,
  });

  final int foundCount;
  final int totalCount;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    final glowColor =
        isUrgent ? const Color(0xFFD96C2C) : const Color(0xFF3E8E7E);

    return Container(
      width: 46,
      height: 50,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            const Color(0xFFF6E2B3).withValues(alpha: 0.26),
            const Color(0xFF1B363E).withValues(alpha: 0.88),
            glowColor.withValues(alpha: 0.40),
          ],
        ),
        border: Border.all(
          color: const Color(0xFFF6E2B3).withValues(alpha: 0.45),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: glowColor.withValues(alpha: 0.35),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 4,
            child: Container(
              width: 24,
              height: 6,
              decoration: BoxDecoration(
                color: const Color(0xFFF6E2B3).withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(999),
              ),
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$foundCount',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: isUrgent
                      ? const Color(0xFFF6E2B3)
                      : const Color(0xFF7BE0C3),
                  height: 1.0,
                ),
              ),
              Text(
                '/$totalCount',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                  color: const Color(0xFFF6E2B3).withValues(alpha: 0.82),
                  height: 1.0,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
