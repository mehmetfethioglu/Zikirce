import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../kuran/presentation/widgets/zikirce_ayah_stop_marker.dart';
import '../../data/hatim_duasi_data.dart';
import 'hatim_duasi_levha_banner.dart';

class HatimDuasiRichArabicClauses extends StatelessWidget {
  final List<String> clauses;
  final int startingStopNumber;
  final String arabicFont;
  final double effectiveFontSize;
  final double lineHeight;
  final bool isBoldArabic;
  final bool highlightDivineWords;
  final bool isDark;
  final Color primaryTextColor;
  final Color waqfColor;

  const HatimDuasiRichArabicClauses({
    super.key,
    required this.clauses,
    required this.startingStopNumber,
    required this.arabicFont,
    required this.effectiveFontSize,
    required this.lineHeight,
    required this.isBoldArabic,
    required this.highlightDivineWords,
    required this.isDark,
    required this.primaryTextColor,
    required this.waqfColor,
  });

  @override
  Widget build(BuildContext context) {
    final baseAyatStyle = TextStyle(
      fontFamily: arabicFont,
      fontSize: effectiveFontSize,
      fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
      color: primaryTextColor,
      height: lineHeight,
      letterSpacing: -0.1,
    );

    final spans = <InlineSpan>[];
    for (int i = 0; i < clauses.length; i++) {
      spans.addAll(
        QuranWordHighlighter.buildHighlightedSpans(
          rawText: clauses[i],
          baseStyle: baseAyatStyle,
          isDark: isDark,
          enabled: highlightDivineWords,
          fontFamily: arabicFont,
          waqfColor: waqfColor,
          isBold: isBoldArabic,
        ),
      );
      final formattedStopNo =
          QuranWordHighlighter.toArabicDigits(startingStopNumber + i);
      spans.add(const TextSpan(text: '\u200F '));
      spans.add(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: ZikirceAyahStopMarker(
            number: formattedStopNo,
            isDark: isDark,
            isHighlight: false,
            fontFamily: arabicFont,
            size: (effectiveFontSize * 1.15).clamp(24.0, 42.0),
          ),
        ),
      );
      spans.add(const TextSpan(text: ' \u200F'));
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: Text.rich(
        TextSpan(children: spans),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
      ),
    );
  }
}

class HatimDuasiMushafBesmele extends StatelessWidget {
  final bool isDark;
  final String arabicFont;
  final double fontScale;

  const HatimDuasiMushafBesmele({
    super.key,
    required this.isDark,
    required this.arabicFont,
    required this.fontScale,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Center(
        child: Text(
          QuranWordHighlighter.formatArabicTextForFont(
            HatimDuasiData.besmele,
            arabicFont,
          ),
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: TextStyle(
            fontFamily: arabicFont,
            fontSize: 22 * fontScale.clamp(0.9, 1.25),
            color: isDark ? AppColors.gold400 : const Color(0xFF83590E),
            height: 1.8,
          ),
        ),
      ),
    );
  }
}

class HatimDuasiMatbuSahifeCard extends StatelessWidget {
  final bool isDark;
  final String arabicFont;
  final double fontScale;
  final double effectiveFontSize;
  final double lineHeight;
  final bool isBoldArabic;
  final bool highlightDivineWords;
  final Color primaryTextColor;
  final Color waqfColor;

  const HatimDuasiMatbuSahifeCard({
    super.key,
    required this.isDark,
    required this.arabicFont,
    required this.fontScale,
    required this.effectiveFontSize,
    required this.lineHeight,
    required this.isBoldArabic,
    required this.highlightDivineWords,
    required this.primaryTextColor,
    required this.waqfColor,
  });

  @override
  Widget build(BuildContext context) {
    final innerSheetBg =
        isDark ? const Color(0xFF15191F) : const Color(0xFFFDFBF6);
    final tezhipGold =
        isDark ? const Color(0xFFC5A358) : const Color(0xFFA67C2E);
    final headerFooterTextColor =
        isDark ? const Color(0xFFD4AF37) : const Color(0xFF8C5828);
    final allClauses = HatimDuasiData.allMatbuBodyClauses;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: innerSheetBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: tezhipGold.withValues(alpha: 0.48),
          width: 1.4,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 16,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _SahifeTopSerlevhaStrip(
            tezhipGold: tezhipGold,
            isDark: isDark,
            textColor: headerFooterTextColor,
          ),
          HatimDuasiMushafLevhaBanner(
            isDark: isDark,
            arabicFont: arabicFont,
            totalClauses: allClauses.length,
          ),
          HatimDuasiMushafBesmele(
            isDark: isDark,
            arabicFont: arabicFont,
            fontScale: fontScale,
          ),
          const SizedBox(height: 6),
          HatimDuasiRichArabicClauses(
            clauses: allClauses,
            startingStopNumber: 1,
            arabicFont: arabicFont,
            effectiveFontSize: effectiveFontSize,
            lineHeight: lineHeight,
            isBoldArabic: isBoldArabic,
            highlightDivineWords: highlightDivineWords,
            isDark: isDark,
            primaryTextColor: primaryTextColor,
            waqfColor: waqfColor,
          ),
          const SizedBox(height: 12),
          _SahifeBottomNumberStrip(
            tezhipGold: tezhipGold,
            textColor: headerFooterTextColor,
          ),
        ],
      ),
    );
  }
}

class _SahifeTopSerlevhaStrip extends StatelessWidget {
  final Color tezhipGold;
  final bool isDark;
  final Color textColor;

  const _SahifeTopSerlevhaStrip({
    required this.tezhipGold,
    required this.isDark,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(
        color: tezhipGold.withValues(alpha: isDark ? 0.10 : 0.08),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tezhipGold.withValues(alpha: 0.28)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              'Duâü Hatmi’l-Kur’âni’l-Azîm',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Outfit',
                color: textColor,
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '30. Cüz • S. 605',
            style: TextStyle(
              fontFamily: 'Outfit',
              color: textColor,
              fontSize: 12.0,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}

class _SahifeBottomNumberStrip extends StatelessWidget {
  final Color tezhipGold;
  final Color textColor;

  const _SahifeBottomNumberStrip({
    required this.tezhipGold,
    required this.textColor,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.only(top: 10),
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: tezhipGold.withValues(alpha: 0.35),
            width: 1.0,
          ),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            height: 1,
            width: 36,
            color: tezhipGold.withValues(alpha: 0.45),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Text(
              'Hatm-i Şerîf Duası • Sayfa 605',
              style: TextStyle(
                fontFamily: 'Outfit',
                color: textColor,
                fontSize: 12.0,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.4,
              ),
            ),
          ),
          Container(
            height: 1,
            width: 36,
            color: tezhipGold.withValues(alpha: 0.45),
          ),
        ],
      ),
    );
  }
}
