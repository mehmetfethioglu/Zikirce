import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../../../core/constants/zikirce_share_branding.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import 'zikir_share_card_theme.dart';

class ShareCardGreetingBanner extends StatelessWidget {
  final String greeting;
  final Color accentColor;

  const ShareCardGreetingBanner({
    super.key,
    required this.greeting,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        greeting,
        textAlign: TextAlign.center,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: GoogleFonts.outfit(
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.5,
          color: accentColor,
        ),
      ),
    );
  }
}

class ShareCardCenterContent extends StatelessWidget {
  final ZikirShareThemeData themeData;
  final bool isStory;
  final bool isDarkTheme;
  final bool hasArabic;
  final String? resolvedArabic;
  final String arabicFontFamily;
  final double arabicFontSize;
  final String heroQuote;
  final TextStyle quoteTextStyle;
  final String displaySource;
  final bool hasCounter;
  final int effectiveCount;
  final bool showDistinctTitle;
  final String cleanTitle;
  final String? spiritualNote;
  final double contentWidth;

  const ShareCardCenterContent({
    super.key,
    required this.themeData,
    required this.isStory,
    required this.isDarkTheme,
    required this.hasArabic,
    required this.resolvedArabic,
    required this.arabicFontFamily,
    required this.arabicFontSize,
    required this.heroQuote,
    required this.quoteTextStyle,
    required this.displaySource,
    required this.hasCounter,
    required this.effectiveCount,
    required this.showDistinctTitle,
    required this.cleanTitle,
    required this.spiritualNote,
    required this.contentWidth,
  });

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Center(
        child: FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.center,
          child: SizedBox(
            width: contentWidth,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Text(
                  '“',
                  textAlign: TextAlign.center,
                  style: GoogleFonts.playfairDisplay(
                    fontSize: isStory ? 54 : 44,
                    fontWeight: FontWeight.w700,
                    color: themeData.accentColor,
                    height: 0.75,
                  ),
                ),
                SizedBox(height: isStory ? 12 : 8),
                if (hasArabic && resolvedArabic != null) ...[
                  Text.rich(
                    TextSpan(
                      children: QuranWordHighlighter.buildHighlightedSpans(
                        rawText: resolvedArabic!.trim(),
                        baseStyle: TextStyle(
                          fontFamily: arabicFontFamily,
                          fontSize: arabicFontSize,
                          fontWeight: FontWeight.w500,
                          color: themeData.arabicColor.withValues(alpha: 0.94),
                          height: 1.85,
                        ),
                        isDark: isDarkTheme,
                        enabled: true,
                        fontFamily: arabicFontFamily,
                      ),
                    ),
                    textAlign: TextAlign.center,
                    textDirection: TextDirection.rtl,
                  ),
                  SizedBox(height: isStory ? 18 : 12),
                ],
                Text(
                  heroQuote,
                  textAlign: TextAlign.center,
                  style: quoteTextStyle,
                ),
                SizedBox(height: isStory ? 24 : 16),
                _ShareCardSourceAndNotes(
                  themeData: themeData,
                  isStory: isStory,
                  displaySource: displaySource,
                  hasCounter: hasCounter,
                  effectiveCount: effectiveCount,
                  showDistinctTitle: showDistinctTitle,
                  cleanTitle: cleanTitle,
                  spiritualNote: spiritualNote,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ShareCardSourceAndNotes extends StatelessWidget {
  final ZikirShareThemeData themeData;
  final bool isStory;
  final String displaySource;
  final bool hasCounter;
  final int effectiveCount;
  final bool showDistinctTitle;
  final String cleanTitle;
  final String? spiritualNote;

  const _ShareCardSourceAndNotes({
    required this.themeData,
    required this.isStory,
    required this.displaySource,
    required this.hasCounter,
    required this.effectiveCount,
    required this.showDistinctTitle,
    required this.cleanTitle,
    required this.spiritualNote,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 48,
          height: 1.8,
          decoration: BoxDecoration(
            color: themeData.accentColor.withValues(alpha: 0.65),
            borderRadius: BorderRadius.circular(1),
          ),
        ),
        SizedBox(height: isStory ? 14 : 10),
        if (displaySource.isNotEmpty)
          Text(
            displaySource,
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: isStory ? 15.5 : 14.0,
              fontWeight: FontWeight.w700,
              color: themeData.primaryTextColor,
              letterSpacing: 0.2,
              height: 1.35,
            ),
          ),
        if (hasCounter) ...[
          SizedBox(height: isStory ? 12 : 8),
          Text(
            '$effectiveCount${showDistinctTitle ? ' • $cleanTitle' : ''}',
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: isStory ? 13.5 : 12.0,
              fontWeight: FontWeight.w600,
              color: themeData.accentColor,
            ),
          ),
        ],
        if (spiritualNote != null && spiritualNote!.trim().isNotEmpty) ...[
          SizedBox(height: isStory ? 12 : 8),
          Text(
            spiritualNote!.trim(),
            textAlign: TextAlign.center,
            style: GoogleFonts.outfit(
              fontSize: isStory ? 12.0 : 11.0,
              fontWeight: FontWeight.w500,
              fontStyle: FontStyle.italic,
              color: themeData.secondaryTextColor,
            ),
          ),
        ],
      ],
    );
  }
}

class ShareCardBrandingFooter extends StatelessWidget {
  final bool isStory;
  final ZikirShareThemeData themeData;

  const ShareCardBrandingFooter({
    super.key,
    required this.isStory,
    required this.themeData,
  });

  @override
  Widget build(BuildContext context) {
    final isTr = Localizations.maybeLocaleOf(context)?.languageCode != 'en';
    return Row(
      mainAxisSize: MainAxisSize.min,
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Image.asset(
          'assets/images/zikirce_logo.png',
          width: isStory ? 38 : 34,
          height: isStory ? 38 : 34,
          fit: BoxFit.contain,
          filterQuality: FilterQuality.medium,
          isAntiAlias: true,
          errorBuilder: (_, __, ___) => Icon(
            Icons.auto_awesome_rounded,
            size: isStory ? 28 : 24,
            color: themeData.accentColor,
          ),
        ),
        const SizedBox(width: 9),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Zikirce',
              style: GoogleFonts.outfit(
                fontSize: isStory ? 16.0 : 14.5,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                height: 1.05,
                color: themeData.primaryTextColor,
              ),
            ),
            Text(
              ZikirceShareBranding.footerSubtitle(isTr),
              style: GoogleFonts.outfit(
                fontSize: isStory ? 9.5 : 8.8,
                fontWeight: FontWeight.w500,
                letterSpacing: 0.2,
                color: themeData.watermarkColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
