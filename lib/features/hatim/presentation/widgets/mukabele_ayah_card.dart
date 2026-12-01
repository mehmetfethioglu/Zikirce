import 'package:flutter/material.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../../kuran/data/tilavet_secdesi_data.dart';
import '../../../kuran/presentation/widgets/synchronized_arabic_ayah_wrap.dart';
import '../../../kuran/presentation/widgets/tilavet_secdesi_guide_sheet.dart';
import '../../../kuran/presentation/widgets/zikirce_ayah_stop_marker.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';

/// Mukabele âyet listesi görünümündeki tek âyet kartı.
class MukabeleAyahCard extends StatelessWidget {
  final QuranAyatModel verse;
  final int verseIndex;
  final int currentPage;
  final String mealText;
  final bool isActive;
  final bool isPlayingBesmele;
  final int activeWordOrder;
  final int activeWordDurationMs;
  final double playbackSpeed;
  final bool isPlayingActiveClock;
  final bool isDark;
  final bool isTvMode;
  final bool isMealOnlyView;
  final String fontFamily;
  final double fontSize;
  final double mealFontSize;
  final bool isBoldArabic;
  final bool isArrowTracking;
  final GlobalKey? activeWordKey;
  final void Function(int verseIndex, int wordOrder) onWordTapped;
  final VoidCallback onAyahTap;

  const MukabeleAyahCard({
    super.key,
    required this.verse,
    required this.verseIndex,
    required this.currentPage,
    required this.mealText,
    required this.isActive,
    required this.isPlayingBesmele,
    required this.activeWordOrder,
    required this.activeWordDurationMs,
    required this.playbackSpeed,
    required this.isPlayingActiveClock,
    required this.isDark,
    required this.isTvMode,
    required this.isMealOnlyView,
    required this.fontFamily,
    required this.fontSize,
    required this.mealFontSize,
    required this.isBoldArabic,
    required this.isArrowTracking,
    required this.activeWordKey,
    required this.onWordTapped,
    required this.onAyahTap,
  });

  @override
  Widget build(BuildContext context) {
    final secdeItem =
        TilavetSecdesiData.getSecdeForVerse(verse.sureId, verse.ayetId);
    final isSecdeAyah = secdeItem != null;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isActive
            ? (isDark ? const Color(0xFF1E2824) : const Color(0xFFE8F3EE))
            : (isSecdeAyah
                ? (isDark ? const Color(0xFF1F1914) : const Color(0xFFFFFBEB))
                : (isDark ? const Color(0xFF181B20) : Colors.white)),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isActive
              ? (isDark ? AppColors.gold400 : const Color(0xFF2D7D76))
              : (isSecdeAyah
                  ? const Color(0xFFD97706).withValues(alpha: 0.65)
                  : (isDark ? AppColors.darkBorder : const Color(0xFFE5DFC9))),
          width: isActive || isSecdeAyah ? 1.5 : 1.0,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _MukabeleAyahCardHeader(
            verse: verse,
            currentPage: currentPage,
            mealText: mealText,
            isActive: isActive,
            isPlayingBesmele: isPlayingBesmele,
            isDark: isDark,
            isTvMode: isTvMode,
            isMealOnlyView: isMealOnlyView,
            secdeItem: secdeItem,
          ),
          const SizedBox(height: 12),
          if (!isMealOnlyView)
            SynchronizedArabicAyahWrap(
              verse: verse,
              verseIndex: verseIndex,
              isActiveVerse: isActive,
              activeWordOrder: isActive ? activeWordOrder : 0,
              activeWordDurationMs: activeWordDurationMs,
              playbackSpeed: playbackSpeed,
              isPlaying: isPlayingActiveClock,
              isDark: isDark,
              fontFamily: fontFamily,
              fontSize: fontSize,
              isBoldArabic: isBoldArabic,
              isArrowTracking: isArrowTracking,
              activeWordKey: activeWordKey,
              onWordTap: onWordTapped,
              onAyahMarkerTap: onAyahTap,
            ),
          if (mealText.isNotEmpty) ...[
            if (!isMealOnlyView) ...[
              const SizedBox(height: 12),
              const Divider(height: 1, color: Colors.black12),
              const SizedBox(height: 8),
            ],
            InkWell(
              onTap: isMealOnlyView ? onAyahTap : null,
              borderRadius: BorderRadius.circular(8),
              child: Text(
                mealText,
                style: TextStyle(
                  fontSize: isMealOnlyView ? (mealFontSize + 2.0) : mealFontSize,
                  height: 1.55,
                  fontWeight:
                      isMealOnlyView && isActive ? FontWeight.w600 : FontWeight.normal,
                  color: isDark ? const Color(0xFFE5E7EB) : const Color(0xFF1F2937),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _MukabeleAyahCardHeader extends StatelessWidget {
  final QuranAyatModel verse;
  final int currentPage;
  final String mealText;
  final bool isActive;
  final bool isPlayingBesmele;
  final bool isDark;
  final bool isTvMode;
  final bool isMealOnlyView;
  final TilavetSecdeItem? secdeItem;

  const _MukabeleAyahCardHeader({
    required this.verse,
    required this.currentPage,
    required this.mealText,
    required this.isActive,
    required this.isPlayingBesmele,
    required this.isDark,
    required this.isTvMode,
    required this.isMealOnlyView,
    required this.secdeItem,
  });

  @override
  Widget build(BuildContext context) {
    final surahTitle = verse.sure?.sureNameTurkish ?? '${verse.sureId}. Sûre';
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: _AyahIndexAndSecdeBadge(
            verse: verse,
            isActive: isActive,
            isDark: isDark,
            secdeItem: secdeItem,
          ),
        ),
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (isActive) ...[
              const Icon(Icons.volume_up_rounded, color: AppColors.gold400, size: 18),
              const SizedBox(width: 4),
              Text(
                isPlayingBesmele ? 'Besmele-i Şerif' : 'Okunuyor',
                style: TextStyle(
                  color: isDark ? AppColors.gold400 : const Color(0xFF2D7D76),
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
            ],
            if (!isTvMode)
              _MukabeleAyahShareChip(
                isDark: isDark,
                onTap: () {
                  HapticService.selectionClick();
                  ZikirSharePreviewModal.show(
                    context: context,
                    zikirName: '$surahTitle • ${verse.ayetId}. Âyet',
                    arabicText: isMealOnlyView
                        ? null
                        : QuranWordHighlighter.cleanArabicText(verse.ayetText),
                    virtue: mealText.isNotEmpty ? mealText : verse.ayetText,
                    customSource: '$surahTitle Sûresi, ${verse.ayetId}. Âyet',
                    category: 'Kur’an',
                    currentCount: currentPage,
                    targetCount: 604,
                    totalCount: currentPage,
                    initialTheme: ZikirShareCardTheme.emeraldSufi,
                    initialShowCounterStats: false,
                  );
                },
              ),
          ],
        ),
      ],
    );
  }
}

class _AyahIndexAndSecdeBadge extends StatelessWidget {
  final QuranAyatModel verse;
  final bool isActive;
  final bool isDark;
  final TilavetSecdeItem? secdeItem;

  const _AyahIndexAndSecdeBadge({
    required this.verse,
    required this.isActive,
    required this.isDark,
    required this.secdeItem,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: isActive
                  ? (isDark ? AppColors.gold500 : const Color(0xFF2D7D76))
                  : (isDark ? Colors.white12 : Colors.black.withValues(alpha: 0.06)),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${verse.sure?.sureNameTurkish ?? ''} • ${verse.ayetId}. Âyet',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: isActive
                    ? (isDark ? Colors.black : Colors.white)
                    : (isDark ? Colors.white70 : Colors.black87),
                fontSize: 12,
                fontWeight: FontWeight.bold,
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
              initialSecdeItem: secdeItem!,
            ),
          ),
        ],
      ],
    );
  }
}

class _MukabeleAyahShareChip extends StatelessWidget {
  final bool isDark;
  final VoidCallback onTap;

  const _MukabeleAyahShareChip({
    required this.isDark,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final tint = isDark ? AppColors.gold400 : const Color(0xFF2D7D76);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: tint.withValues(alpha: 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: tint.withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.share_rounded, size: 13, color: tint),
            const SizedBox(width: 4),
            Text(
              'Paylaş',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.bold, color: tint),
            ),
          ],
        ),
      ),
    );
  }
}
