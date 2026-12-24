import 'dart:math';
import 'dart:typed_data';

/// Segment action emitted by [SpeechSegmentVadBuffer].
enum VadSegmentActionKind { partial, finalSegment }

/// Audio segment ready for offline Whisper decoding (includes trailing zero pad).
class VadSegmentAction {
  final VadSegmentActionKind kind;
  final Float32List samples;

  const VadSegmentAction({
    required this.kind,
    required this.samples,
  });
}

/// Pure-Dart energy-based VAD and rolling segmenter for 16 kHz mono Whisper inference.
class SpeechSegmentVadBuffer {
  static const int sampleRate = 16000;

  final double speechRmsThreshold;
  final int minSegmentSamples;
  final int partialEmitIntervalSamples;
  final int silenceFlushSamples;
  final int maxSegmentSamples;
  final int trailingZeroPadSamples;

  final List<double> _buffer = <double>[];
  bool _hasSpeech = false;
  int _silenceSamples = 0;
  int _samplesSincePartial = 0;

  SpeechSegmentVadBuffer({
    this.speechRmsThreshold = 0.015,
    this.minSegmentSamples = 16000, // 1.0 s
    this.partialEmitIntervalSamples = 40000, // 2.5 s
    this.silenceFlushSamples = 11200, // 700 ms
    this.maxSegmentSamples = 320000, // 20 s (under Whisper 30 s cap)
    this.trailingZeroPadSamples = 8000, // 500 ms trailing zeros per Synthesium guide
  });

  bool get hasPendingSpeech => _hasSpeech && _buffer.isNotEmpty;
  int get bufferedSamples => _buffer.length;

  /// Computes normalized RMS energy (`0.0..1.0`) for a float32 PCM chunk.
  static double computeRms(Float32List samples) {
    if (samples.isEmpty) return 0.0;
    var sumSq = 0.0;
    for (var i = 0; i < samples.length; i++) {
      final s = samples[i];
      sumSq += s * s;
    }
    return sqrt(sumSq / samples.length).clamp(0.0, 1.0);
  }

  /// Appends a 16 kHz float32 PCM chunk and returns a partial/final segment when ready.
  VadSegmentAction? append(Float32List chunk) {
    if (chunk.isEmpty) return null;
    final rms = computeRms(chunk);
    final isSpeech = rms >= speechRmsThreshold;

    if (!_hasSpeech) {
      if (!isSpeech) return null;
      _hasSpeech = true;
      _silenceSamples = 0;
      _samplesSincePartial = 0;
    }

    for (var i = 0; i < chunk.length; i++) {
      _buffer.add(chunk[i]);
    }
    _samplesSincePartial += chunk.length;

    if (isSpeech) {
      _silenceSamples = 0;
    } else {
      _silenceSamples += chunk.length;
    }

    if (_buffer.length >= maxSegmentSamples) {
      final segment = _drainPadded();
      return VadSegmentAction(kind: VadSegmentActionKind.finalSegment, samples: segment);
    }

    if (_silenceSamples >= silenceFlushSamples) {
      if (_buffer.length >= minSegmentSamples) {
        final segment = _drainPadded();
        return VadSegmentAction(kind: VadSegmentActionKind.finalSegment, samples: segment);
      }
      reset();
      return null;
    }

    if (_buffer.length >= minSegmentSamples &&
        _samplesSincePartial >= partialEmitIntervalSamples) {
      _samplesSincePartial = 0;
      return VadSegmentAction(
        kind: VadSegmentActionKind.partial,
        samples: _snapshotPadded(),
      );
    }

    return null;
  }

  /// Flushes any remaining speech samples with 500 ms trailing zero padding.
  VadSegmentAction? flush() {
    if (!_hasSpeech || _buffer.isEmpty) {
      reset();
      return null;
    }
    final segment = _drainPadded();
    return VadSegmentAction(kind: VadSegmentActionKind.finalSegment, samples: segment);
  }

  void reset() {
    _buffer.clear();
    _hasSpeech = false;
    _silenceSamples = 0;
    _samplesSincePartial = 0;
  }

  Float32List _snapshotPadded() {
    final out = Float32List(_buffer.length + trailingZeroPadSamples);
    for (var i = 0; i < _buffer.length; i++) {
      out[i] = _buffer[i];
    }
    return out;
  }

  Float32List _drainPadded() {
    final out = _snapshotPadded();
    reset();
    return out;
  }
}
