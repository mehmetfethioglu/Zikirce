import 'package:drift/drift.dart' hide Column;
import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import 'zikir_action_menu.dart';

export 'zikir_vakur_virtue_panel.dart' show ZikirVakurVirtuePanel;

/// Top metadata row: active indicator, index, category, favorite & action menu.
class ZikirVakurTopRow extends StatelessWidget {
  final Zikir zikir;
  final int index;
  final bool isActiveSelected;
  final VoidCallback onToggleFavorite;
  final Future<void> Function(Insertable<Zikir>) onSaveEdit;
  final Future<void> Function() onResetCount;
  final Future<void> Function() onDelete;

  const ZikirVakurTopRow({
    super.key,
    required this.zikir,
    required this.index,
    required this.isActiveSelected,
    required this.onToggleFavorite,
    required this.onSaveEdit,
    required this.onResetCount,
    required this.onDelete,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        if (isActiveSelected) ...[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: colors.accent,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
        ],
        Text(
          '${(index + 1).toString().padLeft(2, '0')}  ·  ',
          style: TextStyle(
            color: colors.accent,
            fontWeight: FontWeight.w700,
            fontSize: 12,
            letterSpacing: 0.5,
          ),
        ),
        Expanded(
          child: Text(
            zikir.category,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: colors.secondaryTextAlt,
              letterSpacing: 0.2,
            ),
          ),
        ),
        InkWell(
          onTap: onToggleFavorite,
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(6.0),
            child: Icon(
              zikir.isFavorite ? Icons.star_rounded : Icons.star_outline_rounded,
              color: zikir.isFavorite
                  ? const Color(0xFFD97706)
                  : colors.tertiaryText,
              size: 21,
            ),
          ),
        ),
        ZikirActionMenu(
          zikir: zikir,
          onSaveEdit: onSaveEdit,
          onResetCount: onResetCount,
          onDelete: onDelete,
        ),
      ],
    );
  }
}

/// Highlighted Arabic calligraphy or fallback title text.
class ZikirVakurArabicCalligraphy extends StatelessWidget {
  final Zikir zikir;
  final double fontSize;
  final String arabicFontFamily;
  final bool isBoldArabic;
  final bool isDark;
  final bool highlightDivine;

  const ZikirVakurArabicCalligraphy({
    super.key,
    required this.zikir,
    required this.fontSize,
    required this.arabicFontFamily,
    required this.isBoldArabic,
    required this.isDark,
    required this.highlightDivine,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final hasArabic = zikir.arabic != null && zikir.arabic!.trim().isNotEmpty;
    if (!hasArabic) {
      return Text(
        zikir.name,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.w600,
          color: colors.zikirArabicColor,
        ),
      );
    }
    return Text.rich(
      TextSpan(
        children: QuranWordHighlighter.buildHighlightedSpans(
          rawText: zikir.arabic!,
          baseStyle: TextStyle(
            fontFamily: arabicFontFamily,
            fontSize: fontSize,
            fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
            height: 1.75,
            color: colors.zikirArabicColor,
          ),
          isDark: isDark,
          enabled: highlightDivine,
          fontFamily: arabicFontFamily,
          isBold: isBoldArabic,
        ),
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.center,
    );
  }
}

/// Progress hairline + footer counter summary + start action button.
class ZikirVakurFooterSection extends StatelessWidget {
  final Zikir zikir;
  final double progress;
  final bool isCompact;
  final bool isActiveSelected;
  final String? primaryActionLabel;
  final IconData? primaryActionIcon;
  final VoidCallback onStartZikir;

  const ZikirVakurFooterSection({
    super.key,
    required this.zikir,
    required this.progress,
    required this.isCompact,
    required this.isActiveSelected,
    this.primaryActionLabel,
    this.primaryActionIcon,
    required this.onStartZikir,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(2),
          child: LinearProgressIndicator(
            value: progress,
            minHeight: 2.5,
            backgroundColor: colors.borderStroke.withValues(alpha: 0.5),
            valueColor: AlwaysStoppedAnimation<Color>(colors.accent),
          ),
        ),
        SizedBox(height: isCompact ? 8 : 14),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  RichText(
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    text: TextSpan(
                      children: [
                        TextSpan(
                          text: '${zikir.currentCount}',
                          style: TextStyle(
                            fontSize: isCompact ? 14.5 : 16,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryText,
                          ),
                        ),
                        TextSpan(
                          text: ' / ${zikir.target}',
                          style: TextStyle(
                            fontSize: isCompact ? 12 : 13,
                            fontWeight: FontWeight.w500,
                            color: colors.secondaryTextAlt,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '${l10n.zikirPageTotal}: ${zikir.totalCount}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 11.5, color: colors.tertiaryText),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            TextButton.icon(
              onPressed: onStartZikir,
              style: TextButton.styleFrom(
                backgroundColor: isActiveSelected
                    ? colors.accent
                    : colors.accent.withValues(alpha: 0.12),
                foregroundColor: isActiveSelected ? Colors.white : colors.accent,
                padding: EdgeInsets.symmetric(
                  horizontal: isCompact ? 14 : 18,
                  vertical: isCompact ? 8 : 11,
                ),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: Icon(
                primaryActionIcon ?? Icons.fingerprint_rounded,
                size: 18,
              ),
              label: Text(
                primaryActionLabel ??
                    (l10n.isTurkish ? 'Zikre Başla' : 'Start Dhikr'),
                style: const TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 0.1,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
