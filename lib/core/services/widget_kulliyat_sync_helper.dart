import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../features/kuran/data/islamic_bookshelf_catalog.dart';
import '../../features/kuran/data/islamic_bookshelf_entities.dart';

/// Külliyat kitaplığı durumunu, aktif kitabı ve not/yer imi sayılarını
/// `SharedPreferences` ve yerel ana ekran widget'larına senkronize eder.
abstract final class WidgetKulliyatSyncHelper {
  static Future<void> syncKulliyatFromPrefs({
    List<IslamicShelfBook>? currentBooks,
    required Future<void> Function() onEnsureInitialized,
    required Future<void> Function() onTriggerWidgetUpdate,
  }) async {
    try {
      await onEnsureInitialized();
      final prefs = await SharedPreferences.getInstance();
      final books = _resolveBooks(prefs, currentBooks);
      final visibleBooks = books.where((b) => b.isVisible).toList();
      final effectiveList = visibleBooks.isNotEmpty ? visibleBooks : books;
      final activeBook = _resolveActiveBook(prefs, effectiveList);

      final startedCount = books.where((b) => b.hasStartedReading).length;
      final counts = _readAnnotationCounts(prefs);
      final unitLabel =
          activeBook.category == IslamicBookCategory.tafseer ? 'Âyet' : 'Sayfa';
      final referenceStr =
          '$unitLabel ${activeBook.currentPage} / ${activeBook.totalPages}';
      final shelfJsonStr = jsonEncode(
        effectiveList.take(6).map((b) => {
          'id': b.id,
          't': b.shortTitle,
          'a': b.author,
          'c': b.category.label,
          'p': b.currentPage,
          'tp': b.totalPages,
          'pct': b.progressPercent,
          'pal': b.paletteIndex,
          'st': b.hasStartedReading,
        }).toList(),
      );

      await _persistKulliyatPayload(
        prefs: prefs,
        activeBook: activeBook,
        referenceStr: referenceStr,
        startedCount: startedCount,
        totalVisible: effectiveList.length,
        bookmarksCount: counts.bookmarks,
        highlightsCount: counts.highlights,
        shelfJsonStr: shelfJsonStr,
        onTriggerWidgetUpdate: onTriggerWidgetUpdate,
      );
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[WidgetKulliyatSyncHelper] syncKulliyatFromPrefs error: $e');
      }
    }
  }

  static List<IslamicShelfBook> _resolveBooks(
    SharedPreferences prefs,
    List<IslamicShelfBook>? currentBooks,
  ) {
    if (currentBooks != null && currentBooks.isNotEmpty) return currentBooks;
    final defaults = IslamicBookshelfCatalog.defaultBooks();
    final lastMushafPage = prefs.getInt('LastReadPage') ?? 1;
    final raw = prefs.getString('zikirce_tahrir_bookshelf_v2') ??
        prefs.getString('zikirce_tahrir_bookshelf_v1');
    if (raw == null || raw.isEmpty) {
      return defaults.map((b) {
        if (b.id == 'book_mushaf' && lastMushafPage > 1) {
          return b.copyWith(
            currentPage: lastMushafPage.clamp(1, 604),
            hasStartedReading: true,
          );
        }
        return b;
      }).toList();
    }

    final decoded = jsonDecode(raw) as List<dynamic>;
    final savedMap = <String, Map<String, dynamic>>{};
    for (final item in decoded) {
      if (item is Map<String, dynamic> && item['id'] is String) {
        savedMap[item['id'] as String] = item;
      }
    }
    return defaults.map((def) {
      final s = savedMap[def.id];
      if (s == null) return def;
      var curPage = (s['currentPage'] as num?)?.toInt() ?? def.currentPage;
      var started = (s['hasStartedReading'] as bool?) ?? def.hasStartedReading;
      if (def.id == 'book_mushaf' && lastMushafPage > curPage) {
        curPage = lastMushafPage.clamp(1, 604);
        started = true;
      }
      return def.copyWith(
        sortOrder: (s['sortOrder'] as num?)?.toInt() ?? def.sortOrder,
        isVisible: (s['isVisible'] as bool?) ?? def.isVisible,
        currentPage: curPage.clamp(1, def.totalPages),
        totalPages: def.totalPages,
        hasStartedReading: started,
        paletteIndex: (s['paletteIndex'] as num?)?.toInt() ?? def.paletteIndex,
        coverStyle: (s['coverStyle'] as num?)?.toInt() ?? def.coverStyle,
      );
    }).toList()
      ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));
  }

  static IslamicShelfBook _resolveActiveBook(
    SharedPreferences prefs,
    List<IslamicShelfBook> effectiveList,
  ) {
    final lastReadBookId = prefs.getString('zikirce_kulliyat_last_book_id') ?? '';
    if (lastReadBookId.isNotEmpty) {
      final match = effectiveList.where((b) => b.id == lastReadBookId);
      if (match.isNotEmpty) return match.first;
    } else {
      final startedBooks = effectiveList.where((b) => b.hasStartedReading);
      if (startedBooks.isNotEmpty) return startedBooks.first;
    }
    return effectiveList.first;
  }

  static ({int bookmarks, int highlights}) _readAnnotationCounts(
    SharedPreferences prefs,
  ) {
    var bookmarks = 0;
    var highlights = 0;
    try {
      final rawB = prefs.getString('zikirce_book_bookmarks_v1');
      if (rawB != null && rawB.isNotEmpty) {
        bookmarks = (jsonDecode(rawB) as List<dynamic>).length;
      }
      final rawH = prefs.getString('zikirce_book_highlights_v1');
      if (rawH != null && rawH.isNotEmpty) {
        highlights = (jsonDecode(rawH) as List<dynamic>).length;
      }
    } catch (e) {
      debugPrint('[WidgetKulliyatSyncHelper] annotation parse error: $e');
    }
    return (bookmarks: bookmarks, highlights: highlights);
  }

  static Future<void> _persistKulliyatPayload({
    required SharedPreferences prefs,
    required IslamicShelfBook activeBook,
    required String referenceStr,
    required int startedCount,
    required int totalVisible,
    required int bookmarksCount,
    required int highlightsCount,
    required String shelfJsonStr,
    required Future<void> Function() onTriggerWidgetUpdate,
  }) async {
    final strMap = <String, String>{
      'KulliyatLastBookId': activeBook.id,
      'KulliyatLastBookTitle': activeBook.shortTitle,
      'KulliyatLastBookFullTitle': activeBook.title,
      'KulliyatLastBookAuthor': activeBook.author,
      'KulliyatLastBookCategory': activeBook.category.label,
      'KulliyatLastBookReference': referenceStr,
      'KulliyatShelfBooksJson': shelfJsonStr,
    };
    final intMap = <String, int>{
      'KulliyatLastBookPage': activeBook.currentPage,
      'KulliyatLastBookTotalPages': activeBook.totalPages,
      'KulliyatLastBookPercent': activeBook.progressPercent,
      'KulliyatLastBookPaletteIndex': activeBook.paletteIndex,
      'KulliyatStartedCount': startedCount,
      'KulliyatTotalBooksCount': totalVisible,
      'KulliyatBookmarksCount': bookmarksCount,
      'KulliyatHighlightsCount': highlightsCount,
    };

    for (final e in strMap.entries) {
      await prefs.setString(e.key, e.value);
    }
    for (final e in intMap.entries) {
      await prefs.setInt(e.key, e.value);
    }

    if (Platform.isAndroid || Platform.isIOS) {
      for (final e in strMap.entries) {
        await HomeWidget.saveWidgetData<String>(e.key, e.value);
      }
      for (final e in intMap.entries) {
        await HomeWidget.saveWidgetData<int>(e.key, e.value);
      }
      await onTriggerWidgetUpdate();
    }
  }
}
