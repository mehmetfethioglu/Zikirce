import 'package:flutter/material.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../domain/interactive_talim_models.dart';

/// Blank-fill practice mode view for interactive talim.
class TalimBoslukModeView extends StatelessWidget {
  final String maskedVerseText;
  final List<TalimBlankOption> options;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final String arabicFont;
  final ValueChanged<TalimBlankOption> onOptionSelected;

  const TalimBoslukModeView({
    super.key,
    required this.maskedVerseText,
    required this.options,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.arabicFont,
    required this.onOptionSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: const Color(0xFFF59E0B).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.3),
              ),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit_note_rounded, color: Color(0xFFF59E0B), size: 16),
                SizedBox(width: 6),
                Text(
                  'Eksik Kalan Kelimeyi Bulup Tamamlayınız',
                  style: TextStyle(
                    color: Color(0xFFF59E0B),
                    fontWeight: FontWeight.bold,
                    fontSize: 12.5,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          decoration: BoxDecoration(
            color: cardBg,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: const Color(0xFFF59E0B), width: 1.5),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFF59E0B).withValues(alpha: 0.1),
                blurRadius: 14,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: QuranStyleArabicText(
            text: maskedVerseText,
            textAlign: TextAlign.center,
            fontFamilyOverride: arabicFont,
            fontSize: 24,
            boldOverride: true,
            color: primaryTextColor,
            height: 1.85,
          ),
        ),
        const SizedBox(height: 24),
        Center(
          child: Text(
            '👇 Doğru Kelimeyi Seçiniz:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: secondaryTextColor,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Directionality(
          textDirection: TextDirection.rtl,
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: options
                .map(
                  (option) => _BoslukOptionButton(
                    option: option,
                    arabicFont: arabicFont,
                    onTap: () => onOptionSelected(option),
                  ),
                )
                .toList(),
          ),
        ),
      ],
    );
  }
}

class _BoslukOptionButton extends StatelessWidget {
  final TalimBlankOption option;
  final String arabicFont;
  final VoidCallback onTap;

  const _BoslukOptionButton({
    required this.option,
    required this.arabicFont,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color optBg = const Color(0xFFF59E0B);
    Color optBorder = const Color(0xFFD97706);
    Widget? iconWidget;

    if (option.isSelected) {
      if (option.isCorrectTarget) {
        optBg = const Color(0xFF10B981);
        optBorder = const Color(0xFF059669);
        iconWidget = const Icon(
          Icons.check_circle_rounded,
          color: Colors.white,
          size: 18,
        );
      } else {
        optBg = const Color(0xFFEF4444);
        optBorder = const Color(0xFFDC2626);
        iconWidget =
            const Icon(Icons.cancel_rounded, color: Colors.white, size: 18);
      }
    } else if (option.isRevealed) {
      optBg = const Color(0xFF059669);
      optBorder = const Color(0xFF34D399);
      iconWidget = const Icon(
        Icons.check_circle_rounded,
        color: Colors.white,
        size: 18,
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
          decoration: BoxDecoration(
            color: optBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: optBorder, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: optBg.withValues(alpha: 0.3),
                blurRadius: 6,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              QuranStyleArabicText(
                text: option.text,
                fontFamilyOverride: arabicFont,
                fontSize: 22,
                height: 1.5,
                boldOverride: true,
                highlightDivineOverride: false,
                color: Colors.white,
                textAlign: TextAlign.center,
              ),
              if (iconWidget != null) ...[
                const SizedBox(width: 8),
                iconWidget,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
