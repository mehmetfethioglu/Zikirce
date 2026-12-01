import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/meal_service.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../domain/mukabele_playback_models.dart';
import 'mukabele_ayah_card.dart';

/// Mukabele ekranının takipli âyet / meâl listesi görünümü.
class MukabeleAyahListView extends ConsumerWidget {
  final ScrollController scrollController;
  final MukabelePlaybackSnapshot snapshot;
  final Map<int, GlobalKey> verseKeys;
  final GlobalKey activeWordKey;
  final bool isMealOnlyView;
  final void Function(int verseIndex, int wordOrder) onWordTapped;
  final ValueChanged<int> onAyahTapped;

  const MukabeleAyahListView({
    super.key,
    required this.scrollController,
    required this.snapshot,
    required this.verseKeys,
    required this.activeWordKey,
    required this.isMealOnlyView,
    required this.onWordTapped,
    required this.onAyahTapped,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final fontFamily = ref.watch(quranFontFamilyProvider);
    final fontSize = ref.watch(quranFontSizeProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);
    final kuranFonts = ref.watch(kuranFontSettingsProvider);
    final isTvMode = ref.watch(isTvModeProvider);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isArrowTracking = ref.watch(
      settingsProvider.select((s) => s.wordTrackingMode == 'arrow'),
    );

    final isPlayingActiveClock = snapshot.isPlaying &&
        !snapshot.isBuffering &&
        snapshot.hasAudioClockStartedForVerse;

    return ListView.builder(
      controller: scrollController,
      scrollCacheExtent: const ScrollCacheExtent.pixels(1800),
      physics: const BouncingScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      itemCount: snapshot.pageVerses.length,
      itemBuilder: (context, index) {
        final verse = snapshot.pageVerses[index];
        final isActive = index == snapshot.currentVerseIndex;
        final key = verseKeys.putIfAbsent(index, () => GlobalKey());
        final meal = snapshot.pageMeals['${verse.sureId}_${verse.ayetId}'] ?? '';

        return MukabeleAyahCard(
          key: key,
          verse: verse,
          verseIndex: index,
          currentPage: snapshot.currentPage,
          mealText: meal,
          isActive: isActive,
          isPlayingBesmele: snapshot.isPlayingBesmele,
          activeWordOrder: snapshot.activeWordOrder,
          activeWordDurationMs: snapshot.activeWordDurationMs,
          playbackSpeed: snapshot.playbackSpeed,
          isPlayingActiveClock: isPlayingActiveClock,
          isDark: isDark,
          isTvMode: isTvMode,
          isMealOnlyView: isMealOnlyView,
          fontFamily: fontFamily,
          fontSize: fontSize,
          mealFontSize: kuranFonts.mealFontSize,
          isBoldArabic: isBoldArabic,
          isArrowTracking: isArrowTracking,
          activeWordKey: isActive ? activeWordKey : null,
          onWordTapped: onWordTapped,
          onAyahTap: () => onAyahTapped(index),
        );
      },
    );
  }
}
