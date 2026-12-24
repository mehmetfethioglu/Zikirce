import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/kuran_providers.dart';
import 'mushaf_ayah_span_composer.dart';
import 'quran_tracked_paragraph.dart';
import 'tilavet_secdesi_verse_info_sheet.dart';
import 'zikirce_ayah_stop_marker.dart';

/// Âyet + Meâl kartı içinde kelime takipli Arapça âyet paragrafı.
class MushafVerseCardArabicParagraph extends StatelessWidget {
  final QuranAyatModel ayat;
  final bool isDark;
  final bool isTvMode;
  final bool isArrowTrackingMode;
  final String fontFamily;
  final double arabicFontSize;
  final double lineHeight;
  final bool isBoldArabic;
  final bool highlightDivineWords;
  final Color waqfColor;
  final Color primaryTextColor;
  final bool isCurrentAyahPlaying;
  final TilavetSecdeItem? secdeItem;
  final String? mealText;
  final KuranAudioState audioState;
  final MushafRecognizerPool recognizerPool;
  final Map<String, GlobalKey<QuranTrackedParagraphState>> paragraphKeys;
  final ValueChanged<String> onRegisterActiveParagraph;
  final void Function(int surahId, int ayahId, int wordOrder)? onWordTap;

  const MushafVerseCardArabicParagraph({
    super.key,
    required this.ayat,
    required this.isDark,
    required this.isTvMode,
    required this.isArrowTrackingMode,
    required this.fontFamily,
    required this.arabicFontSize,
    required this.lineHeight,
    required this.isBoldArabic,
    required this.highlightDivineWords,
    required this.waqfColor,
    required this.primaryTextColor,
    required this.isCurrentAyahPlaying,
    required this.secdeItem,
    this.mealText,
    required this.audioState,
    required this.recognizerPool,
    required this.paragraphKeys,
    required this.onRegisterActiveParagraph,
    this.onWordTap,
  });

  @override
  Widget build(BuildContext context) {
    final accumulator = QuranSpanAccumulator();
    final cardBaseStyle = TextStyle(
      fontFamily: fontFamily,
      fontSize: arabicFontSize,
      fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
      color: primaryTextColor,
      height: lineHeight,
    );

    MushafAyahSpanComposer.composeAyahWordSpans(
      accumulator: accumulator,
      rawText: ayat.ayetText,
      baseStyle: cardBaseStyle,
      waqfColor: waqfColor,
      fontFamily: fontFamily,
      recognizerPool: recognizerPool,
      fallbackRecognizer: null,
      onWordTap: onWordTap != null
          ? (wordOrder) => onWordTap!(ayat.sureId, ayat.ayetId, wordOrder)
          : null,
      highlightDivineWords: highlightDivineWords,
      isDark: isDark,
      isArrowTracking: isArrowTrackingMode,
      isAyahPlaying: isCurrentAyahPlaying,
      activeWordOrder: isCurrentAyahPlaying ? audioState.currentWordOrder : null,
    );

    final stopMarker = ZikirceAyahStopMarker(
      number: ayat.ayetNumber.isNotEmpty
          ? ayat.ayetNumber
          : QuranWordHighlighter.toArabicDigits(ayat.ayetId),
      isDark: isDark,
      isHighlight: isCurrentAyahPlaying,
      isSecde: secdeItem != null,
      fontFamily: fontFamily,
      size: (arabicFontSize * 1.1).clamp(24.0, 38.0),
    );

    accumulator.addText('\u2060\u00A0\u2060', style: cardBaseStyle);
    accumulator.addWidget(
      WidgetSpan(
        alignment: PlaceholderAlignment.middle,
        child: secdeItem != null
            ? GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {
                  HapticService.tapClick();
                  TilavetSecdeVerseInfoSheet.show(
                    context,
                    secdeItem: secdeItem!,
                    mealText: mealText,
                    arabicText: ayat.ayetText,
                  );
                },
                child: stopMarker,
              )
            : stopMarker,
      ),
    );
    accumulator.addText('\u2060\u200F', style: cardBaseStyle);

    final paragraphId = 'card_${ayat.sureId}_${ayat.ayetId}';
    if (accumulator.activeWordRange != null) {
      onRegisterActiveParagraph(paragraphId);
    }
    final paragraphKey = paragraphKeys.putIfAbsent(
      paragraphId,
      () => GlobalKey<QuranTrackedParagraphState>(),
    );

    return QuranTrackedParagraph(
      key: paragraphKey,
      textSpan: TextSpan(children: accumulator.spans),
      textAlign: TextAlign.right,
      textDirection: TextDirection.rtl,
      activeWordRange: accumulator.activeWordRange,
      isArrowMode: isArrowTrackingMode,
      isDark: isDark,
      isTvMode: isTvMode,
      activeWordDurationMs: audioState.activeWordDurationMs,
      playbackSpeed: audioState.playbackSpeed,
      isPlaying: audioState.isPlaying && !audioState.isLoading,
      activeWordIdentity:
          (isCurrentAyahPlaying && audioState.currentWordOrder > 0)
              ? '${ayat.sureId}_${ayat.ayetId}_${audioState.currentWordOrder}'
              : null,
    );
  }
}
