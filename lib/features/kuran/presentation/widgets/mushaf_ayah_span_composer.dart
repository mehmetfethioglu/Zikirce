import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import '../../../../core/utils/quran_word_highlighter.dart';
import 'quran_tracked_paragraph.dart';

/// Mushaf kelime/âyet dokunma tanıyıcıları havuzu (deterministik dispose garantili).
class MushafRecognizerPool {
  final List<TapGestureRecognizer> _recognizers = <TapGestureRecognizer>[];

  TapGestureRecognizer create(VoidCallback onTap) {
    final r = TapGestureRecognizer()..onTap = onTap;
    _recognizers.add(r);
    return r;
  }

  void disposeAll() {
    for (final r in _recognizers) {
      r.dispose();
    }
    _recognizers.clear();
  }
}

/// Mushaf sayfasında âyet kelimelerini durak işaretleri ve Lafzatullah vurgusuyla span'lara ayırır.
class MushafAyahSpanComposer {
  static const Set<String> _stopSigns = QuranWordHighlighter.stopSigns;

  static void composeAyahWordSpans({
    required QuranSpanAccumulator accumulator,
    required String rawText,
    required TextStyle baseStyle,
    required Color waqfColor,
    required String fontFamily,
    required MushafRecognizerPool recognizerPool,
    required GestureRecognizer? fallbackRecognizer,
    void Function(int wordOrder)? onWordTap,
    required bool highlightDivineWords,
    required bool isDark,
    required bool isArrowTracking,
    required bool isAyahPlaying,
    int? activeWordOrder,
  }) {
    final cleanedText = QuranWordHighlighter.cleanArabicText(rawText).trim();
    final words = cleanedText.isEmpty
        ? const <String>[]
        : cleanedText.split(RegExp(r'\s+'));
    final divineColor = QuranWordHighlighter.getDivineWordColor(isDark);

    for (int wIdx = 0; wIdx < words.length; wIdx++) {
      final cleanWord = words[wIdx];
      if (cleanWord.isEmpty) continue;

      final separated = _separateStops(cleanWord);
      final wordOrder = wIdx + 1;
      final isWordActive = isAyahPlaying &&
          activeWordOrder != null &&
          activeWordOrder == wordOrder;
      final isDivine = highlightDivineWords &&
          QuranWordHighlighter.isDivineWord(separated.pureWord);

      final effectiveRecognizer = onWordTap != null
          ? recognizerPool.create(() => onWordTap(wordOrder))
          : fallbackRecognizer;

      final wordStyle = _resolveWordStyle(
        baseStyle: baseStyle,
        isWordActive: isWordActive,
        isArrowTracking: isArrowTracking,
        isDivine: isDivine,
        isDark: isDark,
        divineColor: divineColor,
      );

      if (separated.pureWord.isNotEmpty) {
        accumulator.addText(
          separated.pureWord,
          style: wordStyle,
          recognizer: effectiveRecognizer,
          isActiveWord: isWordActive,
        );
      }

      _appendStops(
        accumulator: accumulator,
        stops: separated.stops,
        fontFamily: fontFamily,
        baseStyle: baseStyle,
        waqfColor: waqfColor,
        recognizer: effectiveRecognizer,
      );

      if (wIdx < words.length - 1) {
        accumulator.addText(' ', style: baseStyle);
      }
    }
  }

  static ({String pureWord, List<String> stops}) _separateStops(String word) {
    final buf = StringBuffer();
    final stops = <String>[];
    for (int i = 0; i < word.length; i++) {
      final ch = word[i];
      if (_stopSigns.contains(ch)) {
        stops.add(ch);
      } else {
        buf.write(ch);
      }
    }
    return (pureWord: buf.toString(), stops: stops);
  }

  static TextStyle _resolveWordStyle({
    required TextStyle baseStyle,
    required bool isWordActive,
    required bool isArrowTracking,
    required bool isDivine,
    required bool isDark,
    required Color divineColor,
  }) {
    if (isWordActive) {
      return isArrowTracking
          ? baseStyle.copyWith(
              color: QuranWordHighlighter.getDiyanetTrackingWordColor(isDark),
              shadows: QuranWordHighlighter.getDiyanetTrackingShadows(isDark),
              backgroundColor: Colors.transparent,
            )
          : baseStyle.copyWith(
              color: Colors.white,
              backgroundColor: Colors.transparent,
            );
    }
    if (isDivine) {
      return baseStyle.copyWith(color: divineColor);
    }
    return baseStyle;
  }

  static void _appendStops({
    required QuranSpanAccumulator accumulator,
    required List<String> stops,
    required String fontFamily,
    required TextStyle baseStyle,
    required Color waqfColor,
    required GestureRecognizer? recognizer,
  }) {
    for (int sIdx = 0; sIdx < stops.length; sIdx++) {
      final mapped = QuranWordHighlighter.mapStopCharacter(stops[sIdx], fontFamily);
      final prefix = sIdx == 0 ? '\u2060' : '\u2060\u202F';
      accumulator.addText(
        '$prefix$mapped',
        style: baseStyle.copyWith(color: waqfColor, fontWeight: FontWeight.normal),
        recognizer: recognizer,
      );
    }
  }
}
