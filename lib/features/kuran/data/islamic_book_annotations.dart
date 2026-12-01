import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/core_sync_hooks.dart';
import '../../../core/services/widget_sync_service.dart';

/// Kitap Ayraç (Bookmark) Modeli
class BookBookmarkItem {
  final String id;
  final String bookId;
  final int pageNumber;
  final String title;
  final String snippet;
  final DateTime createdAt;

  const BookBookmarkItem({
    required this.id,
    required this.bookId,
    required this.pageNumber,
    required this.title,
    required this.snippet,
    required this.createdAt,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'pageNumber': pageNumber,
        'title': title,
        'snippet': snippet,
        'createdAt': createdAt.toIso8601String(),
      };

  factory BookBookmarkItem.fromJson(Map<String, dynamic> json) {
    return BookBookmarkItem(
      id: (json['id'] as String?) ?? '',
      bookId: (json['bookId'] as String?) ?? '',
      pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 1,
      title: (json['title'] as String?) ?? '',
      snippet: (json['snippet'] as String?) ?? '',
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

/// Kitap Vurgulama (Highlight) Modeli
class BookHighlightItem {
  final String id;
  final String bookId;
  final int pageNumber;
  final String selectedText;
  final String referenceLabel;
  final int colorIndex;
  final DateTime createdAt;

  const BookHighlightItem({
    required this.id,
    required this.bookId,
    required this.pageNumber,
    required this.selectedText,
    required this.referenceLabel,
    this.colorIndex = 0,
    required this.createdAt,
  });

  static Color colorForIndex(int index, {bool isDark = false}) {
    switch (index) {
      case 0:
        return isDark
            ? const Color(0xFFD4AF37).withValues(alpha: 0.32)
            : const Color(0xFFF6D365).withValues(alpha: 0.45);
      case 1:
        return isDark
            ? const Color(0xFF2E9E6B).withValues(alpha: 0.34)
            : const Color(0xFF84E1BC).withValues(alpha: 0.45);
      case 2:
        return isDark
            ? const Color(0xFF4A90E2).withValues(alpha: 0.34)
            : const Color(0xFF93C5FD).withValues(alpha: 0.45);
      case 3:
        return isDark
            ? const Color(0xFFE05260).withValues(alpha: 0.34)
            : const Color(0xFFFCA5A5).withValues(alpha: 0.45);
      default:
        return const Color(0xFFF6D365).withValues(alpha: 0.45);
    }
  }

  static Color badgeColorForIndex(int index) {
    switch (index) {
      case 0:
        return const Color(0xFFD4AF37);
      case 1:
        return const Color(0xFF1F8A5B);
      case 2:
        return const Color(0xFF2B6CB0);
      case 3:
        return const Color(0xFFB83240);
      default:
        return const Color(0xFFD4AF37);
    }
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'bookId': bookId,
        'pageNumber': pageNumber,
        'selectedText': selectedText,
        'referenceLabel': referenceLabel,
        'colorIndex': colorIndex,
        'createdAt': createdAt.toIso8601String(),
      };

  factory BookHighlightItem.fromJson(Map<String, dynamic> json) {
    return BookHighlightItem(
      id: (json['id'] as String?) ?? '',
      bookId: (json['bookId'] as String?) ?? '',
      pageNumber: (json['pageNumber'] as num?)?.toInt() ?? 1,
      selectedText: (json['selectedText'] as String?) ?? '',
      referenceLabel: (json['referenceLabel'] as String?) ?? '',
      colorIndex: (json['colorIndex'] as num?)?.toInt() ?? 0,
      createdAt: DateTime.tryParse((json['createdAt'] as String?) ?? '') ??
          DateTime.now(),
    );
  }
}

class IslamicBookAnnotationsState {
  final List<BookBookmarkItem> bookmarks;
  final List<BookHighlightItem> highlights;

  const IslamicBookAnnotationsState({
    this.bookmarks = const [],
    this.highlights = const [],
  });

  bool isBookmarked(String bookId, int pageNumber) {
    return bookmarks.any((b) => b.bookId == bookId && b.pageNumber == pageNumber);
  }

  List<BookBookmarkItem> bookmarksForBook(String bookId) {
    return bookmarks.where((b) => b.bookId == bookId).toList()
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
  }

  List<BookHighlightItem> highlightsForBook(String bookId) {
    return highlights.where((h) => h.bookId == bookId).toList()
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
  }

  List<BookHighlightItem> highlightsForPage(String bookId, int pageNumber) {
    return highlights
        .where((h) => h.bookId == bookId && h.pageNumber == pageNumber)
        .toList();
  }
}

class IslamicBookAnnotationsNotifier
    extends StateNotifier<IslamicBookAnnotationsState> {
  static const String _bookmarksKey = 'zikirce_book_bookmarks_v1';
  static const String _highlightsKey = 'zikirce_book_highlights_v1';

  IslamicBookAnnotationsNotifier()
      : super(const IslamicBookAnnotationsState()) {
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final rawB = prefs.getString(_bookmarksKey);
      final rawH = prefs.getString(_highlightsKey);

      final loadedB = <BookBookmarkItem>[];
      if (rawB != null && rawB.isNotEmpty) {
        final list = jsonDecode(rawB) as List<dynamic>;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            loadedB.add(BookBookmarkItem.fromJson(item));
          }
        }
      }

      final loadedH = <BookHighlightItem>[];
      if (rawH != null && rawH.isNotEmpty) {
        final list = jsonDecode(rawH) as List<dynamic>;
        for (final item in list) {
          if (item is Map<String, dynamic>) {
            loadedH.add(BookHighlightItem.fromJson(item));
          }
        }
      }

      state = IslamicBookAnnotationsState(
        bookmarks: loadedB,
        highlights: loadedH,
      );
    } catch (e) {
      debugPrint('[islamic_book_annotations.dart] suppressed error: $e');
    }
  }

  Future<void> reloadFromPrefs() => _load();

  Future<void> _save({bool triggerCloudSync = true}) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(
        _bookmarksKey,
        jsonEncode(state.bookmarks.map((e) => e.toJson()).toList()),
      );
      await prefs.setString(
        _highlightsKey,
        jsonEncode(state.highlights.map((e) => e.toJson()).toList()),
      );
      await WidgetSyncService.syncKulliyatFromPrefs();
      if (triggerCloudSync) {
        CoreSyncHooks.triggerDebouncedCloudSync(
          null,
          delay: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      debugPrint('[islamic_book_annotations.dart] suppressed error: $e');
    }
  }

  Future<bool> toggleBookmark({
    required String bookId,
    required int pageNumber,
    required String title,
    required String snippet,
  }) async {
    final exists = state.isBookmarked(bookId, pageNumber);
    if (exists) {
      state = IslamicBookAnnotationsState(
        bookmarks: state.bookmarks
            .where((b) => !(b.bookId == bookId && b.pageNumber == pageNumber))
            .toList(),
        highlights: state.highlights,
      );
      await _save();
      return false;
    }
    final item = BookBookmarkItem(
      id: '${bookId}_${pageNumber}_${DateTime.now().millisecondsSinceEpoch}',
      bookId: bookId,
      pageNumber: pageNumber,
      title: title,
      snippet: snippet.length > 140 ? '${snippet.substring(0, 140)}…' : snippet,
      createdAt: DateTime.now(),
    );
    state = IslamicBookAnnotationsState(
      bookmarks: [...state.bookmarks, item],
      highlights: state.highlights,
    );
    await _save();
    return true;
  }

  Future<void> removeBookmark(String id) async {
    state = IslamicBookAnnotationsState(
      bookmarks: state.bookmarks.where((b) => b.id != id).toList(),
      highlights: state.highlights,
    );
    await _save();
  }

  Future<void> addHighlight({
    required String bookId,
    required int pageNumber,
    required String selectedText,
    required String referenceLabel,
    required int colorIndex,
  }) async {
    final cleaned = selectedText.trim();
    if (cleaned.isEmpty) return;
    final item = BookHighlightItem(
      id: '${bookId}_${pageNumber}_${DateTime.now().millisecondsSinceEpoch}',
      bookId: bookId,
      pageNumber: pageNumber,
      selectedText: cleaned,
      referenceLabel: referenceLabel,
      colorIndex: colorIndex,
      createdAt: DateTime.now(),
    );
    state = IslamicBookAnnotationsState(
      bookmarks: state.bookmarks,
      highlights: [...state.highlights, item],
    );
    await _save();
  }

  Future<void> removeHighlight(String id) async {
    state = IslamicBookAnnotationsState(
      bookmarks: state.bookmarks,
      highlights: state.highlights.where((h) => h.id != id).toList(),
    );
    await _save();
  }
}

final islamicBookAnnotationsProvider = StateNotifierProvider<
    IslamicBookAnnotationsNotifier, IslamicBookAnnotationsState>((ref) {
  return IslamicBookAnnotationsNotifier();
});
