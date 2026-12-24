import 'dart:async';
import 'dart:io';
import 'dart:isolate';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:tflite_flutter/tflite_flutter.dart';

import '../domain/hifz_local_model_catalog.dart';
import '../domain/muaalem_streaming_pipeline.dart';
import 'hifz_arabic_stt_service.dart';
import 'muaalem_tensor_runtime.dart';
import 'pcm_audio_stream_capture.dart';

/// On-device streaming Quran phoneme/tajweed engine powered by Muaalem FastConformer LiteRT.
/// All TFLite FFI inference runs inside a dedicated background [Isolate].
class MuaalemLiteRtSttEngine implements ArabicSttEngine, HifzRichRecitationEngine {
  final HifzLocalModelPackId packId;
  final String processorPath;
  final String encoderPath;

  final StreamController<ArabicSttEvent> _controller =
      StreamController<ArabicSttEvent>.broadcast();
  final PcmAudioStreamCapture _capture = PcmAudioStreamCapture();

  Isolate? _isolate;
  ReceivePort? _receivePort;
  SendPort? _workerPort;
  Completer<bool>? _readyCompleter;
  Completer<void>? _flushCompleter;
  bool _isListening = false;
  bool _isDisposed = false;

  MuaalemLiteRtSttEngine({
    required this.packId,
    required this.processorPath,
    required this.encoderPath,
  });

  @override
  Stream<ArabicSttEvent> get events => _controller.stream;

  @override
  bool get emitsPhonemes => true;

  @override
  bool get isOfflineLocal => true;

  @override
  String get engineLabel => HifzLocalModelCatalog.byId(packId).shortLabel;

  @override
  Future<String?> exportLastUserAudioWav() => _capture.writeSessionWavToTemp();

  @override
  Future<bool> isAvailable() async {
    if (_isDisposed) return false;
    return File(processorPath).existsSync() && File(encoderPath).existsSync();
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
          debugPrint('[MuaalemLiteRtSttEngine] init_error: ${message['error']}');
          if (!completer.isCompleted) completer.complete(false);
          _emit(
            ArabicSttEvent(
              type: ArabicSttEventType.error,
              text: 'Yerel Muaalem motoru başlatılamadı: ${message['error']}',
              errorCode: 'local_init_failed',
            ),
          );
        case 'partial':
          _emit(
            ArabicSttEvent(
              type: ArabicSttEventType.partial,
              text: '',
              phonemes: message['phonemes']?.toString() ?? '',
            ),
          );
        case 'final':
          _emit(
            ArabicSttEvent(
              type: ArabicSttEventType.finalResult,
              text: '',
              phonemes: message['phonemes']?.toString() ?? '',
            ),
          );
          _flushCompleter?.complete();
          _flushCompleter = null;
        case 'error':
          debugPrint('[MuaalemLiteRtSttEngine] worker error: ${message['error']}');
          _emit(
            ArabicSttEvent(
              type: ArabicSttEventType.error,
              text: 'Yerel fonem analizi hatası: ${message['error']}',
              errorCode: 'local_runtime_error',
            ),
          );
          if (_flushCompleter != null && !_flushCompleter!.isCompleted) {
            _flushCompleter!.complete();
          }
          _flushCompleter = null;
      }
    });

    try {
      _isolate = await Isolate.spawn(
        _muaalemWorkerMain,
        _MuaalemWorkerConfig(
          replyPort: receivePort.sendPort,
          processorPath: processorPath,
          encoderPath: encoderPath,
        ),
        debugName: 'muaalem_litert_worker',
      );
      return await completer.future.timeout(
        const Duration(seconds: 25),
        onTimeout: () {
          debugPrint('[MuaalemLiteRtSttEngine] worker init timeout');
          return false;
        },
      );
    } catch (e) {
      debugPrint('[MuaalemLiteRtSttEngine] Isolate.spawn failed: $e');
      if (!completer.isCompleted) completer.complete(false);
      return false;
    }
  }

  @override
  Future<bool> startListening({String locale = 'ar-SA'}) async {
    if (_isDisposed) return false;
    final okWorker = await _ensureWorker();
    if (!okWorker || _workerPort == null) return false;

    _workerPort!.send(<String, dynamic>{'cmd': 'reset'});
    final okMic = await _capture.start(
      onChunk: (Float32List samples, double rms) {
        if (_isDisposed || !_isListening || _workerPort == null) return;
        _emit(ArabicSttEvent(type: ArabicSttEventType.rms, rms: rms));
        _workerPort!.send(<String, dynamic>{
          'cmd': 'feed',
          'samples': TransferableTypedData.fromList(<TypedData>[samples]),
        });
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
    if (_workerPort != null) {
      final flushCompleter = Completer<void>();
      _flushCompleter = flushCompleter;
      _workerPort!.send(<String, dynamic>{'cmd': 'flush'});
      await flushCompleter.future.timeout(
        const Duration(seconds: 6),
        onTimeout: () {},
      );
    }
    _emit(const ArabicSttEvent(type: ArabicSttEventType.status, text: 'ended'));
  }

  @override
  Future<void> cancel() async {
    if (_isDisposed) return;
    _isListening = false;
    await _capture.stop();
    _workerPort?.send(<String, dynamic>{'cmd': 'reset'});
    _emit(const ArabicSttEvent(type: ArabicSttEventType.status, text: 'ended'));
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

class _MuaalemWorkerConfig {
  final SendPort replyPort;
  final String processorPath;
  final String encoderPath;

  const _MuaalemWorkerConfig({
    required this.replyPort,
    required this.processorPath,
    required this.encoderPath,
  });
}

void _muaalemWorkerMain(_MuaalemWorkerConfig config) {
  final commandPort = ReceivePort();
  Interpreter? procInterpreter;
  Interpreter? encInterpreter;

  try {
    final procOpts = InterpreterOptions()..threads = 1;
    procInterpreter = Interpreter.fromFile(File(config.processorPath), options: procOpts);
    procOpts.delete();

    final encOpts = InterpreterOptions()..threads = 4;
    var encOptsDeleted = false;
    try {
      encInterpreter = Interpreter.fromFile(File(config.encoderPath), options: encOpts);
    } catch (_) {
      encOpts.delete();
      encOptsDeleted = true;
      final fallbackOpts = InterpreterOptions()..threads = 2;
      encInterpreter = Interpreter.fromFile(File(config.encoderPath), options: fallbackOpts);
      fallbackOpts.delete();
    }
    if (!encOptsDeleted) {
      encOpts.delete();
    }

    final runtime = MuaalemTensorRuntime(
      processor: procInterpreter,
      encoder: encInterpreter,
    );
    final pipeline = MuaalemStreamingPipeline(
      runProcessor: runtime.runProcessor,
      runEncoderStep: runtime.runEncoderStep,
      onResetCaches: runtime.resetCaches,
    );
    var lastEmitted = '';

    config.replyPort.send(<String, dynamic>{
      'kind': 'ready',
      'port': commandPort.sendPort,
    });

    commandPort.listen((dynamic raw) {
      if (raw is! Map) return;
      final cmd = raw['cmd']?.toString();
      try {
        switch (cmd) {
          case 'reset':
            pipeline.reset();
            lastEmitted = '';
          case 'feed':
            final transferable = raw['samples'] as TransferableTypedData?;
            if (transferable == null) return;
            final floats = transferable.materialize().asFloat32List();
            final decoded = pipeline.feed(floats);
            if (decoded != lastEmitted) {
              lastEmitted = decoded;
              config.replyPort.send(<String, dynamic>{
                'kind': 'partial',
                'phonemes': decoded,
              });
            }
          case 'flush':
            final result = pipeline.flush();
            config.replyPort.send(<String, dynamic>{
              'kind': 'final',
              'phonemes': result.phonemesText,
            });
            pipeline.reset();
            lastEmitted = '';
          case 'dispose':
            commandPort.close();
            procInterpreter?.close();
            encInterpreter?.close();
            Isolate.exit();
        }
      } catch (e) {
        config.replyPort.send(<String, dynamic>{
          'kind': 'error',
          'error': e.toString(),
        });
      }
    });
  } catch (e) {
    procInterpreter?.close();
    encInterpreter?.close();
    config.replyPort.send(<String, dynamic>{
      'kind': 'init_error',
      'error': e.toString(),
    });
    commandPort.close();
  }
}
