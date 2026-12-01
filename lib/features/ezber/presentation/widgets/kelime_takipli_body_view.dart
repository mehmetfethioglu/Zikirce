import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../kuran/presentation/widgets/besmele_playback_banner.dart';
import '../../domain/kelime_takipli_models.dart';
import 'kelime_takipli_player_bar.dart';
import 'kelime_takipli_verse_card.dart';

/// Main body view of KelimeTakipliDinlemeScreen containing progress bar, verses list, and player bar.
class KelimeTakipliBodyView extends StatelessWidget {
  final bool isLoading;
  final TalimTargetType targetType;
  final List<QuranAyatModel> verses;
  final Map<String, String> meals;
  final Map<int, GlobalKey> verseKeys;
  final ScrollController scrollController;
  final GlobalKey activeWordKey;
  final int currentVerseIndex;
  final int activeWordOrder;
  final int activeWordDurationMs;
  final double playbackSpeed;
  final int repeatMode;
  final bool isPlaying;
  final bool isAudioBuffering;
  final bool isPlayingBesmele;
  final bool isScopeLoopEnabled;
  final bool hasMarkedSurahAsCompleted;
  final bool showMeal;
  final bool maskingMode;
  final bool isDark;
  final String fontFamily;
  final double fontSize;
  final bool isBoldArabic;
  final bool isArrowTracking;
  final Color cardBg;
  final Color primaryText;
  final Color secondaryText;
  final Color borderStroke;
  final void Function(int verseIndex, int wordOrder) onWordTap;
  final ValueChanged<int> onAyahMarkerTap;
  final ValueChanged<int> onVersePlayOrPause;
  final VoidCallback onMarkSurahCompleted;
  final VoidCallback onCyclePlaybackSpeed;
  final VoidCallback onCycleRepeatMode;
  final VoidCallback? onPreviousVerse;
  final VoidCallback onTogglePlayPause;
  final VoidCallback? onNextVerse;
  final VoidCallback onToggleScopeLoop;

  const KelimeTakipliBodyView({
    super.key,
    required this.isLoading,
    required this.targetType,
    required this.verses,
    required this.meals,
    required this.verseKeys,
    required this.scrollController,
    required this.activeWordKey,
    required this.currentVerseIndex,
    required this.activeWordOrder,
    required this.activeWordDurationMs,
    required this.playbackSpeed,
    required this.repeatMode,
    required this.isPlaying,
    required this.isAudioBuffering,
    required this.isPlayingBesmele,
    required this.isScopeLoopEnabled,
    required this.hasMarkedSurahAsCompleted,
    required this.showMeal,
    required this.maskingMode,
    required this.isDark,
    required this.fontFamily,
    required this.fontSize,
    required this.isBoldArabic,
    required this.isArrowTracking,
    required this.cardBg,
    required this.primaryText,
    required this.secondaryText,
    required this.borderStroke,
    required this.onWordTap,
    required this.onAyahMarkerTap,
    required this.onVersePlayOrPause,
    required this.onMarkSurahCompleted,
    required this.onCyclePlaybackSpeed,
    required this.onCycleRepeatMode,
    required this.onPreviousVerse,
    required this.onTogglePlayPause,
    required this.onNextVerse,
    required this.onToggleScopeLoop,
  });

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const CircularProgressIndicator(color: Color(0xFF0D9488), strokeWidth: 3),
            const SizedBox(height: 16),
            Text('Kelime senkronize ayetler yükleniyor...', style: TextStyle(color: secondaryText, fontSize: 13)),
          ],
        ),
      );
    }

    return Column(
      children: [
        LinearProgressIndicator(
          value: verses.isNotEmpty ? ((currentVerseIndex + 1) / verses.length) : 0.0,
          backgroundColor: borderStroke,
          valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF0D9488)),
          minHeight: 3,
        ),
        if (isPlayingBesmele) const BesmelePlaybackBanner(),
        Expanded(
          child: ListView.builder(
            controller: scrollController,
            scrollCacheExtent: const ScrollCacheExtent.pixels(1800),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 18),
            itemCount: verses.length,
            itemBuilder: (context, vIdx) {
              final verse = verses[vIdx];
              final isCurrentVerse = vIdx == currentVerseIndex;
              final showPageDivider = (targetType != TalimTargetType.page) &&
                  (vIdx == 0 || verses[vIdx - 1].page != verse.page);
              return Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  if (showPageDivider)
                    KelimeTakipliPageSeparator(pageNumber: verse.page, isDark: isDark, borderStroke: borderStroke),
                  KelimeTakipliVerseCard(
                    cardKey: verseKeys[vIdx] ?? GlobalKey(),
                    verse: verse,
                    verseIndex: vIdx,
                    mealText: meals['${verse.sureId}_${verse.ayetId}'],
                    isActiveVerse: isCurrentVerse,
                    activeWordOrder: activeWordOrder,
                    activeWordDurationMs: activeWordDurationMs,
                    playbackSpeed: playbackSpeed,
                    isPlaying: isPlaying,
                    isDark: isDark,
                    fontFamily: fontFamily,
                    fontSize: fontSize,
                    isBoldArabic: isBoldArabic,
                    isArrowTracking: isArrowTracking,
                    maskingMode: maskingMode,
                    showMeal: showMeal,
                    activeWordKey: isCurrentVerse ? activeWordKey : null,
                    cardBg: cardBg,
                    primaryTextColor: primaryText,
                    secondaryTextColor: secondaryText,
                    borderStroke: borderStroke,
                    onWordTap: onWordTap,
                    onAyahMarkerTap: () => onAyahMarkerTap(vIdx),
                    onPlayOrPause: () => onVersePlayOrPause(vIdx),
                  ),
                ],
              );
            },
          ),
        ),
        KelimeTakipliPlayerBar(
          targetType: targetType,
          verses: verses,
          currentVerseIndex: currentVerseIndex,
          hasMarkedSurahAsCompleted: hasMarkedSurahAsCompleted,
          isPlayingBesmele: isPlayingBesmele,
          activeWordOrder: activeWordOrder,
          playbackSpeed: playbackSpeed,
          repeatMode: repeatMode,
          isPlaying: isPlaying,
          isAudioBuffering: isAudioBuffering,
          isScopeLoopEnabled: isScopeLoopEnabled,
          cardBg: cardBg,
          primaryTextColor: primaryText,
          secondaryTextColor: secondaryText,
          borderStroke: borderStroke,
          isDark: isDark,
          onMarkSurahCompleted: onMarkSurahCompleted,
          onCyclePlaybackSpeed: onCyclePlaybackSpeed,
          onCycleRepeatMode: onCycleRepeatMode,
          onPreviousVerse: onPreviousVerse,
          onTogglePlayPause: onTogglePlayPause,
          onNextVerse: onNextVerse,
          onToggleScopeLoop: onToggleScopeLoop,
        ),
      ],
    );
  }
}
