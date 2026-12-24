import 'dart:async';
import 'package:flutter/services.dart';

/// Stream event type emitted by the native Arabic STT engine.
enum ArabicSttEventType { partial, finalResult, status, rms, error }

/// Payload delivered from native or on-device Arabic speech recognition.
class ArabicSttEvent {
  final ArabicSttEventType type;
  final String text;
  final double rms;
  final String? errorCode;
  final String? phonemes;

  const ArabicSttEvent({
    required this.type,
    this.text = '',
    this.rms = 0.0,
    this.errorCode,
    this.phonemes,
  });

  factory ArabicSttEvent.fromMap(Map<dynamic, dynamic> raw) {
    final typeStr = raw['type']?.toString() ?? 'status';
    final parsedType = switch (typeStr) {
      'partial' => ArabicSttEventType.partial,
      'final' => ArabicSttEventType.finalResult,
      'rms' => ArabicSttEventType.rms,
      'error' => ArabicSttEventType.error,
      _ => ArabicSttEventType.status,
    };
    return ArabicSttEvent(
      type: parsedType,
      text: raw['text']?.toString() ?? '',
      rms: (raw['rms'] as num?)?.toDouble() ?? 0.0,
      errorCode: raw['errorCode']?.toString(),
      phonemes: raw['phonemes']?.toString(),
    );
  }
}

/// Optional capability interface for local engines providing QPS phonemes & self-audio export.
abstract class HifzRichRecitationEngine {
  bool get emitsPhonemes;
  String get engineLabel;
  bool get isOfflineLocal;
  Future<String?> exportLastUserAudioWav();
}

/// Abstract contract for Arabic STT engines (platform native or fake in tests).
abstract class ArabicSttEngine {
  Stream<ArabicSttEvent> get events;
  Future<bool> isAvailable();
  Future<bool> startListening({String locale = 'ar-SA'});
  Future<void> stopListening();
  Future<void> cancel();
  void dispose();
}

/// Native MethodChannel/EventChannel Arabic STT bridge (`ar-SA`).
class PlatformArabicSttEngine implements ArabicSttEngine {
  static const MethodChannel _methodChannel =
      MethodChannel('com.akarworks.zikirce/arabic_stt');
  static const EventChannel _eventChannel =
      EventChannel('com.akarworks.zikirce/arabic_stt_events');

  final StreamController<ArabicSttEvent> _controller =
      StreamController<ArabicSttEvent>.broadcast();
  StreamSubscription<dynamic>? _platformSub;
  bool _isDisposed = false;

  @override
  Stream<ArabicSttEvent> get events => _controller.stream;

  void _ensureEventSubscription() {
    if (_platformSub != null || _isDisposed) return;
    try {
      _platformSub = _eventChannel.receiveBroadcastStream().listen(
        (dynamic event) {
          if (_isDisposed || event is! Map) return;
          _controller.add(ArabicSttEvent.fromMap(event));
        },
        onError: (Object err) {
          if (_isDisposed) return;
          _controller.add(
            ArabicSttEvent(
              type: ArabicSttEventType.error,
              text: err.toString(),
              errorCode: 'stream_error',
            ),
          );
        },
      );
    } on MissingPluginException {
      // Desktop/test runners do not register the native event stream.
    }
  }

  @override
  Future<bool> isAvailable() async {
    if (_isDisposed) return false;
    try {
      final result = await _methodChannel.invokeMethod<bool>('isAvailable');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<bool> startListening({String locale = 'ar-SA'}) async {
    if (_isDisposed) return false;
    _ensureEventSubscription();
    try {
      final started = await _methodChannel.invokeMethod<bool>(
        'startListening',
        <String, dynamic>{'locale': locale},
      );
      return started ?? false;
    } on MissingPluginException {
      _emitError(
        'Cihazda yerleşik ses tanıma bulunamadı.',
        errorCode: 'unavailable',
      );
      return false;
    } on PlatformException catch (e) {
      _emitError(
        e.message ?? 'Arapça ses tanıma başlatılamadı.',
        errorCode: e.code,
      );
      return false;
    }
  }

  @override
  Future<void> stopListening() async {
    if (_isDisposed) return;
    try {
      await _methodChannel.invokeMethod<void>('stopListening');
    } on MissingPluginException {
      // Ignore on unsupported platforms.
    } on PlatformException {
      // Ignore stop failures when recognizer is already idle.
    }
  }

  @override
  Future<void> cancel() async {
    if (_isDisposed) return;
    try {
      await _methodChannel.invokeMethod<void>('cancel');
    } on MissingPluginException {
      // Ignore on unsupported platforms.
    } on PlatformException {
      // Ignore cancel failures.
    }
  }

  void _emitError(String message, {String errorCode = 'error'}) {
    if (!_isDisposed && !_controller.isClosed) {
      _controller.add(
        ArabicSttEvent(
          type: ArabicSttEventType.error,
          text: message,
          errorCode: errorCode,
        ),
      );
    }
  }

  @override
  void dispose() {
    if (_isDisposed) return;
    _isDisposed = true;
    _platformSub?.cancel();
    _platformSub = null;
    _controller.close();
  }
}
