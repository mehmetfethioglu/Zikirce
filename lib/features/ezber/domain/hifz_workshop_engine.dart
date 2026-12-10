/// Four structured stages of a classical + modern hifz memorization workshop.
enum HifzWorkshopStage {
  mealAsinalik('1. Aşinalık & Meal', 'Anlam Çerçevesi', '📖'),
  echoTaklit('2. Echo (Dinle–Tekrar Et)', 'Fem-i Muhsin', '🎧'),
  kumulatifZincir('3. Kümülatif Zincir', 'Ayet Rabtı', '🔗'),
  kademeliPerde('4. Kademeli Perde & Arz', 'Aktif Hatırlama', '🛡️');

  final String title;
  final String subtitle;
  final String emoji;

  const HifzWorkshopStage(this.title, this.subtitle, this.emoji);
}

/// Progressive masking levels for Stage 4 active recall practice.
enum HifzMaskLevel {
  light35('Az Gizle (%35)'),
  ayahStartsOnly('Sadece Ayet Başı'),
  fullCover('Tam Perde (Arz)');

  final String label;

  const HifzMaskLevel(this.label);
}

/// Single step in a classical cumulative verse-chaining (rabt) sequence.
class CumulativeChainStep {
  final int stepNumber;
  final int totalSteps;
  final List<int> verseIndices;
  final int focusVerseIndex;
  final bool isLinkingStep;
  final bool isPageEndUlama;
  final String label;

  const CumulativeChainStep({
    required this.stepNumber,
    required this.totalSteps,
    required this.verseIndices,
    required this.focusVerseIndex,
    required this.isLinkingStep,
    required this.isPageEndUlama,
    required this.label,
  });
}

/// Pure engine computing cumulative chains, progressive masking, and echo pauses.
abstract final class HifzWorkshopEngine {
  /// Builds classical cumulative chain steps: [0], [1], [0,1], [2], [0,1,2], ...
  /// and optionally appends page-end -> next-page-start ulama `[last, last+1]`.
  static List<CumulativeChainStep> buildCumulativeChainSteps({
    required int verseCount,
    bool includePageEndUlama = false,
  }) {
    if (verseCount <= 0) return const [];

    final rawSteps = <({
      List<int> indices,
      int focus,
      bool isLink,
      bool isUlama,
      String label,
    })>[];

    for (int i = 0; i < verseCount; i++) {
      rawSteps.add((
        indices: [i],
        focus: i,
        isLink: false,
        isUlama: false,
        label: '${i + 1}. Ayeti Pekiştir',
      ));
      if (i > 0) {
        rawSteps.add((
          indices: List<int>.generate(i + 1, (k) => k),
          focus: i,
          isLink: true,
          isUlama: false,
          label: 'Ayet 1–${i + 1} Birleştir (Rabt)',
        ));
      }
    }

    if (includePageEndUlama) {
      rawSteps.add((
        indices: [verseCount - 1, verseCount],
        focus: verseCount,
        isLink: true,
        isUlama: true,
        label: 'Sayfa Sonu → Sonraki Sayfa Başı Ulama',
      ));
    }

    final total = rawSteps.length;
    return List<CumulativeChainStep>.generate(total, (idx) {
      final s = rawSteps[idx];
      return CumulativeChainStep(
        stepNumber: idx + 1,
        totalSteps: total,
        verseIndices: s.indices,
        focusVerseIndex: s.focus,
        isLinkingStep: s.isLink,
        isPageEndUlama: s.isUlama,
        label: s.label,
      );
    });
  }

  /// Determines whether a word at [wordIndex] should start hidden for [level].
  static bool shouldMaskWord({
    required int wordIndex,
    required int totalWords,
    required HifzMaskLevel level,
  }) {
    if (wordIndex < 0 || totalWords <= 0) return false;
    switch (level) {
      case HifzMaskLevel.light35:
        return wordIndex > 0 && (wordIndex + 1) % 3 == 0;
      case HifzMaskLevel.ayahStartsOnly:
        final visiblePrefix = totalWords <= 3 ? 1 : 2;
        return wordIndex >= visiblePrefix;
      case HifzMaskLevel.fullCover:
        return true;
    }
  }

  /// Calculates silent student repetition window after reciter playback.
  static Duration echoPauseDuration(
    Duration verseAudioDuration, {
    double factor = 1.25,
  }) {
    final ms = (verseAudioDuration.inMilliseconds * factor)
        .round()
        .clamp(2500, 18000);
    return Duration(milliseconds: ms);
  }

  /// Slices verse indices on a page according to configured daily pace.
  static List<int> sliceVerseIndicesForPace({
    required int totalVerses,
    required double dailyPacePages,
    int sliceIndex = 0,
  }) {
    if (totalVerses <= 0) return const [];
    if (dailyPacePages >= 1.0) {
      return List<int>.generate(totalVerses, (i) => i);
    }
    final parts = dailyPacePages <= 0.25 ? 4 : 2;
    final chunkSize = (totalVerses / parts).ceil().clamp(1, totalVerses);
    final safeSlice = sliceIndex.clamp(0, parts - 1);
    final start = (safeSlice * chunkSize).clamp(0, totalVerses);
    final end = (start + chunkSize).clamp(start, totalVerses);
    if (start >= end) {
      return List<int>.generate(totalVerses, (i) => i);
    }
    return List<int>.generate(end - start, (i) => start + i);
  }
}
