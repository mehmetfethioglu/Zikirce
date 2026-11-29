import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../engine/ocr_proofreader_engine.dart';
import '../providers/reader_provider.dart';
import 'ocr_book_scan_card.dart';

/// "Otomatik" tab displaying auto-corrected OCR tokens with one-tap revert.
class OcrAutoCorrectionsTabView extends ConsumerWidget {
  const OcrAutoCorrectionsTabView({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final report = ref.watch(
      readerProvider.select(
        (s) =>
            s.currentReflowData?.ocrReviewReport ??
            const OcrPageReviewReport.empty(),
      ),
    );

    if (report.autoCorrections.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Text(
            'Bu sayfada henüz otomatik düzeltilen bir OCR kelimesi kaydı bulunmuyor.',
            textAlign: TextAlign.center,
            style: GoogleFonts.inter(
              fontSize: 13,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
            ),
          ),
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
      itemCount: report.autoCorrections.length,
      itemBuilder: (ctx, idx) =>
          _AutoCorrectionCard(corr: report.autoCorrections[idx]),
    );
  }
}

class _AutoCorrectionCard extends ConsumerWidget {
  final OcrCorrectionItem corr;

  const _AutoCorrectionCard({required this.corr});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(color: theme.colorScheme.outline.withValues(alpha: 0.4)),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(
                  corr.originalWord,
                  style: GoogleFonts.literata(
                    fontSize: 13,
                    color: Colors.redAccent,
                    decoration: TextDecoration.lineThrough,
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(horizontal: 6),
                  child: Icon(Icons.arrow_forward_rounded, size: 14),
                ),
                Expanded(
                  child: Text(
                    corr.correctedWord,
                    style: GoogleFonts.literata(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: const Color(0xFF10B981),
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    corr.ruleCategory,
                    style: GoogleFonts.inter(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ),
                const SizedBox(width: 4),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                    padding: const EdgeInsets.symmetric(horizontal: 6),
                  ),
                  icon: const Icon(Icons.undo_rounded, size: 14),
                  label: const Text('Geri Al', style: TextStyle(fontSize: 11)),
                  onPressed: () => _revertCorrection(context, ref),
                ),
              ],
            ),
            if (corr.contextSnippet.isNotEmpty) ...[
              const SizedBox(height: 4),
              OcrHighlightedContextSnippet(
                snippet: corr.contextSnippet,
                highlightWord: corr.correctedWord,
                highlightColor: const Color(0xFF10B981),
                baseStyle: GoogleFonts.literata(
                  fontSize: 11.5,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Future<void> _revertCorrection(BuildContext context, WidgetRef ref) async {
    await ref.read(readerProvider.notifier).revertOcrAutoCorrection(corr);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            '↩️ "${corr.correctedWord}" kelimesi "${corr.originalWord}" hâline geri alındı.',
          ),
        ),
      );
    }
  }
}
