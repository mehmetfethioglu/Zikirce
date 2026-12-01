import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/utils/quran_word_highlighter.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../data/risale_lugat_service.dart';
import 'islamic_book_reader_styles.dart';

/// Tıklanabilir lügat kelimeleri için sınırlı yaşam döngülü gesture recognizer havuzu.
class LugatRecognizerPool {
  static const int _maxPoolSize = 900;
  static const int _evictBatchSize = 300;

  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  TapGestureRecognizer create(VoidCallback onTap) {
    if (_recognizers.length > _maxPoolSize) {
      for (int i = 0; i < _evictBatchSize; i++) {
        _recognizers[i].dispose();
      }
      _recognizers.removeRange(0, _evictBatchSize);
    }
    final recognizer = TapGestureRecognizer()..onTap = onTap;
    _recognizers.add(recognizer);
    return recognizer;
  }

  void dispose() {
    for (final recognizer in _recognizers) {
      recognizer.dispose();
    }
    _recognizers.clear();
  }
}

typedef LugatWordTapCallback = void Function(
  RisaleLugatEntry entry,
  String surfaceText,
);

/// Vurgulama (highlight), satır içi Arapça hat ve Risale-i Nur lügat renklendirme birleştiricisi.
class IslamicBookRichTextSpanBuilder {
  const IslamicBookRichTextSpanBuilder._();

  static final RegExp inlineArabicRunRegex = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF\u202E\u202C]+(?:\s*[\-–—٭۞()«»\[\]،؛؟]*\s*[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF\u202E\u202C]+)*',
  );

  static final RegExp _hasArabicRegex = RegExp(
    r'[\u0600-\u06FF\u0750-\u077F\u08A0-\u08FF\uFB50-\uFDFF\uFE70-\uFEFF]',
  );

  static final RegExp _hasLatinRegex = RegExp(
    r'[A-Za-zÂÎÛÊÔâîûêôÇĞIİÖŞÜçğıiöşü]',
  );

  static bool isPureArabicParagraph(String paragraph) {
    final trimmed = paragraph.trim();
    if (trimmed.isEmpty) return false;
    if (!_hasArabicRegex.hasMatch(trimmed)) return false;
    return !_hasLatinRegex.hasMatch(trimmed);
  }

  static TextSpan composeSpans({
    required String text,
    required TextStyle baseStyle,
    required List<BookHighlightItem> pageHighlights,
    required IslamicBookReaderSettings settings,
    required String arabicFontFamily,
    required bool isBoldArabic,
    required LugatRecognizerPool recognizerPool,
    required LugatWordTapCallback onLugatWordTap,
  }) {
    if (text.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }

    if (pageHighlights.isEmpty) {
      return _composeLugatAnnotatedSpan(
        text: text,
        baseStyle: baseStyle,
        settings: settings,
        arabicFontFamily: arabicFontFamily,
        isBoldArabic: isBoldArabic,
        recognizerPool: recognizerPool,
        onLugatWordTap: onLugatWordTap,
      );
    }

    final isDark = settings.isDarkTheme;
    String remaining = text;
    final spans = <InlineSpan>[];

    while (remaining.isNotEmpty) {
      final match = _findEarliestHighlight(remaining, pageHighlights);
      if (match == null) {
        spans.add(
          _composeLugatAnnotatedSpan(
            text: remaining,
            baseStyle: baseStyle,
            settings: settings,
            arabicFontFamily: arabicFontFamily,
            isBoldArabic: isBoldArabic,
            recognizerPool: recognizerPool,
            onLugatWordTap: onLugatWordTap,
          ),
        );
        break;
      }

      if (match.index > 0) {
        spans.add(
          _composeLugatAnnotatedSpan(
            text: remaining.substring(0, match.index),
            baseStyle: baseStyle,
            settings: settings,
            arabicFontFamily: arabicFontFamily,
            isBoldArabic: isBoldArabic,
            recognizerPool: recognizerPool,
            onLugatWordTap: onLugatWordTap,
          ),
        );
      }

      final highlightedChunk =
          remaining.substring(match.index, match.index + match.length);
      spans.add(
        _composeLugatAnnotatedSpan(
          text: highlightedChunk,
          baseStyle: baseStyle.copyWith(
            backgroundColor: BookHighlightItem.colorForIndex(
              match.item.colorIndex,
              isDark: isDark,
            ),
            fontWeight: FontWeight.w600,
          ),
          settings: settings,
          arabicFontFamily: arabicFontFamily,
          isBoldArabic: isBoldArabic,
          recognizerPool: recognizerPool,
          onLugatWordTap: onLugatWordTap,
        ),
      );

      remaining = remaining.substring(match.index + match.length);
    }

    return TextSpan(children: spans);
  }

  static ({int index, int length, BookHighlightItem item})?
      _findEarliestHighlight(
    String remaining,
    List<BookHighlightItem> pageHighlights,
  ) {
    int earliestIndex = -1;
    BookHighlightItem? matchedHighlight;
    int matchedLength = 0;

    for (final h in pageHighlights) {
      final needle = h.selectedText.trim();
      if (needle.length < 3) continue;
      final idx = remaining.indexOf(needle);
      if (idx != -1 && (earliestIndex == -1 || idx < earliestIndex)) {
        earliestIndex = idx;
        matchedHighlight = h;
        matchedLength = needle.length;
      }
    }

    if (earliestIndex == -1 || matchedHighlight == null) return null;
    return (
      index: earliestIndex,
      length: matchedLength,
      item: matchedHighlight,
    );
  }

  static TextSpan _composeLugatAnnotatedSpan({
    required String text,
    required TextStyle baseStyle,
    required IslamicBookReaderSettings settings,
    required String arabicFontFamily,
    required bool isBoldArabic,
    required LugatRecognizerPool recognizerPool,
    required LugatWordTapCallback onLugatWordTap,
  }) {
    if (text.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }

    final arabicMatches =
        inlineArabicRunRegex.allMatches(text).toList(growable: false);
    if (arabicMatches.isEmpty) {
      return _composePureTurkishLugatSpan(
        text: text,
        baseStyle: baseStyle,
        settings: settings,
        recognizerPool: recognizerPool,
        onLugatWordTap: onLugatWordTap,
      );
    }

    final inlineArabicFontSize =
        ((baseStyle.fontSize ?? settings.turkishFontSize) * 1.42)
            .clamp(21.0, 38.0);
    final spans = <InlineSpan>[];
    int cursor = 0;

    for (final arMatch in arabicMatches) {
      if (arMatch.start > cursor) {
        spans.add(
          _composePureTurkishLugatSpan(
            text: text.substring(cursor, arMatch.start),
            baseStyle: baseStyle,
            settings: settings,
            recognizerPool: recognizerPool,
            onLugatWordTap: onLugatWordTap,
          ),
        );
      }

      if (settings.showArabicText) {
        final arSegment = text.substring(arMatch.start, arMatch.end);
        spans.addAll(
          QuranWordHighlighter.buildHighlightedSpans(
            rawText: arSegment,
            baseStyle: TextStyle(
              fontFamily: arabicFontFamily,
              fontSize: inlineArabicFontSize,
              fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
              color: baseStyle.color ?? settings.textColor,
              backgroundColor: baseStyle.backgroundColor,
              height: 1.95,
            ),
            isDark: settings.isDarkTheme,
            enabled: true,
            fontFamily: arabicFontFamily,
            isBold: isBoldArabic,
          ),
        );
      }

      cursor = arMatch.end;
    }

    if (cursor < text.length) {
      spans.add(
        _composePureTurkishLugatSpan(
          text: text.substring(cursor),
          baseStyle: baseStyle,
          settings: settings,
          recognizerPool: recognizerPool,
          onLugatWordTap: onLugatWordTap,
        ),
      );
    }

    return TextSpan(children: spans);
  }

  static TextSpan _composePureTurkishLugatSpan({
    required String text,
    required TextStyle baseStyle,
    required IslamicBookReaderSettings settings,
    required LugatRecognizerPool recognizerPool,
    required LugatWordTapCallback onLugatWordTap,
  }) {
    final lugatService = RisaleLugatService.instance;
    if (!settings.showLugatWords || !lugatService.isLoaded || text.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }

    final matches = lugatService.findMatchesInText(text);
    if (matches.isEmpty) {
      return TextSpan(text: text, style: baseStyle);
    }

    final lugatWordColor =
        IslamicBookReaderStyles.resolveLugatWordColor(settings);
    final children = <InlineSpan>[];
    int cursor = 0;

    for (final match in matches) {
      if (match.start > cursor) {
        children.add(
          TextSpan(
            text: text.substring(cursor, match.start),
            style: baseStyle,
          ),
        );
      }

      final recognizer = recognizerPool.create(() {
        HapticFeedback.selectionClick();
        onLugatWordTap(match.entry, match.coloredStemText);
      });

      children.add(
        TextSpan(
          text: match.coloredStemText,
          recognizer: recognizer,
          style: baseStyle.copyWith(color: lugatWordColor),
        ),
      );

      if (match.stemEnd < match.end) {
        children.add(
          TextSpan(
            text: text.substring(match.stemEnd, match.end),
            recognizer: recognizer,
            style: baseStyle,
          ),
        );
      }

      cursor = match.end;
    }

    if (cursor < text.length) {
      children.add(
        TextSpan(
          text: text.substring(cursor),
          style: baseStyle,
        ),
      );
    }

    return TextSpan(children: children);
  }
}
