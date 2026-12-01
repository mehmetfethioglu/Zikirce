import 'package:flutter/material.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';

InputDecoration zikirSheetFieldDecoration({
  required AppThemeColors colors,
  required IconData icon,
  String? hintText,
  TextDirection? hintTextDirection,
  TextStyle? hintStyle,
  Widget? suffixIcon,
  double verticalPadding = 12,
}) {
  return InputDecoration(
    hintText: hintText,
    hintTextDirection: hintTextDirection,
    hintStyle:
        hintStyle ?? TextStyle(color: colors.secondaryTextAlt, fontSize: 13),
    filled: true,
    fillColor: colors.pageBackground,
    prefixIcon: Icon(icon, size: 20, color: colors.accent),
    suffixIcon: suffixIcon,
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.borderStroke),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.borderStroke),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: colors.accent, width: 1.5),
    ),
    contentPadding: EdgeInsets.symmetric(
      horizontal: 14,
      vertical: verticalPadding,
    ),
  );
}

class ZikirFormLabel extends StatelessWidget {
  final String text;
  final AppThemeColors colors;

  const ZikirFormLabel({super.key, required this.text, required this.colors});

  @override
  Widget build(BuildContext context) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.bold,
        color: colors.primaryText,
      ),
    );
  }
}

class ZikirFavoriteToggleCard extends StatelessWidget {
  final AppThemeColors colors;
  final bool isTurkish;
  final bool isFavorite;
  final ValueChanged<bool> onChanged;

  const ZikirFavoriteToggleCard({
    super.key,
    required this.colors,
    required this.isTurkish,
    required this.isFavorite,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: colors.pageBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(
                isFavorite ? Icons.star_rounded : Icons.star_border_rounded,
                color:
                    isFavorite ? const Color(0xFFF59E0B) : colors.secondaryTextAlt,
                size: 22,
              ),
              const SizedBox(width: 8),
              Text(
                isTurkish ? 'Favorilere Ekle' : 'Add to Favorites',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
            ],
          ),
          Switch.adaptive(
            value: isFavorite,
            activeTrackColor: colors.accent,
            onChanged: (val) {
              HapticService.selectionClick();
              onChanged(val);
            },
          ),
        ],
      ),
    );
  }
}

class ZikirTipBanner extends StatelessWidget {
  final AppThemeColors colors;
  final String text;
  final bool outlined;

  const ZikirTipBanner({
    super.key,
    required this.colors,
    required this.text,
    this.outlined = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(outlined ? 12 : 10),
      decoration: BoxDecoration(
        color: outlined
            ? colors.pageBackground
            : colors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(outlined ? 14 : 12),
        border: outlined ? Border.all(color: colors.borderStroke) : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (outlined)
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Text('💡', style: TextStyle(fontSize: 14)),
            )
          else
            Text('💡', style: TextStyle(fontSize: 14, color: colors.accent)),
          SizedBox(width: outlined ? 10 : 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontSize: outlined ? 11.5 : 11,
                color: colors.secondaryTextAlt,
                height: outlined ? 1.35 : null,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SelectedZikirPreviewCard extends StatelessWidget {
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final Zikir selection;
  final String arabicFont;
  final bool isBoldArabic;

  const SelectedZikirPreviewCard({
    super.key,
    required this.colors,
    required this.l10n,
    required this.selection,
    required this.arabicFont,
    required this.isBoldArabic,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.accent.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: colors.accent.withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Text('📿', style: TextStyle(fontSize: 18)),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      selection.name,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: colors.primaryText,
                      ),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 2),
                    Text(
                      '${l10n.zikirPageTotal}: ${selection.totalCount} · ${selection.category}',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: colors.secondaryTextAlt,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (selection.arabic != null &&
              selection.arabic!.trim().isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: colors.pageBackground.withValues(alpha: 0.5),
                borderRadius: BorderRadius.circular(10),
              ),
              alignment: Alignment.centerRight,
              child: QuranStyleArabicText(
                text: selection.arabic!,
                fontSize: 18,
                height: 1.85,
                fontFamilyOverride: arabicFont,
                boldOverride: isBoldArabic,
                color: colors.zikirArabicColor,
                textAlign: TextAlign.right,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
