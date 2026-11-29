import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../engine/ocr_proofreader_engine.dart';
import '../providers/reader_provider.dart';
import 'ocr_book_scan_card.dart';
import 'ocr_quick_word_correction_dialog.dart';

/// "Öneriler" tab listing suspicious words on the active page with quick fixes.
class OcrSuggestionsTabView extends ConsumerWidget {
  final VoidCallback onOpenDictionaryTab;

  const OcrSuggestionsTabView({
    required this.onOpenDictionaryTab,
    super.key,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final report = ref.watch(
      readerProvider.select(
        (s) =>
            s.currentReflowData?.ocrReviewReport ??
            const OcrPageReviewReport.empty(),
      ),
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      children: [
        const OcrBookScanCard(),
        const SizedBox(height: 12),
        if (report.suggestions.isEmpty)
          _EmptySuggestionsNotice(
            autoCorrectedCount: report.autoCorrectedCount,
            onOpenDictionaryTab: onOpenDictionaryTab,
          )
        else ...[
          FilledButton.icon(
            icon: const Icon(Icons.auto_fix_high_rounded, size: 18),
            label: Text(
              'Tüm Şüpheli Kelimeleri Otomatik Düzelt (${report.suggestionCount})',
            ),
            onPressed: () => _applyAllSuggestions(context, ref),
          ),
          const SizedBox(height: 12),
          for (final item in report.suggestions) _SuggestionCard(item: item),
        ],
      ],
    );
  }

  Future<void> _applyAllSuggestions(BuildContext context, WidgetRef ref) async {
    final count =
        await ref.read(readerProvider.notifier).applyAllPageOcrSuggestions();
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('✨ $count kelime ilgili sayfada otomatik düzeltildi!'),
        ),
      );
    }
  }
}

class _EmptySuggestionsNotice extends ConsumerWidget {
  final int autoCorrectedCount;
  final VoidCallback onOpenDictionaryTab;

  const _EmptySuggestionsNotice({
    required this.autoCorrectedCount,
    required this.onOpenDictionaryTab,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: const Color(0xFF10B981).withValues(alpha: 0.14),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.verified_rounded, size: 30, color: Color(0xFF10B981)),
          ),
          const SizedBox(height: 12),
          Text(
            'Bu Sayfada Şüpheli Kelime Kalmadı',
            textAlign: TextAlign.center,
            style: GoogleFonts.literata(fontSize: 16, fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 6),
          Text(
            autoCorrectedCount > 0
                ? 'OCR sonrası $autoCorrectedCount hatalı kelime ilgili sayfada otomatik olarak düzeltildi. Yapılan değişiklikleri "Otomatik" sekmesinden inceleyebilir veya geri alabilirsiniz.'
                : 'Sayfadaki tüm kelimeler Türkçe morfoloji ve OCR doğruluk denetiminden başarıyla geçti.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 12.5,
              height: 1.45,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              OutlinedButton.icon(
                icon: const Icon(Icons.refresh_rounded, size: 17),
                label: const Text('Sayfayı Yeniden Tara'),
                onPressed: () => ref.read(readerProvider.notifier).recheckCurrentPage(),
              ),
              OutlinedButton.icon(
                icon: const Icon(Icons.add_task_rounded, size: 17),
                label: const Text('Özel Kelime Düzeltmesi Ekle'),
                onPressed: onOpenDictionaryTab,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SuggestionCard extends ConsumerWidget {
  final OcrSuggestionItem item;

  const _SuggestionCard({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: AppColors.amberGold.withValues(alpha: 0.45)),
      ),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _SuggestionHeaderRow(item: item),
            const SizedBox(height: 6),
            OcrHighlightedContextSnippet(
              snippet: item.contextSnippet,
              highlightWord: item.suspiciousWord,
              highlightColor: Colors.redAccent,
              baseStyle: GoogleFonts.literata(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: theme.colorScheme.onSurface.withValues(alpha: 0.78),
              ),
            ),
            const SizedBox(height: 10),
            Text(
              'Önerilen Düzeltmeler (Uygulamak için dokunun):',
              style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            _SuggestionCandidatesWrap(item: item),
          ],
        ),
      ),
    );
  }
}

class _SuggestionHeaderRow extends ConsumerWidget {
  final OcrSuggestionItem item;

  const _SuggestionHeaderRow({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: Colors.redAccent.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Text(
            item.suspiciousWord,
            style: GoogleFonts.literata(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: Colors.redAccent,
              decoration: TextDecoration.underline,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            item.issueDescription,
            style: GoogleFonts.inter(
              fontSize: 11,
              fontWeight: FontWeight.w600,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ),
        TextButton(
          style: TextButton.styleFrom(visualDensity: VisualDensity.compact),
          onPressed: () => ref
              .read(readerProvider.notifier)
              .ignoreOcrSuggestion(item.suspiciousWord),
          child: const Text('Yoksay', style: TextStyle(fontSize: 11.5)),
        ),
      ],
    );
  }
}

class _SuggestionCandidatesWrap extends ConsumerWidget {
  final OcrSuggestionItem item;

  const _SuggestionCandidatesWrap({required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: [
        ...item.suggestions.map(
          (cand) => ActionChip(
            avatar: const Icon(
              Icons.check_circle_outline_rounded,
              size: 15,
              color: Color(0xFF10B981),
            ),
            label: Text(
              cand,
              style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
            ),
            onPressed: () => ref.read(readerProvider.notifier).applyOcrWordCorrection(
                  originalWord: item.suspiciousWord,
                  correctedWord: cand,
                  blockIndex: item.blockIndex,
                  addToAutoCorrectRules: true,
                ),
          ),
        ),
        ActionChip(
          avatar: const Icon(Icons.edit_outlined, size: 15),
          label: Text('Elle Yaz...', style: GoogleFonts.inter(fontSize: 11.5)),
          onPressed: () => OcrQuickWordCorrectionDialog.show(
            context,
            ref,
            item.suspiciousWord,
          ),
        ),
      ],
    );
  }
}
