import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/meal_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/services/tafseer_service.dart';

/// Sayfa düzeyinde yüklenen ek meâl, karşılaştırmalı meâl ve okunuş verisi.
class MushafExtendedMealData {
  final Map<String, String> customMealsByKey;
  final Map<String, List<MealComparisonEntry>> comparativeMealsByKey;
  final Map<String, String> translitByKey;

  const MushafExtendedMealData({
    this.customMealsByKey = const {},
    this.comparativeMealsByKey = const {},
    this.translitByKey = const {},
  });
}

/// Sayfa düzeyinde yüklenen tefsir verisi ve indirilme durumu.
class MushafPageTafseerData {
  final List<TafseerEntryResult> entries;
  final Set<String> downloadedIds;
  final bool isCurrentDownloaded;

  const MushafPageTafseerData({
    this.entries = const [],
    this.downloadedIds = const {},
    this.isCurrentDownloaded = false,
  });
}

/// Mushaf sayfası için asenkron meâl ve tefsir veri yükleyicisi.
class MushafPageDataLoader {
  static Future<MushafExtendedMealData> loadExtendedMealData(
    WidgetRef ref,
    QuranPageData pageData,
  ) async {
    final mealService = ref.read(mealServiceProvider);
    final activeMealId = ref.read(activeMealSourceProvider);
    final isComparing = ref.read(isMealComparisonEnabledProvider);
    final compareIds = ref.read(comparisonMealSourcesProvider);
    final showTranslit = ref.read(showTransliterationProvider);

    final nextCustomMeals = <String, String>{};
    final nextComparative = <String, List<MealComparisonEntry>>{};
    final nextTranslit = <String, String>{};

    for (final ayat in pageData.quranAyats) {
      final key = '${ayat.sureId}:${ayat.ayetId}';
      final builtInMeal = pageData.mealAyats
          .cast<MealAyatModel?>()
          .firstWhere(
            (m) => m?.sureId == ayat.sureId && m?.ayetId == ayat.ayetId,
            orElse: () => null,
          )
          ?.ayetText;

      if (activeMealId != 'diyanet_vakfi_offline') {
        nextCustomMeals[key] = await mealService.getVerseMeal(
          ayat.sureId,
          ayat.ayetId,
          sourceId: activeMealId,
          fallbackDiyanetText: builtInMeal,
        );
      } else if (builtInMeal != null) {
        nextCustomMeals[key] = builtInMeal;
      }

      if (isComparing) {
        nextComparative[key] = await mealService.getComparativeMeals(
          ayat.sureId,
          ayat.ayetId,
          sourceIds: compareIds,
          defaultDiyanetText: builtInMeal,
        );
      }

      if (showTranslit) {
        final tr = await mealService.getTransliteration(ayat.sureId, ayat.ayetId);
        if (tr != null && tr.isNotEmpty) {
          nextTranslit[key] = tr;
        }
      }
    }

    return MushafExtendedMealData(
      customMealsByKey: nextCustomMeals,
      comparativeMealsByKey: nextComparative,
      translitByKey: nextTranslit,
    );
  }

  static Future<MushafPageTafseerData> loadPageTafseerData(
    WidgetRef ref,
    QuranPageData pageData,
  ) async {
    final service = ref.read(tafseerServiceProvider);
    final activeId = ref.read(activeTafseerSourceProvider);
    final downloaded = await service.getDownloadedSourceIds();
    final isDown = downloaded.contains(activeId);

    var entries = <TafseerEntryResult>[];
    if (isDown) {
      final verseRefs = pageData.quranAyats
          .map((a) => (
                surahId: a.sureId,
                verseId: a.ayetId,
                surahName: a.sure?.sureNameTurkish ?? pageData.mealSureLabel,
              ))
          .toList();
      entries = await service.getUniqueEntriesForVerses(
        verseRefs,
        sourceId: activeId,
      );
    }

    return MushafPageTafseerData(
      entries: entries,
      downloadedIds: downloaded.toSet(),
      isCurrentDownloaded: isDown,
    );
  }

  static Future<bool> downloadPageTafseer(
    WidgetRef ref,
    String sourceId, {
    required ValueChanged<double> onProgress,
  }) {
    return ref
        .read(tafseerServiceProvider)
        .downloadSource(sourceId, onProgress: onProgress);
  }
}
