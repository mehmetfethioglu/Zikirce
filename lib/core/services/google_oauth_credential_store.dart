import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../database/hasibu_database.dart';
import '../security/hasibu_security_service.dart';
import 'cloud_sync_models.dart';

class GoogleOAuthCredentialStore {
  static const String googleUserInfoEndpoint = 'https://www.googleapis.com/oauth2/v3/userinfo';
  static const String googleDriveAboutEndpoint = 'https://www.googleapis.com/drive/v3/about?fields=user';
  static const String googleTokenEndpoint = 'https://oauth2.googleapis.com/token';

  static const String defaultIhasibuClientId = String.fromEnvironment('HASIBU_GOOGLE_CLIENT_ID', defaultValue: '489201025131-sbm03iptselfqu4peaaoq02b2vieki5p.apps.googleusercontent.com');
  static const String defaultIhasibuWebClientId = String.fromEnvironment('HASIBU_GOOGLE_WEB_CLIENT_ID', defaultValue: '489201025131-psj7ukl89v09oeev4dj77lskkktrs1l3.apps.googleusercontent.com');
  static const String defaultIhasibuIosClientId = String.fromEnvironment('HASIBU_GOOGLE_IOS_CLIENT_ID', defaultValue: '489201025131-p0vi3e2bpvdlrgaen2l20ron7ik544de.apps.googleusercontent.com');
  static const String _compileTimeOAuthClientSecret = String.fromEnvironment('HASIBU_GOOGLE_CLIENT_SECRET', defaultValue: '');

  static const String _kAccessToken = 'hasibu_gdrive_access_token';
  static const String _kRefreshToken = 'hasibu_gdrive_refresh_token';
  static const String _kWorkspaceKey = 'hasibu_workspace_sync_key_v1';
  static const String _kWorkspaceKeyMode = 'hasibu_workspace_key_mode_v1';
  static const String _kOAuthClientId = 'hasibu_google_oauth_client_id';
  static const String _kOAuthClientSecret = 'hasibu_google_oauth_client_secret';
  static const String _kLastSyncedGmailAccount = 'hasibu_last_synced_gmail_account';

  final HasibuDatabase db;
  final FlutterSecureStorage secureStorage;
  final Dio dio;
  final void Function(String warning)? onWarning;
  Future<String?> Function()? mobileSilentRefreshCallback;

  GoogleOAuthCredentialStore({
    required this.db,
    required this.secureStorage,
    required this.dio,
    this.onWarning,
    this.mobileSilentRefreshCallback,
  });

  void _warn(Object e, [String? ctx]) {
    onWarning?.call(e.toString());
    if (ctx != null) debugPrint('GoogleDriveSyncService: $ctx: $e');
  }

  Future<String> _readKey(String key, [String? ctx]) async {
    try {
      return (await secureStorage.read(key: key) ?? '').trim();
    } catch (e) {
      _warn(e, ctx);
      return '';
    }
  }

  Future<void> _writeKey(String key, String value, [String? ctx]) async {
    try {
      await secureStorage.write(key: key, value: value);
    } catch (e) {
      _warn(e, ctx);
    }
  }

  Future<void> _deleteKeys(List<String> keys, [String? ctx]) async {
    try {
      for (final key in keys) {
        await secureStorage.delete(key: key);
      }
    } catch (e) {
      _warn(e, ctx);
    }
  }

  Future<void> saveOAuthTokens({required String accessToken, String? refreshToken, String? workspaceKey}) async {
    await secureStorage.write(key: _kAccessToken, value: accessToken.trim());
    await HasibuSecurityService.saveGoogleOAuthToken(accessToken.trim());
    if (refreshToken != null && refreshToken.trim().isNotEmpty) {
      await secureStorage.write(key: _kRefreshToken, value: refreshToken.trim());
    }
    if (workspaceKey != null && workspaceKey.trim().isNotEmpty) await saveWorkspaceKey(workspaceKey.trim());
  }

  Future<CloudEncryptionKeyMode> getCloudEncryptionKeyMode() async =>
      await _readKey(_kWorkspaceKeyMode) == 'custom'
          ? CloudEncryptionKeyMode.customPassphrase
          : CloudEncryptionKeyMode.accountAuto;

  Future<void> saveWorkspaceKey(String workspaceKey) async {
    final trimmed = workspaceKey.trim();
    if (trimmed.isEmpty) return;
    await HasibuSecurityService.saveWorkspaceSyncKey(trimmed);
    await _writeKey(_kWorkspaceKey, trimmed, 'saveWorkspaceKey uyarısı');
    await _writeKey(_kWorkspaceKeyMode, 'custom', 'saveWorkspaceKey uyarısı');
  }

  Future<void> saveCloudSyncPassphrase(String passphrase) async {
    final trimmed = passphrase.trim();
    if (trimmed.isNotEmpty) await saveWorkspaceKey(HasibuSecurityService.derivePassphraseWorkspaceKey(trimmed));
  }

  Future<void> useAutomaticAccountEncryption() =>
      _writeKey(_kWorkspaceKeyMode, 'account_auto', 'useAutomaticAccountEncryption uyarısı');

  Future<({String key, String envelopeKeyMode})> resolveActiveEncryptionKey({String? profileId, String? gmailOverride}) async {
    final mode = await _readKey(_kWorkspaceKeyMode);
    final storedRaw = await _readKey(_kWorkspaceKey);
    final settings = db.getCompanySettings();
    final effectiveProfile = CloudSyncSlug.normalizeProfileId(profileId ?? settings.cloudProfileId);
    final effectiveGmail = (gmailOverride ?? settings.syncGmailAccount).trim();

    if (mode == 'custom' && storedRaw.isNotEmpty) return (key: storedRaw, envelopeKeyMode: 'passphrase');
    if (effectiveGmail.isNotEmpty && mode != 'custom') {
      return (key: HasibuSecurityService.deriveAccountWorkspaceKey(googleEmail: effectiveGmail, cloudProfileId: effectiveProfile), envelopeKeyMode: 'account_auto');
    }
    final fallback = storedRaw.isNotEmpty ? storedRaw : await HasibuSecurityService.getOrCreateWorkspaceSyncKey();
    return (key: fallback, envelopeKeyMode: 'workspace_key');
  }

  Future<String> getWorkspaceKey({String? profileId}) async => (await resolveActiveEncryptionKey(profileId: profileId)).key;
  Future<String> readLegacyWorkspaceKey() => _readKey(_kWorkspaceKey);
  Future<String> getRefreshToken() => _readKey(_kRefreshToken);
  Future<String> getLastSyncedGmailAccount() async => (await _readKey(_kLastSyncedGmailAccount, 'getLastSyncedGmailAccount uyarısı')).toLowerCase();

  Future<String?> getAccessToken() async {
    final token = await _readKey(_kAccessToken, 'getAccessToken uyarısı');
    if (token.isNotEmpty) return token;
    final fallback = await HasibuSecurityService.readGoogleOAuthToken();
    return fallback.isEmpty ? null : fallback;
  }

  Future<void> clearTokens() async {
    await _deleteKeys(const <String>[_kAccessToken, _kRefreshToken], 'clearTokens uyarısı');
    await HasibuSecurityService.saveGoogleOAuthToken('');
  }

  Future<void> setLastSyncedGmailAccount(String email) async {
    final clean = email.trim().toLowerCase();
    if (clean.isNotEmpty) await _writeKey(_kLastSyncedGmailAccount, clean, 'setLastSyncedGmailAccount uyarısı');
  }

  Future<void> resetWorkspaceEncryptionToAccountAuto() async {
    await _deleteKeys(const <String>[_kWorkspaceKey], 'resetWorkspaceEncryptionToAccountAuto uyarısı');
    await _writeKey(_kWorkspaceKeyMode, 'account_auto', 'resetWorkspaceEncryptionToAccountAuto uyarısı');
    await HasibuSecurityService.saveWorkspaceSyncKey('');
  }

  static ({String clientId, String clientSecret})? _parseGoogleClientJsonString(String raw) {
    final trimmed = raw.trim();
    if (!trimmed.startsWith('{')) return null;
    try {
      final decoded = jsonDecode(trimmed);
      if (decoded is! Map<String, dynamic>) return null;
      final section = decoded['installed'] ?? decoded['web'] ?? decoded;
      if (section is! Map<String, dynamic>) return null;
      final cid = (section['client_id'] ?? '').toString().trim();
      final csec = (section['client_secret'] ?? '').toString().trim();
      return (cid.isNotEmpty || csec.isNotEmpty) ? (clientId: cid, clientSecret: csec) : null;
    } catch (e) {
      debugPrint('GoogleDriveSyncService: _parseGoogleClientJsonString ayrıştırma uyarısı: $e');
      return null;
    }
  }

  static ({String clientId, String clientSecret})? discoverGoogleClientCredentialsInDirectories(
    List<Directory> directories, {
    String? expectedClientId,
  }) {
    final targetId = (expectedClientId ?? '').trim();
    final candidates = <File>[];
    for (final dir in directories) {
      try {
        if (!dir.existsSync()) continue;
        candidates.addAll(dir.listSync().whereType<File>().where((f) {
          final name = p.basename(f.path).toLowerCase();
          return name.startsWith('client_secret') && name.endsWith('.json');
        }));
      } catch (e) {
        debugPrint('GoogleDriveSyncService: client_secret tarama uyarısı (${dir.path}): $e');
      }
    }
    candidates.sort((a, b) => b.lastModifiedSync().compareTo(a.lastModifiedSync()));
    for (final file in candidates) {
      try {
        final parsed = _parseGoogleClientJsonString(file.readAsStringSync());
        if (parsed == null || parsed.clientId.isEmpty) continue;
        if (targetId.isNotEmpty && parsed.clientId != targetId) continue;
        return parsed;
      } catch (e) {
        debugPrint('GoogleDriveSyncService: client_secret okuma uyarısı (${file.path}): $e');
      }
    }
    return null;
  }

  static Future<({String clientId, String clientSecret})?> _tryDiscoverLocalGoogleClientJson({String? expectedClientId}) async {
    final dirs = <Directory>[];
    try {
      dirs.add(await getApplicationSupportDirectory());
    } catch (e) {
      debugPrint('GoogleDriveSyncService: uygulama destek dizini alınamadı: $e');
    }
    final userProfile = Platform.isWindows ? (Platform.environment['USERPROFILE'] ?? '') : '';
    if (userProfile.isNotEmpty) dirs.add(Directory(p.join(userProfile, 'Downloads')));
    return discoverGoogleClientCredentialsInDirectories(dirs, expectedClientId: (expectedClientId ?? defaultIhasibuClientId).trim());
  }

  Future<void> saveOAuthClientCredentials({required String clientId, String? clientSecret}) async {
    var cleanId = clientId.trim();
    var cleanSec = (clientSecret ?? '').trim();
    for (final raw in <String>[cleanId, cleanSec]) {
      final parsed = _parseGoogleClientJsonString(raw);
      if (parsed == null) continue;
      if (parsed.clientId.isNotEmpty && (raw == cleanId || cleanId.isEmpty)) cleanId = parsed.clientId;
      if (parsed.clientSecret.isNotEmpty) cleanSec = parsed.clientSecret;
    }
    if (cleanId.isNotEmpty) await _writeKey(_kOAuthClientId, cleanId, 'saveOAuthClientCredentials uyarısı');
    if (cleanSec.isNotEmpty && !cleanSec.contains('****')) {
      await _writeKey(_kOAuthClientSecret, cleanSec, 'saveOAuthClientCredentials uyarısı');
    }
  }

  static String _extractGoogleProjectNumber(String clientId) {
    final dash = clientId.trim().indexOf('-');
    if (dash <= 0) return '';
    final prefix = clientId.trim().substring(0, dash);
    return RegExp(r'^\d+$').hasMatch(prefix) ? prefix : '';
  }

  static bool isCompatibleIhasibuClientId(String clientId) {
    final trimmed = clientId.trim();
    if (trimmed.isEmpty) return false;
    final expectedProject = _extractGoogleProjectNumber(defaultIhasibuClientId);
    if (expectedProject.isEmpty) return true;
    final candidateProject = _extractGoogleProjectNumber(trimmed);
    return candidateProject.isNotEmpty && candidateProject == expectedProject;
  }

  Future<String> getSavedOAuthClientId() async {
    final stored = await _readKey(_kOAuthClientId, 'getSavedOAuthClientId okuma uyarısı');
    if (stored.isNotEmpty) {
      if (isCompatibleIhasibuClientId(stored)) return stored;
      debugPrint('GoogleDriveSyncService: Eski OAuth Client ID ($stored) temizlendi.');
      await _deleteKeys(const <String>[_kOAuthClientId, _kOAuthClientSecret]);
    }
    final defaultId = defaultIhasibuClientId.trim();
    final discovered = await _tryDiscoverLocalGoogleClientJson(expectedClientId: defaultId);
    return (discovered != null && discovered.clientId.isNotEmpty) ? discovered.clientId : defaultId;
  }

  Future<String> getSavedOAuthClientSecret() async {
    final storedId = await _readKey(_kOAuthClientId, 'getSavedOAuthClientSecret okuma uyarısı');
    if (storedId.isNotEmpty && !isCompatibleIhasibuClientId(storedId)) {
      await _deleteKeys(const <String>[_kOAuthClientId, _kOAuthClientSecret]);
    } else {
      final stored = await _readKey(_kOAuthClientSecret, 'getSavedOAuthClientSecret okuma uyarısı');
      if (stored.isNotEmpty && !stored.contains('****')) return stored;
    }
    final compileTimeSecret = _compileTimeOAuthClientSecret.trim();
    if (compileTimeSecret.isNotEmpty && !compileTimeSecret.contains('****')) return compileTimeSecret;
    final discovered = await _tryDiscoverLocalGoogleClientJson(expectedClientId: await getSavedOAuthClientId());
    if (discovered != null && discovered.clientSecret.isNotEmpty && !discovered.clientSecret.contains('****')) {
      return discovered.clientSecret;
    }
    return '';
  }

  Future<({String accessToken, String refreshToken})?> _postTokenForm(Map<String, dynamic> payload) async {
    final resp = await dio.post<Map<String, dynamic>>(
      googleTokenEndpoint,
      data: payload,
      options: Options(contentType: Headers.formUrlEncodedContentType, responseType: ResponseType.json),
    );
    final data = resp.data;
    if (resp.statusCode != 200 || data == null) return null;
    final access = (data['access_token'] as String?)?.trim() ?? '';
    final refresh = (data['refresh_token'] as String?)?.trim() ?? '';
    if (access.isEmpty) return null;
    await saveOAuthTokens(accessToken: access, refreshToken: refresh.isEmpty ? null : refresh);
    return (accessToken: access, refreshToken: refresh);
  }

  Future<({String accessToken, String refreshToken, String error})> exchangeAuthorizationCode({
    required String code,
    required String clientId,
    String? clientSecret,
    required String codeVerifier,
    required String redirectUri,
  }) async {
    try {
      final tokens = await _postTokenForm(<String, dynamic>{
        'code': code.trim(),
        'client_id': clientId.trim(),
        'code_verifier': codeVerifier,
        'grant_type': 'authorization_code',
        'redirect_uri': redirectUri,
        if (clientSecret != null && clientSecret.trim().isNotEmpty) 'client_secret': clientSecret.trim(),
      });
      if (tokens != null) return (accessToken: tokens.accessToken, refreshToken: tokens.refreshToken, error: '');
      return (accessToken: '', refreshToken: '', error: 'Google Token sunucusu beklenen yanıtı döndürmedi.');
    } on DioException catch (e) {
      final errData = e.response?.data;
      final detail = errData is Map ? '${errData['error'] ?? ''}: ${errData['error_description'] ?? ''}' : (e.message ?? 'Bilinmeyen hata');
      return (accessToken: '', refreshToken: '', error: 'OAuth 2.0 kod takası başarısız ($detail). Masaüstü (Desktop) istemcisi için Client Secret gerekiyorsa girdiğinizden emin olun.');
    } catch (e) {
      return (accessToken: '', refreshToken: '', error: 'OAuth 2.0 kod takası hatası: $e');
    }
  }

  Future<String?> refreshAccessToken() async {
    try {
      final refreshToken = await _readKey(_kRefreshToken);
      if (refreshToken.isEmpty) {
        if (mobileSilentRefreshCallback == null) return null;
        final silent = (await mobileSilentRefreshCallback!() ?? '').trim();
        if (silent.isEmpty) return null;
        await saveOAuthTokens(accessToken: silent);
        return silent;
      }
      final clientId = await getSavedOAuthClientId();
      if (clientId.isEmpty) return null;
      final clientSecret = await getSavedOAuthClientSecret();
      return (await _postTokenForm(<String, dynamic>{
        'client_id': clientId,
        'refresh_token': refreshToken,
        'grant_type': 'refresh_token',
        if (clientSecret.isNotEmpty) 'client_secret': clientSecret,
      }))?.accessToken;
    } catch (e) {
      _warn(e, 'refreshAccessToken uyarısı');
      return null;
    }
  }

  Future<GoogleTokenVerificationResult> verifyGoogleAccessToken(String rawToken) async {
    final token = rawToken.trim();
    if (token.isEmpty) return const GoogleTokenVerificationResult(isValid: false, errorMessage: 'OAuth 2.0 erişim anahtarı (Access Token) boş.');
    final authOpts = Options(headers: {HttpHeaders.authorizationHeader: 'Bearer $token'});
    try {
      final resp = await dio.get<Map<String, dynamic>>(googleUserInfoEndpoint, options: authOpts);
      if (resp.statusCode == 200 && resp.data != null) {
        return GoogleTokenVerificationResult(isValid: true, email: (resp.data!['email'] as String?)?.trim() ?? '', displayName: (resp.data!['name'] as String?)?.trim() ?? '');
      }
    } catch (e) {
      _warn(e, 'userinfo atlandı, drive/v3/about denenecek');
    }
    try {
      final resp = await dio.get<Map<String, dynamic>>(googleDriveAboutEndpoint, options: authOpts);
      final userMap = resp.data?['user'] as Map<String, dynamic>?;
      if (resp.statusCode == 200 && resp.data != null) {
        return GoogleTokenVerificationResult(isValid: true, email: (userMap?['emailAddress'] as String?)?.trim() ?? '', displayName: (userMap?['displayName'] as String?)?.trim() ?? '');
      }
    } on DioException catch (e) {
      final code = e.response?.statusCode;
      return GoogleTokenVerificationResult(
        isValid: false,
        errorMessage: (code == 401 || code == 403) ? 'Google API anahtarı reddetti (HTTP $code). Anahtar geçersiz veya süresi dolmuş.' : 'Google sunucusuna ulaşılamadı: ${e.message}',
      );
    } catch (e) {
      return GoogleTokenVerificationResult(isValid: false, errorMessage: 'Google doğrulama hatası: $e');
    }
    return const GoogleTokenVerificationResult(isValid: false, errorMessage: 'Google OAuth 2.0 erişim anahtarı doğrulanamadı.');
  }
}
