import 'dart:async';

import 'package:flutter/foundation.dart';

import '../domain/hifz_local_model_catalog.dart';
import 'hifz_arabic_stt_service.dart';
import 'hifz_local_model_manager.dart';
import 'muaalem_litert_stt_engine.dart';
import 'sherpa_whisper_stt_engine.dart';

/// Hot-swappable composite engine selecting the best installed offline AI model
/// (`Muaalem LiteRT` or `sherpa-onnx Whisper`) with automatic fallback to native OS STT.
class CompositeHifzSttEngine implements ArabicSttEngine, HifzRichRecitationEngine {
  final HifzLocalModelManager manager;
  final ArabicSttEngine? fallbackEngineOverride;

  final StreamController<ArabicSttEvent> _controller =
      StreamController<ArabicSttEvent>.broadcast();

  ArabicSttEngine? _activeDelegate;
  StreamSubscription<ArabicSttEvent>? _delegateSub;
  HifzLocalModelPackId? _activePackId;
  bool _isDisposed = false;

  CompositeHifzSttEngine({
    required this.manager,
    this.fallbackEngineOverride,
  });

  @override
  Stream<ArabicSttEvent> get events => _controller.stream;

  @override
  bool get emitsPhonemes =>
      _activePackId != null && HifzLocalModelCatalog.byId(_activePackId!).emitsPhonemes;

  @override
  bool get isOfflineLocal => _activePackId != null;

  @override
  String get engineLabel => _activePackId == null
      ? 'Cihaz Yerleşik STT'
      : HifzLocalModelCatalog.byId(_activePackId!).shortLabel;

  @override
  Future<String?> exportLastUserAudioWav() async {
    final delegate = _activeDelegate;
    if (delegate is HifzRichRecitationEngine) {
      return (delegate as HifzRichRecitationEngine).exportLastUserAudioWav();
    }
    return null;
  }

  Future<ArabicSttEngine> _resolveDelegate({bool forceFallback = false}) async {
    final desiredPackId = forceFallback ? null : await manager.resolveEffectivePackId();
    if (_activeDelegate != null && _activePackId == desiredPackId) {
      return _activeDelegate!;
    }
    await _disposeActiveDelegate();

    ArabicSttEngine next;
    if (desiredPackId != null) {
      try {
        next = await _buildLocalEngine(desiredPackId);
        _activePackId = desiredPackId;
      } catch (e) {
        debugPrint('[CompositeHifzSttEngine] local engine build failed ($desiredPackId): $e');
        next = fallbackEngineOverride ?? PlatformArabicSttEngine();
        _activePackId = null;
      }
    } else {
      next = fallbackEngineOverride ?? PlatformArabicSttEngine();
      _activePackId = null;
    }

    _activeDelegate = next;
    _delegateSub = next.events.listen(
      (event) {
        if (!_isDisposed && !_controller.isClosed) {
          _controller.add(event);
        }
      },
      onError: (Object err) {
        debugPrint('[CompositeHifzSttEngine] delegate stream error: $err');
      },
    );
    return next;
  }

  Future<ArabicSttEngine> _buildLocalEngine(HifzLocalModelPackId packId) async {
    final pack = HifzLocalModelCatalog.byId(packId);
    if (pack.engineKind == HifzLocalEngineKind.muaalemLiteRt) {
      final procPath = await manager.filePath(packId, pack.files[0].fileName);
      final encPath = await manager.filePath(packId, pack.files[1].fileName);
      return MuaalemLiteRtSttEngine(
        packId: packId,
        processorPath: procPath,
        encoderPath: encPath,
      );
    }
    final encPath = await manager.filePath(packId, pack.files[0].fileName);
    final decPath = await manager.filePath(packId, pack.files[1].fileName);
    final tokPath = await manager.filePath(packId, pack.files[2].fileName);
    return SherpaWhisperSttEngine(
      packId: packId,
      encoderPath: encPath,
      decoderPath: decPath,
      tokensPath: tokPath,
    );
  }

  Future<void> _disposeActiveDelegate() async {
    final sub = _delegateSub;
    _delegateSub = null;
    await sub?.cancel();
    final old = _activeDelegate;
    _activeDelegate = null;
    old?.dispose();
  }

  @override
  Future<bool> isAvailable() async {
    if (_isDisposed) return false;
    final delegate = await _resolveDelegate();
    final ok = await delegate.isAvailable();
    if (ok) return true;
    if (_activePackId != null) {
      final fallback = await _resolveDelegate(forceFallback: true);
      return fallback.isAvailable();
    }
    return false;
  }

  @override
  Future<bool> startListening({String locale = 'ar-SA'}) async {
    if (_isDisposed) return false;
    final delegate = await _resolveDelegate();
    final started = await delegate.startListening(locale: locale);
    if (started) return true;

    if (_activePackId != null) {
      _emitStatus('Yerel model başlatılamadı; cihaz yerleşik STT\'ye geçiliyor...');
      final fallback = await _resolveDelegate(forceFallback: true);
      return fallback.startListening(locale: locale);
    }
    return false;
  }

  @override
  Future<void> stopListening() async {
    if (_isDisposed) return;
    await _activeDelegate?.stopListening();
  }

  @override
  Future<void> cancel() async {
    if (_isDisposed) return;
    await _activeDelegate?.cancel();
  }

  void _emitStatus(String msg) {
    if (!_isDisposed && !_controller.isClosed) {
      _controller.add(ArabicSttEvent(type: ArabicSttEventType.status, text: msg));
    }
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _delegateSub?.cancel();
    _delegateSub = null;
    _activeDelegate?.dispose();
    _activeDelegate = null;
    _controller.close();
  }
}
