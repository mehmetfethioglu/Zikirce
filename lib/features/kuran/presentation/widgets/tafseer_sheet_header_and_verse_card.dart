import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/meal_service.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../providers/kuran_providers.dart';

/// Top bar of the tafseer & comparative meal bottom sheet.
class TafseerSheetHeaderBar extends StatelessWidget {
  final String surahName;
  final int verseId;
  final Color accentColor;
  final Color subTextColor;
  final VoidCallback onDecreaseFont;
  final VoidCallback onIncreaseFont;
  final VoidCallback onShare;
  final VoidCallback onClose;

  const TafseerSheetHeaderBar({
    super.key,
    required this.surahName,
    required this.verseId,
    required this.accentColor,
    required this.subTextColor,
    required this.onDecreaseFont,
    required this.onIncreaseFont,
    required this.onShare,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const SizedBox(height: 10),
        Container(
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: subTextColor.withValues(alpha: 0.3),
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 12, 8),
          child: Row(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(10),
                  border:
                      Border.all(color: accentColor.withValues(alpha: 0.28)),
                ),
                child: Text(
                  '$surahName Sûresi • $verseId. Âyet',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontWeight: FontWeight.w700,
                    fontSize: 13.5,
                    color: accentColor,
                  ),
                ),
              ),
              const Spacer(),
              IconButton(
                tooltip: 'Yazıyı Küçült',
                visualDensity: VisualDensity.compact,
                onPressed: onDecreaseFont,
                icon: Icon(Icons.text_decrease_rounded, size: 19, color: subTextColor),
              ),
              IconButton(
                tooltip: 'Yazıyı Büyüt',
                visualDensity: VisualDensity.compact,
                onPressed: onIncreaseFont,
                icon: Icon(Icons.text_increase_rounded, size: 19, color: subTextColor),
              ),
              IconButton(
                tooltip: 'Paylaşım Kartı Oluştur',
                visualDensity: VisualDensity.compact,
                onPressed: onShare,
                icon: Icon(Icons.ios_share_rounded, size: 20, color: accentColor),
              ),
              IconButton(
                tooltip: 'Kapat',
                visualDensity: VisualDensity.compact,
                onPressed: onClose,
                icon: Icon(Icons.close_rounded, size: 22, color: subTextColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Segmented tab switcher between Tafseer Library and Comparative Meals.
class TafseerModeSwitcherBar extends StatelessWidget {
  final int selectedTab;
  final Color cardBg;
  final Color accentColor;
  final Color textColor;
  final Color subTextColor;
  final bool isDark;
  final ValueChanged<int> onTabSelected;

  const TafseerModeSwitcherBar({
    super.key,
    required this.selectedTab,
    required this.cardBg,
    required this.accentColor,
    required this.textColor,
    required this.subTextColor,
    required this.isDark,
    required this.onTabSelected,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 4),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            Expanded(
              child: _TafseerModeTabButton(
                isSelected: selectedTab == 0,
                icon: Icons.menu_book_rounded,
                label: 'Tefsir Kütüphanesi',
                accentColor: accentColor,
                textColor: textColor,
                subTextColor: subTextColor,
                isDark: isDark,
                onTap: () => onTabSelected(0),
              ),
            ),
            Expanded(
              child: _TafseerModeTabButton(
                isSelected: selectedTab == 1,
                icon: Icons.compare_arrows_rounded,
                label: 'Meâl Karşılaştırma',
                accentColor: accentColor,
                textColor: textColor,
                subTextColor: subTextColor,
                isDark: isDark,
                onTap: () => onTabSelected(1),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TafseerModeTabButton extends StatelessWidget {
  final bool isSelected;
  final IconData icon;
  final String label;
  final Color accentColor;
  final Color textColor;
  final Color subTextColor;
  final bool isDark;
  final VoidCallback onTap;

  const _TafseerModeTabButton({
    required this.isSelected,
    required this.icon,
    required this.label,
    required this.accentColor,
    required this.textColor,
    required this.subTextColor,
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onTap();
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 10),
        decoration: BoxDecoration(
          color: isSelected
              ? (isDark ? const Color(0xFF2B3338) : Colors.white)
              : Colors.transparent,
          borderRadius: BorderRadius.circular(11),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.06),
                    blurRadius: 6,
                    offset: const Offset(0, 2),
                  ),
                ]
              : null,
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 16, color: isSelected ? accentColor : subTextColor),
            const SizedBox(width: 7),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Outfit',
                fontSize: 13,
                fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
                color: isSelected ? textColor : subTextColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Verse header card showing Arabic ayah text and primary meal.
class TafseerVerseHeaderCard extends ConsumerWidget {
  final int verseId;
  final String arabicText;
  final String mealText;
  final Color cardBg;
  final Color accentColor;
  final Color textColor;
  final Color subTextColor;
  final KuranFontSettings fontSettings;
  final bool isDark;

  const TafseerVerseHeaderCard({
    super.key,
    required this.verseId,
    required this.arabicText,
    required this.mealText,
    required this.cardBg,
    required this.accentColor,
    required this.textColor,
    required this.subTextColor,
    required this.fontSettings,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);
    final highlightDivine = ref.watch(highlightDivineWordsProvider);

    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: accentColor.withValues(alpha: 0.18)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (arabicText.isNotEmpty) ...[
            Text.rich(
              TextSpan(
                children: QuranWordHighlighter.buildHighlightedSpans(
                  rawText: arabicText,
                  baseStyle: TextStyle(
                    fontFamily: arabicFont,
                    fontSize: fontSettings.arabicFontSize,
                    fontWeight:
                        isBoldArabic ? FontWeight.bold : FontWeight.normal,
                    height: 1.95,
                    color: textColor,
                  ),
                  isDark: isDark,
                  enabled: highlightDivine,
                  fontFamily: arabicFont,
                  isBold: isBoldArabic,
                  ayahNumber: verseId.toString(),
                  showAyahStopMarker: true,
                ),
              ),
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
            ),
            const SizedBox(height: 12),
            Divider(height: 1, color: subTextColor.withValues(alpha: 0.15)),
            const SizedBox(height: 12),
          ],
          Text(
            mealText,
            style: TextStyle(
              fontFamily: 'Inter',
              fontSize: fontSettings.mealFontSize,
              height: 1.55,
              fontWeight: FontWeight.w500,
              color: textColor,
            ),
          ),
        ],
      ),
    );
  }
}
