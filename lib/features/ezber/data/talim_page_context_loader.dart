import '../../../core/services/quran_page_repository.dart';

/// Loaded verse context for interactive talim, including adjacent pages and next-page ulama.
class TalimPageContext {
  final List<QuranAyatModel> verses;
  final QuranAyatModel? nextPageFirstVerse;
  final List<QuranAyatModel> distractorPool;

  const TalimPageContext({
    required this.verses,
    required this.nextPageFirstVerse,
    required this.distractorPool,
  });
}

/// Loads current page verses alongside surrounding pages for page-end ulama and mutesabih distractors.
abstract final class TalimPageContextLoader {
  static Future<TalimPageContext> load(int pageNumber) async {
    final currentPage = await QuranPageRepository.getPage(pageNumber);
    QuranAyatModel? nextFirst;
    final poolByKey = <String, QuranAyatModel>{};

    void addAll(List<QuranAyatModel> list) {
      for (final a in list) {
        poolByKey.putIfAbsent('${a.sureId}_${a.ayetId}', () => a);
      }
    }

    addAll(currentPage.quranAyats);

    final startNeighbor = (pageNumber - 2).clamp(1, 604);
    final endNeighbor = (pageNumber + 2).clamp(1, 604);
    for (int p = startNeighbor; p <= endNeighbor; p++) {
      if (p == pageNumber) continue;
      try {
        final neighbor = await QuranPageRepository.getPage(p);
        if (p == pageNumber + 1 && neighbor.quranAyats.isNotEmpty) {
          nextFirst = neighbor.quranAyats.first;
        }
        addAll(neighbor.quranAyats);
      } catch (_) {
        // Neighbor page is optional for distractor enrichment.
      }
    }

    return TalimPageContext(
      verses: currentPage.quranAyats,
      nextPageFirstVerse: nextFirst,
      distractorPool: poolByKey.values.toList(),
    );
  }
}
