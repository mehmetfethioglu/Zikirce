import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/l10n/tahrir_localizations.dart';

/// Bottom page scrubber with previous/next page buttons and accessible labels.
class ReaderPageSlider extends StatelessWidget {
  final int currentPage;
  final int totalPages;
  final VoidCallback onPreviousPage;
  final VoidCallback onNextPage;
  final ValueChanged<int> onJumpToPage;

  const ReaderPageSlider({
    super.key,
    required this.currentPage,
    required this.totalPages,
    required this.onPreviousPage,
    required this.onNextPage,
    required this.onJumpToPage,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = TahrirLocalizations.of(context);
    final safeTotal = totalPages > 0 ? totalPages : 1;
    final safeCurrent = currentPage.clamp(1, safeTotal).toDouble();

    return Row(
      children: [
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: l10n.previousPage,
          icon: const Icon(Icons.chevron_left_rounded, size: 24),
          onPressed: onPreviousPage,
        ),
        Expanded(
          child: Semantics(
            slider: true,
            label: l10n.pageCounter(currentPage, safeTotal),
            child: SliderTheme(
              data: SliderTheme.of(context).copyWith(
                trackHeight: 2.5,
                thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 5),
                overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
              ),
              child: Slider(
                value: safeCurrent,
                min: 1,
                max: safeTotal.toDouble(),
                divisions: safeTotal > 1 ? safeTotal - 1 : 1,
                onChanged: (val) => onJumpToPage(val.round()),
              ),
            ),
          ),
        ),
        Text(
          l10n.pageCounter(currentPage, safeTotal),
          style: GoogleFonts.inter(
            fontSize: 11,
            fontWeight: FontWeight.w700,
            color: theme.colorScheme.onSurface.withValues(alpha: 0.72),
          ),
        ),
        IconButton(
          visualDensity: VisualDensity.compact,
          tooltip: l10n.nextPage,
          icon: const Icon(Icons.chevron_right_rounded, size: 24),
          onPressed: onNextPage,
        ),
      ],
    );
  }
}
