import 'package:just_audio/just_audio.dart';

/// High-frequency interpolation clock for smooth word-by-word Quran highlighting.
class KelimeTakipliSyncClock {
  final Stopwatch verseStopwatch = Stopwatch();
  final Stopwatch microInterpStopwatch = Stopwatch();
  double verseSeekAnchorMs = 0.0;
  double lastSampledPlayerMs = -1.0;
  double maxObservedVerseMs = 0.0;

  void reset({int seekMs = 0, bool isPlaying = true, required AudioPlayer player, required bool isBuffering}) {
    verseSeekAnchorMs = seekMs.toDouble();
    lastSampledPlayerMs = -1.0;
    maxObservedVerseMs = seekMs.toDouble();
    verseStopwatch.reset();
    microInterpStopwatch.reset();
    if (isPlaying && !isBuffering && player.processingState == ProcessingState.ready) {
      verseStopwatch.start();
    }
  }

  double effectivePositionMs({
    required AudioPlayer player,
    required bool isAdvancing,
    required double playbackSpeed,
  }) {
    if (isAdvancing ||
        player.processingState == ProcessingState.loading ||
        player.processingState == ProcessingState.idle) {
      return verseSeekAnchorMs;
    }
    final playerMs = player.position.inMilliseconds.toDouble();
    if ((playerMs - lastSampledPlayerMs).abs() >= 1.0) {
      lastSampledPlayerMs = playerMs;
      microInterpStopwatch
        ..reset()
        ..start();
    }
    double effectiveMs = playerMs;
    if (player.playing && player.processingState == ProcessingState.ready && playerMs > 0) {
      effectiveMs = playerMs + (microInterpStopwatch.elapsedMilliseconds * playbackSpeed).clamp(0.0, 45.0);
    }
    if (effectiveMs > maxObservedVerseMs) maxObservedVerseMs = effectiveMs;
    return effectiveMs.clamp(0.0, 600000.0);
  }

  void stopAll() {
    verseStopwatch.stop();
    microInterpStopwatch.stop();
  }
}
