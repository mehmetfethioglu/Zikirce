import 'package:flutter/material.dart';

import '../../../../core/services/meal_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import '../../data/tilavet_secdesi_data.dart';
import '../../providers/kuran_providers.dart';
import 'mushaf_ayah_span_composer.dart';
import 'mushaf_verse_card_arabic_paragraph.dart';
import 'quran_tracked_paragraph.dart';
import 'tafseer_bottom_sheet.dart';
import 'tilavet_secdesi_guide_sheet.dart';
import 'zikirce_ayah_stop_marker.dart';

/// Âyet + Meâl veya Detaylı Meâl kartı.
class MushafVerseCardItem extends StatelessWidget {
  final QuranPageData pageData;
  final QuranAyatModel ayat;
  final bool showArabicVerse;
  final bool isDark;
  final bool isTvMode;
  final bool isArrowTrackingMode;
  final String fontFamily;
  final double arabicFontSize;
  final double mealFontSize;
  final double lineHeight;
  final bool isBoldArabic;
  final bool highlightDivineWords;
  final Color waqfColor;
  final Color tezhipGold;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color headerFooterTextColor;
  final MealSourceInfo activeMealInfo;
  final bool isComparing;
  final KuranAudioState audioState;
  final KuranAudioNotifier audioNotifier;
  final Map<String, String> customMealsByKey;
  final Map<String, List<MealComparisonEntry>> comparativeMealsByKey;
  final Map<String, String> translitByKey;
  final MushafRecognizerPool recognizerPool;
  final Map<String, GlobalKey<QuranTrackedParagraphState>> paragraphKeys;
  final ValueChanged<String> onRegisterActiveParagraph;
  final void Function(int surahId, int ayahId, int wordOrder)? onWordTap;

  const MushafVerseCardItem({
    super.key,
    required this.pageData,
    required this.ayat,
    required this.showArabicVerse,
    required this.isDark,
    required this.isTvMode,
    required this.isArrowTrackingMode,
    required this.fontFamily,
    required this.arabicFontSize,
    required this.mealFontSize,
    required this.lineHeight,
    required this.isBoldArabic,
    required this.highlightDivineWords,
    required this.waqfColor,
    required this.tezhipGold,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.headerFooterTextColor,
    required this.activeMealInfo,
    required this.isComparing,
    required this.audioState,
    required this.audioNotifier,
    required this.customMealsByKey,
    required this.comparativeMealsByKey,
    required this.translitByKey,
    required this.recognizerPool,
    required this.paragraphKeys,
    required this.onRegisterActiveParagraph,
    this.onWordTap,
  });

  @override
  Widget build(BuildContext context) {
    final isCurrentPlaying = (audioState.isPlaying ||
            audioState.isLoading ||
            audioState.currentWordOrder > 0) &&
        audioState.currentSurahId == ayat.sureId &&
        audioState.currentAyahId == ayat.ayetId;

    final builtIn = pageData.mealAyats.cast<MealAyatModel?>().firstWhere(
          (m) => m?.sureId == ayat.sureId && m?.ayetId == ayat.ayetId,
          orElse: () => null,
        );
    final key = '${ayat.sureId}:${ayat.ayetId}';
    final mealText = customMealsByKey[key] ?? builtIn?.ayetText ?? '';
    final translitText = translitByKey[key];
    final compEntries = comparativeMealsByKey[key] ?? const [];
    final surahTitle = ayat.sure?.sureNameTurkish ?? pageData.mealSureLabel;
    final secdeItem =
        TilavetSecdesiData.getSecdeForVerse(ayat.sureId, ayat.ayetId);
    final isSecde = secdeItem != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: isCurrentPlaying
            ? (isDark ? const Color(0xFF1A2823) : const Color(0xFFEAF5F0))
            : (isSecde
                ? (isDark ? const Color(0xFF1F1914) : const Color(0xFFFFFBEB))
                : (isDark ? const Color(0xFF15191F) : const Color(0xFFFFFDF8))),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCurrentPlaying
              ? AppColors.emerald500
              : (isSecde
                  ? const Color(0xFFD97706).withValues(alpha: 0.65)
                  : tezhipGold.withValues(alpha: 0.25)),
          width: isCurrentPlaying || isSecde ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _VerseCardHeaderRow(
            surahTitle: surahTitle,
            ayat: ayat,
            pageNo: pageData.pageNo,
            mealText: mealText,
            secdeItem: secdeItem,
            isDark: isDark,
            isCurrentPlaying: isCurrentPlaying,
            tezhipGold: tezhipGold,
            headerFooterTextColor: headerFooterTextColor,
            onPlay: () => audioNotifier.playVerse(ayat.sureId, ayat.ayetId, pageId: pageData.pageNo),
          ),
          if (showArabicVerse) ...[
            const SizedBox(height: 10),
            MushafVerseCardArabicParagraph(
              ayat: ayat,
              isDark: isDark,
              isTvMode: isTvMode,
              isArrowTrackingMode: isArrowTrackingMode,
              fontFamily: fontFamily,
              arabicFontSize: arabicFontSize,
              lineHeight: lineHeight,
              isBoldArabic: isBoldArabic,
              highlightDivineWords: highlightDivineWords,
              waqfColor: waqfColor,
              primaryTextColor: primaryTextColor,
              isCurrentAyahPlaying: isCurrentPlaying,
              secdeItem: secdeItem,
              mealText: mealText,
              audioState: audioState,
              recognizerPool: recognizerPool,
              paragraphKeys: paragraphKeys,
              onRegisterActiveParagraph: onRegisterActiveParagraph,
              onWordTap: onWordTap,
            ),
            const SizedBox(height: 8),
            Divider(height: 1, color: tezhipGold.withValues(alpha: 0.18)),
          ],
          if (translitText != null && translitText.isNotEmpty) ...[
            const SizedBox(height: 8),
            Text(translitText, style: TextStyle(fontFamily: 'Inter', fontSize: mealFontSize - 1.0, fontStyle: FontStyle.italic, height: 1.5, color: headerFooterTextColor)),
          ],
          const SizedBox(height: 10),
          _VerseCardMealTextSection(
            mealText: mealText,
            compEntries: compEntries,
            isComparing: isComparing,
            isCurrentPlaying: isCurrentPlaying,
            activeMealInfo: activeMealInfo,
            mealFontSize: mealFontSize,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            headerFooterTextColor: headerFooterTextColor,
          ),
        ],
      ),
    );
  }
}

class _VerseCardHeaderRow extends StatelessWidget {
  final String surahTitle;
  final QuranAyatModel ayat;
  final int pageNo;
  final String mealText;
  final TilavetSecdeItem? secdeItem;
  final bool isDark;
  final bool isCurrentPlaying;
  final Color tezhipGold;
  final Color headerFooterTextColor;
  final VoidCallback onPlay;

  const _VerseCardHeaderRow({
    required this.surahTitle,
    required this.ayat,
    required this.pageNo,
    required this.mealText,
    required this.secdeItem,
    required this.isDark,
    required this.isCurrentPlaying,
    required this.tezhipGold,
    required this.headerFooterTextColor,
    required this.onPlay,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(color: tezhipGold.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
          child: Text('$surahTitle • ${ayat.ayetId}. Âyet', style: TextStyle(fontFamily: 'Outfit', fontSize: 12, fontWeight: FontWeight.w700, color: headerFooterTextColor)),
        ),
        if (secdeItem != null) ...[
          const SizedBox(width: 6),
          ZikirceSecdeInlineBadge(
            isDark: isDark,
            compact: true,
            label: '${secdeItem!.no}. Secde Âyeti',
            onTap: () => TilavetSecdesiGuideSheet.show(context, initialSecdeItem: secdeItem),
          ),
        ],
        const Spacer(),
        IconButton(
          icon: Icon(isCurrentPlaying ? Icons.volume_up_rounded : Icons.play_circle_outline_rounded, size: 20, color: isCurrentPlaying ? AppColors.emerald500 : headerFooterTextColor),
          tooltip: 'Âyeti Dinle',
          visualDensity: VisualDensity.compact,
          onPressed: onPlay,
        ),
        IconButton(
          icon: Icon(Icons.compare_arrows_rounded, size: 19, color: headerFooterTextColor),
          tooltip: 'Meâlleri Karşılaştır',
          visualDensity: VisualDensity.compact,
          onPressed: () => TafseerBottomSheet.show(context, ayat: ayat, mealText: mealText, initialTab: 1),
        ),
        InkWell(
          borderRadius: BorderRadius.circular(8),
          onTap: () => TafseerBottomSheet.show(context, ayat: ayat, mealText: mealText, initialTab: 0),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: tezhipGold.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(8)),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.menu_book_rounded, size: 14, color: headerFooterTextColor),
                const SizedBox(width: 4),
                Text('Tefsir', style: TextStyle(fontFamily: 'Outfit', fontSize: 11.5, fontWeight: FontWeight.w700, color: headerFooterTextColor)),
              ],
            ),
          ),
        ),
        const SizedBox(width: 4),
        IconButton(
          icon: Icon(Icons.ios_share_rounded, size: 18, color: headerFooterTextColor),
          tooltip: 'Paylaşım Kartı Oluştur',
          visualDensity: VisualDensity.compact,
          onPressed: () => ZikirSharePreviewModal.show(
            context: context,
            zikirName: '$surahTitle Sûresi, ${ayat.ayetId}. Âyet',
            arabicText: QuranWordHighlighter.cleanArabicText(ayat.ayetText),
            virtue: mealText.isNotEmpty ? mealText : ayat.ayetText,
            customSource: '$surahTitle Sûresi, ${ayat.ayetId}. Âyet',
            category: 'Kur’an',
            currentCount: pageNo,
            targetCount: 604,
            totalCount: pageNo,
            initialTheme: ZikirShareCardTheme.fajrDawn,
            initialShowCounterStats: false,
          ),
        ),
      ],
    );
  }
}

class _VerseCardMealTextSection extends StatelessWidget {
  final String mealText;
  final List<MealComparisonEntry> compEntries;
  final bool isComparing;
  final bool isCurrentPlaying;
  final MealSourceInfo activeMealInfo;
  final double mealFontSize;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color headerFooterTextColor;

  const _VerseCardMealTextSection({
    required this.mealText,
    required this.compEntries,
    required this.isComparing,
    required this.isCurrentPlaying,
    required this.activeMealInfo,
    required this.mealFontSize,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.headerFooterTextColor,
  });

  @override
  Widget build(BuildContext context) {
    if (isComparing && compEntries.isNotEmpty) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final entry in compEntries)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(entry.source.shortTitle, style: TextStyle(fontFamily: 'Outfit', fontSize: 11.5, fontWeight: FontWeight.w800, color: headerFooterTextColor)),
                  const SizedBox(height: 2),
                  Text(entry.text, style: TextStyle(fontFamily: 'Inter', fontSize: mealFontSize, height: 1.58, color: primaryTextColor)),
                ],
              ),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (activeMealInfo.id != 'diyanet_vakfi_offline')
          Padding(
            padding: const EdgeInsets.only(bottom: 4),
            child: Text(activeMealInfo.shortTitle, style: TextStyle(fontFamily: 'Outfit', fontSize: 11, fontWeight: FontWeight.w700, color: secondaryTextColor)),
          ),
        Text(
          mealText.isNotEmpty ? mealText : 'Bu âyet için meâl metni yükleniyor...',
          style: TextStyle(fontFamily: 'Inter', fontSize: mealFontSize, height: 1.62, color: primaryTextColor, fontWeight: isCurrentPlaying ? FontWeight.w600 : FontWeight.normal),
        ),
      ],
    );
  }
}
