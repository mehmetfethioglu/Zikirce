import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../domain/share_card_data_helper.dart';
import 'zikir_share_card_canvas_sections.dart';
import 'zikir_share_card_theme.dart';

export 'share_quote_control_bar.dart' show ShareQuoteControlBar;
export 'spiritual_quote_picker_sheet.dart' show SpiritualQuotePickerSheet;
export 'zikir_share_card_theme.dart';

/// Tahrir Estetiğiyle Yenilenen Minimalist & Samimi Paylaşım Kartı
class ZikirShareCardWidget extends StatelessWidget {
  final String zikirName;
  final String? arabicText;
  final String? virtue;
  final String? source;
  final SpiritualQuote? customQuote;
  final String? specialDayGreeting;
  final String? spiritualNote;
  final String category;
  final int currentCount;
  final int targetCount;
  final int totalCount;
  final int quoteIndex;
  final ZikirShareCardFormat format;
  final ZikirShareCardTheme theme;
  final ZikirShareTypographyStyle typographyStyle;
  final ZikirSharePatternStyle patternStyle;
  final bool showCounterStats;
  final bool showArabicText;
  final String arabicFontFamily;

  const ZikirShareCardWidget({
    super.key,
    required this.zikirName,
    this.arabicText,
    this.virtue,
    this.source,
    this.customQuote,
    this.specialDayGreeting,
    this.spiritualNote,
    this.category = 'Günlük Zikir',
    this.currentCount = 0,
    this.targetCount = 33,
    this.totalCount = 0,
    this.quoteIndex = 0,
    this.format = ZikirShareCardFormat.story9x16,
    this.theme = ZikirShareCardTheme.fajrDawn,
    this.typographyStyle = ZikirShareTypographyStyle.classicAmiri,
    this.patternStyle = ZikirSharePatternStyle.mihrapSufi,
    this.showCounterStats = true,
    this.showArabicText = true,
    this.arabicFontFamily = 'AmasyaAbay',
  });

  double _computeQuoteFontSize(String text, bool isStory, bool hasArabic) {
    final len = text.length;
    if (len <= 60) {
      return isStory ? (hasArabic ? 21.0 : 24.0) : (hasArabic ? 19.0 : 21.5);
    }
    if (len <= 120) {
      return isStory ? (hasArabic ? 19.0 : 21.5) : (hasArabic ? 17.5 : 19.5);
    }
    if (len <= 200) {
      return isStory ? (hasArabic ? 17.5 : 19.5) : (hasArabic ? 16.0 : 17.5);
    }
    if (len <= 320) return isStory ? 15.8 : 14.5;
    return isStory ? 14.2 : 13.2;
  }

  double _computeArabicFontSize(String arabic, bool isStory) {
    final len = arabic.length;
    if (len <= 55) return isStory ? 25.0 : 22.0;
    if (len <= 120) return isStory ? 22.0 : 19.5;
    if (len <= 220) return isStory ? 19.0 : 17.0;
    return isStory ? 16.5 : 15.0;
  }

  TextStyle _resolveQuoteTextStyle({
    required String text,
    required bool isStory,
    required bool hasArabic,
    required Color color,
  }) {
    final fontSize = _computeQuoteFontSize(text, isStory, hasArabic);
    switch (typographyStyle) {
      case ZikirShareTypographyStyle.classicAmiri:
        return GoogleFonts.playfairDisplay(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: color,
          height: 1.48,
        );
      case ZikirShareTypographyStyle.royalCinzel:
        return GoogleFonts.merriweather(
          fontSize: fontSize - 0.5,
          fontWeight: FontWeight.w600,
          color: color,
          height: 1.50,
        );
      case ZikirShareTypographyStyle.modernOutfit:
        return GoogleFonts.outfit(
          fontSize: fontSize,
          fontWeight: FontWeight.w600,
          color: color,
          height: 1.45,
        );
    }
  }

  String _cleanQuotes(String raw) {
    return raw
        .trim()
        .replaceAll(RegExp(r'^[“"«\s]+'), '')
        .replaceAll(RegExp(r'[”"»\s]+$'), '');
  }

  @override
  Widget build(BuildContext context) {
    final themeData = ZikirShareThemeData.fromEnum(theme);
    final isStory = format == ZikirShareCardFormat.story9x16;
    final resolvedQuote = ShareCardDataHelper.resolveQuote(
      zikirName: zikirName,
      category: category,
      rawVirtue: virtue,
      customSource: source,
      customArabic: arabicText,
      explicitQuote: customQuote,
      quoteIndex: quoteIndex,
    );
    final resolvedArabic = (customQuote != null)
        ? customQuote!.arabic
        : ((arabicText != null && arabicText!.trim().isNotEmpty)
            ? arabicText
            : resolvedQuote.arabic);
    final heroQuote = _cleanQuotes(resolvedQuote.text);
    final rawSource = resolvedQuote.source.trim();
    final cleanTitle = zikirName.trim();
    final displaySource = rawSource.isNotEmpty ? rawSource : cleanTitle;
    final hasArabic = showArabicText &&
        resolvedArabic != null &&
        resolvedArabic.trim().isNotEmpty;
    final effectiveCount = totalCount > 0 ? totalCount : currentCount;
    const canvasWidth = 400.0;
    final canvasHeight = isStory ? 711.0 : 400.0;

    return AspectRatio(
      aspectRatio: isStory ? (9 / 16) : 1.0,
      child: FittedBox(
        fit: BoxFit.contain,
        child: SizedBox(
          width: canvasWidth,
          height: canvasHeight,
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: themeData.gradientColors,
              ),
              borderRadius: BorderRadius.circular(28),
              border: Border.all(color: themeData.borderColor, width: 1.6),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 24,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            clipBehavior: Clip.antiAlias,
            child: Stack(
              fit: StackFit.expand,
              children: [
                if (patternStyle == ZikirSharePatternStyle.seljukStar)
                  IgnorePointer(
                    child: Container(
                      margin: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: themeData.borderColor.withValues(alpha: 0.65),
                          width: 1.0,
                        ),
                      ),
                    ),
                  ),
                Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: isStory ? 36.0 : 32.0,
                    vertical: isStory ? 34.0 : 24.0,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      if (specialDayGreeting != null &&
                          specialDayGreeting!.trim().isNotEmpty)
                        ShareCardGreetingBanner(
                          greeting: specialDayGreeting!.trim(),
                          accentColor: themeData.accentColor,
                        ),
                      ShareCardCenterContent(
                        themeData: themeData,
                        isStory: isStory,
                        isDarkTheme: theme == ZikirShareCardTheme.midnightGold ||
                            theme == ZikirShareCardTheme.royalAmethyst,
                        hasArabic: hasArabic,
                        resolvedArabic: resolvedArabic,
                        arabicFontFamily: arabicFontFamily,
                        arabicFontSize: hasArabic
                            ? _computeArabicFontSize(resolvedArabic, isStory)
                            : 20.0,
                        heroQuote: heroQuote,
                        quoteTextStyle: _resolveQuoteTextStyle(
                          text: heroQuote,
                          isStory: isStory,
                          hasArabic: hasArabic,
                          color: themeData.primaryTextColor,
                        ),
                        displaySource: displaySource,
                        hasCounter: showCounterStats && effectiveCount > 0,
                        effectiveCount: effectiveCount,
                        showDistinctTitle: showCounterStats &&
                            cleanTitle.isNotEmpty &&
                            cleanTitle.toLowerCase() !=
                                displaySource.toLowerCase(),
                        cleanTitle: cleanTitle,
                        spiritualNote: spiritualNote,
                        contentWidth: canvasWidth - (isStory ? 72.0 : 64.0),
                      ),
                      SizedBox(height: isStory ? 14 : 10),
                      ShareCardBrandingFooter(
                        isStory: isStory,
                        themeData: themeData,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
