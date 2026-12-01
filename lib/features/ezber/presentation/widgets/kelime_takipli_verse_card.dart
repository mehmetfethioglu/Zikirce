import 'package:flutter/material.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../kuran/data/tilavet_secdesi_data.dart';
import '../../../kuran/presentation/widgets/synchronized_arabic_ayah_wrap.dart';
import '../../../kuran/presentation/widgets/tilavet_secdesi_guide_sheet.dart';
import '../../../kuran/presentation/widgets/zikirce_ayah_stop_marker.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';

/// Page break badge rendered between pages in Surah, Juz, or Ashr views.
class KelimeTakipliPageSeparator extends StatelessWidget {
  final int pageNumber;
  final bool isDark;
  final Color borderStroke;

  const KelimeTakipliPageSeparator({
    super.key,
    required this.pageNumber,
    required this.isDark,
    required this.borderStroke,
  });

  @override
  Widget build(BuildContext context) {
    final juz = SurahDataProvider.getJuzForPage(pageNumber);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(child: Divider(color: borderStroke, thickness: 1)),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF1E2631) : const Color(0xFFE6F4F1),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: isDark ? const Color(0xFF30363D) : const Color(0xFFB2DFDB),
                ),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('📄', style: TextStyle(fontSize: 11)),
                  const SizedBox(width: 6),
                  Text(
                    'Sayfa $pageNumber • $juz. Cüz',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: isDark ? const Color(0xFF5EEAD4) : const Color(0xFF0F766E),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Expanded(child: Divider(color: borderStroke, thickness: 1)),
        ],
      ),
    );
  }
}

/// Interactive verse card showing synchronized Arabic words and optional Turkish meal.
class KelimeTakipliVerseCard extends StatelessWidget {
  final GlobalKey cardKey;
  final QuranAyatModel verse;
  final int verseIndex;
  final String? mealText;
  final bool isActiveVerse;
  final int activeWordOrder;
  final int activeWordDurationMs;
  final double playbackSpeed;
  final bool isPlaying;
  final bool isDark;
  final String fontFamily;
  final double fontSize;
  final bool isBoldArabic;
  final bool isArrowTracking;
  final bool maskingMode;
  final bool showMeal;
  final GlobalKey? activeWordKey;
  final Color cardBg;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color borderStroke;
  final void Function(int verseIndex, int wordOrder) onWordTap;
  final VoidCallback onAyahMarkerTap;
  final VoidCallback onPlayOrPause;

  const KelimeTakipliVerseCard({
    super.key,
    required this.cardKey,
    required this.verse,
    required this.verseIndex,
    required this.mealText,
    required this.isActiveVerse,
    required this.activeWordOrder,
    required this.activeWordDurationMs,
    required this.playbackSpeed,
    required this.isPlaying,
    required this.isDark,
    required this.fontFamily,
    required this.fontSize,
    required this.isBoldArabic,
    required this.isArrowTracking,
    required this.maskingMode,
    required this.showMeal,
    required this.activeWordKey,
    required this.cardBg,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.borderStroke,
    required this.onWordTap,
    required this.onAyahMarkerTap,
    required this.onPlayOrPause,
  });

  @override
  Widget build(BuildContext context) {
    const accentTeal = Color(0xFF0D9488);
    final secdeItem = TilavetSecdesiData.getSecdeForVerse(verse.sureId, verse.ayetId);
    final isSecdeAyah = secdeItem != null;

    return Container(
      key: cardKey,
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActiveVerse
            ? (isDark ? const Color(0xFF1E2631) : const Color(0xFFF0FDF9))
            : (isSecdeAyah
                ? (isDark ? const Color(0xFF1F1914) : const Color(0xFFFFFBEB))
                : cardBg),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActiveVerse
              ? accentTeal.withValues(alpha: 0.8)
              : (isSecdeAyah
                  ? const Color(0xFFD97706).withValues(alpha: 0.65)
                  : borderStroke),
          width: isActiveVerse || isSecdeAyah ? 1.8 : 1.0,
        ),
        boxShadow: [
          if (isActiveVerse)
            BoxShadow(color: accentTeal.withValues(alpha: 0.15), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _VerseCardHeaderRow(
            verse: verse,
            mealText: mealText,
            secdeItem: secdeItem,
            isActiveVerse: isActiveVerse,
            isPlaying: isPlaying,
            isDark: isDark,
            primaryTextColor: primaryTextColor,
            secondaryTextColor: secondaryTextColor,
            borderStroke: borderStroke,
            onPlayOrPause: onPlayOrPause,
          ),
          const SizedBox(height: 12),
          SynchronizedArabicAyahWrap(
            verse: verse,
            verseIndex: verseIndex,
            isActiveVerse: isActiveVerse,
            activeWordOrder: isActiveVerse ? activeWordOrder : 0,
            activeWordDurationMs: activeWordDurationMs,
            playbackSpeed: playbackSpeed,
            isPlaying: isPlaying,
            isDark: isDark,
            fontFamily: fontFamily,
            fontSize: fontSize,
            isBoldArabic: isBoldArabic,
            isArrowTracking: isArrowTracking,
            maskingMode: maskingMode,
            activeWordKey: activeWordKey,
            onWordTap: onWordTap,
            onAyahMarkerTap: onAyahMarkerTap,
          ),
          if (showMeal && mealText != null && mealText!.isNotEmpty) ...[
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
              decoration: BoxDecoration(
                color: isDark ? const Color(0xFF0F141C) : const Color(0xFFF9FAFB),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderStroke),
              ),
              child: Text(
                mealText!,
                style: TextStyle(
                  fontSize: 13,
                  color: isDark ? const Color(0xFFBAC5D0) : const Color(0xFF4B5563),
                  height: 1.45,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _VerseCardHeaderRow extends StatelessWidget {
  final QuranAyatModel verse;
  final String? mealText;
  final TilavetSecdeItem? secdeItem;
  final bool isActiveVerse;
  final bool isPlaying;
  final bool isDark;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color borderStroke;
  final VoidCallback onPlayOrPause;

  const _VerseCardHeaderRow({
    required this.verse,
    required this.mealText,
    required this.secdeItem,
    required this.isActiveVerse,
    required this.isPlaying,
    required this.isDark,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.borderStroke,
    required this.onPlayOrPause,
  });

  @override
  Widget build(BuildContext context) {
    const accentTeal = Color(0xFF0D9488);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Flexible(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: isActiveVerse ? accentTeal : borderStroke.withValues(alpha: 0.6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${verse.sure?.sureNameTurkish ?? '${verse.sureId}. Sure'} · ${verse.ayetId}. Âyet',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.bold,
                      color: isActiveVerse ? Colors.white : primaryTextColor,
                    ),
                  ),
                ),
              ),
              if (secdeItem != null) ...[
                const SizedBox(width: 6),
                ZikirceSecdeInlineBadge(
                  isDark: isDark,
                  compact: true,
                  label: '${secdeItem!.no}. Secde Âyeti',
                  onTap: () => TilavetSecdesiGuideSheet.show(
                    context,
                    initialSecdeItem: secdeItem,
                  ),
                ),
              ],
            ],
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: Icon(Icons.share_rounded, color: isActiveVerse ? accentTeal : secondaryTextColor, size: 20),
              tooltip: 'Ayet ve Mealini Paylaş',
              visualDensity: VisualDensity.compact,
              onPressed: () {
                HapticService.selectionClick();
                final surahTitle = verse.sure?.sureNameTurkish ?? '${verse.sureId}. Sûre';
                ZikirSharePreviewModal.show(
                  context: context,
                  zikirName: '$surahTitle • ${verse.ayetId}. Âyet',
                  arabicText: QuranWordHighlighter.cleanArabicText(verse.ayetText),
                  virtue: (mealText != null && mealText!.isNotEmpty) ? mealText! : verse.ayetText,
                  customSource: '$surahTitle Sûresi, ${verse.ayetId}. Âyet',
                  category: 'Kur’an',
                  currentCount: verse.page,
                  targetCount: 604,
                  totalCount: verse.page,
                  initialTheme: ZikirShareCardTheme.emeraldSufi,
                  initialShowCounterStats: false,
                );
              },
            ),
            IconButton(
              icon: Icon(
                isActiveVerse && isPlaying ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded,
                color: isActiveVerse ? accentTeal : secondaryTextColor,
                size: 28,
              ),
              onPressed: onPlayOrPause,
            ),
          ],
        ),
      ],
    );
  }
}
