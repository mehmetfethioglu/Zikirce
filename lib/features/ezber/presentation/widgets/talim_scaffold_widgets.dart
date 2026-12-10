import 'package:flutter/material.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../domain/interactive_talim_models.dart';
import 'talim_baglama_mode_view.dart';
import 'talim_bosluk_mode_view.dart';
import 'talim_bulmaca_mode_view.dart';
import 'talim_sesli_and_resital_views.dart';

/// Top header bar displaying surah name, chunk counter, and mode badge.
class TalimTopHeaderBar extends StatelessWidget {
  final String surahName;
  final int juzNo;
  final int pageNumber;
  final int currentChunkNo;
  final int totalChunks;
  final TalimModeMeta meta;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final VoidCallback onBack;

  const TalimTopHeaderBar({
    super.key,
    required this.surahName,
    required this.juzNo,
    required this.pageNumber,
    required this.currentChunkNo,
    required this.totalChunks,
    required this.meta,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      child: Row(
        children: [
          IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: primaryTextColor,
              size: 20,
            ),
            onPressed: onBack,
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  '$surahName Sûresi',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: primaryTextColor,
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      decoration: BoxDecoration(
                        color: meta.color,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '[Parça $currentChunkNo/$totalChunks]',
                        style: const TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                          fontSize: 11,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      '$juzNo. Cüz · Sayfa $pageNumber',
                      style: TextStyle(
                        fontSize: 11.5,
                        color: secondaryTextColor,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: meta.color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(12),
            ),
            alignment: Alignment.center,
            child: Text(meta.emoji, style: const TextStyle(fontSize: 18)),
          ),
        ],
      ),
    );
  }
}

/// Indicator pill showing active talim practice mode.
class TalimModeIndicatorPill extends StatelessWidget {
  final TalimModeMeta meta;

  const TalimModeIndicatorPill({super.key, required this.meta});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: meta.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: meta.color.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(meta.emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 8),
          Text(
            meta.title,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: meta.color,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom action button to advance to the next chunk or verse.
class TalimAdvanceBottomBar extends StatelessWidget {
  final Color modeColor;
  final VoidCallback onAdvance;

  const TalimAdvanceBottomBar({
    super.key,
    required this.modeColor,
    required this.onAdvance,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(
          backgroundColor: modeColor,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
          shadowColor: modeColor.withValues(alpha: 0.3),
        ),
        onPressed: onAdvance,
        child: const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              'İlerle',
              style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
            ),
            SizedBox(width: 6),
            Icon(Icons.arrow_forward_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

/// Routes active normalized mode to its dedicated view widget.
class TalimModeSwitcher extends StatelessWidget {
  final String normalizedMode;
  final Color cardBg;
  final Color borderStroke;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final String arabicFont;
  final List<String> constructedWords;
  final List<String> wordPool;
  final String maskedVerseText;
  final List<TalimBlankOption> blankOptions;
  final BoslukDifficulty boslukDifficulty;
  final int activeBlankStep;
  final int totalBlanks;
  final QuranAyatModel? currentVerse;
  final List<TalimVerseOption> nextVerseOptions;
  final bool isPageTransitionBaglama;
  final int pageNumber;
  final String sesliDisplayText;
  final bool isRecording;
  final bool hasUserRecording;
  final bool isPlayingUserRecording;
  final ValueChanged<String> onConstructedWordTapped;
  final ValueChanged<String> onWordPoolTapped;
  final ValueChanged<BoslukDifficulty> onBoslukDifficultyChanged;
  final ValueChanged<TalimBlankOption> onBlankOptionSelected;
  final ValueChanged<TalimVerseOption> onNextVerseOptionSelected;
  final VoidCallback onTogglePlayRecording;
  final VoidCallback onPlayHafizAudio;
  final VoidCallback onToggleRecord;
  final VoidCallback? onShareRecording;

  const TalimModeSwitcher({
    super.key,
    required this.normalizedMode,
    required this.cardBg,
    required this.borderStroke,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.arabicFont,
    required this.constructedWords,
    required this.wordPool,
    required this.maskedVerseText,
    required this.blankOptions,
    required this.boslukDifficulty,
    required this.activeBlankStep,
    required this.totalBlanks,
    required this.currentVerse,
    required this.nextVerseOptions,
    required this.isPageTransitionBaglama,
    required this.pageNumber,
    required this.sesliDisplayText,
    required this.isRecording,
    required this.hasUserRecording,
    required this.isPlayingUserRecording,
    required this.onConstructedWordTapped,
    required this.onWordPoolTapped,
    required this.onBoslukDifficultyChanged,
    required this.onBlankOptionSelected,
    required this.onNextVerseOptionSelected,
    required this.onTogglePlayRecording,
    required this.onPlayHafizAudio,
    required this.onToggleRecord,
    this.onShareRecording,
  });

  @override
  Widget build(BuildContext context) {
    switch (normalizedMode) {
      case 'Yazarak':
        return TalimBulmacaModeView(
          constructedWords: constructedWords,
          wordPool: wordPool,
          cardBg: cardBg,
          borderStroke: borderStroke,
          primaryTextColor: primaryTextColor,
          secondaryTextColor: secondaryTextColor,
          arabicFont: arabicFont,
          onConstructedWordTapped: onConstructedWordTapped,
          onWordPoolTapped: onWordPoolTapped,
        );
      case 'Bosluk':
        return TalimBoslukModeView(
          maskedVerseText: maskedVerseText,
          options: blankOptions,
          difficulty: boslukDifficulty,
          activeBlankStep: activeBlankStep,
          totalBlanks: totalBlanks,
          cardBg: cardBg,
          primaryTextColor: primaryTextColor,
          secondaryTextColor: secondaryTextColor,
          arabicFont: arabicFont,
          onDifficultyChanged: onBoslukDifficultyChanged,
          onOptionSelected: onBlankOptionSelected,
        );
      case 'Baglama':
        return TalimBaglamaModeView(
          currentVerse: currentVerse,
          options: nextVerseOptions,
          isPageTransition: isPageTransitionBaglama,
          pageNumber: pageNumber,
          cardBg: cardBg,
          borderStroke: borderStroke,
          primaryTextColor: primaryTextColor,
          secondaryTextColor: secondaryTextColor,
          arabicFont: arabicFont,
          onOptionSelected: onNextVerseOptionSelected,
        );
      case 'Talim':
      default:
        return TalimSesliModeView(
          displayText: sesliDisplayText,
          isRecording: isRecording,
          hasUserRecording: hasUserRecording,
          isPlayingUserRecording: isPlayingUserRecording,
          cardBg: cardBg,
          primaryTextColor: primaryTextColor,
          arabicFont: arabicFont,
          onTogglePlayRecording: onTogglePlayRecording,
          onPlayHafizAudio: onPlayHafizAudio,
          onToggleRecord: onToggleRecord,
          onShareRecording: onShareRecording,
        );
    }
  }
}
