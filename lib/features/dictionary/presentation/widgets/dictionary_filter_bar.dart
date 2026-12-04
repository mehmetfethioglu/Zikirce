import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/repositories/dictionary_repository.dart';
import '../../../progress/state/progress_controller.dart';
import '../../data/srs_repository.dart';
import '../../domain/srs_engine.dart';
import '../../state/dictionary_provider.dart';
import 'quick_review_sheet.dart';

class QuickReviewBanner extends StatelessWidget {
  const QuickReviewBanner({
    super.key,
    required this.progress,
    required this.dictRepo,
    required this.controller,
    this.srsRepository,
    this.isPlusActive = false,
  });

  final PlayerProgress progress;
  final DictionaryRepository dictRepo;
  final ProgressController controller;
  final SrsRepository? srsRepository;
  final bool isPlusActive;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final dueCount = srsRepository == null
        ? progress.discoveredWords.length
        : SrsEngine.countDueWords(
            progress.discoveredWords,
            srsRepository!.loadCards(),
            nowMs: DateTime.now().millisecondsSinceEpoch,
          );
    final titleText = isPlusActive
        ? 'Zayıf Kelime Kampı (10 Soru)'
        : 'SM-2 Akıllı Tekrar ($dueCount bekliyor)';

    return InkWell(
      onTap: () => showModernPopup<void>(
        context: context,
        builder: (_) => QuickReviewSheet(
          progress: progress,
          dictionaryRepository: dictRepo,
          srsRepository: srsRepository,
          isPlusActive: isPlusActive,
          onAnswer: (wordKey, correct) => controller.recordRecallAnswer(
            wordKey: wordKey,
            correct: correct,
          ),
          onFinish: (correctCount) =>
              controller.completeQuickReview(correctCount: correctCount),
        ),
      ),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
        decoration: BoxDecoration(
          color: palette.accentSoft,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: palette.accent.withValues(alpha: 0.35)),
        ),
        child: Row(
          children: [
            Icon(Icons.psychology_outlined, size: 20, color: palette.accent),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    titleText,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w700,
                      color: palette.accent,
                    ),
                  ),
                  Text(
                    'Keşfettiğin kelimeleri pekiştir, +15 puan kazan',
                    style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
                  ),
                ],
              ),
            ),
            Icon(Icons.arrow_forward_ios_rounded, size: 14, color: palette.accent),
          ],
        ),
      ),
    );
  }
}

class DictionaryFilterRow extends StatelessWidget {
  const DictionaryFilterRow({
    super.key,
    required this.filter,
    required this.progress,
    required this.onSelect,
  });

  final DictionaryFilter filter;
  final PlayerProgress progress;
  final ValueChanged<DictionaryFilter> onSelect;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final items = [
      (DictionaryFilter.all, 'Tümü'),
      (DictionaryFilter.discovered, 'Keşfedilen (${progress.discoveredWords.length})'),
      (DictionaryFilter.mastered, 'Özümsenen (${progress.masteredWordCount})'),
      (DictionaryFilter.saved, 'Kayıtlı (${progress.savedWords.length})'),
    ];
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          for (final (f, label) in items) ...[
            ChoiceChip(
              label: Text(label),
              selected: filter == f,
              onSelected: (_) => onSelect(f),
              showCheckmark: false,
              backgroundColor: palette.surface,
              selectedColor: palette.accentSoft,
              side: BorderSide(
                color: filter == f ? palette.accent : palette.border,
              ),
              labelStyle: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: filter == f ? palette.accent : palette.inkMuted,
              ),
              shape: const StadiumBorder(),
            ),
            const SizedBox(width: 8),
          ],
        ],
      ),
    );
  }
}
