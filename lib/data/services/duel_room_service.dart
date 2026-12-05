import 'dart:async';
import 'dart:convert';
import 'dart:io' show WebSocket;

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../../core/config/cloud_config.dart';
import '../../features/daily_challenge/domain/duel_models.dart';
import 'cloud_sync_service.dart';

class DuelRoomException implements Exception {
  const DuelRoomException(this.message, {this.code = 'DUEL_ERROR'});

  final String message;
  final String code;

  @override
  String toString() => message;
}

abstract interface class DuelRoomService {
  String get currentPlayerId;
  Future<DuelRoomSnapshot> createRoom({required String nickname});
  Future<DuelRoomSnapshot> joinRoom(
    String roomCode, {
    required String nickname,
  });
  Future<DuelRoomSnapshot?> fetchRoomState(String roomCode);
  Future<DuelRoomSnapshot?> sendProgress({
    required String roomCode,
    required int activeIndex,
    required String letter,
    required int resolvedCount,
    required int correctCount,
    required int score,
    required bool isFinished,
  });
  Stream<DuelRoomSnapshot> watchRoom(String roomCode);
}

class NoopDuelRoomService implements DuelRoomService {
  const NoopDuelRoomService();

  @override
  String get currentPlayerId => 'lg_local_offline';

  @override
  Future<DuelRoomSnapshot> createRoom({required String nickname}) {
    return Future.error(
      const DuelRoomException('Canlı düello için internet bağlantısı gerekir.'),
    );
  }

  @override
  Future<DuelRoomSnapshot> joinRoom(
    String roomCode, {
    required String nickname,
  }) {
    return Future.error(
      const DuelRoomException('Canlı düello için internet bağlantısı gerekir.'),
    );
  }

  @override
  Future<DuelRoomSnapshot?> fetchRoomState(String roomCode) async => null;

  @override
  Future<DuelRoomSnapshot?> sendProgress({
    required String roomCode,
    required int activeIndex,
    required String letter,
    required int resolvedCount,
    required int correctCount,
    required int score,
    required bool isFinished,
  }) async =>
      null;

  @override
  Stream<DuelRoomSnapshot> watchRoom(String roomCode) => const Stream.empty();
}

class HttpDuelRoomService implements DuelRoomService {
  HttpDuelRoomService({
    required http.Client httpClient,
    required CloudSyncService cloudSyncService,
    CloudConfig cloudConfig = CloudConfig.production,
  })  : _client = httpClient,
        _cloudSync = cloudSyncService,
        _config = cloudConfig;

  final http.Client _client;
  final CloudSyncService _cloudSync;
  final CloudConfig _config;

  @override
  String get currentPlayerId => _cloudSync.identity.playerId;

  Map<String, String> _jsonHeaders() => {
        'Content-Type': 'application/json',
        ..._cloudSync.buildAuthHeaders(),
      };

  @override
  Future<DuelRoomSnapshot> createRoom({required String nickname}) async {
    if (!_config.isEnabled || !_cloudSync.isEnabled) {
      throw const DuelRoomException('Çevrimdışı modda canlı düello kurulamaz.');
    }
    final uri = Uri.parse('${_config.apiBaseUrl}/v1/duel/create');
    final resp = await _client
        .post(
          uri,
          headers: _jsonHeaders(),
          body: jsonEncode({'nickname': nickname.trim()}),
        )
        .timeout(_config.requestTimeout);
    return _decodeRoomOrThrow(resp);
  }

  @override
  Future<DuelRoomSnapshot> joinRoom(
    String roomCode, {
    required String nickname,
  }) async {
    if (!_config.isEnabled || !_cloudSync.isEnabled) {
      throw const DuelRoomException('Çevrimdışı modda düelloya katılınamaz.');
    }
    final code = roomCode.trim().toUpperCase();
    final uri = Uri.parse('${_config.apiBaseUrl}/v1/duel/$code/join');
    final resp = await _client
        .post(
          uri,
          headers: _jsonHeaders(),
          body: jsonEncode({'nickname': nickname.trim()}),
        )
        .timeout(_config.requestTimeout);
    return _decodeRoomOrThrow(resp);
  }

  @override
  Future<DuelRoomSnapshot?> fetchRoomState(String roomCode) async {
    if (!_config.isEnabled || !_cloudSync.isEnabled) return null;
    try {
      final code = roomCode.trim().toUpperCase();
      final uri = Uri.parse('${_config.apiBaseUrl}/v1/duel/$code/state');
      final resp = await _client
          .get(uri, headers: _cloudSync.buildAuthHeaders())
          .timeout(_config.requestTimeout);
      if (resp.statusCode != 200) return null;
      return _decodeRoomOrNull(resp.body);
    } on Exception catch (error) {
      debugPrint('Failed to fetch duel state: $error');
      return null;
    }
  }

  @override
  Future<DuelRoomSnapshot?> sendProgress({
    required String roomCode,
    required int activeIndex,
    required String letter,
    required int resolvedCount,
    required int correctCount,
    required int score,
    required bool isFinished,
  }) async {
    if (!_config.isEnabled || !_cloudSync.isEnabled) return null;
    try {
      final code = roomCode.trim().toUpperCase();
      final uri = Uri.parse('${_config.apiBaseUrl}/v1/duel/$code/progress');
      final resp = await _client
          .post(
            uri,
            headers: _jsonHeaders(),
            body: jsonEncode({
              'activeIndex': activeIndex,
              'letter': letter,
              'resolvedCount': resolvedCount,
              'correctCount': correctCount,
              'score': score,
              'isFinished': isFinished,
              'nickname': _cloudSync.identity.nickname,
            }),
          )
          .timeout(_config.requestTimeout);
      if (resp.statusCode != 200) return null;
      return _decodeRoomOrNull(resp.body);
    } on Exception catch (error) {
      debugPrint('Failed to send duel progress: $error');
      return null;
    }
  }

  @override
  Stream<DuelRoomSnapshot> watchRoom(String roomCode) {
    final controller = StreamController<DuelRoomSnapshot>();
    final code = roomCode.trim().toUpperCase();
    var closed = false;
    WebSocket? socket;
    Timer? pollTimer;

    void startFallbackPolling() {
      if (closed || pollTimer != null) return;
      pollTimer = Timer.periodic(const Duration(milliseconds: 1200), (_) async {
        if (closed) return;
        final snap = await fetchRoomState(code);
        if (!closed && snap != null && !controller.isClosed) {
          controller.add(snap);
        }
      });
    }

    Future<void> connect() async {
      if (kIsWeb || !_config.isEnabled || !_cloudSync.isEnabled) {
        startFallbackPolling();
        return;
      }
      try {
        final base = _config.apiBaseUrl;
        final wsBase = base.startsWith('https://')
            ? 'wss://${base.substring(8)}'
            : (base.startsWith('http://')
                ? 'ws://${base.substring(7)}'
                : base);
        final id = _cloudSync.identity;
        final uri = Uri.parse(
          '$wsBase/v1/duel/$code/ws?playerId=${Uri.encodeQueryComponent(id.playerId)}&token=${Uri.encodeQueryComponent(id.secretToken)}',
        );
        socket = await WebSocket.connect(
          uri.toString(),
          headers: _cloudSync.buildAuthHeaders(),
        ).timeout(const Duration(seconds: 6));

        if (closed) {
          await socket?.close();
          return;
        }

        socket!.listen(
          (dynamic raw) {
            if (closed || raw is! String) return;
            final decoded = jsonDecode(raw);
            if (decoded is Map<String, dynamic> &&
                decoded['type'] == 'room_state' &&
                decoded['room'] is Map<String, dynamic>) {
              final snap = DuelRoomSnapshot.fromJson(
                decoded['room'] as Map<String, dynamic>,
              );
              if (!controller.isClosed) controller.add(snap);
            }
          },
          onDone: () {
            if (!closed) startFallbackPolling();
          },
          onError: (_) {
            if (!closed) startFallbackPolling();
          },
          cancelOnError: true,
        );
      } catch (error) {
        debugPrint('Duel WebSocket fallback to HTTP poll: $error');
        startFallbackPolling();
      }
    }

    unawaited(connect());

    controller.onCancel = () async {
      closed = true;
      pollTimer?.cancel();
      await socket?.close();
    };

    return controller.stream;
  }

  DuelRoomSnapshot _decodeRoomOrThrow(http.Response resp) {
    final decoded = _tryDecodeMap(resp.body);
    if (resp.statusCode == 200 && decoded?['room'] is Map<String, dynamic>) {
      return DuelRoomSnapshot.fromJson(decoded!['room'] as Map<String, dynamic>);
    }
    final err = decoded?['error'];
    final code = err is Map<String, dynamic>
        ? (err['code'] as String?) ?? 'DUEL_ERROR'
        : 'DUEL_ERROR';
    final msg = err is Map<String, dynamic>
        ? (err['message'] as String?) ?? 'Düello odası açılamadı.'
        : 'Düello odası açılamadı (HTTP ${resp.statusCode}).';
    throw DuelRoomException(msg, code: code);
  }

  DuelRoomSnapshot? _decodeRoomOrNull(String raw) {
    final decoded = _tryDecodeMap(raw);
    if (decoded?['room'] is Map<String, dynamic>) {
      return DuelRoomSnapshot.fromJson(decoded!['room'] as Map<String, dynamic>);
    }
    return null;
  }

  Map<String, dynamic>? _tryDecodeMap(String raw) {
    try {
      final decoded = jsonDecode(raw);
      return decoded is Map<String, dynamic> ? decoded : null;
    } catch (_) {
      return null;
    }
  }
}
