import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

import '../../core/config/cloud_config.dart';
import '../models/cloud_models.dart';
import '../models/player_progress.dart';
import 'cloud_account_service.dart';
import 'cloud_sync_service.dart';
import 'oauth_token_provider.dart';

class HttpCloudAccountService implements CloudAccountService {
  HttpCloudAccountService({
    required SharedPreferences sharedPreferences,
    required http.Client httpClient,
    required CloudSyncService cloudSyncService,
    required OAuthTokenProvider oauthTokenProvider,
    CloudConfig cloudConfig = CloudConfig.production,
  })  : _prefs = sharedPreferences,
        _client = httpClient,
        _cloudSync = cloudSyncService,
        _oauth = oauthTokenProvider,
        _config = cloudConfig;

  static const _statusCacheKey = 'cuhela_account_status_v1';

  final SharedPreferences _prefs;
  final http.Client _client;
  final CloudSyncService _cloudSync;
  final OAuthTokenProvider _oauth;
  final CloudConfig _config;

  @override
  bool supportsOAuthProvider(AuthProviderType provider) =>
      _oauth.supportsProvider(provider);

  @override
  CloudAccountStatus get cachedStatus {
    final raw = _prefs.getString(_statusCacheKey);
    if (raw == null || raw.isEmpty) return const CloudAccountStatus();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return CloudAccountStatus.fromJson(decoded);
      }
    } on FormatException catch (error) {
      debugPrint('Ignored corrupt cached account status: $error');
    }
    return const CloudAccountStatus();
  }

  Future<void> _saveCachedStatus(CloudAccountStatus status) async {
    await _prefs.setString(
      _statusCacheKey,
      jsonEncode({
        'hasRecoveryCode': status.hasRecoveryCode,
        'linkedProviders': [
          for (final item in status.linkedProviders)
            {
              'provider': item.provider.apiName,
              'emailHint': item.emailHint,
              'linkedAt': item.linkedAtMs,
            },
        ],
      }),
    );
  }

  int _localUpdatedAtMs() =>
      _prefs.getInt(HttpCloudSyncService.localUpdatedAtPrefKey) ??
      DateTime.now().millisecondsSinceEpoch;

  @override
  Future<CloudAccountStatus> fetchAccountStatus() async {
    if (!_config.isEnabled) return cachedStatus;
    try {
      final uri = Uri.parse('${_config.apiBaseUrl}/v1/auth/status');
      final resp = await _client
          .get(uri, headers: _cloudSync.buildAuthHeaders())
          .timeout(_config.requestTimeout);
      if (resp.statusCode != 200) return cachedStatus;
      final decoded = _tryDecodeMap(resp.body);
      if (decoded == null) return cachedStatus;
      final status = CloudAccountStatus.fromJson(decoded);
      await _saveCachedStatus(status);
      return status;
    } on Exception catch (error) {
      debugPrint('Failed to fetch account status: $error');
      return cachedStatus;
    }
  }

  @override
  Future<CloudAuthResult> linkOrRestoreWithOAuth(
    AuthProviderType provider,
    PlayerProgress localProgress,
  ) async {
    if (!_config.isEnabled) {
      return const CloudAuthResult(
        status: CloudAuthActionStatus.notConfigured,
        message: 'Bulut eşitleme kapalı.',
      );
    }

    final tokenRes = await _oauth.fetchIdToken(provider);
    if (!tokenRes.isSuccess) {
      return _mapTokenFetchFailure(provider, tokenRes);
    }

    try {
      final resp = await _postJson(
        '/v1/auth/oauth',
        headers: _cloudSync.buildAuthHeaders(),
        body: {
          'provider': provider.apiName,
          'idToken': tokenRes.idToken,
          'nickname': _cloudSync.identity.nickname,
          'updatedAt': _localUpdatedAtMs(),
          'progress': localProgress.toJson(),
        },
      );
      final decoded = _tryDecodeMap(resp.body);
      if (resp.statusCode != 200 || decoded == null) {
        return _mapOAuthHttpError(provider, resp.statusCode, decoded);
      }
      return _handleAuthSuccessResponse(decoded, fallbackProvider: provider);
    } on Exception catch (error) {
      debugPrint('OAuth link/restore request failed: $error');
      return CloudAuthResult(
        status: CloudAuthActionStatus.error,
        provider: provider,
        message: 'Bağlantı sağlanamadı. Lütfen internetinizi kontrol edin.',
      );
    }
  }

  CloudAuthResult _mapTokenFetchFailure(
    AuthProviderType provider,
    OAuthTokenFetchResult tokenRes,
  ) {
    if (tokenRes.cancelled) {
      return CloudAuthResult(
        status: CloudAuthActionStatus.cancelled,
        provider: provider,
      );
    }
    if (tokenRes.notConfigured) {
      return CloudAuthResult(
        status: CloudAuthActionStatus.notConfigured,
        provider: provider,
        message: tokenRes.errorMessage,
      );
    }
    return CloudAuthResult(
      status: CloudAuthActionStatus.error,
      provider: provider,
      message: tokenRes.errorMessage ?? 'Kimlik doğrulaması başarısız.',
    );
  }

  CloudAuthResult _mapOAuthHttpError(
    AuthProviderType provider,
    int statusCode,
    Map<String, dynamic>? decoded,
  ) {
    if (_extractErrorCode(decoded) == 'AUTH_NOT_CONFIGURED') {
      return CloudAuthResult(
        status: CloudAuthActionStatus.notConfigured,
        provider: provider,
        message: 'Sunucuda ${provider.displayLabel} girişi yapılandırılmamış.',
      );
    }
    return CloudAuthResult(
      status: CloudAuthActionStatus.error,
      provider: provider,
      message: _extractErrorMessage(decoded) ??
          'Sunucu doğrulaması başarısız ($statusCode).',
    );
  }

  @override
  Future<bool> unlinkProvider(AuthProviderType provider) async {
    if (!_config.isEnabled) return false;
    try {
      final resp = await _postJson(
        '/v1/auth/unlink',
        headers: _cloudSync.buildAuthHeaders(),
        body: {'provider': provider.apiName},
      );
      if (resp.statusCode != 200) return false;
      final decoded = _tryDecodeMap(resp.body);
      if (decoded != null) {
        await _saveCachedStatus(
          CloudAccountStatus.fromJson({
            ...decoded,
            'hasRecoveryCode': cachedStatus.hasRecoveryCode,
          }),
        );
      }
      return true;
    } on Exception catch (error) {
      debugPrint('Failed to unlink provider: $error');
      return false;
    }
  }

  @override
  Future<RecoveryCodeResult> generateRecoveryCode(
    PlayerProgress localProgress,
  ) async {
    if (!_config.isEnabled) {
      return const RecoveryCodeResult(message: 'Bulut eşitleme kapalı.');
    }
    try {
      final resp = await _postJson(
        '/v1/auth/recovery-code',
        headers: _cloudSync.buildAuthHeaders(),
        body: {
          'nickname': _cloudSync.identity.nickname,
          'updatedAt': _localUpdatedAtMs(),
          'progress': localProgress.toJson(),
        },
      );
      final decoded = _tryDecodeMap(resp.body);
      if (resp.statusCode != 200 || decoded == null) {
        return RecoveryCodeResult(
          message: _extractErrorMessage(decoded) ??
              'Kurtarma kodu üretilemedi (${resp.statusCode}).',
        );
      }
      final code = decoded['recoveryCode'] as String?;
      final createdAt = (decoded['createdAt'] as num?)?.toInt();
      if (code == null || code.isEmpty) {
        return const RecoveryCodeResult(message: 'Sunucu geçersiz yanıt döndürdü.');
      }
      await _saveCachedStatus(
        CloudAccountStatus(
          linkedProviders: cachedStatus.linkedProviders,
          hasRecoveryCode: true,
        ),
      );
      return RecoveryCodeResult(
        recoveryCode: code,
        createdAtMs: createdAt,
        message: 'Kurtarma kodu oluşturuldu.',
      );
    } on Exception catch (error) {
      debugPrint('Recovery code generation failed: $error');
      return const RecoveryCodeResult(
        message: 'Bağlantı sağlanamadı. Lütfen tekrar deneyin.',
      );
    }
  }

  @override
  Future<CloudAuthResult> restoreWithRecoveryCode(String rawCode) async {
    if (!_config.isEnabled) {
      return const CloudAuthResult(
        status: CloudAuthActionStatus.notConfigured,
        message: 'Bulut eşitleme kapalı.',
      );
    }
    final cleaned = rawCode.trim();
    if (cleaned.isEmpty) {
      return const CloudAuthResult(
        status: CloudAuthActionStatus.error,
        message: 'Lütfen kurtarma kodunu girin.',
      );
    }
    try {
      final resp = await _postJson(
        '/v1/auth/restore-code',
        headers: const {'Content-Type': 'application/json; charset=utf-8'},
        body: {'recoveryCode': cleaned},
      );
      final decoded = _tryDecodeMap(resp.body);
      if (resp.statusCode != 200 || decoded == null) {
        return CloudAuthResult(
          status: CloudAuthActionStatus.error,
          message: _extractErrorMessage(decoded) ??
              'Kurtarma kodu doğrulanamadı (${resp.statusCode}).',
        );
      }
      return _handleAuthSuccessResponse(decoded, hasRecoveryCode: true);
    } on Exception catch (error) {
      debugPrint('Recovery code restore failed: $error');
      return const CloudAuthResult(
        status: CloudAuthActionStatus.error,
        message: 'Bağlantı sağlanamadı. Lütfen internetinizi kontrol edin.',
      );
    }
  }

  @override
  Future<CloudAccountDeleteResult> deleteAccount() async {
    if (!_config.isEnabled) {
      await _prefs.remove(_statusCacheKey);
      await _cloudSync.resetIdentity();
      return const CloudAccountDeleteResult(
        ok: true,
        message: 'Yerel hesap kimliği sıfırlandı.',
      );
    }
    try {
      final uri = Uri.parse('${_config.apiBaseUrl}/v1/account');
      final resp = await _client
          .delete(uri, headers: _cloudSync.buildAuthHeaders())
          .timeout(_config.requestTimeout);
      if (resp.statusCode == 200 || resp.statusCode == 404) {
        await _prefs.remove(_statusCacheKey);
        await _cloudSync.resetIdentity();
        return const CloudAccountDeleteResult(
          ok: true,
          message: 'Hesabınız ve tüm bulut verileriniz kalıcı olarak silindi.',
        );
      }
      final decoded = _tryDecodeMap(resp.body);
      return CloudAccountDeleteResult(
        ok: false,
        message: _extractErrorMessage(decoded) ??
            'Hesap silinemedi (${resp.statusCode}). Lütfen tekrar deneyin.',
      );
    } on Exception catch (error) {
      debugPrint('Account deletion failed: $error');
      return const CloudAccountDeleteResult(
        ok: false,
        message: 'Bağlantı sağlanamadı. Lütfen internetinizi kontrol edin.',
      );
    }
  }

  Future<http.Response> _postJson(
    String path, {
    required Map<String, String> headers,
    required Map<String, dynamic> body,
  }) {
    final uri = Uri.parse('${_config.apiBaseUrl}$path');
    return _client
        .post(uri, headers: headers, body: jsonEncode(body))
        .timeout(_config.requestTimeout);
  }

  Future<CloudAuthResult> _handleAuthSuccessResponse(
    Map<String, dynamic> decoded, {
    AuthProviderType? fallbackProvider,
    bool? hasRecoveryCode,
  }) async {
    final status = decoded['status'] as String?;
    final parsedStatus = CloudAccountStatus.fromJson({
      'linkedProviders': decoded['linkedProviders'],
      'hasRecoveryCode': hasRecoveryCode ?? cachedStatus.hasRecoveryCode,
    });
    await _saveCachedStatus(parsedStatus);

    final provider =
        AuthProviderType.fromApiName(decoded['provider'] as String?) ??
            fallbackProvider;
    final emailHint = decoded['emailHint'] as String?;

    if (status != 'restored') {
      return CloudAuthResult(
        status: CloudAuthActionStatus.linked,
        provider: provider,
        emailHint: emailHint,
        linkedProviders: parsedStatus.linkedProviders,
        message: provider != null
            ? '${provider.displayLabel} hesabı bağlandı.'
            : 'Hesap bağlandı.',
      );
    }

    final playerId = decoded['playerId'] as String?;
    final secretToken = decoded['secretToken'] as String?;
    final nickname = (decoded['nickname'] as String?) ?? 'Okur';
    final updatedAt = (decoded['updatedAt'] as num?)?.toInt();
    final progress = decoded['progress'] as Map<String, dynamic>?;
    if (playerId == null || secretToken == null || progress == null) {
      return CloudAuthResult(
        status: CloudAuthActionStatus.error,
        provider: provider,
        message: 'Sunucudan eksik yedek verisi döndü.',
      );
    }

    await _cloudSync.replaceIdentity(
      CloudIdentity(
        playerId: playerId,
        secretToken: secretToken,
        nickname: nickname,
      ),
      syncedUpdatedAtMs: updatedAt,
    );

    return CloudAuthResult(
      status: CloudAuthActionStatus.restored,
      provider: provider,
      emailHint: emailHint,
      restoredNickname: nickname,
      restoredProgressJson: progress,
      linkedProviders: parsedStatus.linkedProviders,
      message: 'Yedek başarıyla geri yüklendi ($nickname).',
    );
  }

  Map<String, dynamic>? _tryDecodeMap(String body) {
    try {
      final decoded = jsonDecode(body);
      return decoded is Map<String, dynamic> ? decoded : null;
    } on FormatException {
      return null;
    }
  }

  String? _extractErrorCode(Map<String, dynamic>? body) {
    final err = body?['error'];
    return err is Map<String, dynamic> ? err['code'] as String? : null;
  }

  String? _extractErrorMessage(Map<String, dynamic>? body) {
    final err = body?['error'];
    return err is Map<String, dynamic> ? err['message'] as String? : null;
  }
}
