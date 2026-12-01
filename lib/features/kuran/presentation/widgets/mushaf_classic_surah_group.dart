import 'package:flutter/material.dart';

import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/kuran_providers.dart';
import 'mushaf_ayah_span_composer.dart';
import 'mushaf_page_palette.dart';
import 'quran_tracked_paragraph.dart';
import 'tilavet_secdesi_guide_sheet.dart';
import 'zikirce_ayah_stop_marker.dart';

/// Klasik Arapça Mushaf görünümünde tek sûre grubunun paragrafını oluşturur.
class MushafClassicSurahGroup extends StatelessWidget {
  final QuranPageData pageData;
  final int groupIndex;
  final List<QuranAyatModel> group;
  final bool isShortPage;
  final bool isDark;
  final bool isTvMode;
  final bool isArrowTrackingMode;
  final String fontFamily;
  final double baseFontSize;
  final double lineHeight;
  final bool isBoldArabic;
  final bool highlightDivineWords;
  final Color primaryTextColor;
  final Color waqfColor;
  final KuranAudioState audioState;
  final MushafRecognizerPool recognizerPool;
  final Map<String, GlobalKey<QuranTrackedParagraphState>> paragraphKeys;
  final ValueChanged<String> onRegisterActiveParagraph;
  final void Function(int surahId, int ayahId, int wordOrder)? onWordTap;
  final void Function(QuranAyatModel ayat, MealAyatModel? meal) onTapAyah;

  const MushafClassicSurahGroup({
    super.key,
    required this.pageData,
    required this.groupIndex,
    required this.group,
    required this.isShortPage,
    required this.isDark,
    required this.isTvMode,
    required this.isArrowTrackingMode,
    required this.fontFamily,
    required this.baseFontSize,
    required this.lineHeight,
    required this.isBoldArabic,
    required this.highlightDivineWords,
    required this.primaryTextColor,
    required this.waqfColor,
    required this.audioState,
    required this.recognizerPool,
    required this.paragraphKeys,
    required this.onRegisterActiveParagraph,
    this.onWordTap,
    required this.onTapAyah,
  });

  ({
    List<InlineSpan> spans,
    TextRange? activeRange,
    String? activeIdentity,
    bool isPlayingAyah,
  }) _composeParagraphData(BuildContext context) {
    final accumulator = QuranSpanAccumulator();
    String? groupActiveWordIdentity;
    bool groupIsAyahPlaying = false;
    final effectiveFontSize =
        isTvMode ? baseFontSize : (isShortPage ? (baseFontSize + 2.0) : baseFontSize);

    for (final ayat in group) {
      final isCurrentPlaying = (audioState.isPlaying ||
              audioState.isLoading ||
              audioState.currentWordOrder > 0) &&
          audioState.currentSurahId == ayat.sureId &&
          audioState.currentAyahId == ayat.ayetId;

      final meal = pageData.mealAyats.cast<MealAyatModel?>().firstWhere(
            (m) => m?.sureId == ayat.sureId && m?.ayetId == ayat.ayetId,
            orElse: () => null,
          );
      void voidCallback() => onTapAyah(ayat, meal);

      final recognizer = recognizerPool.create(voidCallback);
      final secdeItem =
          TilavetSecdesiData.getSecdeForVerse(ayat.sureId, ayat.ayetId);
      final isSecde = secdeItem != null;

      final baseAyatStyle = TextStyle(
        fontFamily: fontFamily,
        fontSize: effectiveFontSize,
        fontWeight: isBoldArabic ? FontWeight.bold : FontWeight.normal,
        color: primaryTextColor,
        backgroundColor: MushafPageHelpers.resolveClassicAyahBg(
          isSecdeAyah: isSecde,
          isDark: isDark,
        ),
        height: lineHeight,
        letterSpacing: -0.1,
      );

      MushafAyahSpanComposer.composeAyahWordSpans(
        accumulator: accumulator,
        rawText: ayat.ayetText,
        baseStyle: baseAyatStyle,
        waqfColor: waqfColor,
        fontFamily: fontFamily,
        recognizerPool: recognizerPool,
        fallbackRecognizer: recognizer,
        onWordTap: onWordTap != null
            ? (w) => onWordTap!(ayat.sureId, ayat.ayetId, w)
            : null,
        highlightDivineWords: highlightDivineWords,
        isDark: isDark,
        isArrowTracking: isArrowTrackingMode,
        isAyahPlaying: isCurrentPlaying,
        activeWordOrder: isCurrentPlaying ? audioState.currentWordOrder : null,
      );

      if (isCurrentPlaying && audioState.currentWordOrder > 0) {
        groupActiveWordIdentity =
            '${ayat.sureId}_${ayat.ayetId}_${audioState.currentWordOrder}';
        groupIsAyahPlaying = audioState.isPlaying && !audioState.isLoading;
      }

      accumulator.addText('\u2060\u00A0\u2060', style: baseAyatStyle);
      accumulator.addWidget(
        WidgetSpan(
          alignment: PlaceholderAlignment.middle,
          child: GestureDetector(
            key: ValueKey<String>('mushaf_stop_${ayat.sureId}_${ayat.ayetId}'),
            onTap: voidCallback,
            child: ZikirceAyahStopMarker(
              number: ayat.ayetNumber.isNotEmpty
                  ? ayat.ayetNumber
                  : QuranWordHighlighter.toArabicDigits(ayat.ayetId),
              isDark: isDark,
              isHighlight: isCurrentPlaying,
              isSecde: isSecde,
              fontFamily: fontFamily,
              size: (effectiveFontSize * (isTvMode ? 1.05 : 1.15))
                  .clamp(24.0, 48.0),
            ),
          ),
        ),
      );
      if (isSecde) {
        accumulator.addText('\u2060\u00A0\u2060', style: baseAyatStyle);
        accumulator.addWidget(
          WidgetSpan(
            alignment: PlaceholderAlignment.middle,
            child: ZikirceSecdeInlineBadge(
              isDark: isDark,
              compact: true,
              label: 'سَجْدَة • Secde',
              onTap: () => TilavetSecdesiGuideSheet.show(
                context,
                initialSecdeItem: secdeItem,
              ),
            ),
          ),
        );
      }
      accumulator.addText('\u2060\u200F  ', style: baseAyatStyle);
    }

    return (
      spans: accumulator.spans,
      activeRange: accumulator.activeWordRange,
      activeIdentity: groupActiveWordIdentity,
      isPlayingAyah: groupIsAyahPlaying,
    );
  }

  @override
  Widget build(BuildContext context) {
    final composed = _composeParagraphData(context);
    final paragraphId = 'mushaf_grp_${pageData.pageNo}_$groupIndex';
    if (composed.activeRange != null) {
      onRegisterActiveParagraph(paragraphId);
    }
    final paragraphKey = paragraphKeys.putIfAbsent(
      paragraphId,
      () => GlobalKey<QuranTrackedParagraphState>(),
    );

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2, vertical: 4),
      child: QuranTrackedParagraph(
        key: paragraphKey,
        textSpan: TextSpan(children: composed.spans),
        textAlign: isShortPage ? TextAlign.center : TextAlign.justify,
        textDirection: TextDirection.rtl,
        activeWordRange: composed.activeRange,
        isArrowMode: isArrowTrackingMode,
        isDark: isDark,
        isTvMode: isTvMode,
        activeWordDurationMs: audioState.activeWordDurationMs,
        playbackSpeed: audioState.playbackSpeed,
        isPlaying: composed.isPlayingAyah,
        activeWordIdentity: composed.activeIdentity,
      ),
    );
  }
}
