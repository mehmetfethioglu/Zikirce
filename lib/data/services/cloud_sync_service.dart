import 'dart:convert';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/cloud_config.dart';
import '../models/cloud_models.dart';
import '../models/league_models.dart';
import '../models/player_progress.dart';

abstract interface class CloudSyncService {
  bool get isEnabled;
  CloudIdentity get identity;
  DateTime? get lastSyncedAt;
  Map<String, String> buildAuthHeaders();
  Future<void> replaceIdentity(CloudIdentity next, {int? syncedUpdatedAtMs});
  Future<void> resetIdentity();
  Future<CloudIdentity> updateNickname(String nickname);
  Future<NicknameClaimResult> claimNickname(String nickname);
  Future<CloudSyncResult> syncProgress(PlayerProgress localProgress);
  Future<DailyLeaderboardSummary?> submitAndFetchDailyLeaderboard({
    required String dateKey,
    required int score,
    required int elapsedMs,
  });
  Future<DailyLeaderboardSummary?> fetchDailyLeaderboard({
    required String dateKey,
    String scope = 'daily',
  });
  Future<WeeklyLeagueSummary?> fetchWeeklyLeague({
    required String dateKey,
  });
}

class NoopCloudSyncService implements CloudSyncService {
  const NoopCloudSyncService();

  static const _stubIdentity = CloudIdentity(
    playerId: 'lg_local_offline',
    secretToken: 'offline_stub_token',
    nickname: 'Okur',
  );

  @override
  bool get isEnabled => false;

  @override
  CloudIdentity get identity => _stubIdentity;

  @override
  DateTime? get lastSyncedAt => null;

  @override
  Map<String, String> buildAuthHeaders() => const {};

  @override
  Future<void> replaceIdentity(
    CloudIdentity next, {
    int? syncedUpdatedAtMs,
  }) async {}

  @override
  Future<void> resetIdentity() async {}

  @override
  Future<CloudIdentity> updateNickname(String nickname) async => CloudIdentity(
        playerId: _stubIdentity.playerId,
        secretToken: _stubIdentity.secretToken,
        nickname: nickname.trim().isEmpty ? 'Okur' : nickname.trim(),
      );

  @override
  Future<NicknameClaimResult> claimNickname(String nickname) async {
    final safe = nickname.trim().isEmpty ? 'Okur' : nickname.trim();
    return NicknameClaimResult(ok: true, nickname: safe);
  }

  @override
  Future<CloudSyncResult> syncProgress(PlayerProgress localProgress) async {
    return const CloudSyncResult(
      status: CloudSyncStatus.disabled,
      message: 'Çevrimdışı mod',
    );
  }

  @override
  Future<DailyLeaderboardSummary?> submitAndFetchDailyLeaderboard({
    required String dateKey,
    required int score,
    required int elapsedMs,
  }) async =>
      null;

  @override
  Future<DailyLeaderboardSummary?> fetchDailyLeaderboard({
    required String dateKey,
    String scope = 'daily',
  }) async =>
      null;

  @override
  Future<WeeklyLeagueSummary?> fetchWeeklyLeague({
    required String dateKey,
  }) async =>
      null;
}

class HttpCloudSyncService implements CloudSyncService {
  HttpCloudSyncService({
    required SharedPreferences sharedPreferences,
    required http.Client httpClient,
    CloudConfig cloudConfig = CloudConfig.production,
  })  : _prefs = sharedPreferences,
        _client = httpClient,
        _config = cloudConfig;

  static const _playerIdKey = 'lugat_cloud_player_id_v1';
  static const _secretKey = 'lugat_cloud_secret_v1';
  static const _nicknameKey = 'lugat_cloud_nickname_v1';
  static const _lastSyncedKey = 'lugat_cloud_last_synced_v1';
  static const localUpdatedAtPrefKey = 'lugat_local_updated_at_v1';

  final SharedPreferences _prefs;
  final http.Client _client;
  final CloudConfig _config;
  CloudIdentity? _cachedIdentity;

  @override
  CloudIdentity get identity {
    if (_cachedIdentity != null) return _cachedIdentity!;
    var playerId = _prefs.getString(_playerIdKey);
    var secret = _prefs.getString(_secretKey);
    var nickname = _prefs.getString(_nicknameKey);

    if (playerId == null || playerId.length < 8) {
      playerId = 'ch_${_randomHex(12)}';
      _prefs.setString(_playerIdKey, playerId);
    }
    if (secret == null || secret.length < 16) {
      secret = _randomHex(24);
      _prefs.setString(_secretKey, secret);
    }
    if (nickname == null || nickname.trim().isEmpty) {
      final suffix = playerId.substring(playerId.length - 4).toUpperCase();
      nickname = 'Okur #$suffix';
      _prefs.setString(_nicknameKey, nickname);
    }

    _cachedIdentity = CloudIdentity(
      playerId: playerId,
      secretToken: secret,
      nickname: nickname,
    );
    return _cachedIdentity!;
  }

  @override
  bool get isEnabled => _config.isEnabled;

  @override
  DateTime? get lastSyncedAt {
    final ms = _prefs.getInt(_lastSyncedKey);
    if (ms == null || ms <= 0) return null;
    return DateTime.fromMillisecondsSinceEpoch(ms);
  }

  @override
  Future<void> replaceIdentity(
    CloudIdentity next, {
    int? syncedUpdatedAtMs,
  }) async {
    final safeNickname = next.nickname.trim().isEmpty
        ? 'Okur'
        : (next.nickname.trim().length > 24
            ? next.nickname.trim().substring(0, 24)
            : next.nickname.trim());
    final clean = CloudIdentity(
      playerId: next.playerId,
      secretToken: next.secretToken,
      nickname: safeNickname,
    );
    await _prefs.setString(_playerIdKey, clean.playerId);
    await _prefs.setString(_secretKey, clean.secretToken);
    await _prefs.setString(_nicknameKey, clean.nickname);
    await _prefs.setInt(_lastSyncedKey, DateTime.now().millisecondsSinceEpoch);
    if (syncedUpdatedAtMs != null && syncedUpdatedAtMs >= 0) {
      await _prefs.setInt(localUpdatedAtPrefKey, syncedUpdatedAtMs);
    }
    _cachedIdentity = clean;
  }

  @override
  Future<void> resetIdentity() async {
    await Future.wait([
      _prefs.remove(_playerIdKey),
      _prefs.remove(_secretKey),
      _prefs.remove(_nicknameKey),
      _prefs.remove(_lastSyncedKey),
      _prefs.remove(localUpdatedAtPrefKey),
    ]);
    _cachedIdentity = null;
  }

  @override
  Future<CloudIdentity> updateNickname(String nickname) async {
    final cleaned = nickname.trim();
    final safe = cleaned.isEmpty
        ? 'Okur'
        : (cleaned.length > 24 ? cleaned.substring(0, 24) : cleaned);
    final current = identity;
    await _prefs.setString(_nicknameKey, safe);
    _cachedIdentity = CloudIdentity(
      playerId: current.playerId,
      secretToken: current.secretToken,
      nickname: safe,
    );
    return _cachedIdentity!;
  }

  @override
  Future<NicknameClaimResult> claimNickname(String nickname) async {
    final cleaned = nickname.trim();
    final safe = cleaned.isEmpty
        ? 'Okur'
        : (cleaned.length > 24 ? cleaned.substring(0, 24) : cleaned);

    if (!_config.isEnabled) {
      final updated = await updateNickname(safe);
      return NicknameClaimResult(ok: true, nickname: updated.nickname);
    }

    try {
      final uri = Uri.parse('${_config.apiBaseUrl}/v1/profile/nickname');
      final resp = await _client
          .post(
            uri,
            headers: buildAuthHeaders(),
            body: jsonEncode({'nickname': safe}),
          )
          .timeout(_config.requestTimeout);

      if (resp.statusCode == 409) {
        String? serverMsg;
        try {
          final parsed = jsonDecode(resp.body) as Map<String, dynamic>;
          final errObj = parsed['error'];
          serverMsg = (errObj is Map<String, dynamic>
                  ? errObj['message'] as String?
                  : null) ??
              parsed['message'] as String?;
        } catch (_) {}
        return NicknameClaimResult(
          ok: false,
          nickname: identity.nickname,
          isTaken: true,
          message: serverMsg ??
              'Bu kullanıcı adı başka bir oyuncu tarafından kullanılıyor.',
        );
      }

      if (resp.statusCode == 200) {
        String accepted = safe;
        try {
          final parsed = jsonDecode(resp.body) as Map<String, dynamic>;
          final serverNick = parsed['nickname'] as String?;
          if (serverNick != null && serverNick.trim().isNotEmpty) {
            accepted = serverNick.trim();
          }
        } catch (_) {}
        final updated = await updateNickname(accepted);
        return NicknameClaimResult(ok: true, nickname: updated.nickname);
      }
    } on Exception catch (error) {
      debugPrint('Nickname claim offline fallback: $error');
    }

    final updated = await updateNickname(safe);
    return NicknameClaimResult(ok: true, nickname: updated.nickname);
  }

  @override
  Map<String, String> buildAuthHeaders() {
    final id = identity;
    return {
      'Content-Type': 'application/json; charset=utf-8',
      'X-Cuhela-Player-Id': id.playerId,
      'X-Cuhela-Token': id.secretToken,
    };
  }

  @override
  Future<CloudSyncResult> syncProgress(PlayerProgress localProgress) async {
    if (!_config.isEnabled) {
      return const CloudSyncResult(
        status: CloudSyncStatus.disabled,
        message: 'Bulut eşitleme kapalı',
      );
    }

    try {
      final id = identity;
      final localUpdatedAt = _prefs.getInt(localUpdatedAtPrefKey) ??
          DateTime.now().millisecondsSinceEpoch;
      final payload = jsonEncode({
        'nickname': id.nickname,
        'updatedAt': localUpdatedAt,
        'progress': localProgress.toJson(),
      });

      final uri = Uri.parse('${_config.apiBaseUrl}/v1/sync');
      final resp = await _client
          .put(uri, headers: buildAuthHeaders(), body: payload)
          .timeout(_config.requestTimeout);

      if (resp.statusCode != 200) {
        return CloudSyncResult(
          status: CloudSyncStatus.offlineOrError,
          message: 'Sunucu yanıtı: ${resp.statusCode}',
        );
      }

      final data = jsonDecode(resp.body) as Map<String, dynamic>;
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await _prefs.setInt(_lastSyncedKey, nowMs);

      if (data['status'] == 'cloud_newer' &&
          data['progress'] is Map<String, dynamic>) {
        final cloudUpdated = (data['updatedAt'] as num?)?.toInt() ?? nowMs;
        await _prefs.setInt(localUpdatedAtPrefKey, cloudUpdated);
        return CloudSyncResult(
          status: CloudSyncStatus.cloudNewer,
          updatedAtMs: cloudUpdated,
          cloudNickname: data['nickname'] as String?,
          cloudProgressJson: data['progress'] as Map<String, dynamic>,
          message: 'Buluttaki daha güncel kayıt indirildi',
        );
      }

      return CloudSyncResult(
        status: CloudSyncStatus.synced,
        updatedAtMs: (data['updatedAt'] as num?)?.toInt() ?? localUpdatedAt,
        message: 'İlerleme buluta güvenle yedeklendi',
      );
    } on Exception catch (error) {
      debugPrint('Cloud progress sync failed: $error');
      return const CloudSyncResult(
        status: CloudSyncStatus.offlineOrError,
        message: 'Bağlantı sağlanamadı (cihazdaki veriler güvende)',
      );
    }
  }

  @override
  Future<DailyLeaderboardSummary?> submitAndFetchDailyLeaderboard({
    required String dateKey,
    required int score,
    required int elapsedMs,
  }) async {
    if (!_config.isEnabled) return null;
    try {
      final id = identity;
      final uri = Uri.parse('${_config.apiBaseUrl}/v1/daily/score');
      final body = jsonEncode({
        'dateKey': dateKey,
        'score': score.clamp(0, 100000),
        'elapsedMs': elapsedMs.clamp(0, 3600000),
        'nickname': id.nickname,
      });
      final resp = await _client
          .post(uri, headers: buildAuthHeaders(), body: body)
          .timeout(_config.requestTimeout);
      if (resp.statusCode != 200) return null;
      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      return DailyLeaderboardSummary.fromJson(decoded);
    } on Exception catch (error) {
      debugPrint('Failed to submit daily score: $error');
      return null;
    }
  }

  @override
  Future<DailyLeaderboardSummary?> fetchDailyLeaderboard({
    required String dateKey,
    String scope = 'daily',
  }) async {
    if (!_config.isEnabled) return null;
    try {
      final id = identity;
      final scopeParam =
          scope == 'daily' ? '' : '&scope=${Uri.encodeQueryComponent(scope)}';
      final uri = Uri.parse(
        '${_config.apiBaseUrl}/v1/daily/leaderboard'
        '?date=${Uri.encodeQueryComponent(dateKey)}'
        '&playerId=${Uri.encodeQueryComponent(id.playerId)}'
        '$scopeParam',
      );
      final resp = await _client.get(uri).timeout(_config.requestTimeout);
      if (resp.statusCode != 200) return null;
      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      return DailyLeaderboardSummary.fromJson(decoded);
    } on Exception catch (error) {
      debugPrint('Failed to fetch daily leaderboard: $error');
      return null;
    }
  }

  @override
  Future<WeeklyLeagueSummary?> fetchWeeklyLeague({
    required String dateKey,
  }) async {
    if (!_config.isEnabled) return null;
    try {
      final id = identity;
      final uri = Uri.parse(
        '${_config.apiBaseUrl}/v1/league/weekly'
        '?date=${Uri.encodeQueryComponent(dateKey)}'
        '&playerId=${Uri.encodeQueryComponent(id.playerId)}',
      );
      final resp = await _client.get(uri).timeout(_config.requestTimeout);
      if (resp.statusCode != 200) return null;
      final decoded = jsonDecode(resp.body) as Map<String, dynamic>;
      return WeeklyLeagueSummary.fromJson(decoded);
    } on Exception catch (error) {
      debugPrint('Failed to fetch weekly league: $error');
      return null;
    }
  }

  String _randomHex(int byteCount) {
    final rng = Random.secure();
    final buf = StringBuffer();
    for (var i = 0; i < byteCount; i++) {
      buf.write(rng.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return buf.toString();
  }
}
