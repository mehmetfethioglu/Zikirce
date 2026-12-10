import 'dart:async';
import '../data/tilavet_secdesi_data.dart';
import '../data/tilavet_secdesi_pending_repository.dart';

/// Tekil okuma/dinleme oturumunda karşılaşılan tilâvet secdesi sayfalarını izler.
///
/// Borç provider'ına ASLA doğrudan yazmaz; yalnızca onay popup'ı için birikim yapar
/// ve uygulama arkaplana/kapanmaya giderse bekleyen kaydı kalıcı depoya yazar.
class TilavetSecdesiSessionTracker {
  final TilavetSecdesiPendingRepository repository;
  final String sessionId;
  final String source;
  final Duration dwellDuration;

  final Set<int> _encounteredPages = <int>{};
  final Set<int> _resolvedOnStartupPages = <int>{};
  final Map<int, Timer> _dwellTimers = <int, Timer>{};
  Set<int> _currentlyVisiblePages = <int>{};
  bool _isDisposed = false;

  TilavetSecdesiSessionTracker({
    required this.repository,
    required this.sessionId,
    required this.source,
    this.dwellDuration = const Duration(milliseconds: 1200),
  });

  Set<int> get encounteredPages => Set<int>.unmodifiable(_encounteredPages);
  bool get hasEncountered => _encounteredPages.isNotEmpty;

  /// Önceki oturumdan yarım kalan secde âyetlerini yükler.
  Future<List<TilavetSecdeItem>> loadPreviousSessionPending() async {
    final record = await repository.loadPending(sessionId);
    if (record == null || record.isEmpty) return const <TilavetSecdeItem>[];
    return record.items;
  }

  /// Önceki oturum sorusu kullanıcıya sorulduktan sonra başlangıç sayfalarını işaretler.
  Future<void> markPreviousSessionResolved(
    Iterable<int> resolvedPages, {
    Iterable<int>? currentVisiblePages,
  }) async {
    final visibleSet = currentVisiblePages?.toSet() ?? _currentlyVisiblePages;
    for (final p in resolvedPages) {
      if (TilavetSecdesiData.isSecdePage(p) && visibleSet.contains(p)) {
        _resolvedOnStartupPages.add(p);
      }
    }
    await persistNow();
  }

  /// Görünür sayfalar değiştiğinde hızlı geçişleri filtreleyip secde sayfalarını izler.
  void onVisiblePagesChanged(Iterable<int> visiblePages) {
    if (_isDisposed) return;
    final nextVisible = visiblePages.toSet();

    // Ekrandan ayrılan sayfaların dwell zamanlayıcılarını iptal et ve startup kilidini aç.
    for (final prevPage in _currentlyVisiblePages) {
      if (!nextVisible.contains(prevPage)) {
        _dwellTimers.remove(prevPage)?.cancel();
        _resolvedOnStartupPages.remove(prevPage);
      }
    }
    _currentlyVisiblePages = nextVisible;

    for (final page in nextVisible) {
      if (!TilavetSecdesiData.isSecdePage(page)) continue;
      if (_encounteredPages.contains(page)) continue;
      if (_resolvedOnStartupPages.contains(page)) continue;
      if (_dwellTimers.containsKey(page)) continue;

      if (dwellDuration == Duration.zero) {
        _confirmEncounteredPage(page);
      } else {
        _dwellTimers[page] = Timer(dwellDuration, () {
          _dwellTimers.remove(page);
          if (_currentlyVisiblePages.contains(page)) {
            _confirmEncounteredPage(page);
          }
        });
      }
    }
  }

  /// Dinleme modunda secde âyeti okunduğunda gecikmesiz olarak secdeyi kaydeder.
  void onAudioVerseReached({
    required int surahId,
    required int ayahId,
  }) {
    if (_isDisposed) return;
    final secde = TilavetSecdesiData.getSecdeForVerse(surahId, ayahId);
    if (secde == null) return;
    _dwellTimers.remove(secde.page)?.cancel();
    _resolvedOnStartupPages.remove(secde.page);
    _confirmEncounteredPage(secde.page);
  }

  void _confirmEncounteredPage(int page) {
    if (_isDisposed || !TilavetSecdesiData.isSecdePage(page)) return;
    final added = _encounteredPages.add(page);
    if (added) {
      unawaited(persistNow());
    }
  }

  Future<void> persistNow() async {
    if (_encounteredPages.isEmpty) {
      await repository.clearPending(sessionId);
      return;
    }
    await repository.savePending(
      sessionId: sessionId,
      pages: _encounteredPages,
      source: source,
    );
  }

  Future<void> clearSessionAndPersisted() async {
    for (final timer in _dwellTimers.values) {
      timer.cancel();
    }
    _dwellTimers.clear();
    _encounteredPages.clear();
    await repository.clearPending(sessionId);
  }

  List<TilavetSecdeItem> getEncounteredItems() {
    final sortedPages = _encounteredPages.toList()..sort();
    return sortedPages
        .map(TilavetSecdesiData.getSecdeForPage)
        .whereType<TilavetSecdeItem>()
        .toList(growable: false);
  }

  void dispose() {
    _isDisposed = true;
    for (final timer in _dwellTimers.values) {
      timer.cancel();
    }
    _dwellTimers.clear();
  }
}
