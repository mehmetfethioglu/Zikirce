import 'dart:math';
import 'dart:typed_data';

/// Callback that converts a padded 8,680-sample 16 kHz chunk to flat `[80 * 55]` log-mel data.
typedef MuaalemProcessorRunner = Float32List Function(Float32List audio8680);

/// Callback that runs one streaming encoder step on flat `[80 * 57]` mel input
/// and returns flat `[13 * 44]` phoneme logits (managing internal caches).
typedef MuaalemEncoderStepRunner = Float32List Function(Float32List mel80x57);

/// Final decoded output produced when flushing a [MuaalemStreamingPipeline].
class MuaalemDecodedResult {
  final String phonemesText;
  final List<int> frameIds;
  final double durationSeconds;

  const MuaalemDecodedResult({
    required this.phonemesText,
    required this.frameIds,
    required this.durationSeconds,
  });
}

/// Pure-Dart implementation of obadx/muaalem-fastconformer-base-v1 PR #52 streaming math.
class MuaalemStreamingPipeline {
  static const int sampleRate = 16000;
  static const int hop = 160;
  static const int frontPad = 120;
  static const int processorChunk = 8560;
  static const int processorOverlap = 240;
  static const int processorSamples = 8680;
  static const int processorFrames = 55;
  static const int dropStart = 2;
  static const int dropEnd = 1;
  static const int firstFrames = 49;
  static const int chunkFrames = 52;
  static const int overlapFrames = 5;
  static const int modelFrames = 57;
  static const int warmupFrames = 8;
  static const int encoderFrames = 13;
  static const int melBins = 80;
  static const int vocabSize = 44;

  /// Verified 44-token QPS phoneme table from `obadx/muaalem-fastconformer-base-v1/vocab.json`.
  static const List<String> phonemeIdToToken = <String>[
    '', // 0: [PAD]
    '', // 1: [EOS]
    'ء', // 2
    'ب', // 3
    'ت', // 4
    'ث', // 5
    'ج', // 6
    'ح', // 7
    'خ', // 8
    'د', // 9
    'ذ', // 10
    'ر', // 11
    'ز', // 12
    'س', // 13
    'ش', // 14
    'ص', // 15
    'ض', // 16
    'ط', // 17
    'ظ', // 18
    'ع', // 19
    'غ', // 20
    'ف', // 21
    'ق', // 22
    'ك', // 23
    'ل', // 24
    'م', // 25
    'ن', // 26
    'ه', // 27
    'و', // 28
    'ي', // 29
    'ا', // 30
    'ۦ', // 31
    'ۥ', // 32
    'َ', // 33
    'ُ', // 34
    'ِ', // 35
    '۪', // 36
    'ـ', // 37
    'ٲ', // 38
    'ڇ', // 39
    'ں', // 40
    '۾', // 41
    'ۜ', // 42
    'ؙ', // 43
  ];

  final MuaalemProcessorRunner _runProcessor;
  final MuaalemEncoderStepRunner _runEncoderStep;
  final void Function()? _onResetCaches;

  Float32List _audio = Float32List(sampleRate * 30);
  int _audioLength = 0;
  int _processedChunks = 0;

  // Flat row-major [frame][melBins] buffer for low GC churn.
  int _melCap = 2048;
  late Float32List _melBuf = Float32List(_melCap * melBins);
  int _melCount = 0;

  final Float32List _procInput = Float32List(processorSamples);
  final Float32List _melInput = Float32List(melBins * modelFrames);

  int _nextModelStep = 0;
  final List<int> _frameIds = <int>[];
  int _prevCtcId = -1;
  final StringBuffer _decoded = StringBuffer();
  bool _finalized = false;

  MuaalemStreamingPipeline({
    required MuaalemProcessorRunner runProcessor,
    required MuaalemEncoderStepRunner runEncoderStep,
    void Function()? onResetCaches,
  })  : _runProcessor = runProcessor,
        _runEncoderStep = runEncoderStep,
        _onResetCaches = onResetCaches;

  String get currentPhonemes => _decoded.toString();
  int get processedChunks => _processedChunks;
  int get encoderSteps => _nextModelStep;
  int get melFrameCount => _melCount;

  /// Exact subsampling encoder frame count formula matching NeMo PR #52.
  static int preEncodeLength(int frames) => ((frames ~/ 2) + 1) ~/ 2 + 1;

  /// Decodes raw greedy CTC frame IDs (collapsing consecutive duplicates, dropping 0/1).
  static String decodeIds(List<int> ids) {
    final buf = StringBuffer();
    var prev = -1;
    for (final id in ids) {
      if (id != prev && id > 1 && id < phonemeIdToToken.length) {
        buf.write(phonemeIdToToken[id]);
      }
      prev = id;
    }
    return buf.toString();
  }

  /// Resets all rolling audio, mel, CTC, and external encoder cache state.
  void reset() {
    _audio = Float32List(sampleRate * 30);
    _audioLength = 0;
    _processedChunks = 0;
    _melCap = 2048;
    _melBuf = Float32List(_melCap * melBins);
    _melCount = 0;
    _procInput.fillRange(0, _procInput.length, 0.0);
    _melInput.fillRange(0, _melInput.length, 0.0);
    _nextModelStep = 0;
    _frameIds.clear();
    _prevCtcId = -1;
    _decoded.clear();
    _finalized = false;
    _onResetCaches?.call();
  }

  /// Appends normalized float32 16 kHz mono samples and runs all ready streaming chunks.
  String feed(Float32List samples) {
    if (_finalized || samples.isEmpty) return currentPhonemes;
    _appendAudio(samples);
    while (_canProcessChunk(isLast: false)) {
      _processNextChunk(isLast: false);
    }
    while (_canRunStep(isLast: false)) {
      _runNextStep();
    }
    return currentPhonemes;
  }

  /// Flushes trailing partial audio/mel chunks and trims encoder frames to `preEncodeLength`.
  MuaalemDecodedResult flush() {
    if (_finalized) {
      return _buildResult();
    }
    const stride = processorChunk - processorOverlap;
    final numIter = max(1, ((_audioLength - processorChunk) ~/ stride) + 2);
    while (_processedChunks < numIter) {
      _processNextChunk(isLast: true);
    }
    final totalFrames = ((_audioLength + frontPad) ~/ hop) + 1;
    if (_melCount > totalFrames) {
      _melCount = totalFrames;
    }
    while (_canRunStep(isLast: true)) {
      _runNextStep();
    }
    final valid = min(_frameIds.length, preEncodeLength(totalFrames));
    if (valid < _frameIds.length) {
      _frameIds.removeRange(valid, _frameIds.length);
    }
    _finalized = true;
    return _buildResult();
  }

  MuaalemDecodedResult _buildResult() {
    return MuaalemDecodedResult(
      phonemesText: decodeIds(_frameIds),
      frameIds: List<int>.unmodifiable(_frameIds),
      durationSeconds: _audioLength / sampleRate,
    );
  }

  void _appendAudio(Float32List samples) {
    final needed = _audioLength + samples.length;
    if (needed > _audio.length) {
      var cap = _audio.length;
      while (cap < needed) {
        cap *= 2;
      }
      final grown = Float32List(cap);
      grown.setRange(0, _audioLength, _audio);
      _audio = grown;
    }
    _audio.setRange(_audioLength, needed, samples);
    _audioLength = needed;
  }

  bool _canProcessChunk({required bool isLast}) {
    final start = _processedChunks * (processorChunk - processorOverlap);
    if (isLast) return start < _audioLength;
    return _audioLength > start + processorChunk;
  }

  void _ensureMelCapacity(int needFrames) {
    if (needFrames <= _melCap) return;
    var cap = _melCap;
    while (cap < needFrames) {
      cap *= 2;
    }
    final grown = Float32List(cap * melBins);
    grown.setRange(0, _melCount * melBins, _melBuf);
    _melBuf = grown;
    _melCap = cap;
  }

  void _processNextChunk({required bool isLast}) {
    final chunkIndex = _processedChunks;
    final start = chunkIndex * (processorChunk - processorOverlap);
    final available = min(processorChunk, max(0, _audioLength - start));

    _procInput.fillRange(0, frontPad, 0.0);
    if (available > 0) {
      _procInput.setRange(frontPad, frontPad + available, _audio, start);
    }
    if (available < processorChunk) {
      _procInput.fillRange(frontPad + available, processorSamples, 0.0);
    }

    final melData = _runProcessor(_procInput);
    final isFirst = chunkIndex == 0;
    final isFinal = isLast && start + processorChunk >= _audioLength;
    final keepStart = isFirst ? 0 : dropStart;
    final keepEnd = isFirst
        ? processorFrames - dropEnd
        : (isFinal ? processorFrames : processorFrames - dropEnd);

    final addFrames = max(0, keepEnd - keepStart);
    _ensureMelCapacity(_melCount + addFrames);
    for (var t = keepStart; t < keepEnd; t++) {
      final dstBase = _melCount * melBins;
      for (var b = 0; b < melBins; b++) {
        _melBuf[dstBase + b] = melData[b * processorFrames + t];
      }
      _melCount++;
    }
    _processedChunks++;
  }

  int _stepOffset(int step) {
    if (step == 0) return 0;
    return firstFrames - overlapFrames + chunkFrames * (step - 1);
  }

  bool _canRunStep({required bool isLast}) {
    final offset = _stepOffset(_nextModelStep);
    if (isLast) return offset < _melCount;
    final needed = _nextModelStep == 0 ? firstFrames : modelFrames;
    return offset + needed <= _melCount;
  }

  void _runNextStep() {
    final step = _nextModelStep;
    final offset = _stepOffset(step);
    final warmup = step == 0 ? warmupFrames : 0;

    _melInput.fillRange(0, _melInput.length, 0.0);
    for (var t = warmup; t < modelFrames; t++) {
      final frameIndex = offset + (t - warmup);
      if (frameIndex >= _melCount) break;
      final srcBase = frameIndex * melBins;
      for (var b = 0; b < melBins; b++) {
        _melInput[b * modelFrames + t] = _melBuf[srcBase + b];
      }
    }

    final logits = _runEncoderStep(_melInput);
    for (var t = 0; t < encoderFrames; t++) {
      final base = t * vocabSize;
      var best = 0;
      var bestVal = logits[base];
      for (var v = 1; v < vocabSize; v++) {
        final val = logits[base + v];
        if (val > bestVal) {
          bestVal = val;
          best = v;
        }
      }
      _frameIds.add(best);
      if (best != _prevCtcId && best > 1 && best < phonemeIdToToken.length) {
        _decoded.write(phonemeIdToToken[best]);
      }
      _prevCtcId = best;
    }
    _nextModelStep++;
  }
}
