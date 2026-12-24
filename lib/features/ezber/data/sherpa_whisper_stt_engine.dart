import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:sherpa_onnx/sherpa_onnx.dart' as sherpa;

import '../domain/hifz_local_model_catalog.dart';
import '../domain/speech_segment_vad_buffer.dart';
import 'hifz_arabic_stt_service.dart';
import 'pcm_audio_stream_capture.dart';

/// On-device offline Arabic Quran ASR engine powered by `sherpa_onnx` Whisper INT8 models.
/// All ONNX inference runs inside a dedicated background [Isolate].
class SherpaWhisperSttEngine implements ArabicSttEngine, HifzRichRecitationEngine {
  final HifzLocalModelPackId packId;
  final String encoderPath;
  final String decoderPath;
  final String tokensPath;

  final StreamController<ArabicSttEvent> _controller =
      StreamController<ArabicSttEvent>.broadcast();
  final PcmAudioStreamCapture _capture = PcmAudioStreamCapture();
  final SpeechSegmentVadBuffer _vad = SpeechSegmentVadBuffer();

  Isolate? _isolate;
  ReceivePort? _receivePort;
  SendPort? _workerPort;
  Completer<bool>? _readyCompleter;
  Completer<void>? _pendingFinalCompleter;
  bool _isListening = false;
  bool _isDisposed = false;
  bool _partialBusy = false;

  SherpaWhisperSttEngine({
    required this.packId,
    required this.encoderPath,
    required this.decoderPath,
    required this.tokensPath,
  });

  @override
  Stream<ArabicSttEvent> get events => _controller.stream;

  @override
  bool get emitsPhonemes => false;

  @override
  bool get isOfflineLocal => true;

  @override
  String get engineLabel => HifzLocalModelCatalog.byId(packId).shortLabel;

  @override
  Future<String?> exportLastUserAudioWav() => _capture.writeSessionWavToTemp();

  @override
  Future<bool> isAvailable() async {
    if (_isDisposed) return false;
    return File(encoderPath).existsSync() &&
        File(decoderPath).existsSync() &&
        File(tokensPath).existsSync();
  }

  Future<bool> _ensureWorker() async {
    if (_workerPort != null) return true;
    if (_readyCompleter != null) return _readyCompleter!.future;
    if (!await isAvailable()) return false;

    final completer = Completer<bool>();
    _readyCompleter = completer;
    final receivePort = ReceivePort();
    _receivePort = receivePort;

    receivePort.listen((dynamic message) {
      if (_isDisposed || message is! Map) return;
      final kind = message['kind']?.toString();
      switch (kind) {
        case 'ready':
          _workerPort = message['port'] as SendPort?;
          if (!completer.isCompleted) completer.complete(_workerPort != null);
        case 'init_error':
          debugPrint('[SherpaWhisperSttEngine] init_error: ${message['error']}');
          if (!completer.isCompleted) completer.complete(false);
          _emit(
            ArabicSttEvent(
              type: ArabicSttEventType.error,
              text: 'Yerel Whisper motoru başlatılamadı: ${message['error']}',
              errorCode: 'local_init_failed',
            ),
          );
        case 'partial':
          _partialBusy = false;
          final text = message['text']?.toString().trim() ?? '';
          if (text.isNotEmpty) {
            _emit(ArabicSttEvent(type: ArabicSttEventType.partial, text: text));
          }
        case 'final':
          _partialBusy = false;
          final text = message['text']?.toString().trim() ?? '';
          _emit(ArabicSttEvent(type: ArabicSttEventType.finalResult, text: text));
          if (_pendingFinalCompleter != null && !_pendingFinalCompleter!.isCompleted) {
            _pendingFinalCompleter!.complete();
          }
          _pendingFinalCompleter = null;
        case 'error':
          _partialBusy = false;
          debugPrint('[SherpaWhisperSttEngine] worker error: ${message['error']}');
          _emit(
            ArabicSttEvent(
              type: ArabicSttEventType.error,
              text: 'Yerel Whisper çözümleme hatası: ${message['error']}',
              errorCode: 'local_runtime_error',
            ),
          );
          if (_pendingFinalCompleter != null && !_pendingFinalCompleter!.isCompleted) {
            _pendingFinalCompleter!.complete();
          }
          _pendingFinalCompleter = null;
      }
    });

    try {
      _isolate = await Isolate.spawn(
        _sherpaWhisperWorkerMain,
        _WhisperWorkerConfig(
          replyPort: receivePort.sendPort,
          encoderPath: encoderPath,
          decoderPath: decoderPath,
          tokensPath: tokensPath,
        ),
        debugName: 'sherpa_whisper_worker',
      );
      return await completer.future.timeout(
        const Duration(seconds: 25),
        onTimeout: () {
          debugPrint('[SherpaWhisperSttEngine] worker init timeout');
          return false;
        },
      );
    } catch (e) {
      debugPrint('[SherpaWhisperSttEngine] Isolate.spawn failed: $e');
      if (!completer.isCompleted) completer.complete(false);
      return false;
    }
  }

  @override
  Future<bool> startListening({String locale = 'ar-SA'}) async {
    if (_isDisposed) return false;
    final okWorker = await _ensureWorker();
    if (!okWorker || _workerPort == null) return false;

    _vad.reset();
    _partialBusy = false;
    final okMic = await _capture.start(
      onChunk: (Float32List samples, double rms) {
        if (_isDisposed || !_isListening || _workerPort == null) return;
        _emit(ArabicSttEvent(type: ArabicSttEventType.rms, rms: rms));
        final action = _vad.append(samples);
        if (action == null) return;
        if (action.kind == VadSegmentActionKind.partial && _partialBusy) return;
        if (action.kind == VadSegmentActionKind.partial) _partialBusy = true;
        _dispatchSegment(action);
      },
      onError: (Object err) {
        _emit(
          ArabicSttEvent(
            type: ArabicSttEventType.error,
            text: 'Mikrofon akışı başlatılamadı: $err',
            errorCode: 'mic_error',
          ),
        );
      },
    );
    if (!okMic) return false;
    _isListening = true;
    _emit(const ArabicSttEvent(type: ArabicSttEventType.status, text: 'listening'));
    return true;
  }

  @override
  Future<void> stopListening() async {
    if (_isDisposed) return;
    _isListening = false;
    await _capture.stop();
    final remaining = _vad.flush();
    if (remaining != null && _workerPort != null) {
      final completer = Completer<void>();
      _pendingFinalCompleter = completer;
      _dispatchSegment(remaining);
      await completer.future.timeout(
        const Duration(seconds: 8),
        onTimeout: () {},
      );
    }
    _emit(const ArabicSttEvent(type: ArabicSttEventType.status, text: 'ended'));
  }

  @override
  Future<void> cancel() async {
    if (_isDisposed) return;
    _isListening = false;
    _vad.reset();
    await _capture.stop();
    _emit(const ArabicSttEvent(type: ArabicSttEventType.status, text: 'ended'));
  }

  void _dispatchSegment(VadSegmentAction action) {
    _workerPort?.send(<String, dynamic>{
      'cmd': 'decode',
      'isFinal': action.kind == VadSegmentActionKind.finalSegment,
      'samples': TransferableTypedData.fromList(<TypedData>[action.samples]),
    });
  }

  void _emit(ArabicSttEvent event) {
    if (!_isDisposed && !_controller.isClosed) {
      _controller.add(event);
    }
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _isListening = false;
    _workerPort?.send(<String, dynamic>{'cmd': 'dispose'});
    _workerPort = null;
    unawaited(_capture.dispose());
    _receivePort?.close();
    _receivePort = null;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _controller.close();
  }
}

class _WhisperWorkerConfig {
  final SendPort replyPort;
  final String encoderPath;
  final String decoderPath;
  final String tokensPath;

  const _WhisperWorkerConfig({
    required this.replyPort,
    required this.encoderPath,
    required this.decoderPath,
    required this.tokensPath,
  });
}

void _sherpaWhisperWorkerMain(_WhisperWorkerConfig config) {
  final commandPort = ReceivePort();
  sherpa.OfflineRecognizer? recognizer;

  try {
    sherpa.initBindings();
    final recConfig = sherpa.OfflineRecognizerConfig(
      feat: const sherpa.FeatureConfig(sampleRate: 16000, featureDim: 80),
      model: sherpa.OfflineModelConfig(
        whisper: sherpa.OfflineWhisperModelConfig(
          encoder: config.encoderPath,
          decoder: config.decoderPath,
          language: 'ar',
          task: 'transcribe',
        ),
        tokens: config.tokensPath,
        numThreads: 2,
        debug: false,
        provider: 'cpu',
      ),
      decodingMethod: 'greedy_search',
    );
    recognizer = sherpa.OfflineRecognizer(recConfig);
    config.replyPort.send(<String, dynamic>{
      'kind': 'ready',
      'port': commandPort.sendPort,
    });

    commandPort.listen((dynamic raw) {
      if (raw is! Map) return;
      final cmd = raw['cmd']?.toString();
      if (cmd == 'dispose') {
        commandPort.close();
        recognizer?.free();
        Isolate.exit();
      }
      if (cmd != 'decode') return;
      final transferable = raw['samples'] as TransferableTypedData?;
      final isFinal = raw['isFinal'] == true;
      if (transferable == null || recognizer == null) return;

      sherpa.OfflineStream? stream;
      try {
        final samples = transferable.materialize().asFloat32List();
        stream = recognizer.createStream();
        stream.acceptWaveform(samples: samples, sampleRate: 16000);
        recognizer.decode(stream);
        final text = recognizer.getResult(stream).text.trim();
        config.replyPort.send(<String, dynamic>{
          'kind': isFinal ? 'final' : 'partial',
          'text': text,
        });
      } catch (e) {
        config.replyPort.send(<String, dynamic>{
          'kind': 'error',
          'error': e.toString(),
        });
      } finally {
        stream?.free();
      }
    });
  } catch (e) {
    recognizer?.free();
    config.replyPort.send(<String, dynamic>{
      'kind': 'init_error',
      'error': e.toString(),
    });
    commandPort.close();
  }
}
