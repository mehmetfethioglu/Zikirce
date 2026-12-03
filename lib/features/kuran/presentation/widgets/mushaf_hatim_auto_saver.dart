import 'dart:async';
import 'package:flutter/foundation.dart';

/// Serialized, monotonic auto-saver for active Hatim reading progress.
///
/// Ensures page turns, iOS app backgrounding (`inactive`/`paused`/`hidden`/`detached`),
/// and route disposal persist progress safely without racing or double-counting.
class MushafHatimAutoSaver {
  final String hatimId;
  final int hatimTotalPages;
  final Future<void> Function(String hatimId, int targetPage) onPersistProgress;
  final VoidCallback? onProgressPersisted;
  final Duration debounceDuration;

  int _lastPersistedCompletedPages;
  int _highestQueuedCompletedPages;
  bool _isCompleted = false;
  bool _hasSavedAnyProgressInSession = false;
  Timer? _debounceTimer;
  Future<void> _serialQueue = Future<void>.value();

  MushafHatimAutoSaver({
    required this.hatimId,
    required this.hatimTotalPages,
    required int initialCompletedPages,
    required this.onPersistProgress,
    this.onProgressPersisted,
    this.debounceDuration = const Duration(milliseconds: 400),
  })  : _lastPersistedCompletedPages = initialCompletedPages,
        _highestQueuedCompletedPages = initialCompletedPages;

  int get lastPersistedCompletedPages => _lastPersistedCompletedPages;
  bool get hasSavedProgressInSession => _hasSavedAnyProgressInSession;

  static int computeAutoSaveCompletedPages({
    required int currentPage,
    required int hatimTotalPages,
  }) {
    final total = hatimTotalPages > 0 ? hatimTotalPages : 604;
    final maxNonCompleting = (total - 1).clamp(0, 603);
    return (currentPage - 1).clamp(0, maxNonCompleting);
  }

  void markCompleted() {
    _isCompleted = true;
    _debounceTimer?.cancel();
    _debounceTimer = null;
  }

  void scheduleForPage(int currentPage) {
    if (_isCompleted) return;
    final target = computeAutoSaveCompletedPages(
      currentPage: currentPage,
      hatimTotalPages: hatimTotalPages,
    );
    if (target <= _highestQueuedCompletedPages) return;
    _highestQueuedCompletedPages = target;
    _debounceTimer?.cancel();
    _debounceTimer = Timer(debounceDuration, () {
      unawaited(_enqueuePersist(target));
    });
  }

  Future<void> flushImmediate(int currentPage) {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    if (_isCompleted) return _serialQueue;

    final target = computeAutoSaveCompletedPages(
      currentPage: currentPage,
      hatimTotalPages: hatimTotalPages,
    );
    final effectiveTarget =
        target > _highestQueuedCompletedPages ? target : _highestQueuedCompletedPages;
    if (effectiveTarget > _lastPersistedCompletedPages) {
      _highestQueuedCompletedPages = effectiveTarget;
      return _enqueuePersist(effectiveTarget);
    }
    return _serialQueue;
  }

  Future<void> _enqueuePersist(int targetPage) {
    _serialQueue = _serialQueue.then((_) async {
      if (_isCompleted || targetPage <= _lastPersistedCompletedPages) return;
      try {
        await onPersistProgress(hatimId, targetPage);
        _lastPersistedCompletedPages = targetPage;
        _hasSavedAnyProgressInSession = true;
        onProgressPersisted?.call();
      } catch (e) {
        debugPrint('[MushafHatimAutoSaver] persist error: $e');
      }
    });
    return _serialQueue;
  }

  void dispose() {
    _debounceTimer?.cancel();
    _debounceTimer = null;
  }
}
