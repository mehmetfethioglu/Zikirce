import 'package:flutter/material.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/word_wheel/models/word_puzzle_model.dart';

class SentenceBoardWidget extends StatelessWidget {
  final List<SentenceWord> sentenceWords;
  final Set<int> solvedWordIds;
  final Function(SentenceWord word) onTapAuxiliary;
  final String? flyingWord;
  final int? flyingTargetId;

  const SentenceBoardWidget({
    super.key,
    required this.sentenceWords,
    required this.solvedWordIds,
    required this.onTapAuxiliary,
    this.flyingWord,
    this.flyingTargetId,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10.0, vertical: 8.0),
      decoration: BoxDecoration(
        color: (isDark ? AppColors.darkSurface : AppColors.lightSurface)
            .withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: AppColors.emeraldGreen.withValues(alpha: 0.3),
          width: 1.0,
        ),
      ),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 6.0,
        runSpacing: 6.0,
        children: [
          for (final word in sentenceWords)
            _SentenceWordCard(
              word: word,
              isSolved: solvedWordIds.contains(word.id),
              isFlying: flyingTargetId == word.id,
              isDark: isDark,
              onTap: () {
                if (!solvedWordIds.contains(word.id) &&
                    word.type == SentenceWordType.auxiliary) {
                  onTapAuxiliary(word);
                }
              },
            ),
        ],
      ),
    );
  }
}

class _SentenceWordCard extends StatelessWidget {
  final SentenceWord word;
  final bool isSolved;
  final bool isFlying;
  final bool isDark;
  final VoidCallback onTap;

  const _SentenceWordCard({
    required this.word,
    required this.isSolved,
    required this.isFlying,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isAuxiliary = word.type == SentenceWordType.auxiliary;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 250),
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: isSolved
              ? AppColors.emeraldGreen
              : (isAuxiliary
                  ? const Color(0xFF78350F)
                  : const Color(0xFF1E293B)),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(
            color: isSolved
                ? Colors.white
                : (isAuxiliary
                    ? AppColors.warmOchre
                    : Colors.white24),
            width: isSolved ? 1.5 : 1.0,
          ),
          boxShadow: isSolved
              ? [
                  BoxShadow(
                    color: AppColors.emeraldGreen.withValues(alpha: 0.5),
                    blurRadius: 6,
                    spreadRadius: 1,
                  )
                ]
              : null,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (!isSolved && isAuxiliary) ...[
              const Icon(Icons.lightbulb_outline,
                  size: 13, color: AppColors.warmOchre),
              const SizedBox(width: 3),
              const Text(
                '?',
                style: TextStyle(
                  color: AppColors.warmOchre,
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
            ] else if (isSolved)
              Text(
                word.text,
                style: const TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                  letterSpacing: 0.5,
                ),
              )
            else
              Row(
                mainAxisSize: MainAxisSize.min,
                children: List.generate(
                  word.text.length,
                  (index) => Container(
                    width: 10,
                    height: 14,
                    margin: const EdgeInsets.symmetric(horizontal: 1.5),
                    decoration: BoxDecoration(
                      color: Colors.white12,
                      borderRadius: BorderRadius.circular(2),
                      border: Border.all(color: Colors.white24, width: 0.5),
                    ),
                    alignment: Alignment.center,
                    child: const Text(
                      '•',
                      style: TextStyle(
                        fontSize: 8,
                        color: Colors.white38,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
