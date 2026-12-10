import 'package:flutter/material.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../domain/interactive_talim_models.dart';

/// Next-verse matching / connection mode view for interactive talim.
class TalimBaglamaModeView extends StatelessWidget {
  final QuranAyatModel? currentVerse;
  final List<TalimVerseOption> options;
  final bool isPageTransition;
  final int pageNumber;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final String arabicFont;
  final ValueChanged<TalimVerseOption> onOptionSelected;

  const TalimBaglamaModeView({
    super.key,
    required this.currentVerse,
    required this.options,
    this.isPageTransition = false,
    this.pageNumber = 1,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.arabicFont,
    required this.onOptionSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final badgeColor = isPageTransition ? const Color(0xFFD97706) : const Color(0xFF0284C7);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Center(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
            decoration: BoxDecoration(
              color: badgeColor.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: badgeColor.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  isPageTransition ? Icons.auto_stories_rounded : Icons.link_rounded,
                  color: badgeColor,
                  size: 16,
                ),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    isPageTransition
                        ? '📄 Sayfa Sonu → Sayfa ${pageNumber + 1} Başı (Ulama)'
                        : 'Sonraki Ayeti Bulup Bağlayınız',
                    style: TextStyle(
                      color: badgeColor,
                      fontWeight: FontWeight.bold,
                      fontSize: 12.5,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 16),
        _BaglamaCurrentVerseCard(
          currentVerse: currentVerse,
          cardBg: cardBg,
          primaryTextColor: primaryTextColor,
          arabicFont: arabicFont,
          isDark: isDark,
        ),
        const SizedBox(height: 20),
        Center(
          child: Text(
            '👇 Bu Ayetten Sonra Gelen Ayeti Seçin:',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: secondaryTextColor,
            ),
          ),
        ),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: options.length,
          separatorBuilder: (_, __) => const SizedBox(height: 10),
          itemBuilder: (context, idx) {
            final option = options[idx];
            return _BaglamaOptionTile(
              option: option,
              cardBg: cardBg,
              borderStroke: borderStroke,
              primaryTextColor: primaryTextColor,
              arabicFont: arabicFont,
              onTap: () => onOptionSelected(option),
            );
          },
        ),
      ],
    );
  }
}

class _BaglamaCurrentVerseCard extends StatelessWidget {
  final QuranAyatModel? currentVerse;
  final Color cardBg;
  final Color primaryTextColor;
  final String arabicFont;
  final bool isDark;

  const _BaglamaCurrentVerseCard({
    required this.currentVerse,
    required this.cardBg,
    required this.primaryTextColor,
    required this.arabicFont,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 20),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF0284C7), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFF0284C7).withValues(alpha: 0.1),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            'Mevcut Ayet (${currentVerse?.ayetId ?? 1}. Ayet)',
            style: const TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: Color(0xFF0284C7),
            ),
          ),
          const SizedBox(height: 8),
          Text.rich(
            TextSpan(
              children: QuranWordHighlighter.buildHighlightedSpans(
                rawText: currentVerse?.ayetText ?? '',
                baseStyle: TextStyle(
                  fontFamily: arabicFont,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                  height: 1.6,
                  letterSpacing: -0.1,
                ),
                isDark: isDark,
                fontFamily: arabicFont,
                ayahNumber: currentVerse?.ayetNumber,
                showAyahStopMarker: currentVerse != null,
              ),
            ),
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
          ),
        ],
      ),
    );
  }
}

class _BaglamaOptionTile extends StatelessWidget {
  final TalimVerseOption option;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final String arabicFont;
  final VoidCallback onTap;

  const _BaglamaOptionTile({
    required this.option,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.arabicFont,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    Color optBg = cardBg;
    Color optBorder = borderStroke;
    Color textColor = primaryTextColor;
    Widget? iconWidget;

    if (option.isSelected) {
      if (option.isTarget) {
        optBg = const Color(0xFF10B981);
        optBorder = const Color(0xFF059669);
        textColor = Colors.white;
        iconWidget = const Icon(
          Icons.check_circle_rounded,
          color: Colors.white,
          size: 20,
        );
      } else {
        optBg = const Color(0xFFEF4444);
        optBorder = const Color(0xFFDC2626);
        textColor = Colors.white;
        iconWidget =
            const Icon(Icons.cancel_rounded, color: Colors.white, size: 20);
      }
    } else if (option.isRevealed) {
      optBg = const Color(0xFF059669);
      optBorder = const Color(0xFF34D399);
      textColor = Colors.white;
      iconWidget = const Icon(
        Icons.check_circle_rounded,
        color: Colors.white,
        size: 20,
      );
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          decoration: BoxDecoration(
            color: optBg,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: optBorder, width: 1.5),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.06),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: const Color(0xFF0284C7).withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(10),
                ),
                alignment: Alignment.center,
                child: const Icon(
                  Icons.link_rounded,
                  color: Color(0xFF0284C7),
                  size: 16,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  option.verse.ayetText,
                  textAlign: TextAlign.right,
                  textDirection: TextDirection.rtl,
                  style: TextStyle(
                    fontFamily: arabicFont,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: textColor,
                    height: 1.4,
                    letterSpacing: -0.1,
                  ),
                ),
              ),
              if (iconWidget != null) ...[
                const SizedBox(width: 10),
                iconWidget,
              ],
            ],
          ),
        ),
      ),
    );
  }
}
