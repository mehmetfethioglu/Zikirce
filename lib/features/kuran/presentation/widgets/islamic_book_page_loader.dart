import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/meal_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/services/tafseer_service.dart';
import '../../data/islamic_book_corpus_service.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../data/risale_lugat_service.dart';
import 'rahle_open_book_spread_widget.dart';

/// Külliyat kitap okuyucu için sayfa/tefsir/meâl/rahle yaprak yükleyici ve önbelleği.
class IslamicBookPageLoader {
  static const int _maxCacheEntries = 120;

  final Map<int, QuranPageData> _quranPagesCache = <int, QuranPageData>{};
  final Map<int, IslamicBookPageData> _corpusPagesCache =
      <int, IslamicBookPageData>{};
  final Map<int, List<RahleSpreadLeafData>> _rahleLeavesCache =
      <int, List<RahleSpreadLeafData>>{};

  IslamicBookPageData? cachedCorpusPage(int pageNo) =>
      _corpusPagesCache[pageNo];

  List<RahleSpreadLeafData>? cachedRahleLeaves(int pageNo) =>
      _rahleLeavesCache[pageNo];

  void clearCaches() {
    _quranPagesCache.clear();
    _corpusPagesCache.clear();
    _rahleLeavesCache.clear();
  }

  void _storeBounded<T>(Map<int, T> cache, int key, T value) {
    if (cache.containsKey(key)) {
      cache.remove(key);
    } else if (cache.length >= _maxCacheEntries) {
      cache.remove(cache.keys.first);
    }
    cache[key] = value;
  }

  Future<bool> ensureBookReady(
    WidgetRef ref,
    IslamicShelfBook book, {
    required void Function(bool isDownloading, double progress, String? error)
        onState,
    bool Function()? isMounted,
  }) async {
    final tafseerService = book.category == IslamicBookCategory.tafseer
        ? ref.read(tafseerServiceProvider)
        : null;
    final corpusService = (book.category == IslamicBookCategory.hadith ||
            book.category == IslamicBookCategory.risale)
        ? ref.read(islamicBookCorpusServiceProvider)
        : null;
    try {
      await Future.wait<void>([
        TafseerService.initialize(),
        RisaleLugatService.instance.ensureLoaded(),
      ]);
      if (isMounted != null && !isMounted()) return false;

      if (tafseerService != null) {
        return await _ensureDownloadableSource(
          isDownloaded: () => tafseerService.isDownloaded(book.sourceKey),
          download: (onProgress) => tafseerService.downloadSource(
            book.sourceKey,
            onProgress: onProgress,
          ),
          errorMessage:
              'Tefsir veritabanı indirilemedi. Lütfen internet bağlantınızı kontrol edin.',
          onState: onState,
        );
      }

      if (corpusService != null) {
        return await _ensureDownloadableSource(
          isDownloaded: () => corpusService.isBookDownloaded(book.sourceKey),
          download: (onProgress) => corpusService.downloadBook(
            book.sourceKey,
            onProgress: onProgress,
          ),
          errorMessage:
              'Eser veritabanı indirilemedi. Lütfen internet bağlantınızı kontrol edin.',
          onState: onState,
        );
      }

      return true;
    } catch (e) {
      debugPrint('[IslamicBookPageLoader] ensureBookReady error: $e');
      if (isMounted != null && !isMounted()) return false;
      onState(false, 0.0, null);
      return true;
    }
  }

  Future<bool> _ensureDownloadableSource({
    required Future<bool> Function() isDownloaded,
    required Future<bool> Function(void Function(double) onProgress) download,
    required String errorMessage,
    required void Function(bool isDownloading, double progress, String? error)
        onState,
  }) async {
    if (await isDownloaded()) return true;

    onState(true, 0.05, null);
    final ok = await download((p) => onState(true, p, null));
    if (!ok) {
      onState(false, 0.0, errorMessage);
      return false;
    }
    return true;
  }

  Future<(QuranAyatModel?, String, TafseerEntryResult?)>
      loadSingleAyahAndTafseer(
    WidgetRef ref,
    String sourceKey,
    QuranGlobalAyahLocation loc,
  ) async {
    final tafseerService = ref.read(tafseerServiceProvider);
    QuranAyatModel? foundAyat;
    String foundMeal = '';

    for (int p = loc.mushafStartPage; p <= 604; p++) {
      final pageContent =
          _quranPagesCache[p] ?? await QuranPageRepository.getPage(p);
      _storeBounded(_quranPagesCache, p, pageContent);

      for (final a in pageContent.quranAyats) {
        if (a.sureId == loc.surahId && a.ayetId == loc.ayahId) {
          foundAyat = a;
          break;
        }
      }
      for (final m in pageContent.mealAyats) {
        if (m.sureId == loc.surahId && m.ayetId == loc.ayahId) {
          foundMeal = m.ayetText;
          break;
        }
      }
      if (foundAyat != null) break;
      if (pageContent.quranAyats.isNotEmpty &&
          pageContent.quranAyats.first.sureId > loc.surahId) {
        break;
      }
    }

    final tafseer = await tafseerService.getTafseerEntry(
          loc.surahId,
          loc.ayahId,
          loc.surahName,
          sourceId: sourceKey,
        );
    return (foundAyat, foundMeal, tafseer);
  }

  Future<IslamicBookPageData?> loadCorpusPage(
    WidgetRef ref,
    String sourceKey,
    int pageNo,
  ) async {
    final cached = _corpusPagesCache[pageNo];
    if (cached != null) return cached;

    final data = await ref
        .read(islamicBookCorpusServiceProvider)
        .getPage(sourceKey, pageNo);
    if (data != null) {
      _storeBounded(_corpusPagesCache, pageNo, data);
    }
    return data;
  }

  Future<(QuranPageData, Map<String, String>)> loadQuranMealPageData(
    WidgetRef ref,
    int pageNo,
    String sourceKey,
  ) async {
    final mealService = ref.read(mealServiceProvider);
    final content =
        _quranPagesCache[pageNo] ?? await QuranPageRepository.getPage(pageNo);
    _storeBounded(_quranPagesCache, pageNo, content);

    final defaultMeals = <String, String>{};
    for (final m in content.mealAyats) {
      defaultMeals['${m.sureId}:${m.ayetId}'] = m.ayetText;
    }

    final resolved = <String, String>{};
    for (final a in content.quranAyats) {
      final key = '${a.sureId}:${a.ayetId}';
      resolved[key] = await mealService.getVerseMeal(
        a.sureId,
        a.ayetId,
        sourceId: sourceKey,
        fallbackDiyanetText: defaultMeals[key] ?? '',
      );
    }
    return (content, resolved);
  }

  Future<(List<RahleSpreadLeafData>, List<RahleSpreadLeafData>)>
      loadCurrentAndNextPageLeaves(
    WidgetRef ref,
    IslamicShelfBook book,
    int pageNo,
  ) async {
    final currFuture = loadLeavesForSinglePage(ref, book, pageNo);
    final nextFuture = pageNo < book.totalPages
        ? loadLeavesForSinglePage(ref, book, pageNo + 1)
        : Future.value(<RahleSpreadLeafData>[]);
    final results = await Future.wait([currFuture, nextFuture]);
    return (results[0], results[1]);
  }

  Future<List<RahleSpreadLeafData>> loadLeavesForSinglePage(
    WidgetRef ref,
    IslamicShelfBook book,
    int pageNo,
  ) async {
    final cached = _rahleLeavesCache[pageNo];
    if (cached != null) return cached;

    final List<RahleSpreadLeafData> leaves;
    switch (book.category) {
      case IslamicBookCategory.tafseer:
        leaves = await _loadTafseerLeaves(ref, book, pageNo);
      case IslamicBookCategory.hadith:
      case IslamicBookCategory.risale:
        leaves = await _loadCorpusLeaves(ref, book, pageNo);
      case IslamicBookCategory.meal:
      case IslamicBookCategory.quran:
        leaves = await _loadMealLeaves(ref, book, pageNo);
    }

    _storeBounded(_rahleLeavesCache, pageNo, leaves);
    return leaves;
  }

  Future<List<RahleSpreadLeafData>> _loadTafseerLeaves(
    WidgetRef ref,
    IslamicShelfBook book,
    int pageNo,
  ) async {
    final loc = QuranAyahPageMapper.fromGlobalPage(pageNo);
    final res = await loadSingleAyahAndTafseer(ref, book.sourceKey, loc);
    final rawArabic = res.$1?.ayetText ?? '';
    final tafseer = res.$3;
    final mealText =
        tafseer?.mealText.isNotEmpty == true ? tafseer!.mealText : res.$2;
    final tefsirBody = tafseer?.tefsirText ?? '';
    final combinedTr = [
      if (mealText.trim().isNotEmpty) 'Meâl: ${mealText.trim()}',
      if (tefsirBody.trim().isNotEmpty) tefsirBody.trim(),
    ].join('\n\n');

    return RahlePageTextChunker.chunkPage(
      turkishText: combinedTr.isNotEmpty
          ? combinedTr
          : 'Bu âyet-i kerîmenin tefsiri bir önceki âyet grubu bütünlüğü içinde beyan edilmiştir.',
      arabicText: rawArabic,
      pageNumber: pageNo,
      headerTitle: '${loc.surahName} Sûresi • ${loc.ayahId}. Âyet',
      subtitle: '${book.shortTitle} • Âyet #$pageNo / 6236',
      reference: book.author,
      maxCharsPerLeaf: 860,
    );
  }

  Future<List<RahleSpreadLeafData>> _loadCorpusLeaves(
    WidgetRef ref,
    IslamicShelfBook book,
    int pageNo,
  ) async {
    final page = await loadCorpusPage(ref, book.sourceKey, pageNo);
    if (page == null) {
      return <RahleSpreadLeafData>[
        RahleSpreadLeafData(
          pageNumber: pageNo,
          headerTitle: book.shortTitle,
          subtitle: 'Sayfa $pageNo',
          bodyText: 'Sayfa içeriği yüklenemedi.',
        ),
      ];
    }

    return RahlePageTextChunker.chunkPage(
      turkishText: page.turkishText,
      arabicText: page.arabicText,
      pageNumber: pageNo,
      headerTitle:
          page.chapterTitle.isNotEmpty ? page.chapterTitle : book.shortTitle,
      subtitle: page.subtitle.isNotEmpty ? page.subtitle : book.shortTitle,
      reference: page.reference.isNotEmpty ? page.reference : book.author,
      maxCharsPerLeaf: 880,
    );
  }

  Future<List<RahleSpreadLeafData>> _loadMealLeaves(
    WidgetRef ref,
    IslamicShelfBook book,
    int pageNo,
  ) async {
    final res = await loadQuranMealPageData(ref, pageNo, book.sourceKey);
    final pageContent = res.$1;
    final resolvedMeals = res.$2;
    final ayats = pageContent.quranAyats;
    final firstSurahName = ayats.isNotEmpty
        ? (ayats.first.sure?.sureNameTurkish ?? 'Sûre ${ayats.first.sureId}')
        : 'Kur’ân-ı Kerîm';

    final lines = <String>[];
    for (final a in ayats) {
      final m = resolvedMeals['${a.sureId}:${a.ayetId}'] ?? '';
      if (m.trim().isNotEmpty) {
        lines.add('[${a.sureId}:${a.ayetId}] ${m.trim()}');
      }
    }

    return RahlePageTextChunker.chunkPage(
      turkishText: lines.join('\n\n'),
      arabicText: '',
      pageNumber: pageNo,
      headerTitle: '$firstSurahName Sûresi',
      subtitle: '${pageContent.cuzNo}. Cüz • Sayfa $pageNo',
      reference: book.title,
      maxCharsPerLeaf: 900,
    );
  }
}
