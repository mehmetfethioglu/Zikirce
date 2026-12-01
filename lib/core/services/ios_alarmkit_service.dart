import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// iOS bildirim kesiti süresi ve dokunulduğunda kesintisiz devam konumu.
class IosLongAudioClipSpec {
  final int clipDurationMs;
  final int resumeFromMs;

  const IosLongAudioClipSpec({
    required this.clipDurationMs,
    required this.resumeFromMs,
  });
}

/// iOS 26+ AlarmKit planlama isteği yükü.
class IosAlarmKitRequest {
  final String title;
  final String soundFileName;
  final String payload;
  final int? weekday;
  final int? hour;
  final int? minute;
  final int? epochMillis;
  final String stopLabel;
  final String openLabel;

  const IosAlarmKitRequest({
    required this.title,
    required this.soundFileName,
    required this.payload,
    this.weekday,
    this.hour,
    this.minute,
    this.epochMillis,
    this.stopLabel = 'Durdur',
    this.openLabel = 'Tamamını Dinle',
  });

  Map<String, Object?> toMap() => <String, Object?>{
        'title': title,
        'sound': soundFileName,
        'payload': payload,
        if (weekday != null) 'weekday': weekday,
        if (hour != null) 'hour': hour,
        if (minute != null) 'minute': minute,
        if (epochMillis != null) 'epochMillis': epochMillis,
        'stopLabel': stopLabel,
        'openLabel': openLabel,
      };
}

/// iOS 26+ native AlarmKit köprüsü ve iOS < 26 cümle-sonu devam yardımcısı.
abstract final class IosAlarmKitService {
  static const MethodChannel _channel =
      MethodChannel('com.akarworks.zikirce/ios_alarmkit');

  static const Map<String, IosLongAudioClipSpec> clipSpecs = {
    'sela': IosLongAudioClipSpec(clipDurationMs: 17000, resumeFromMs: 19400),
    'feraciye': IosLongAudioClipSpec(
      clipDurationMs: 24300,
      resumeFromMs: 24400,
    ),
    'ezan': IosLongAudioClipSpec(clipDurationMs: 14000, resumeFromMs: 0),
  };

  static bool? _cachedSupported;

  @visibleForTesting
  static bool Function() isIosPlatform = () => Platform.isIOS;

  @visibleForTesting
  static void resetForTesting() {
    _cachedSupported = null;
    isIosPlatform = () => Platform.isIOS;
  }

  static Future<bool> isSupported() async {
    if (!isIosPlatform()) return false;
    if (_cachedSupported != null) return _cachedSupported!;
    try {
      final supported = await _channel.invokeMethod<bool>('isSupported');
      _cachedSupported = supported ?? false;
      return _cachedSupported!;
    } on MissingPluginException {
      _cachedSupported = false;
      return false;
    } on PlatformException {
      _cachedSupported = false;
      return false;
    }
  }

  static Future<void> initialize(
    void Function(String payload) onPayloadTapped,
  ) async {
    if (!isIosPlatform()) return;
    _channel.setMethodCallHandler((call) async {
      if (call.method == 'onAlarmPayloadTapped') {
        final payload = call.arguments as String?;
        if (payload != null && payload.trim().isNotEmpty) {
          onPayloadTapped(payload);
        }
      }
    });
    try {
      final initialPayload =
          await _channel.invokeMethod<String>('consumeInitialPayload');
      if (initialPayload != null && initialPayload.trim().isNotEmpty) {
        onPayloadTapped(initialPayload);
      }
    } on MissingPluginException {
      // Non-iOS or test environment without native channel.
    } on PlatformException catch (e) {
      debugPrint('[IosAlarmKitService] consumeInitialPayload error: $e');
    }
  }

  static Future<bool> scheduleLongSpiritualAlarms(
    List<IosAlarmKitRequest> requests,
  ) async {
    if (!isIosPlatform() || requests.isEmpty) return false;
    if (!await isSupported()) return false;
    try {
      final ok = await _channel.invokeMethod<bool>(
        'scheduleAlarms',
        requests.map((r) => r.toMap()).toList(),
      );
      return ok ?? false;
    } on MissingPluginException {
      return false;
    } on PlatformException catch (e) {
      debugPrint('[IosAlarmKitService] scheduleAlarms error: $e');
      return false;
    }
  }

  static Future<void> cancelAllAlarms() async {
    if (!isIosPlatform()) return;
    if (!await isSupported()) return;
    try {
      await _channel.invokeMethod<bool>('cancelAllAlarms');
    } on MissingPluginException {
      // Ignore in test/non-native environments.
    } on PlatformException catch (e) {
      debugPrint('[IosAlarmKitService] cancelAllAlarms error: $e');
    }
  }

  /// Kilit ekranından dokunulduğunda ilgili sesin cümle devam noktasını döndürür.
  static Duration resumePositionForSoundKey(String soundKey) {
    final lower = soundKey.toLowerCase();
    if (lower.contains('sela') ||
        lower.contains('salâ') ||
        lower.contains('sala')) {
      return Duration(milliseconds: clipSpecs['sela']!.resumeFromMs);
    }
    if (lower.contains('feraciye')) {
      return Duration(milliseconds: clipSpecs['feraciye']!.resumeFromMs);
    }
    return Duration.zero;
  }
}
