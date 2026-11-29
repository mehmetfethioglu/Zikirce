import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/l10n/tahrir_localizations.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/reading_mode_hysteresis.dart';

/// Compact 3-mode selector (`Reflow`, `Print`, `PDF`) shown in the reader top bar.
class ReaderViewSelectorBar extends StatelessWidget {
  final ReaderDisplayMode displayMode;
  final bool isPro;
  final ValueChanged<ReaderDisplayMode> onSelectMode;
  final VoidCallback onLockedTap;

  const ReaderViewSelectorBar({
    super.key,
    required this.displayMode,
    required this.isPro,
    required this.onSelectMode,
    required this.onLockedTap,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final l10n = TahrirLocalizations.of(context);
    final activeMode = switch (displayMode) {
      ReaderDisplayMode.originalPdf => 'pdf',
      ReaderDisplayMode.opticalReflow => 'optical',
      ReaderDisplayMode.textReflow => 'reflow',
    };

    Widget buildChip(
      String modeKey,
      String label,
      ReaderDisplayMode targetMode, {
      bool locked = false,
    }) {
      final isSelected = activeMode == modeKey;
      return Semantics(
        button: true,
        selected: isSelected,
        label: '$label${locked ? ' (Pro)' : ''}',
        child: InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: locked ? onLockedTap : () => onSelectMode(targetMode),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4),
            decoration: BoxDecoration(
              color: isSelected
                  ? theme.colorScheme.primary.withValues(alpha: 0.16)
                  : Colors.transparent,
              borderRadius: BorderRadius.circular(7),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  label,
                  style: GoogleFonts.inter(
                    fontSize: 10.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: isSelected
                        ? theme.colorScheme.primary
                        : theme.colorScheme.onSurface.withValues(alpha: 0.72),
                  ),
                ),
                if (locked) ...[
                  const SizedBox(width: 2),
                  const Icon(
                    Icons.lock_outline_rounded,
                    size: 11,
                    color: AppColors.amberGold,
                  ),
                ],
              ],
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(2),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: theme.colorScheme.outline.withValues(alpha: 0.45),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          buildChip(
            'reflow',
            l10n.modeReflow,
            ReaderDisplayMode.textReflow,
            locked: !isPro,
          ),
          buildChip(
            'optical',
            l10n.modeOptical,
            ReaderDisplayMode.opticalReflow,
            locked: !isPro,
          ),
          buildChip('pdf', l10n.modePdf, ReaderDisplayMode.originalPdf),
        ],
      ),
    );
  }
}
