import '../../../core/constants/surah_data_provider.dart';
import 'hifz_fsrs_models.dart';

/// Page-level entry in the mistake and fading-memory notebook.
class HifzMistakeEntry {
  final int pageId;
  final String surahName;
  final int juzNo;
  final List<int> mistakeAyahs;
  final int lapses;
  final int retrievabilityPercent;
  final HifzStage stage;
  final bool isFading;

  const HifzMistakeEntry({
    required this.pageId,
    required this.surahName,
    required this.juzNo,
    required this.mistakeAyahs,
    required this.lapses,
    required this.retrievabilityPercent,
    required this.stage,
    required this.isFading,
  });

  int get priorityScore =>
      (mistakeAyahs.length * 10) + (lapses * 8) + (isFading ? 15 : 0);
}

/// Extracts and prioritizes pages requiring targeted weak-verse or mutesabih review.
abstract final class HifzMistakeAnalyzer {
  static List<HifzMistakeEntry> extractEntries(HifzDailyQueue queue) {
    final entries = <HifzMistakeEntry>[];
    for (final status in queue.allSortedStatuses) {
      final hasMistakes = status.fsrs.mistakeAyahs.isNotEmpty;
      final hasLapses = status.fsrs.lapses > 0;
      if (!hasMistakes && !hasLapses && !status.isFading) continue;

      final pageId = status.plan.pageId;
      entries.add(
        HifzMistakeEntry(
          pageId: pageId,
          surahName: SurahDataProvider.getSurahNameForPage(pageId),
          juzNo: SurahDataProvider.getJuzForPage(pageId),
          mistakeAyahs: List<int>.from(status.fsrs.mistakeAyahs),
          lapses: status.fsrs.lapses,
          retrievabilityPercent: status.retrievabilityPercent,
          stage: status.stage,
          isFading: status.isFading,
        ),
      );
    }

    entries.sort((a, b) {
      final byPriority = b.priorityScore.compareTo(a.priorityScore);
      if (byPriority != 0) return byPriority;
      return a.retrievabilityPercent.compareTo(b.retrievabilityPercent);
    });
    return entries;
  }
}
