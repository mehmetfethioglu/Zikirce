import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../features/kuran/providers/kuran_typography_providers.dart';
import '../../features/settings/providers/settings_provider.dart';
import '../utils/quran_word_highlighter.dart';

/// Uygulama genelindeki tüm Arapça metinleri Kur'an Mushaf hattı
/// (`arabicFontFamilyProvider`, `isBoldArabicProvider`, Lafzatullah vurgusu,
/// vakıf işaret eşlemesi ve RTL `StrutStyle`) ile tutarlı biçimde render eder.
class QuranStyleArabicText extends ConsumerWidget {
  final String text;
  final double fontSize;
  final double height;
  final Color? color;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final String? fontFamilyOverride;
  final bool? boldOverride;
  final bool? highlightDivineOverride;
  final String? ayahNumber;
  final bool showAyahStopMarker;
  final bool useStrut;
  final double letterSpacing;

  const QuranStyleArabicText({
    super.key,
    required this.text,
    this.fontSize = 22.0,
    this.height = 2.0,
    this.color,
    this.textAlign = TextAlign.right,
    this.maxLines,
    this.overflow,
    this.fontFamilyOverride,
    this.boldOverride,
    this.highlightDivineOverride,
    this.ayahNumber,
    this.showAyahStopMarker = false,
    this.useStrut = true,
    this.letterSpacing = -0.1,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final watchedFont = ref.watch(arabicFontFamilyProvider);
    final watchedBold = ref.watch(isBoldArabicProvider);
    final watchedHighlight = ref.watch(highlightDivineWordsProvider);
    final effectiveFont = fontFamilyOverride ?? watchedFont;
    final effectiveBold = boldOverride ?? watchedBold;
    final effectiveHighlight = highlightDivineOverride ?? watchedHighlight;
    final effectiveColor =
        color ?? (isDark ? const Color(0xFFF3EFE6) : const Color(0xFF1B1917));

    final baseStyle = TextStyle(
      fontFamily: effectiveFont,
      fontSize: fontSize,
      height: height,
      letterSpacing: letterSpacing,
      fontWeight: effectiveBold ? FontWeight.bold : FontWeight.normal,
      color: effectiveColor,
    );

    final spans = QuranWordHighlighter.buildHighlightedSpans(
      rawText: text,
      baseStyle: baseStyle,
      isDark: isDark,
      enabled: effectiveHighlight,
      fontFamily: effectiveFont,
      isBold: effectiveBold,
      ayahNumber: ayahNumber,
      showAyahStopMarker: showAyahStopMarker,
    );

    return Text.rich(
      TextSpan(children: spans),
      textDirection: TextDirection.rtl,
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
      strutStyle: useStrut
          ? StrutStyle(
              fontFamily: effectiveFont,
              fontSize: fontSize,
              height: height,
              forceStrutHeight: true,
            )
          : null,
    );
  }
}

/// Türkçe/İngilizce metinlerin satır içinde geçen Arapça ibarelerini
/// otomatik tespit edip Kur'an hattı ve Lafzatullah vurgusuyla işler.
class MixedQuranArabicText extends ConsumerWidget {
  static final RegExp _arabicRunPattern = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]+(?:\s+[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]+)*',
  );

  final String text;
  final TextStyle? style;
  final TextAlign textAlign;
  final int? maxLines;
  final TextOverflow? overflow;
  final double? arabicFontSize;

  const MixedQuranArabicText({
    super.key,
    required this.text,
    this.style,
    this.textAlign = TextAlign.start,
    this.maxLines,
    this.overflow,
    this.arabicFontSize,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = _arabicRunPattern.allMatches(text).toList();
    if (matches.isEmpty) {
      return Text(
        text,
        style: style,
        textAlign: textAlign,
        maxLines: maxLines,
        overflow: overflow,
      );
    }

    final isDark = Theme.of(context).brightness == Brightness.dark;
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);
    final highlightDivine = ref.watch(highlightDivineWordsProvider);

    final baseLatinStyle =
        style ?? DefaultTextStyle.of(context).style;
    final resolvedArabicSize =
        arabicFontSize ?? ((baseLatinStyle.fontSize ?? 15.0) * 1.28);
    final arabicBaseStyle = TextStyle(
      fontFamily: arabicFont,
      fontSize: resolvedArabicSize,
      height: 1.75,
      letterSpacing: -0.1,
      fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.w600,
      color: baseLatinStyle.color ??
          (isDark ? const Color(0xFFF3EFE6) : const Color(0xFF1B1917)),
    );

    final children = <InlineSpan>[];
    int cursor = 0;
    for (final m in matches) {
      if (m.start > cursor) {
        children.add(
          TextSpan(
            text: text.substring(cursor, m.start),
            style: baseLatinStyle,
          ),
        );
      }
      final arabicSegment = text.substring(m.start, m.end);
      children.addAll(
        QuranWordHighlighter.buildHighlightedSpans(
          rawText: arabicSegment,
          baseStyle: arabicBaseStyle,
          isDark: isDark,
          enabled: highlightDivine,
          fontFamily: arabicFont,
          isBold: isBoldArabic,
        ),
      );
      cursor = m.end;
    }
    if (cursor < text.length) {
      children.add(
        TextSpan(text: text.substring(cursor), style: baseLatinStyle),
      );
    }

    return Text.rich(
      TextSpan(children: children),
      textAlign: textAlign,
      maxLines: maxLines,
      overflow: overflow,
    );
  }
}
