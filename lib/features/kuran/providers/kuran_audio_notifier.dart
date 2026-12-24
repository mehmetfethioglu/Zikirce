import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';
import '../../../../core/services/audio_sync_service.dart';
import '../../../../core/services/ios_now_playing_service.dart';
import '../../../../core/services/quran_page_repository.dart';
import 'kuran_audio_playback_helper.dart';
import 'kuran_audio_state.dart';

class KuranAudioNotifier extends StateNotifier<KuranAudioState> {
  final AudioPlayer _player = AudioPlayer();
  StreamSubscription? _posSub;
  StreamSubscription? _stateSub;
  StreamSubscription<int?>? _indexSub;

  List<QueueVerseItem> _queueVerses = [];
  int _lastIndex = -1;
  bool _isAdvancingItem = false;
  int? _activePageId;
  int _queueGen = 0;
  final Stopwatch _verseStopwatch = Stopwatch();
  final Stopwatch _microInterpStopwatch = Stopwatch();
  double _verseSeekAnchorMs = 0.0;
  double _lastSampledPlayerMs = -1.0;
  double _maxObservedVerseMs = 0.0;
  Timer? _wordSyncTimer;

  KuranAudioNotifier() : super(KuranAudioState()) {
    _initAudioListeners();
  }

  void _resetVerseClock({int seekMs = 0, bool isPlaying = true}) {
    _verseSeekAnchorMs = seekMs.toDouble();
    _lastSampledPlayerMs = -1.0;
    _maxObservedVerseMs = seekMs.toDouble();
    _verseStopwatch.reset();
    _microInterpStopwatch.reset();
    if (isPlaying && !state.isLoading && _player.processingState == ProcessingState.ready) {
      _verseStopwatch.start();
    }
  }

  double _currentEffectivePositionMs() {
    if (_isAdvancingItem ||
        _player.processingState == ProcessingState.loading ||
        _player.processingState == ProcessingState.idle) {
      return _verseSeekAnchorMs;
    }

    final playerMs = _player.position.inMilliseconds.toDouble();
    if ((playerMs - _lastSampledPlayerMs).abs() >= 1.0) {
      _lastSampledPlayerMs = playerMs;
      _microInterpStopwatch
        ..reset()
        ..start();
    }

    double effectiveMs = playerMs;
    if (_player.playing && _player.processingState == ProcessingState.ready && playerMs > 0) {
      effectiveMs = playerMs +
          (_microInterpStopwatch.elapsedMilliseconds * state.playbackSpeed).clamp(0.0, 45.0);
    }
    if (effectiveMs > _maxObservedVerseMs) _maxObservedVerseMs = effectiveMs;
    return effectiveMs.clamp(0.0, 600000.0);
  }

  void _tickWordSync() {
    if (_isAdvancingItem || !state.isBarVisible || (!_player.playing && !state.isPlaying)) {
      return;
    }
    final ms = _currentEffectivePositionMs();
    final currentWords = (_lastIndex >= 0 && _lastIndex < _queueVerses.length)
        ? _queueVerses[_lastIndex].words
        : null;
    final activeWord = AudioSyncService.getActiveWordOrder(
      state.currentSurahId,
      state.currentAyahId,
      ms,
      renderedWordCount: (currentWords != null && currentWords.isNotEmpty) ? currentWords.length : null,
      ayahWords: currentWords,
    );

    final total = _player.duration?.inMilliseconds ?? 1;
    final prog = total > 0 ? (ms / total).clamp(0.0, 1.0) : 0.0;
    if (activeWord != state.currentWordOrder || (prog - state.playbackProgress).abs() > 0.01) {
      final wordDur = activeWord != state.currentWordOrder
          ? AudioSyncService.getWordDurationMs(
              state.currentSurahId,
              state.currentAyahId,
              activeWord,
              ayahWords: currentWords,
              trackDurationMs: _player.duration?.inMilliseconds,
            )
          : state.activeWordDurationMs;
      state = state.copyWith(
        currentWordOrder: activeWord,
        activeWordDurationMs: wordDur,
        playbackProgress: prog,
      );
    }
  }

  void _initAudioListeners() {
    _posSub = _player
        .createPositionStream(
          steps: 1000,
          minPeriod: const Duration(milliseconds: 20),
          maxPeriod: const Duration(milliseconds: 30),
        )
        .listen((_) => _tickWordSync());

    _wordSyncTimer?.cancel();
    _wordSyncTimer = Timer.periodic(const Duration(milliseconds: 25), (_) => _tickWordSync());
    _stateSub = _player.playerStateStream.listen(_handlePlayerStateChanged);
  }

  void _handlePlayerStateChanged(PlayerState pState) {
    final isBuffering = pState.processingState == ProcessingState.loading ||
        pState.processingState == ProcessingState.buffering;
    final isReady = pState.processingState == ProcessingState.ready;
    if (pState.playing && isReady) {
      if (!_verseStopwatch.isRunning) _verseStopwatch.start();
    } else if (_verseStopwatch.isRunning) {
      _verseStopwatch.stop();
    }

    if (pState.processingState == ProcessingState.completed && !_isAdvancingItem) {
      _isAdvancingItem = true;
      if (_lastIndex >= 0 && _lastIndex + 1 < _queueVerses.length) {
        unawaited(_playSingleQueueItem(_lastIndex + 1));
      } else if (_activePageId != null && _activePageId! < 605) {
        unawaited(_advanceToNextPage(_activePageId! + 1));
      } else {
        _isAdvancingItem = false;
        state = state.copyWith(isPlaying: false, currentWordOrder: 0);
        IosNowPlayingService.clearNowPlaying();
      }
    } else if (pState.processingState != ProcessingState.completed) {
      final wasPlaying = state.isPlaying;
      state = state.copyWith(isPlaying: pState.playing, isLoading: isBuffering);
      if (wasPlaying != pState.playing && state.isBarVisible) {
        KuranAudioPlaybackHelper.syncNowPlaying(state, _player.duration, _player.position);
      }
    }
  }

  Future<void> _advanceToNextPage(int nextPageId) async {
    final myGen = ++_queueGen;
    try {
      await IosNowPlayingService.beginTransitionTask();
      var targetPage = nextPageId;
      while (targetPage <= 605) {
        final pageData = await QuranPageRepository.getPage(targetPage);
        if (myGen != _queueGen) return;
        if (pageData.quranAyats.isNotEmpty) {
          final first = pageData.quranAyats.first;
          await playVerse(
            first.sureId,
            first.ayetId,
            pageId: targetPage,
            preserveAutoFollow: true,
          );
          return;
        }
        targetPage++;
      }
      _isAdvancingItem = false;
      state = state.copyWith(isPlaying: false, currentWordOrder: 0);
      IosNowPlayingService.clearNowPlaying();
    } catch (e) {
      debugPrint('[kuran_audio_notifier.dart] _advanceToNextPage error: $e');
      _isAdvancingItem = false;
      state = state.copyWith(isPlaying: false, isLoading: false, currentWordOrder: 0);
    }
  }

  Future<void> _playSingleQueueItem(int idx, {bool useFallbackCdn = false}) async {
    if (idx < 0 || idx >= _queueVerses.length) {
      _isAdvancingItem = false;
      return;
    }

    final myGen = ++_queueGen;
    _isAdvancingItem = true;
    _lastIndex = idx;
    final item = _queueVerses[idx];
    _resetVerseClock(seekMs: 0, isPlaying: false);

    final initialWordDur = AudioSyncService.getWordDurationMs(
      item.surahId,
      item.ayahId,
      1,
      ayahWords: item.words.isNotEmpty ? item.words : null,
    );
    state = state.copyWith(
      currentSurahId: item.surahId,
      currentAyahId: item.ayahId,
      currentPageId: item.pageId,
      currentWordOrder: 1,
      activeWordDurationMs: initialWordDur,
      playbackProgress: 0.0,
      isBarVisible: true,
    );

    try {
      final source = await KuranAudioPlaybackHelper.resolveAudioSource(item);
      if (myGen != _queueGen) return;

      if (_player.playing) await _player.pause();
      await _player.setLoopMode(LoopMode.off);
      await _player.setAudioSource(source, initialPosition: Duration.zero);
      if (myGen != _queueGen) return;

      _resetVerseClock(seekMs: 0, isPlaying: true);
      _isAdvancingItem = false;
      unawaited(_player.play());
      KuranAudioPlaybackHelper.syncNowPlaying(state, _player.duration, _player.position);
      KuranAudioPlaybackHelper.prefetchUpcoming(_queueVerses, idx);
      if (idx >= _queueVerses.length - 1) {
        KuranAudioPlaybackHelper.prefetchNextPageFirstVerse(item.pageId);
      }
    } catch (e) {
      debugPrint('[kuran_audio_notifier.dart] _playSingleQueueItem error: $e');
      _isAdvancingItem = false;
      if (!useFallbackCdn && myGen == _queueGen) {
        await _playSingleQueueItem(idx, useFallbackCdn: true);
        return;
      }
      state = state.copyWith(isPlaying: false, isLoading: false);
    }
  }

  Future<void> playVerse(
    int surahId,
    int ayahId, {
    int? pageId,
    bool useFallbackCdn = false,
    bool preserveAutoFollow = false,
  }) async {
    _activePageId = pageId;
    state = state.copyWith(
      currentSurahId: surahId,
      currentAyahId: ayahId,
      currentPageId: pageId,
      isAutoFollowEnabled: preserveAutoFollow ? state.isAutoFollowEnabled : true,
      isLoading: true,
      currentWordOrder: 0,
      isBarVisible: true,
    );
    _bindRemoteCommands();

    final myGen = ++_queueGen;
    await AudioSyncService.configureAudioSession();
    await IosNowPlayingService.beginTransitionTask();

    try {
      final (queueItems, initialIdx) = await KuranAudioPlaybackHelper.buildPageQueue(
        surahId: surahId,
        ayahId: ayahId,
        pageId: pageId,
      );
      if (myGen != _queueGen) return;
      _queueVerses = queueItems;
      await _playSingleQueueItem(initialIdx, useFallbackCdn: useFallbackCdn);
    } catch (e) {
      debugPrint('[kuran_audio_notifier.dart] playVerse error: $e');
      _isAdvancingItem = false;
      state = state.copyWith(isPlaying: false, isLoading: false);
    }
  }

  void setAutoFollowEnabled(bool enabled) {
    if (state.isAutoFollowEnabled == enabled) return;
    state = state.copyWith(isAutoFollowEnabled: enabled);
  }

  Future<void> skipToNextVerse() async {
    if (_lastIndex >= 0 && _lastIndex + 1 < _queueVerses.length) {
      setAutoFollowEnabled(true);
      await _playSingleQueueItem(_lastIndex + 1);
      return;
    }
    if (_activePageId != null && _activePageId! < 605) {
      try {
        final nextPage = _activePageId! + 1;
        final pageData = await QuranPageRepository.getPage(nextPage);
        if (pageData.quranAyats.isNotEmpty) {
          final first = pageData.quranAyats.first;
          await playVerse(first.sureId, first.ayetId, pageId: nextPage);
        }
      } catch (e) {
        debugPrint('[kuran_audio_notifier.dart] skipToNextVerse error: $e');
      }
    }
  }

  Future<void> skipToPreviousVerse() async {
    if (_lastIndex > 0 && _lastIndex - 1 < _queueVerses.length) {
      setAutoFollowEnabled(true);
      await _playSingleQueueItem(_lastIndex - 1);
      return;
    }
    if (_activePageId != null && _activePageId! > 1) {
      try {
        final prevPage = _activePageId! - 1;
        final pageData = await QuranPageRepository.getPage(prevPage);
        if (pageData.quranAyats.isNotEmpty) {
          final last = pageData.quranAyats.last;
          await playVerse(last.sureId, last.ayetId, pageId: prevPage);
        }
      } catch (e) {
        debugPrint('[kuran_audio_notifier.dart] skipToPreviousVerse error: $e');
      }
    }
  }

  void _bindRemoteCommands() {
    IosNowPlayingService.setRemoteCommandCallback((cmd) {
      if (cmd == 'play' && !_player.playing) {
        togglePlayPause();
      } else if (cmd == 'pause' && _player.playing) {
        togglePlayPause();
      } else if (cmd == 'togglePlayPause') {
        togglePlayPause();
      } else if (cmd == 'next') {
        unawaited(skipToNextVerse());
      } else if (cmd == 'previous') {
        unawaited(skipToPreviousVerse());
      }
    });
  }

  Future<void> togglePlayPause() async {
    if (_player.playing) {
      await _player.pause();
    } else {
      await AudioSyncService.configureAudioSession();
      await _player.play();
    }
  }

  void syncExternalState(KuranAudioState newState) {
    state = newState.copyWith(isBarVisible: false);
  }

  Future<void> stop() async {
    ++_queueGen;
    _isAdvancingItem = false;
    _activePageId = null;
    try {
      await _player.pause();
      await _player.seek(Duration.zero);
    } catch (e) {
      debugPrint('[kuran_audio_notifier.dart] suppressed error: $e');
    }
    if (!mounted) return;
    if (state.isBarVisible) IosNowPlayingService.clearNowPlaying();
    state = state.copyWith(
      isPlaying: false,
      isLoading: false,
      clearCurrentPageId: true,
      currentWordOrder: 0,
      playbackProgress: 0.0,
      isBarVisible: false,
      isAutoFollowEnabled: true,
    );
  }

  void reset() {
    ++_queueGen;
    _isAdvancingItem = false;
    _activePageId = null;
    try {
      _player.pause();
      _player.seek(Duration.zero);
    } catch (e) {
      debugPrint('[kuran_audio_notifier.dart] suppressed error: $e');
    }
    state = KuranAudioState();
  }

  @override
  void dispose() {
    _wordSyncTimer?.cancel();
    _verseStopwatch.stop();
    _microInterpStopwatch.stop();
    _indexSub?.cancel();
    _posSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    super.dispose();
  }
}

final kuranAudioNotifierProvider =
    StateNotifierProvider<KuranAudioNotifier, KuranAudioState>(
  (ref) => KuranAudioNotifier(),
);
