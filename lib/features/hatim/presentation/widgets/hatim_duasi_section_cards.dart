import 'package:flutter/material.dart';
import '../../data/hatim_duasi_data.dart';
import 'hatim_duasi_mode_chips.dart';
import 'hatim_duasi_mushaf_sahife.dart';

class HatimDuasiSectionCard extends StatelessWidget {
  final HatimDuasiSection section;
  final HatimDuasiDisplayMode displayMode;
  final String arabicFont;
  final double effectiveArabicFontSize;
  final double lineHeight;
  final double fontScale;
  final bool isBoldArabic;
  final bool highlightDivineWords;
  final bool isDark;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color goldColor;
  final Color emeraldColor;
  final Color borderStroke;
  final Color waqfColor;

  const HatimDuasiSectionCard({
    super.key,
    required this.section,
    required this.displayMode,
    required this.arabicFont,
    required this.effectiveArabicFontSize,
    required this.lineHeight,
    required this.fontScale,
    required this.isBoldArabic,
    required this.highlightDivineWords,
    required this.isDark,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.goldColor,
    required this.emeraldColor,
    required this.borderStroke,
    required this.waqfColor,
  });

  @override
  Widget build(BuildContext context) {
    final showArabic = displayMode == HatimDuasiDisplayMode.all ||
        displayMode == HatimDuasiDisplayMode.arabicOnly;
    final showTransliteration = displayMode == HatimDuasiDisplayMode.all ||
        displayMode == HatimDuasiDisplayMode.readingAndMeaning;
    final showMeaning = displayMode == HatimDuasiDisplayMode.all ||
        displayMode == HatimDuasiDisplayMode.readingAndMeaning ||
        displayMode == HatimDuasiDisplayMode.meaningOnly;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cardBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: borderStroke),
        boxShadow: isDark
            ? null
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.03),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SectionCardHeader(
            order: section.order,
            title: section.title,
            subtitle: section.subtitle,
            goldColor: goldColor,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
          ),
          if (showArabic) ...[
            const SizedBox(height: 14),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF15191F) : const Color(0xFFFDFBF6),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: goldColor.withValues(alpha: 0.35)),
              ),
              child: HatimDuasiRichArabicClauses(
                clauses: section.arabicClauses,
                startingStopNumber: 1,
                arabicFont: arabicFont,
                effectiveFontSize: effectiveArabicFontSize,
                lineHeight: lineHeight,
                isBoldArabic: isBoldArabic,
                highlightDivineWords: highlightDivineWords,
                isDark: isDark,
                primaryTextColor: primaryTextColor,
                waqfColor: waqfColor,
              ),
            ),
          ],
          if (showTransliteration) ...[
            const SizedBox(height: 12),
            _SectionTransliterationBox(
              transliteration: section.transliteration,
              emeraldColor: emeraldColor,
              primaryTextColor: primaryTextColor,
              fontScale: fontScale,
            ),
          ],
          if (showMeaning) ...[
            const SizedBox(height: 10),
            _SectionMeaningBox(
              meaning: section.meaning,
              goldColor: goldColor,
              secondaryTextColor: secondaryTextColor,
              fontScale: fontScale,
            ),
          ],
        ],
      ),
    );
  }
}

class _SectionCardHeader extends StatelessWidget {
  final int order;
  final String title;
  final String subtitle;
  final Color goldColor;
  final Color primaryTextColor;
  final Color secondaryTextColor;

  const _SectionCardHeader({
    required this.order,
    required this.title,
    required this.subtitle,
    required this.goldColor,
    required this.primaryTextColor,
    required this.secondaryTextColor,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: goldColor.withValues(alpha: 0.16),
            borderRadius: BorderRadius.circular(9),
            border: Border.all(color: goldColor.withValues(alpha: 0.45)),
          ),
          alignment: Alignment.center,
          child: Text(
            '$order',
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: goldColor,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: primaryTextColor,
                ),
              ),
              Text(
                subtitle,
                style: TextStyle(fontSize: 11, color: secondaryTextColor),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SectionTransliterationBox extends StatelessWidget {
  final String transliteration;
  final Color emeraldColor;
  final Color primaryTextColor;
  final double fontScale;

  const _SectionTransliterationBox({
    required this.transliteration,
    required this.emeraldColor,
    required this.primaryTextColor,
    required this.fontScale,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: emeraldColor.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: emeraldColor.withValues(alpha: 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.record_voice_over_rounded, size: 13, color: emeraldColor),
              const SizedBox(width: 5),
              Text(
                'Türkçe Okunuşu',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: emeraldColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          SelectableText(
            transliteration,
            style: TextStyle(
              fontSize: 13.5 * fontScale,
              height: 1.55,
              fontStyle: FontStyle.italic,
              color: primaryTextColor.withValues(alpha: 0.92),
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionMeaningBox extends StatelessWidget {
  final String meaning;
  final Color goldColor;
  final Color secondaryTextColor;
  final double fontScale;

  const _SectionMeaningBox({
    required this.meaning,
    required this.goldColor,
    required this.secondaryTextColor,
    required this.fontScale,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.menu_book_rounded, size: 13, color: goldColor),
              const SizedBox(width: 5),
              Text(
                'Anlamı (Meâli)',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: goldColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          SelectableText(
            meaning,
            style: TextStyle(
              fontSize: 13.5 * fontScale,
              height: 1.55,
              color: secondaryTextColor,
            ),
          ),
        ],
      ),
    );
  }
}
