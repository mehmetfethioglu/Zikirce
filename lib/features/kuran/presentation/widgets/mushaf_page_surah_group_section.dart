import 'package:flutter/material.dart';
import '../../../../core/services/meal_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../providers/kuran_providers.dart';
import 'mushaf_ayah_span_composer.dart';
import 'mushaf_classic_surah_group.dart';
import 'mushaf_flowing_meal_group.dart';
import 'mushaf_page_palette.dart';
import 'mushaf_reading_mode.dart';
import 'mushaf_surah_ornaments.dart';
import 'mushaf_verse_card_item.dart';
import 'quran_tracked_paragraph.dart';

/// Tek Mushaf sayfasındaki bir sûre grubunu aktif okuma moduna göre çizer.
class MushafPageSurahGroupSection extends StatelessWidget {
  final QuranPageData pageData;
  final int groupIdx;
  final List<QuranAyatModel> group;
  final MushafReadingMode mode;
  final MushafPagePalette palette;
  final bool isDark;
  final bool isTvMode;
  final bool isShortPage;
  final bool isArrowTrackingMode;
  final bool isIntroExpanded;
  final String fontFamily;
  final ({double baseFontSize, double lineHeight}) typography;
  final KuranFontSettings kuranFonts;
  final bool isBoldArabic;
  final bool highlightDivineWords;
  final MealSourceInfo activeMealInfo;
  final bool isComparing;
  final String mealLayoutStyle;
  final KuranAudioState audioState;
  final KuranAudioNotifier audioNotifier;
  final Map<String, String> customMealsByKey;
  final Map<String, List<MealComparisonEntry>> comparativeMealsByKey;
  final Map<String, String> translitByKey;
  final MushafRecognizerPool recognizerPool;
  final Map<String, GlobalKey<QuranTrackedParagraphState>> paragraphKeys;
  final Map<String, GlobalKey> verseCardKeys;
  final ValueChanged<String> onRegisterActiveParagraph;
  final ValueChanged<int> onToggleIntro;
  final void Function(int surahId, int ayahId, int wordOrder)? onWordTap;
  final void Function(QuranAyatModel ayat, MealAyatModel? meal) onTapClassicAyah;
  final void Function(QuranAyatModel ayat, MealAyatModel? meal) onTapMealAyah;

  const MushafPageSurahGroupSection({
    super.key,
    required this.pageData,
    required this.groupIdx,
    required this.group,
    required this.mode,
    required this.palette,
    required this.isDark,
    required this.isTvMode,
    required this.isShortPage,
    required this.isArrowTrackingMode,
    required this.isIntroExpanded,
    required this.fontFamily,
    required this.typography,
    required this.kuranFonts,
    required this.isBoldArabic,
    required this.highlightDivineWords,
    required this.activeMealInfo,
    required this.isComparing,
    required this.mealLayoutStyle,
    required this.audioState,
    required this.audioNotifier,
    required this.customMealsByKey,
    required this.comparativeMealsByKey,
    required this.translitByKey,
    required this.recognizerPool,
    required this.paragraphKeys,
    required this.verseCardKeys,
    required this.onRegisterActiveParagraph,
    required this.onToggleIntro,
    this.onWordTap,
    required this.onTapClassicAyah,
    required this.onTapMealAyah,
  });

  @override
  Widget build(BuildContext context) {
    final firstAyat = group.first;
    final sureMeta = firstAyat.sure;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (firstAyat.ayetId == 1 && sureMeta != null) ...[
          MushafSurahBanner(
            sure: sureMeta,
            isDark: isDark,
            fontFamily: fontFamily,
            showMealInfoToggle: mode != MushafReadingMode.mushaf,
            isIntroExpanded: isIntroExpanded,
            onToggleIntro: () => onToggleIntro(sureMeta.sureId),
          ),
          if (mode != MushafReadingMode.mushaf &&
              (sureMeta.mealInfo ?? '').trim().isNotEmpty &&
              isIntroExpanded)
            MushafSurahIntroCard(
              sureMeta: sureMeta,
              isDark: isDark,
              tezhipGold: palette.tezhipGold,
              primaryTextColor: palette.primaryTextColor,
            ),
          if (sureMeta.besmeleVisible && sureMeta.sureId != 1 && sureMeta.sureId != 9)
            mode == MushafReadingMode.mealOnly
                ? Padding(
                    padding: const EdgeInsets.symmetric(vertical: 8),
                    child: Text(
                      'Rahmân ve Rahîm olan Allah’ın adıyla',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        fontStyle: FontStyle.italic,
                        color: palette.headerFooterTextColor,
                      ),
                    ),
                  )
                : MushafBesmeleWidget(isDark: isDark, fontFamily: fontFamily),
          const SizedBox(height: 8),
        ],
        if (mode == MushafReadingMode.mealOnly && mealLayoutStyle == 'book' && !isComparing)
          MushafFlowingBookMealGroup(
            pageData: pageData,
            group: group,
            customMealsByKey: customMealsByKey,
            recognizerPool: recognizerPool,
            isDark: isDark,
            primaryTextColor: palette.primaryTextColor,
            secondaryTextColor: palette.secondaryTextColor,
            headerFooterTextColor: palette.headerFooterTextColor,
            tezhipGold: palette.tezhipGold,
            mealFontSize: kuranFonts.mealFontSize,
            onTapAyah: onTapMealAyah,
          )
        else if (mode != MushafReadingMode.mushaf)
          for (final ayat in group)
            MushafVerseCardItem(
              key: verseCardKeys.putIfAbsent(
                '${ayat.sureId}:${ayat.ayetId}',
                () => GlobalKey(),
              ),
              pageData: pageData,
              ayat: ayat,
              showArabicVerse: mode == MushafReadingMode.ayatAndMeal,
              isDark: isDark,
              isTvMode: isTvMode,
              isArrowTrackingMode: isArrowTrackingMode,
              fontFamily: fontFamily,
              arabicFontSize: typography.baseFontSize,
              mealFontSize: kuranFonts.mealFontSize,
              lineHeight: typography.lineHeight,
              isBoldArabic: isBoldArabic,
              highlightDivineWords: highlightDivineWords,
              waqfColor: palette.waqfColor,
              tezhipGold: palette.tezhipGold,
              primaryTextColor: palette.primaryTextColor,
              secondaryTextColor: palette.secondaryTextColor,
              headerFooterTextColor: palette.headerFooterTextColor,
              activeMealInfo: activeMealInfo,
              isComparing: isComparing,
              audioState: audioState,
              audioNotifier: audioNotifier,
              customMealsByKey: customMealsByKey,
              comparativeMealsByKey: comparativeMealsByKey,
              translitByKey: translitByKey,
              recognizerPool: recognizerPool,
              paragraphKeys: paragraphKeys,
              onRegisterActiveParagraph: onRegisterActiveParagraph,
              onWordTap: onWordTap,
            )
        else
          MushafClassicSurahGroup(
            pageData: pageData,
            groupIndex: groupIdx,
            group: group,
            isShortPage: isShortPage,
            isDark: isDark,
            isTvMode: isTvMode,
            isArrowTrackingMode: isArrowTrackingMode,
            fontFamily: fontFamily,
            baseFontSize: typography.baseFontSize,
            lineHeight: typography.lineHeight,
            isBoldArabic: isBoldArabic,
            highlightDivineWords: highlightDivineWords,
            primaryTextColor: palette.primaryTextColor,
            waqfColor: palette.waqfColor,
            audioState: audioState,
            recognizerPool: recognizerPool,
            paragraphKeys: paragraphKeys,
            onRegisterActiveParagraph: onRegisterActiveParagraph,
            onWordTap: onWordTap,
            onTapAyah: onTapClassicAyah,
          ),
        const SizedBox(height: 6),
      ],
    );
  }
}
