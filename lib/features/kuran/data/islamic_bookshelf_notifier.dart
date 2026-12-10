import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/services/core_sync_hooks.dart';
import '../../../core/services/widget_sync_service.dart';
import 'islamic_bookshelf_catalog.dart';
import 'islamic_bookshelf_entities.dart';

/// Külliyat Rafı State Notifier (Raf sıralama, cilt özelleştirme ve % ilerleme kaydı)
class IslamicBookshelfNotifier extends StateNotifier<List<IslamicShelfBook>> {
  static const String _prefsKey = 'zikirce_tahrir_bookshelf_v2';
  static const String _optInMigrationKey =
      'zikirce_tahrir_bookshelf_optin_migrated_v3';

  IslamicBookshelfNotifier() : super(IslamicBookshelfCatalog.defaultBooks()) {
    _loadFromPrefs();
  }

  Future<void> _loadFromPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefsKey) ??
          prefs.getString('zikirce_tahrir_bookshelf_v1');
      final lastMushafPage = prefs.getInt('LastReadPage') ?? 1;
      final defaults = IslamicBookshelfCatalog.defaultBooks();

      if (raw == null || raw.isEmpty) {
        if (lastMushafPage > 1) {
          state = defaults.map((b) {
            if (b.id == 'book_mushaf') {
              return b.copyWith(
                currentPage: lastMushafPage.clamp(1, 604),
                hasStartedReading: true,
                isVisible: true,
              );
            }
            return b;
          }).toList();
        }
        await prefs.setBool(_optInMigrationKey, true);
        return;
      }

      final decoded = jsonDecode(raw) as List<dynamic>;
      final savedMap = <String, Map<String, dynamic>>{
        for (final item in decoded)
          if (item is Map<String, dynamic> && item['id'] is String)
            item['id'] as String: item,
      };

      var loaded = defaults.map((def) {
        final s = savedMap[def.id];
        if (s == null) return def;
        int curPage = (s['currentPage'] as num?)?.toInt() ?? def.currentPage;
        bool started =
            (s['hasStartedReading'] as bool?) ?? def.hasStartedReading;
        bool visible = (s['isVisible'] as bool?) ?? def.isVisible;
        if (def.id == 'book_mushaf' && lastMushafPage > curPage) {
          curPage = lastMushafPage.clamp(1, 604);
          started = true;
          visible = true;
        }
        return def.copyWith(
          shelfNumber: 2,
          sortOrder: (s['sortOrder'] as num?)?.toInt() ?? def.sortOrder,
          isVisible: visible,
          currentPage: curPage.clamp(1, def.totalPages),
          totalPages: def.totalPages,
          hasStartedReading: started,
          lastReadAtMs: (s['lastReadAtMs'] as num?)?.toInt() ?? def.lastReadAtMs,
          paletteIndex:
              (s['paletteIndex'] as num?)?.toInt() ?? def.paletteIndex,
          coverStyle: (s['coverStyle'] as num?)?.toInt() ?? def.coverStyle,
          emblem: '',
        );
      }).toList()
        ..sort((a, b) => a.sortOrder.compareTo(b.sortOrder));

      final optInMigrated = prefs.getBool(_optInMigrationKey) == true;
      var migratedDirty = false;
      if (!optInMigrated) {
        final allLegacyVisible = savedMap.values.every(
          (entry) => entry['isVisible'] != false,
        );
        if (allLegacyVisible) {
          loaded = [
            for (final b in loaded) b.copyWith(isVisible: b.hasStartedReading),
          ];
          migratedDirty = true;
        }
        await prefs.setBool(_optInMigrationKey, true);
      }

      state = loaded;

      if (migratedDirty || savedMap.length < defaults.length) {
        await _saveToPrefs(triggerCloudSync: false);
      }
    } catch (e) {
      debugPrint('[islamic_bookshelf_notifier.dart] suppressed error: $e');
    }
  }

  /// Bulut senkronizasyonu sonrası bellekteki Külliyat rafını yeniden yükler.
  Future<void> reloadFromPrefs() => _loadFromPrefs();

  Future<void> _saveToPrefs({
    String? lastReadBookId,
    int? lastReadAtMs,
    bool triggerCloudSync = true,
  }) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final encoded = jsonEncode(state.map((b) => b.toJson()).toList());
      await prefs.setString(_prefsKey, encoded);
      if (lastReadBookId != null && lastReadBookId.isNotEmpty) {
        await prefs.setString('zikirce_kulliyat_last_book_id', lastReadBookId);
      }
      if (lastReadAtMs != null && lastReadAtMs > 0) {
        await prefs.setInt('zikirce_kulliyat_last_read_ms', lastReadAtMs);
      }
      await WidgetSyncService.syncKulliyatFromPrefs(state);
      if (triggerCloudSync) {
        CoreSyncHooks.triggerDebouncedCloudSync(
          null,
          delay: const Duration(seconds: 2),
        );
      }
    } catch (e) {
      debugPrint('[islamic_bookshelf_notifier.dart] suppressed error: $e');
    }
  }

  /// Kitabın okunan sayfasını ve yüzdesini kaydeder ve tüm cihazlarla senkronize eder.
  Future<void> updateBookProgress(
    String bookId,
    int pageNumber, {
    int? totalPages,
  }) async {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    state = [
      for (final b in state)
        if (b.id == bookId)
          b.copyWith(
            currentPage: pageNumber.clamp(1, totalPages ?? b.totalPages),
            totalPages: totalPages ?? b.totalPages,
            hasStartedReading: true,
            isVisible: true,
            lastReadAtMs: nowMs,
          )
        else
          b,
    ];
    if (bookId == 'book_mushaf') {
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setInt('LastReadPage', pageNumber.clamp(1, 604));
        await prefs.setInt('LastReadPage_UpdatedMs', nowMs);
      } catch (e) {
        debugPrint('[islamic_bookshelf_notifier.dart] suppressed error: $e');
      }
    }
    await _saveToPrefs(
      lastReadBookId: bookId,
      lastReadAtMs: nowMs,
      triggerCloudSync: true,
    );
  }

  Future<void> syncMushafPage(int pageNumber) =>
      updateBookProgress('book_mushaf', pageNumber.clamp(1, 604));

  Future<void> customizeBookCover({
    required String bookId,
    required int paletteIndex,
    required int coverStyle,
    String emblem = '',
  }) async {
    state = [
      for (final b in state)
        if (b.id == bookId)
          b.copyWith(
            paletteIndex: paletteIndex,
            coverStyle: coverStyle,
            emblem: '',
          )
        else
          b,
    ];
    await _saveToPrefs();
  }

  Future<void> toggleBookVisibility(String bookId) async {
    state = [
      for (final b in state)
        if (b.id == bookId) b.copyWith(isVisible: !b.isVisible) else b,
    ];
    await _saveToPrefs();
  }

  Future<void> setBookVisibility(String bookId, bool visible) async {
    state = [
      for (final b in state)
        if (b.id == bookId) b.copyWith(isVisible: visible) else b,
    ];
    await _saveToPrefs();
  }

  Future<void> moveVisibleBookOrder(String bookId, int delta) async {
    final visibleIndices = <int>[
      for (int i = 0; i < state.length; i++)
        if (state[i].isVisible) i,
    ];
    final targetIdx = state.indexWhere((b) => b.id == bookId && b.isVisible);
    if (targetIdx == -1) return;
    final visiblePos = visibleIndices.indexOf(targetIdx);
    final nextVisiblePos = visiblePos + delta;
    if (visiblePos == -1 ||
        nextVisiblePos < 0 ||
        nextVisiblePos >= visibleIndices.length) {
      return;
    }

    final swapIdx = visibleIndices[nextVisiblePos];
    final updated = List<IslamicShelfBook>.from(state);
    final item = updated.removeAt(targetIdx);
    updated.insert(swapIdx, item);
    for (int i = 0; i < updated.length; i++) {
      updated[i] = updated[i].copyWith(sortOrder: i);
    }
    state = updated;
    await _saveToPrefs();
  }

  Future<void> moveBookOrder(String bookId, int delta) async {
    final idx = state.indexWhere((b) => b.id == bookId);
    if (idx == -1) return;
    final newIdx = idx + delta;
    if (newIdx < 0 || newIdx >= state.length) return;

    final updated = List<IslamicShelfBook>.from(state);
    final item = updated.removeAt(idx);
    updated.insert(newIdx, item);
    for (int i = 0; i < updated.length; i++) {
      updated[i] = updated[i].copyWith(sortOrder: i);
    }
    state = updated;
    await _saveToPrefs();
  }

  Future<void> resetLayoutKeepProgress() async {
    final progressById = {
      for (final b in state) b.id: (b.currentPage, b.hasStartedReading),
    };
    state = IslamicBookshelfCatalog.defaultBooks().map((def) {
      final saved = progressById[def.id];
      if (saved != null) {
        return def.copyWith(
          currentPage: saved.$1.clamp(1, def.totalPages),
          hasStartedReading: saved.$2,
          isVisible: saved.$2,
        );
      }
      return def;
    }).toList();
    await _saveToPrefs();
  }
}

final islamicBookshelfProvider =
    StateNotifierProvider<IslamicBookshelfNotifier, List<IslamicShelfBook>>(
  (ref) => IslamicBookshelfNotifier(),
);
