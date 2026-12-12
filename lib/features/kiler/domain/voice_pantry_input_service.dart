import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'kiler_core_models.dart';
import 'kiler_market_sources.dart';
import 'kiler_natural_input.dart';

enum VoiceCaptureStatus { success, empty, cancelled, unavailable }

class VoiceCaptureResult {
  final VoiceCaptureStatus status;
  final String transcript;
  final List<DraftPantryAddition> drafts;
  final String message;

  const VoiceCaptureResult({
    required this.status,
    this.transcript = '',
    this.drafts = const [],
    required this.message,
  });
}

/// DIP abstraction over platform speech-to-text providers.
abstract class VoiceSpeechDriver {
  Future<bool> isAvailable();
  Future<String?> listenTurkish({required String prompt});
}

class MethodChannelVoiceSpeechDriver implements VoiceSpeechDriver {
  static const MethodChannel _channel = MethodChannel('com.akarworks.kilerce/voice');

  const MethodChannelVoiceSpeechDriver();

  @override
  Future<bool> isAvailable() async {
    try {
      final result = await _channel.invokeMethod<bool>('isVoiceAvailable');
      return result ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException {
      return false;
    }
  }

  @override
  Future<String?> listenTurkish({required String prompt}) async {
    try {
      final result = await _channel.invokeMethod<String>(
        'listenTurkish',
        {'prompt': prompt},
      );
      final clean = result?.trim() ?? '';
      return clean.isEmpty ? null : clean;
    } on MissingPluginException {
      return null;
    } on PlatformException {
      return null;
    }
  }
}

/// Coordinates Turkish voice recognition and maps transcripts to [DraftPantryAddition] items.
class VoicePantryInputService {
  VoicePantryInputService._();
  static final VoicePantryInputService instance = VoicePantryInputService._();

  VoiceSpeechDriver _driver = const MethodChannelVoiceSpeechDriver();

  @visibleForTesting
  void setDriverForTesting(VoiceSpeechDriver driver) {
    _driver = driver;
  }

  @visibleForTesting
  void resetDriverForTesting() {
    _driver = const MethodChannelVoiceSpeechDriver();
  }

  Future<bool> isAvailable() => _driver.isAvailable();

  Future<String?> listenRawTurkish({
    String prompt = 'Aldıklarını söyle: örn. 2 kg domates, yarım kilo kıyma',
  }) async {
    final ok = await _driver.isAvailable();
    if (!ok) return null;
    return _driver.listenTurkish(prompt: prompt);
  }

  Future<VoiceCaptureResult> captureAndParse({
    required UnbarcodedSourceChannel fallbackChannel,
    StorageZone? overrideZone,
    String prompt = 'Aldıklarını söyle: örn. 2 kg domates, yarım kilo kıyma',
  }) async {
    final available = await _driver.isAvailable();
    if (!available) {
      return const VoiceCaptureResult(
        status: VoiceCaptureStatus.unavailable,
        message: 'Bu cihazda sesli giriş servisi bulunamadı; yazarak toplu ekleyebilirsin.',
      );
    }

    final transcript = await _driver.listenTurkish(prompt: prompt);
    if (transcript == null || transcript.trim().isEmpty) {
      return const VoiceCaptureResult(
        status: VoiceCaptureStatus.cancelled,
        message: 'Sesli giriş iptal edildi veya ses algılanamadı.',
      );
    }

    final parsed = NaturalPantryInputParser.parseBatch(
      transcript,
      fallbackChannel: fallbackChannel,
      overrideZone: overrideZone,
    );

    if (parsed.isEmpty) {
      return VoiceCaptureResult(
        status: VoiceCaptureStatus.empty,
        transcript: transcript,
        message: '"$transcript" ifadesinden ürün ayrıştırılamadı.',
      );
    }

    return VoiceCaptureResult(
      status: VoiceCaptureStatus.success,
      transcript: transcript,
      drafts: parsed,
      message: '${parsed.length} ürün sesle algılandı ve sepete eklendi.',
    );
  }
}
