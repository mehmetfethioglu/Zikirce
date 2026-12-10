import 'dart:convert';
import 'dart:typed_data';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'google_drive_error_mapper.dart';

String _encodeCompactJsonIsolate(Map<String, dynamic> data) => jsonEncode(data);

String _encodePrettyJsonIsolate(Map<String, dynamic> data) =>
    const JsonEncoder.withIndent('  ').convert(data);

Map<String, dynamic>? _decodeJsonMapIsolate(String raw) {
  final decoded = jsonDecode(raw);
  return decoded is Map<String, dynamic> ? decoded : null;
}

/// Isolate-offloaded JSON codec and zero-copy multipart byte builder for cloud sync.
class CloudSyncPayloadCodec {
  CloudSyncPayloadCodec._();

  static const int maxAvatarBase64Bytes = 512 * 1024;
  static const int maxSyncPayloadBytes = 8 * 1024 * 1024;
  static const int _isolateDecodeThresholdChars = 32 * 1024;

  static Future<String> encodeJsonOffMainIsolate(
    Map<String, dynamic> payload, {
    bool pretty = false,
  }) =>
      compute(
        pretty ? _encodePrettyJsonIsolate : _encodeCompactJsonIsolate,
        payload,
      );

  static Future<Map<String, dynamic>?> decodeJsonMapOffMainIsolate(
    String raw,
  ) async {
    if (raw.length > _isolateDecodeThresholdChars) {
      return compute(_decodeJsonMapIsolate, raw);
    }
    return _decodeJsonMapIsolate(raw);
  }

  static Uint8List buildMultipartPayloadBytes({
    required String boundary,
    required String filename,
    required String content,
    required bool useAppData,
  }) {
    final metadataJson = jsonEncode(<String, dynamic>{
      'name': filename,
      if (useAppData) 'parents': ['appDataFolder'],
    });
    final builder = BytesBuilder(copy: false)
      ..add(
        utf8.encode(
          '--$boundary\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n'
          '$metadataJson\r\n'
          '--$boundary\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n',
        ),
      )
      ..add(utf8.encode(content))
      ..add(utf8.encode('\r\n--$boundary--\r\n'));
    return builder.takeBytes();
  }
}

/// Token-aware circuit breaker for 401/403 Drive permission denials and OOM cooldowns.
class CloudSyncAuthBackoff {
  final DateTime Function() _nowProvider;
  DateTime? _blockedUntil;
  String? _blockedToken;
  String? _blockReason;

  CloudSyncAuthBackoff({DateTime Function()? nowProvider})
      : _nowProvider = nowProvider ?? DateTime.now;

  String? get blockReason => _blockReason;

  bool get isBlocked {
    final until = _blockedUntil;
    if (until == null) return false;
    if (!_nowProvider().isBefore(until)) {
      reset();
      return false;
    }
    return true;
  }

  bool isBlockedForToken(String? token) {
    final until = _blockedUntil;
    if (until == null) return false;
    if (!_nowProvider().isBefore(until)) {
      reset();
      return false;
    }
    if (_blockedToken != null &&
        token != null &&
        token.isNotEmpty &&
        token != _blockedToken) {
      reset();
      return false;
    }
    return true;
  }

  void recordForbidden(
    String? token, {
    Duration cooldown = const Duration(minutes: 15),
  }) {
    _blockedUntil = _nowProvider().add(cooldown);
    _blockedToken = (token != null && token.isNotEmpty) ? token : null;
    _blockReason = 'forbidden';
  }

  void recordOom({Duration cooldown = const Duration(minutes: 10)}) {
    _blockedUntil = _nowProvider().add(cooldown);
    _blockedToken = null;
    _blockReason = 'oom';
  }

  void reset() {
    _blockedUntil = null;
    _blockedToken = null;
    _blockReason = null;
  }

  static bool isAuthDeniedException(Object error) {
    if (error is GoogleDriveApiException) {
      return error.needsReauth ||
          error.statusCode == 401 ||
          error.statusCode == 403;
    }
    return error is DioException &&
        (error.response?.statusCode == 401 || error.response?.statusCode == 403);
  }
}
