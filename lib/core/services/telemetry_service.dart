import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/cloud_config.dart';

/// Sıfır maliyetli etkinlik ve çökme kayıt sözleşmesi.
abstract interface class TelemetryService {
  void track(String eventName, [Map<String, Object?> props = const {}]);
  void recordError(Object error, StackTrace stack, {String context = 'global'});
  Future<void> flush();
  void dispose();
}

class NoopTelemetryService implements TelemetryService {
  const NoopTelemetryService();

  @override
  void track(String eventName, [Map<String, Object?> props = const {}]) {}

  @override
  void recordError(Object error, StackTrace stack, {String context = 'global'}) {}

  @override
  Future<void> flush() async {}

  @override
  void dispose() {}
}

class CloudTelemetryService implements TelemetryService {
  CloudTelemetryService({
    required http.Client httpClient,
    required CloudConfig cloudConfig,
    required this.playerIdResolver,
    required this.appVersion,
    required this.platformLabel,
    bool enablePeriodicFlush = true,
  })  : _client = httpClient,
        _config = cloudConfig {
    if (enablePeriodicFlush && _config.isEnabled) {
      _flushTimer = Timer.periodic(
        const Duration(seconds: 45),
        (_) => unawaited(flush()),
      );
    }
  }

  static const int _maxQueuedEvents = 100;
  static const int _maxQueuedCrashes = 10;
  static const int _autoFlushThreshold = 10;

  final http.Client _client;
  final CloudConfig _config;
  final String Function() playerIdResolver;
  final String appVersion;
  final String platformLabel;

  final List<Map<String, Object?>> _eventQueue = [];
  final List<Map<String, Object?>> _crashQueue = [];
  Timer? _flushTimer;
  bool _flushing = false;
  bool _disposed = false;

  @override
  void track(String eventName, [Map<String, Object?> props = const {}]) {
    if (_disposed || !_config.isEnabled) return;
    final cleanName = eventName.trim();
    if (cleanName.isEmpty) return;

    if (_eventQueue.length >= _maxQueuedEvents) {
      _eventQueue.removeAt(0);
    }
    _eventQueue.add({
      'name': cleanName,
      'appVersion': appVersion,
      'platform': platformLabel,
      'props': props,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });

    if (_eventQueue.length >= _autoFlushThreshold) {
      unawaited(flush());
    }
  }

  @override
  void recordError(
    Object error,
    StackTrace stack, {
    String context = 'global',
  }) {
    if (_disposed || !_config.isEnabled) return;
    if (_crashQueue.length >= _maxQueuedCrashes) {
      _crashQueue.removeAt(0);
    }
    final rawMsg = error.toString();
    final msg = rawMsg.length > 500 ? rawMsg.substring(0, 500) : rawMsg;
    final rawStack = stack.toString();
    final trace =
        rawStack.length > 2000 ? rawStack.substring(0, 2000) : rawStack;

    _crashQueue.add({
      'appVersion': appVersion,
      'platform': platformLabel,
      'errorType': error.runtimeType.toString(),
      'message': msg,
      'stackTrace': trace,
      'context': context,
      'ts': DateTime.now().millisecondsSinceEpoch,
    });
    unawaited(flush());
  }

  @override
  Future<void> flush() async {
    if (_disposed || !_config.isEnabled || _flushing) return;
    if (_eventQueue.isEmpty && _crashQueue.isEmpty) return;

    _flushing = true;
    final eventsBatch = _eventQueue.take(25).toList(growable: false);
    final crashesBatch = _crashQueue.take(5).toList(growable: false);

    try {
      final uri = Uri.parse('${_config.apiBaseUrl}/v1/telemetry/batch');
      final headers = <String, String>{
        'Content-Type': 'application/json; charset=utf-8',
      };
      final pid = playerIdResolver().trim();
      if (pid.isNotEmpty) {
        headers['X-Cuhela-Player-Id'] = pid;
      }

      final resp = await _client
          .post(
            uri,
            headers: headers,
            body: jsonEncode({
              'events': eventsBatch,
              'crashes': crashesBatch,
            }),
          )
          .timeout(const Duration(seconds: 6));

      if (resp.statusCode >= 200 && resp.statusCode < 300) {
        _eventQueue.removeRange(0, eventsBatch.length);
        _crashQueue.removeRange(0, crashesBatch.length);
      }
    } catch (error) {
      debugPrint('Telemetry flush skipped: $error');
    } finally {
      _flushing = false;
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _flushTimer?.cancel();
    _flushTimer = null;
  }
}
