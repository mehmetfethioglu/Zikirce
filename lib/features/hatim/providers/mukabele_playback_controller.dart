import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../../core/database/app_database.dart';
import '../../../core/providers/tv_mode_provider.dart';
import '../../../core/services/audio_sync_service.dart';
import '../../../core/services/cloud_sync_engine.dart';
import '../../../core/services/ios_now_playing_service.dart';
import '../../../core/services/screen_awake_service.dart';
import '../../kuran/providers/kuran_providers.dart';
import '../../settings/providers/settings_provider.dart';
import '../../tv/providers/tv_cast_provider.dart';
import '../data/mukabele_audio_source_repository.dart';
import '../domain/mukabele_playback_models.dart';
import '../domain/mukabele_tv_sync_helper.dart';
import 'mukabele_progress_service.dart';
import 'mukabele_queue_runner.dart';
import 'mukabele_word_sync_clock.dart';

/// Mukabele Hatim yaşam döngüsü, taşıma aksiyonları ve sayfa geçiş kontrolcüsü.
class MukabelePlaybackController extends ChangeNotifier {
  final WidgetRef ref;
  final Hatim? activeHatim;
  final int initialPage;
  final int? initialJuz;
  final MukabeleAudioSourceRepository _repo;
  final void Function(int page, {required bool animate}) onSyncPageController;
  final void Function(int page) onPageLoaded;
  final void Function(int juzNo) onJuzCompleted;
  final Future<void> Function() onHatimCompleted;
  final VoidCallback onScrollToActiveWord;
  final List<String> Function(String ayetText) parsePureWords;

  final AudioPlayer _player = AudioPlayer();
  final MukabeleWordSyncClock _clock = MukabeleWordSyncClock();

  late MukabelePlaybackSnapshot _state;
  late final MukabeleQueueRunner _queueRunner;
  KuranAudioNotifier? _audioNotifier;
  Timer? _wordSyncTimer;
  Timer? _pageTransitionTimer;
  StreamSubscription<Duration>? _posSub;
  StreamSubscription<PlayerState>? _stateSub;
  bool _isDisposed = false;

  MukabelePlaybackController({
    required this.ref,
    required this.activeHatim,
    required this.initialPage,
    required this.initialJuz,
    required this.onScrollToActiveWord,
    required void Function({required bool preferActiveWord}) onScrollToActiveVerse,
    required this.onSyncPageController,
    required this.onPageLoaded,
    required this.onJuzCompleted,
    required this.onHatimCompleted,
    required bool Function() isMushafView,
    required bool Function() isMealOnlyView,
    required this.parsePureWords,
    MukabeleAudioSourceRepository repository =
        const MukabeleAudioSourceRepository(),
  }) : _repo = repository {
    _state = MukabelePlaybackSnapshot(
      currentPage: MukabeleQueuePlanner.resolveInitialPage(
        initialPage: initialPage,
        initialJuz: initialJuz,
        activeHatimCompletedPages: activeHatim?.completedPages,
      ),
    );
    _queueRunner = MukabeleQueueRunner(
      ref: ref,
      player: _player,
      clock: _clock,
      repo: _repo,
      getState: () => _state,
      emitState: _emit,
      isDisposed: () => _isDisposed,
      getEffectiveTvOffsetMs: effectiveTvSyncOffsetMs,
      isMushafView: isMushafView,
      isMealOnlyView: isMealOnlyView,
      onScrollToActiveWord: onScrollToActiveWord,
      onScrollToActiveVerse: onScrollToActiveVerse,
      onPageCompleted: _handlePageCompleted,
      parsePureWords: parsePureWords,
    );
  }

  MukabelePlaybackSnapshot get state => _state;

  void _emit(MukabelePlaybackSnapshot next) {
    _state = next;
    if (!_isDisposed) notifyListeners();
  }

  Future<void> initialize() async {
    _audioNotifier = ref.read(kuranAudioNotifierProvider.notifier);
    await AudioSyncService.initialize();
    final savedOffset = await _repo.loadSavedTvSyncOffsetMs();
    if (_isDisposed) return;
    if (savedOffset != null) _emit(_state.copyWith(savedTvSyncOffsetMs: savedOffset));

    if (ref.read(settingsProvider).isKeepScreenAwakeEnabled || ref.read(isTvModeProvider)) {
      ScreenAwakeService.setKeepAwake(true);
    }
    unawaited(CloudSyncEngine.instance.pullAndMerge(ref, isBackground: true));

    if (initialPage <= 1 && initialJuz == null && activeHatim == null) {
      final syncedPage = ref.read(mukabeleSyncProvider).lastPage;
      if (syncedPage > 1 && syncedPage != _state.currentPage) {
        final target = syncedPage.clamp(1, 605);
        _emit(_state.copyWith(currentPage: target));
        onSyncPageController(target, animate: false);
      }
    }

    _posSub = _player
        .createPositionStream(steps: 1000, minPeriod: const Duration(milliseconds: 16), maxPeriod: const Duration(milliseconds: 24))
        .listen((_) => _queueRunner.tickWordSync());
    _wordSyncTimer?.cancel();
    _wordSyncTimer = Timer.periodic(const Duration(milliseconds: 20), (_) => _queueRunner.tickWordSync());
    _stateSub = _player.playerStateStream.listen(_queueRunner.handlePlayerStateChanged);

    await _loadPageData(_state.currentPage);
    if (_isDisposed) return;
    _emit(_state.copyWith(isLoading: false));
    if (_state.pageVerses.isNotEmpty) {
      await _queueRunner.buildAndPlayPageQueue(_state.currentVerseIndex, includeInitialBesmele: true);
    }
  }

  Future<void> _loadPageData(int page) async {
    final loaded = await _repo.loadPageData(page);
    if (_isDisposed) return;
    _emit(_state.copyWith(
      pageVerses: loaded.verses,
      pageMeals: loaded.meals,
      currentVerseIndex: 0,
      activeWordOrder: loaded.verses.isNotEmpty ? 1 : 0,
    ));
    if (loaded.verses.isNotEmpty) {
      final first = loaded.verses.first;
      MukabeleProgressService.syncExternalAudio(
        ref: ref, state: _state, player: _player, isPlaying: _state.isPlaying, isLoading: true,
        surahIdOverride: first.sureId, ayahIdOverride: first.ayetId, wordOrderOverride: 1, progressOverride: 0.0,
      );
    }
    unawaited(ref.read(mukabeleSyncProvider.notifier).saveProgress(page));
    onPageLoaded(page);
  }

  Future<void> _handlePageCompleted() async {
    if (_isDisposed) return;
    await IosNowPlayingService.beginTransitionTask();
    if (_isDisposed) return;
    final completedPage = _state.currentPage;
    await MukabeleProgressService.recordCompletedPage(
      ref: ref,
      completedPage: completedPage,
      activeHatimId: activeHatim?.id,
      isDisposed: () => _isDisposed,
    );
    if (_isDisposed) return;

    final isJuzEnd = completedPage % 20 == 0 || completedPage >= 605;
    final completedJuzNo = (completedPage / 20).ceil().clamp(1, 30);
    final isForeground = WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;

    if (isJuzEnd && completedPage < 605 && !_isDisposed && isForeground) onJuzCompleted(completedJuzNo);
    if (completedPage >= 605) {
      IosNowPlayingService.clearNowPlaying();
      _emit(_state.copyWith(isPlaying: false, isPageTransitioning: false));
      if (isForeground && !_isDisposed) await onHatimCompleted();
      return;
    }

    if (!isForeground) {
      await _advanceToNextPage(completedPage, animate: false);
      return;
    }
    _emit(_state.copyWith(
      isPageTransitioning: true,
      transitionBannerText: '✨ Sayfa $completedPage tamamlandı, sıradakine geçiliyor...',
    ));
    _pageTransitionTimer?.cancel();
    _pageTransitionTimer = Timer(const Duration(milliseconds: 2000), () {
      unawaited(_advanceToNextPage(completedPage, animate: true));
    });
  }

  Future<void> _advanceToNextPage(int completedPage, {required bool animate}) async {
    if (_isDisposed) return;
    final nextPage = completedPage + 1;
    _emit(_state.copyWith(isPageTransitioning: false, clearTransitionBanner: true, currentPage: nextPage));
    onSyncPageController(nextPage, animate: animate);
    await _loadPageData(nextPage);
    if (_isDisposed || _state.pageVerses.isEmpty) return;
    final first = _state.pageVerses.first;
    await _queueRunner.buildAndPlayPageQueue(0, includeInitialBesmele: first.ayetId == 1 && first.sureId != 1 && first.sureId != 9);
  }

  void handleRemoteCommand(String cmd) {
    if (_isDisposed) return;
    switch (cmd) {
      case 'play': if (!_state.isPlaying) togglePlayPause(); break;
      case 'pause': if (_state.isPlaying) togglePlayPause(); break;
      case 'togglePlayPause': togglePlayPause(); break;
      case 'next': nextAyah(); break;
      case 'previous': previousAyah(); break;
    }
  }

  int effectiveTvSyncOffsetMs() => MukabeleTvSyncHelper.resolveEffectiveOffsetMs(
    isTvMode: ref.read(isTvModeProvider), isHardwareTv: TvModeService.isHardwareTv,
    castState: ref.read(tvCastProvider), savedTvOffsetMs: _state.savedTvSyncOffsetMs,
  );

  Future<void> saveTvSyncOffsetMs(int? value) async {
    final clamped = await _repo.saveTvSyncOffsetMs(value);
    if (!_isDisposed) {
      _emit(_state.copyWith(savedTvSyncOffsetMs: clamped, clearSavedTvSyncOffset: clamped == null));
    }
  }

  Future<void> playVerse(int verseIndex, {int seekMs = 0}) async {
    if (_isDisposed) return;
    if (verseIndex < 0 || verseIndex >= _state.pageVerses.length) return;
    final targetQIdx = _queueRunner.playlistItems.indexWhere((m) => m.verseIndex == verseIndex && !m.isBesmele);
    if (targetQIdx != -1) {
      await _queueRunner.playQueueItem(targetQIdx, seekMs: seekMs);
    } else {
      await _queueRunner.buildAndPlayPageQueue(verseIndex, includeInitialBesmele: false, seekMs: seekMs);
    }
  }

  void onWordTapped(int verseIndex, int wordOrder) {
    if (_isDisposed) return;
    if (verseIndex < 0 || verseIndex >= _state.pageVerses.length) return;
    final verse = _state.pageVerses[verseIndex];
    final pureWords = parsePureWords(verse.ayetText);
    final ts = AudioSyncService.getWordTimestamp(verse.sureId, verse.ayetId, wordOrder, ayahWords: pureWords);
    final seekTarget = ts != null ? (ts.startTime - 25.0).clamp(0.0, 999999.0).toInt() : 0;

    if (!_state.isPlayingBesmele && verseIndex == _state.currentVerseIndex && _player.duration != null) {
      if (ts == null) return;
      final wordDur = AudioSyncService.getWordDurationMs(
        verse.sureId, verse.ayetId, wordOrder, ayahWords: pureWords, trackDurationMs: _player.duration?.inMilliseconds,
      );
      _clock.reset(seekMs: seekTarget, isPlaying: true, isBuffering: _state.isBuffering, processingState: _player.processingState);
      _clock.markClockStarted();
      _emit(_state.copyWith(activeWordOrder: wordOrder, activeWordDurationMs: wordDur, hasAudioClockStartedForVerse: true));
      _player.seek(Duration(milliseconds: seekTarget));
      if (!_state.isPlaying) _player.play();
      final durMs = _player.duration?.inMilliseconds ?? 1;
      MukabeleProgressService.syncExternalAudio(
        ref: ref, state: _state, player: _player, isPlaying: true, isLoading: false,
        wordOrderOverride: wordOrder, wordDurationOverride: wordDur, progressOverride: durMs > 0 ? (seekTarget / durMs).clamp(0.0, 1.0) : 0.0,
      );
      onScrollToActiveWord();
    } else {
      unawaited(playVerse(verseIndex, seekMs: seekTarget));
    }
  }

  void togglePlayPause() {
    if (_isDisposed) return;
    if (_state.isPageTransitioning) {
      _pageTransitionTimer?.cancel();
      _emit(_state.copyWith(isPageTransitioning: false, isPlaying: false));
      MukabeleProgressService.syncExternalAudio(ref: ref, state: _state, player: _player, isPlaying: false, isLoading: false, progressOverride: 0.0);
      return;
    }
    if (_state.isPlaying) {
      _clock.stopStopwatch();
      _player.pause();
      MukabeleProgressService.syncExternalAudio(ref: ref, state: _state, player: _player, isPlaying: false, isLoading: false, progressOverride: 0.0);
    } else if (_player.processingState == ProcessingState.completed || _player.processingState == ProcessingState.idle) {
      unawaited(_queueRunner.buildAndPlayPageQueue(_state.currentVerseIndex, includeInitialBesmele: false));
    } else {
      AudioSyncService.configureAudioSession();
      _clock.startStopwatch();
      _player.play();
      MukabeleProgressService.syncExternalAudio(ref: ref, state: _state, player: _player, isPlaying: _clock.hasAudioClockStarted, isLoading: false, progressOverride: 0.0);
    }
  }

  void cyclePlaybackSpeed() {
    if (_isDisposed) return;
    const speeds = [0.75, 1.0, 1.25, 1.5];
    final newSpeed = speeds[(speeds.indexOf(_state.playbackSpeed) + 1) % speeds.length];
    final effectiveMs = _clock.currentEffectivePositionMs(
      player: _player, isAdvancingItem: _queueRunner.isAdvancingWindowsItem,
      playbackSpeed: _state.playbackSpeed, isTvMode: ref.read(isTvModeProvider), offsetMs: effectiveTvSyncOffsetMs(),
    );
    _clock.reanchorForSpeedChange(currentEffectiveMs: effectiveMs, isPlaying: _state.isPlaying, isBuffering: _state.isBuffering);
    _emit(_state.copyWith(playbackSpeed: newSpeed));
    _player.setSpeed(newSpeed);
    final durMs = _player.duration?.inMilliseconds ?? 1;
    MukabeleProgressService.syncExternalAudio(
      ref: ref, state: _state, player: _player,
      isPlaying: (_state.isPlaying || _player.playing) && _clock.hasAudioClockStarted,
      isLoading: _state.isBuffering, playbackSpeedOverride: newSpeed,
      progressOverride: durMs > 0 ? (_clock.verseSeekAnchorMs / durMs).clamp(0.0, 1.0) : 0.0,
    );
    MukabeleProgressService.syncNowPlaying(state: _state, player: _player);
  }

  void previousAyah() {
    if (_state.isPlayingBesmele) { unawaited(playVerse(_state.currentVerseIndex)); return; }
    if (_state.currentVerseIndex > 0) {
      unawaited(playVerse(_state.currentVerseIndex - 1));
    } else if (_state.currentPage > 1) {
      unawaited(goToPage(_state.currentPage - 1));
    }
  }

  void nextAyah() {
    if (_state.isPlayingBesmele) { unawaited(playVerse(_state.currentVerseIndex)); return; }
    if (_state.currentVerseIndex < _state.pageVerses.length - 1) {
      unawaited(playVerse(_state.currentVerseIndex + 1));
    } else if (_state.currentPage < 605) {
      unawaited(goToPage(_state.currentPage + 1));
    }
  }

  Future<void> goToPage(int page) async {
    if (_isDisposed) return;
    _pageTransitionTimer?.cancel();
    final target = page.clamp(1, 605);
    _emit(_state.copyWith(currentPage: target, isPageTransitioning: false, clearTransitionBanner: true));
    onSyncPageController(target, animate: false);
    await _loadPageData(target);
    if (!_isDisposed && _state.pageVerses.isNotEmpty) {
      await _queueRunner.buildAndPlayPageQueue(0, includeInitialBesmele: false);
    }
  }

  void resetExternalAudioOnExit() {
    try {
      _audioNotifier?.reset();
    } catch (e) {
      debugPrint('[MukabelePlaybackController] reset audio warning: $e');
    }
  }

  @override
  void dispose() {
    _isDisposed = true;
    _queueRunner.cancelPending();
    IosNowPlayingService.setRemoteCommandCallback(null);
    IosNowPlayingService.clearNowPlaying();
    _pageTransitionTimer?.cancel();
    _wordSyncTimer?.cancel();
    _clock.stopAll();
    _posSub?.cancel();
    _stateSub?.cancel();
    _player.dispose();
    ScreenAwakeService.setKeepAwake(false);
    CloudSyncEngine.instance.triggerDebouncedSync(null, delay: const Duration(seconds: 1));
    resetExternalAudioOnExit();
    super.dispose();
  }
}
