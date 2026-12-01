import 'package:just_audio/just_audio.dart';

import '../../../core/services/audio_sync_service.dart';
import '../../../core/services/quran_page_repository.dart';
import '../domain/mukabele_tv_sync_helper.dart';

/// Tek bir kelime-senkron darbesinden (tick) çıkan güncelleme verisi.
class MukabeleWordTickResult {
  final int activeWord;
  final int wordDurationMs;
  final double effectiveMs;
  final bool becameClockReady;

  const MukabeleWordTickResult({
    required this.activeWord,
    required this.wordDurationMs,
    required this.effectiveMs,
    required this.becameClockReady,
  });
}

/// Mukabele ses oynatıcısı pozisyonu ile kelime vurgusu arasındaki saati yönetir.
class MukabeleWordSyncClock {
  final Stopwatch _verseStopwatch = Stopwatch();
  final Stopwatch _microInterpStopwatch = Stopwatch();

  double verseSeekAnchorMs = 0.0;
  double _lastSampledPlayerMs = -1.0;
  double _maxObservedVerseMs = 0.0;
  bool hasAudioClockStarted = false;

  void reset({
    int seekMs = 0,
    required bool isPlaying,
    required bool isBuffering,
    required ProcessingState processingState,
  }) {
    verseSeekAnchorMs = seekMs.toDouble();
    _lastSampledPlayerMs = -1.0;
    _maxObservedVerseMs = seekMs.toDouble();
    _verseStopwatch.reset();
    _microInterpStopwatch.reset();
    final isReady = processingState == ProcessingState.ready;
    hasAudioClockStarted = seekMs > 0 && isPlaying && !isBuffering && isReady;
    if (isPlaying && !isBuffering && isReady) {
      _verseStopwatch.start();
    }
  }

  void syncStopwatchWithPlayer({
    required bool isPlaying,
    required ProcessingState processingState,
  }) {
    if (isPlaying && processingState == ProcessingState.ready) {
      if (!_verseStopwatch.isRunning) {
        _verseStopwatch.start();
      }
    } else if (_verseStopwatch.isRunning) {
      _verseStopwatch.stop();
    }
  }

  void startStopwatch() {
    if (!_verseStopwatch.isRunning) {
      _verseStopwatch.start();
    }
  }

  void stopStopwatch() {
    if (_verseStopwatch.isRunning) {
      _verseStopwatch.stop();
    }
  }

  void stopAll() {
    _verseStopwatch.stop();
    _microInterpStopwatch.stop();
  }

  void markClockStarted() {
    hasAudioClockStarted = true;
  }

  void reanchorForSpeedChange({
    required double currentEffectiveMs,
    required bool isPlaying,
    required bool isBuffering,
  }) {
    verseSeekAnchorMs = currentEffectiveMs;
    _verseStopwatch.reset();
    if (isPlaying && !isBuffering) {
      _verseStopwatch.start();
    }
  }

  double currentEffectivePositionMs({
    required AudioPlayer player,
    required bool isAdvancingItem,
    required double playbackSpeed,
    required bool isTvMode,
    required int offsetMs,
  }) {
    if (isAdvancingItem ||
        player.processingState == ProcessingState.loading ||
        player.processingState == ProcessingState.idle) {
      return verseSeekAnchorMs;
    }

    final playerMs = player.position.inMilliseconds.toDouble();
    if ((playerMs - _lastSampledPlayerMs).abs() >= 1.0) {
      _lastSampledPlayerMs = playerMs;
      _microInterpStopwatch
        ..reset()
        ..start();
    }

    final isReadyPlaying =
        player.playing && player.processingState == ProcessingState.ready;

    final effectiveMs = MukabeleTvSyncHelper.computeSyncedPositionMs(
      playerMs: playerMs,
      microInterpMs: _microInterpStopwatch.elapsedMilliseconds.toDouble(),
      playbackSpeed: playbackSpeed,
      isPlayingReady: isReadyPlaying,
      isTvMode: isTvMode,
      offsetMs: offsetMs,
    );

    if (effectiveMs > _maxObservedVerseMs) {
      _maxObservedVerseMs = effectiveMs;
    }
    return effectiveMs;
  }

  MukabeleWordTickResult? evaluateTick({
    required AudioPlayer player,
    required QuranAyatModel verse,
    required int currentActiveWord,
    required double playbackSpeed,
    required bool isTvMode,
    required int offsetMs,
    required List<String> Function(String ayetText) parsePureWords,
  }) {
    final rawPlayerMs = player.position.inMilliseconds.toDouble();
    final trackDurMs = player.duration?.inMilliseconds;
    final startGateMs = offsetMs < 0 ? (-offsetMs * 0.75) : 0.0;
    final trackQuarterMs =
        (trackDurMs != null && trackDurMs > 0) ? trackDurMs * 0.25 : 260.0;

    final audioClockActuallyRunning = player.playing &&
        player.processingState == ProcessingState.ready &&
        rawPlayerMs > 0 &&
        (rawPlayerMs >= startGateMs || rawPlayerMs >= trackQuarterMs);

    if (!audioClockActuallyRunning && !hasAudioClockStarted) {
      return null;
    }

    final becameClockReady = !hasAudioClockStarted && audioClockActuallyRunning;
    if (becameClockReady) {
      hasAudioClockStarted = true;
    }

    final ms = currentEffectivePositionMs(
      player: player,
      isAdvancingItem: false,
      playbackSpeed: playbackSpeed,
      isTvMode: isTvMode,
      offsetMs: offsetMs,
    );
    final pureWords = parsePureWords(verse.ayetText);
    final activeWord = AudioSyncService.getActiveWordOrder(
      verse.sureId,
      verse.ayetId,
      ms,
      renderedWordCount: pureWords.length,
      ayahWords: pureWords,
    );

    if (activeWord == currentActiveWord && !becameClockReady) {
      return null;
    }

    final wordDur = AudioSyncService.getWordDurationMs(
      verse.sureId,
      verse.ayetId,
      activeWord,
      ayahWords: pureWords,
      trackDurationMs: trackDurMs,
    );

    return MukabeleWordTickResult(
      activeWord: activeWord,
      wordDurationMs: wordDur,
      effectiveMs: ms,
      becameClockReady: becameClockReady,
    );
  }
}
