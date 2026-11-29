import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/theme/app_colors.dart';
import '../../engine/ocr_proofreader_engine.dart';
import '../providers/reader_provider.dart';

/// Whole-book OCR proofreading scan progress and issue-jump card.
class OcrBookScanCard extends ConsumerWidget {
  const OcrBookScanCard({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final hasBook = ref.watch(readerProvider.select((s) => s.currentBook != null));
    final scanState = ref.watch(readerProvider.select((s) => s.bookOcrScan));
    if (!hasBook) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.45),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.25),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _BookScanHeaderRow(isScanning: scanState.isScanning),
          _BookScanStatusBody(scanState: scanState),
        ],
      ),
    );
  }
}

class _BookScanHeaderRow extends ConsumerWidget {
  final bool isScanning;

  const _BookScanHeaderRow({required this.isScanning});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Row(
      children: [
        Icon(Icons.auto_fix_normal_rounded, size: 18, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            'Kitap Geneli Kusursuz Okuma Taraması',
            style: GoogleFonts.inter(fontSize: 12.5, fontWeight: FontWeight.w700),
          ),
        ),
        if (isScanning)
          TextButton.icon(
            style: TextButton.styleFrom(
              visualDensity: VisualDensity.compact,
              foregroundColor: Colors.redAccent,
            ),
            icon: const Icon(Icons.stop_circle_outlined, size: 16),
            label: const Text('İptal'),
            onPressed: () => ref.read(readerProvider.notifier).cancelBookOcrScan(),
          )
        else
          FilledButton.tonalIcon(
            style: FilledButton.styleFrom(
              visualDensity: VisualDensity.compact,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            ),
            icon: const Icon(Icons.manage_search_rounded, size: 16),
            label: Text(
              'Tüm Kitabı Tara',
              style: GoogleFonts.inter(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            onPressed: () => ref.read(readerProvider.notifier).scanEntireBookForOcr(),
          ),
      ],
    );
  }
}

class _BookScanStatusBody extends ConsumerWidget {
  final BookOcrScanState scanState;

  const _BookScanStatusBody({required this.scanState});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    if (scanState.isScanning) {
      final progress = scanState.totalPages > 0
          ? (scanState.scannedPages / scanState.totalPages).clamp(0.0, 1.0)
          : 0.0;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(value: progress),
          ),
          const SizedBox(height: 6),
          Text(
            'Taranıyor: ${scanState.scannedPages} / ${scanState.totalPages} · ${scanState.totalAutoCorrected} otomatik onarım · ${scanState.totalRemainingSuggestions} şüpheli',
            style: GoogleFonts.inter(
              fontSize: 11,
              color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
            ),
          ),
        ],
      );
    }

    if (scanState.scannedPages <= 0) {
      return Padding(
        padding: const EdgeInsets.only(top: 4),
        child: Text(
          'Tüm bölüm veya sayfaları önceden tarayıp OCR hatalarını otomatik onarın ve şüpheli sayfalara tek dokunuşla atlayın.',
          style: GoogleFonts.inter(
            fontSize: 11,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.65),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 8),
        Text(
          '${scanState.scannedPages} sayfa/bölüm tarandı · ${scanState.totalAutoCorrected} otomatik onarım · ${scanState.totalRemainingSuggestions} şüpheli kelime',
          style: GoogleFonts.inter(
            fontSize: 11.5,
            fontWeight: FontWeight.w600,
            color: scanState.totalRemainingSuggestions == 0
                ? const Color(0xFF10B981)
                : AppColors.amberGold,
          ),
        ),
        if (scanState.pagesWithIssues.isNotEmpty) ...[
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: scanState.pagesWithIssues.take(16).map((issue) {
              return Tooltip(
                message: '${issue.title}: ${issue.previewWords.join(", ")}',
                child: ActionChip(
                  visualDensity: VisualDensity.compact,
                  label: Text(
                    'S.${issue.pageNumber} (${issue.suggestionCount})',
                    style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.w700),
                  ),
                  onPressed: () {
                    ref.read(readerProvider.notifier).jumpToPage(issue.pageNumber);
                    Navigator.pop(context);
                  },
                ),
              );
            }).toList(),
          ),
        ],
      ],
    );
  }
}

/// Highlights a target word inside a short OCR context snippet.
class OcrHighlightedContextSnippet extends StatelessWidget {
  final String snippet;
  final String highlightWord;
  final Color highlightColor;
  final TextStyle baseStyle;

  const OcrHighlightedContextSnippet({
    required this.snippet,
    required this.highlightWord,
    required this.highlightColor,
    required this.baseStyle,
    super.key,
  });

  @override
  Widget build(BuildContext context) {
    final cleanTarget = highlightWord.trim();
    if (cleanTarget.isEmpty || snippet.isEmpty) {
      return Text('“$snippet”', maxLines: 2, overflow: TextOverflow.ellipsis, style: baseStyle);
    }

    final snippetLower = OcrProofreaderEngine.toTurkishLower(snippet);
    final targetLower = OcrProofreaderEngine.toTurkishLower(cleanTarget);
    final idx = snippetLower.indexOf(targetLower);
    if (idx < 0 ||
        snippetLower.length != snippet.length ||
        idx + targetLower.length > snippet.length) {
      return Text('“$snippet”', maxLines: 2, overflow: TextOverflow.ellipsis, style: baseStyle);
    }

    return Text.rich(
      TextSpan(
        style: baseStyle,
        children: [
          const TextSpan(text: '“'),
          TextSpan(text: snippet.substring(0, idx)),
          TextSpan(
            text: snippet.substring(idx, idx + targetLower.length),
            style: baseStyle.copyWith(
              fontWeight: FontWeight.w800,
              color: highlightColor,
              backgroundColor: highlightColor.withValues(alpha: 0.14),
            ),
          ),
          TextSpan(text: snippet.substring(idx + targetLower.length)),
          const TextSpan(text: '”'),
        ],
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
