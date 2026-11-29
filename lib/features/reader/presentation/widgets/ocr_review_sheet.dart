import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../domain/entities/book_entity.dart';
import '../../domain/ocr_precision_profile.dart';
import '../../engine/ocr_proofreader_engine.dart';
import '../providers/reader_provider.dart';
import 'ocr_auto_corrections_tab.dart';
import 'ocr_custom_dictionary_tab.dart';
import 'ocr_precision_action_bar.dart';
import 'ocr_quick_word_correction_dialog.dart';
import 'ocr_suggestions_tab_view.dart';

/// Microsoft Word "Gözden Geçir (Yazım Denetimi, Değişiklikleri İzle ve Otomatik Düzelt)" Paneli
class OcrReviewSheet extends ConsumerStatefulWidget {
  const OcrReviewSheet({super.key});

  static Future<void> show(BuildContext context) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Theme.of(context).colorScheme.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => const FractionallySizedBox(
        heightFactor: 0.68,
        child: OcrReviewSheet(),
      ),
    );
  }

  /// Metin içinden seçilen herhangi bir kelime için hızlı Word tarzı Tashih & Otomatik Düzeltme penceresi
  static Future<void> showQuickWordCorrectionDialog(
    BuildContext context,
    WidgetRef ref,
    String selectedText,
  ) =>
      OcrQuickWordCorrectionDialog.show(context, ref, selectedText);

  @override
  ConsumerState<OcrReviewSheet> createState() => _OcrReviewSheetState();
}

class _OcrReviewSheetState extends ConsumerState<OcrReviewSheet>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  static String _engineDisplayName(String engineKey) => switch (engineKey) {
        'paddle_onnx_v5_hq' => 'Derin Tashih (300 DPI + Hibrit)',
        'paddle_onnx_v5' => 'PP-DocLayout + PP-OCRv5',
        'mlkit' => 'ML Kit',
        'apple_vision' => 'Apple Vision',
        _ => 'Gömülü Metin',
      };

  @override
  Widget build(BuildContext context) {
    final currentBook = ref.watch(readerProvider.select((s) => s.currentBook));
    final isLoading = ref.watch(readerProvider.select((s) => s.isLoading));
    final report = ref.watch(
      readerProvider.select(
        (s) =>
            s.currentReflowData?.ocrReviewReport ??
            const OcrPageReviewReport.empty(),
      ),
    );
    final ocrEngineKey = ref.watch(
      readerProvider.select((s) => s.currentReflowData?.ocrEngine ?? 'legacy'),
    );
    final isPdfBook = currentBook != null &&
        currentBook.format == BookFormat.pdf &&
        !currentBook.filePath.startsWith('sample://');

    return SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _OcrReviewHeader(
            report: report,
            engineDisplayName: _engineDisplayName(ocrEngineKey),
          ),
          if (isPdfBook)
            OcrPrecisionActionBar(
              ocrEngineKey: ocrEngineKey,
              engineDisplayName: _engineDisplayName(ocrEngineKey),
              isLoading: isLoading,
              onStandardRescan: () =>
                  ref.read(readerProvider.notifier).rescanCurrentPageWithAiOcr(),
              onDeepProofread: () => ref
                  .read(readerProvider.notifier)
                  .rescanCurrentPageWithAiOcr(
                    overrideMode: OcrPrecisionMode.highPrecision,
                  ),
            ),
          TabBar(
            controller: _tabController,
            labelStyle: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.w700),
            tabs: [
              Tab(text: 'Öneriler (${report.suggestionCount})'),
              Tab(text: 'Otomatik (${report.autoCorrectedCount})'),
              const Tab(text: 'Tashih Sözlüğü'),
            ],
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                OcrSuggestionsTabView(
                  onOpenDictionaryTab: () => _tabController.animateTo(2),
                ),
                const OcrAutoCorrectionsTabView(),
                const OcrCustomDictionaryTabView(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _OcrReviewHeader extends ConsumerWidget {
  final OcrPageReviewReport report;
  final String engineDisplayName;

  const _OcrReviewHeader({
    required this.report,
    required this.engineDisplayName,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final currentPage = ref.watch(readerProvider.select((s) => s.currentPage));
    final isHighlightEnabled = ref.watch(
      readerProvider.select((s) => s.isOcrReviewHighlightEnabled),
    );

    return Column(
      children: [
        const SizedBox(height: 10),
        Center(
          child: Container(
            width: 42,
            height: 4,
            decoration: BoxDecoration(
              color: theme.colorScheme.outline.withValues(alpha: 0.45),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 14, 16, 8),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(Icons.spellcheck_rounded,
                    color: theme.colorScheme.primary, size: 22),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Gözden Geçir & Otomatik OCR Tashihi',
                      style: GoogleFonts.literata(
                          fontSize: 16.5, fontWeight: FontWeight.w800),
                    ),
                    Text(
                      'Sayfa $currentPage • Motor: $engineDisplayName • Doğruluk %${report.pageAccuracyPercent.toStringAsFixed(1)} • ${report.autoCorrectedCount} Otomatik',
                      style: GoogleFonts.inter(
                        fontSize: 11.5,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
                      ),
                    ),
                  ],
                ),
              ),
              FilterChip(
                selected: isHighlightEnabled,
                label: Text('Alt Çizgi',
                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700)),
                avatar: const Icon(Icons.format_underlined_rounded, size: 15),
                onSelected: (_) =>
                    ref.read(readerProvider.notifier).toggleOcrReviewHighlight(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
