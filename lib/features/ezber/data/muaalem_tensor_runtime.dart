import 'dart:typed_data';

import 'package:tflite_flutter/tflite_flutter.dart';

import '../domain/muaalem_streaming_pipeline.dart';

/// Manages flat byte tensor buffers for zero-nested-list cache handoff across streaming steps.
class MuaalemTensorRuntime {
  final Interpreter processor;
  final Interpreter encoder;
  late final List<Tensor> _encInputs = encoder.getInputTensors();
  late final List<Tensor> _encOutputs = encoder.getOutputTensors();
  late final List<Uint8List> _cacheBuffers;
  late final int _phonemeOutputIndex;
  late final int _cacheOutputStartIndex;

  final Int32List _procLen = Int32List.fromList(
    <int>[MuaalemStreamingPipeline.processorSamples],
  );
  final Float32List _procMelOut = Float32List(
    MuaalemStreamingPipeline.melBins * MuaalemStreamingPipeline.processorFrames,
  );
  final Float32List _phonemeLogits = Float32List(
    MuaalemStreamingPipeline.encoderFrames * MuaalemStreamingPipeline.vocabSize,
  );

  MuaalemTensorRuntime({required this.processor, required this.encoder}) {
    final cacheCount = _encInputs.length - 1;
    _cacheBuffers = List<Uint8List>.generate(
      cacheCount,
      (i) => Uint8List(_encInputs[i + 1].numBytes()),
    );
    // Pruned 1-head export: [phonemes, encoded_len, ...caches]
    // Original 11-head export: [11 heads..., encoded_len, ...caches]
    final isPruned = _encOutputs.length == cacheCount + 2;
    _phonemeOutputIndex = isPruned ? 0 : 4;
    _cacheOutputStartIndex = isPruned ? 2 : 12;
  }

  void resetCaches() {
    for (final buf in _cacheBuffers) {
      buf.fillRange(0, buf.length, 0);
    }
  }

  Float32List runProcessor(Float32List audio8680) {
    final procIns = processor.getInputTensors();
    procIns[0].data = audio8680.buffer.asUint8List(
      audio8680.offsetInBytes,
      audio8680.lengthInBytes,
    );
    procIns[1].data = _procLen.buffer.asUint8List();
    processor.invoke();
    final melBytes = processor.getOutputTensor(0).data;
    _procMelOut.buffer.asUint8List().setRange(0, _procMelOut.lengthInBytes, melBytes);
    return _procMelOut;
  }

  Float32List runEncoderStep(Float32List mel80x57) {
    _encInputs[0].data = mel80x57.buffer.asUint8List(
      mel80x57.offsetInBytes,
      mel80x57.lengthInBytes,
    );
    for (var i = 0; i < _cacheBuffers.length; i++) {
      _encInputs[i + 1].data = _cacheBuffers[i];
    }
    encoder.invoke();

    final logitBytes = _encOutputs[_phonemeOutputIndex].data;
    _phonemeLogits.buffer
        .asUint8List()
        .setRange(0, _phonemeLogits.lengthInBytes, logitBytes);

    for (var i = 0; i < _cacheBuffers.length; i++) {
      final nextCache = _encOutputs[_cacheOutputStartIndex + i].data;
      _cacheBuffers[i].setRange(0, _cacheBuffers[i].length, nextCache);
    }
    return _phonemeLogits;
  }
}
