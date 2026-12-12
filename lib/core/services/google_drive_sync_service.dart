import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import '../../features/pdks/domain/pdks_models.dart';
import '../database/hasibu_database.dart';
import '../security/hasibu_security_service.dart';
import 'branch_inbox_drive_service.dart';
import 'cloud_sync_models.dart';
import 'google_drive_file_transport.dart';
import 'google_oauth_browser_flow.dart';
import 'google_oauth_credential_store.dart';

export 'cloud_sync_models.dart';

/// Google Drive Bulut Yedekleme ve Cihazlar Arası Senkronizasyon Motoru.
/// [SYNC-01], [SYNC-02], [SYNC-03]:
/// - Açık JSON yerine `AES-256-GCM` şifreleme katmanı (`hasibu_sync.enc`) kullanılır.
/// - Yönetici (`hasibu_master_vault.enc`) ve Personel (`hasibu_portal_queue.enc`) paketleri izole edilir.
/// - OAuth belirteçleri ve Şirket Çalışma Alanı Anahtarı (Workspace Key) yalnızca `FlutterSecureStorage` içinde tutulur.
class GoogleDriveSyncService {
  static const String backupFileName = GoogleDriveFileTransport.backupFileName;
  static const String masterVaultFileName =
      GoogleDriveFileTransport.masterVaultFileName;
  static const String portalQueueFileName =
      GoogleDriveFileTransport.portalQueueFileName;
  static const String branchInboxPrefix =
      BranchInboxDriveService.branchInboxPrefix;
  static const String branchCommandsPrefix =
      BranchInboxDriveService.branchCommandsPrefix;
  static const String _legacyBackupFileName =
      GoogleDriveFileTransport.legacyBackupFileName;

  static const int preferredLoopbackPort =
      GoogleOAuthBrowserFlow.preferredLoopbackPort;
  static const String defaultIhasibuClientId =
      GoogleOAuthCredentialStore.defaultIhasibuClientId;
  static const String defaultIhasibuWebClientId =
      GoogleOAuthCredentialStore.defaultIhasibuWebClientId;
  static const String defaultIhasibuIosClientId =
      GoogleOAuthCredentialStore.defaultIhasibuIosClientId;

  static String normalizeCloudProfileId(String? raw) =>
      CloudSyncSlug.normalizeProfileId(raw);

  static String normalizeDeviceSlug(String? raw) =>
      CloudSyncSlug.normalizeDeviceSlug(raw);

  static String branchInboxFileNameForDevice({
    required String deviceSlug,
    String? profileId,
  }) =>
      BranchInboxDriveService.branchInboxFileNameForDevice(
        deviceSlug: deviceSlug,
        profileId: profileId,
      );

  static String branchCommandsFileNameForDevice({
    required String deviceSlug,
    String? profileId,
  }) =>
      BranchInboxDriveService.branchCommandsFileNameForDevice(
        deviceSlug: deviceSlug,
        profileId: profileId,
      );

  static String? parseBranchInboxDeviceSlug(
    String fileName, {
    String? profileId,
  }) =>
      BranchInboxDriveService.parseBranchInboxDeviceSlug(
        fileName,
        profileId: profileId,
      );

  static String backupFileNameForProfile(String? profileId) {
    final slug = normalizeCloudProfileId(profileId);
    return slug == 'default' ? backupFileName : 'hasibu_sync_$slug.enc';
  }

  static String masterVaultFileNameForProfile(String? profileId) {
    final slug = normalizeCloudProfileId(profileId);
    return slug == 'default'
        ? masterVaultFileName
        : 'hasibu_master_vault_$slug.enc';
  }

  static String portalQueueFileNameForProfile(String? profileId) {
    final slug = normalizeCloudProfileId(profileId);
    return slug == 'default'
        ? portalQueueFileName
        : 'hasibu_portal_queue_$slug.enc';
  }

  static String? parseProfileIdFromFileName(String fileName) =>
      GoogleDriveFileTransport.parseProfileIdFromFileName(fileName);

  static ({String clientId, String clientSecret})?
      discoverGoogleClientCredentialsInDirectories(
    List<Directory> directories, {
    String? expectedClientId,
  }) =>
          GoogleOAuthCredentialStore.discoverGoogleClientCredentialsInDirectories(
            directories,
            expectedClientId: expectedClientId,
          );

  static bool isCompatibleIhasibuClientId(String clientId) =>
      GoogleOAuthCredentialStore.isCompatibleIhasibuClientId(clientId);

  static String detectDefaultGoogleDrivePath() =>
      GoogleDriveFileTransport.detectDefaultGoogleDrivePath();

  final HasibuDatabase db;
  final FlutterSecureStorage _secureStorage;
  final Dio _dio;
  final bool _usesDefaultHttpClient;

  late final GoogleOAuthCredentialStore _credentialStore;
  late final GoogleOAuthBrowserFlow _browserFlow;
  late final GoogleDriveFileTransport _transport;
  late final BranchInboxDriveService _branchInboxService;

  DateTime _lastSyncAttempt = DateTime.fromMillisecondsSinceEpoch(0);
  String? _lastPayloadHash;
  DriveSyncStatus? _lastCachedStatus;
  String? _lastSyncWarning;
  Future<String?> Function()? _mobileSilentRefreshCallback;
  Future<void> Function(DriveSyncStatus status, {String? exportedAtIso})?
      _watermarkObserver;

  FlutterSecureStorage get secureStorage => _secureStorage;
  String? get lastSyncWarning => _lastSyncWarning;

  void setWatermarkObserver(
    Future<void> Function(DriveSyncStatus status, {String? exportedAtIso})? cb,
  ) =>
      _watermarkObserver = cb;

  /// Mobil platformda (`google_sign_in`) sessiz token yenileme geri çağrısını bağlar.
  void setMobileTokenRefresher(Future<String?> Function()? cb) {
    _mobileSilentRefreshCallback = cb;
    _credentialStore.mobileSilentRefreshCallback = cb;
  }

  bool get isCloudApiBlockedByTestBinding =>
      _usesDefaultHttpClient &&
      HttpOverrides.current != null &&
      (HttpOverrides.current.runtimeType.toString().contains('Mock') ||
          HttpOverrides.current.runtimeType.toString().contains('Test'));

  GoogleDriveSyncService({
    required this.db,
    FlutterSecureStorage? secureStorage,
    Dio? dio,
  })  : _secureStorage = secureStorage ?? const FlutterSecureStorage(),
        _usesDefaultHttpClient = dio == null,
        _dio = dio ??
            Dio(
              BaseOptions(
                connectTimeout: const Duration(seconds: 8),
                receiveTimeout: const Duration(seconds: 12),
              ),
            ) {
    void recordWarning(String warning) => _lastSyncWarning = warning;
    _credentialStore = GoogleOAuthCredentialStore(
      db: db,
      secureStorage: _secureStorage,
      dio: _dio,
      onWarning: recordWarning,
      mobileSilentRefreshCallback: _mobileSilentRefreshCallback,
    );
    _browserFlow = GoogleOAuthBrowserFlow(
      credentialStore: _credentialStore,
      onWarning: recordWarning,
    );
    _transport = GoogleDriveFileTransport(
      dio: _dio,
      refreshTokenCallback: _credentialStore.refreshAccessToken,
      onWarning: recordWarning,
    );
    _branchInboxService = BranchInboxDriveService(
      db: db,
      credentialStore: _credentialStore,
      transport: _transport,
      onWarning: recordWarning,
    );
  }

  Future<void> saveOAuthTokens({
    required String accessToken,
    String? refreshToken,
    String? workspaceKey,
  }) =>
      _credentialStore.saveOAuthTokens(
        accessToken: accessToken,
        refreshToken: refreshToken,
        workspaceKey: workspaceKey,
      );

  Future<CloudEncryptionKeyMode> getCloudEncryptionKeyMode() =>
      _credentialStore.getCloudEncryptionKeyMode();

  Future<void> saveWorkspaceKey(String workspaceKey) =>
      _credentialStore.saveWorkspaceKey(workspaceKey);

  Future<void> saveCloudSyncPassphrase(String passphrase) =>
      _credentialStore.saveCloudSyncPassphrase(passphrase);

  Future<void> useAutomaticAccountEncryption() =>
      _credentialStore.useAutomaticAccountEncryption();

  Future<({String key, String envelopeKeyMode})> resolveActiveEncryptionKey({
    String? profileId,
    String? gmailOverride,
  }) =>
      _credentialStore.resolveActiveEncryptionKey(
        profileId: profileId,
        gmailOverride: gmailOverride,
      );

  Future<String> getWorkspaceKey({String? profileId}) =>
      _credentialStore.getWorkspaceKey(profileId: profileId);

  Future<String?> getAccessToken() => _credentialStore.getAccessToken();

  Future<void> clearTokens() async {
    await _credentialStore.clearTokens();
    _lastCachedStatus = null;
  }

  Future<String> getLastSyncedGmailAccount() =>
      _credentialStore.getLastSyncedGmailAccount();

  Future<void> setLastSyncedGmailAccount(String email) =>
      _credentialStore.setLastSyncedGmailAccount(email);

  Future<void> resetWorkspaceEncryptionToAccountAuto() =>
      _credentialStore.resetWorkspaceEncryptionToAccountAuto();

  Future<void> clearLocalAppSupportMirrors() =>
      _transport.clearLocalAppSupportMirrors(
        branchInboxPrefix: branchInboxPrefix,
      );

  void clearRuntimeSyncCaches() {
    _lastCachedStatus = null;
    _lastPayloadHash = null;
    _branchInboxService.clearRuntimeSyncCaches();
  }

  Future<void> saveOAuthClientCredentials({
    required String clientId,
    String? clientSecret,
  }) =>
      _credentialStore.saveOAuthClientCredentials(
        clientId: clientId,
        clientSecret: clientSecret,
      );

  Future<String> getSavedOAuthClientId() =>
      _credentialStore.getSavedOAuthClientId();

  Future<String> getSavedOAuthClientSecret() =>
      _credentialStore.getSavedOAuthClientSecret();

  Future<({String accessToken, String refreshToken, String error})>
      exchangeAuthorizationCodeForToken({
    required String code,
    required String clientId,
    String? clientSecret,
    required String codeVerifier,
    required String redirectUri,
  }) =>
          _credentialStore.exchangeAuthorizationCode(
            code: code,
            clientId: clientId,
            clientSecret: clientSecret,
            codeVerifier: codeVerifier,
            redirectUri: redirectUri,
          );

  Future<String?> refreshAccessToken() =>
      _credentialStore.refreshAccessToken();

  Future<GoogleTokenVerificationResult> verifyGoogleAccessToken(
    String rawToken,
  ) =>
      _credentialStore.verifyGoogleAccessToken(rawToken);

  Future<BrowserGoogleSignInResult> startInteractiveBrowserGoogleSignIn({
    String? loginHintEmail,
    String? customClientId,
    String? customClientSecret,
    Duration timeout = const Duration(seconds: 120),
    List<String> extraScopes = const <String>[],
  }) =>
      _browserFlow.startInteractiveBrowserGoogleSignIn(
        loginHintEmail: loginHintEmail,
        customClientId: customClientId,
        customClientSecret: customClientSecret,
        timeout: timeout,
        extraScopes: extraScopes,
      );

  Future<String> openSyncFolderInExplorer([String? customFolder]) {
    final settings = db.getCompanySettings();
    return _transport.openSyncFolderInExplorer(
      customFolder ?? settings.syncFolderPath,
    );
  }

  /// Yerel SQLite veritabanını arka plan izolatında serileştirir,
  /// [SYNC-01] & [SYNC-02] uyarınca `AES-256-GCM` ile şifreler.
  Future<DriveSyncStatus> pushToCloud({
    String deviceName = 'İşyeri Laptop (Merkez)',
    bool force = false,
    bool isEmployeePortalOnly = false,
    String? employeeCardNo,
    String? profileId,
    String operationLabel = 'backup',
  }) async {
    final now = DateTime.now();
    final settings = db.getCompanySettings();
    final gmail = settings.syncGmailAccount.trim();
    final effectiveProfileId =
        normalizeCloudProfileId(profileId ?? settings.cloudProfileId);
    final primaryFileName = backupFileNameForProfile(effectiveProfileId);
    final masterFileName = masterVaultFileNameForProfile(effectiveProfileId);
    final portalFileName = portalQueueFileNameForProfile(effectiveProfileId);

    if (!force &&
        _lastCachedStatus != null &&
        _lastCachedStatus!.cloudProfileId == effectiveProfileId &&
        now.difference(_lastSyncAttempt) < const Duration(seconds: 10)) {
      return _lastCachedStatus!;
    }

    final keySpec = await resolveActiveEncryptionKey(
      profileId: effectiveProfileId,
    );
    final encryptedMasterPayload =
        await HasibuSecurityService.encryptSyncJsonPayload(
      db.exportCloudSnapshot(deviceName: deviceName),
      workspaceKey: keySpec.key,
      vaultRole: 'master_vault',
      keyMode: keySpec.envelopeKeyMode,
    );
    final encryptedPortalPayload =
        await HasibuSecurityService.encryptSyncJsonPayload(
      db.exportPortalQueueSnapshot(
        deviceName: deviceName,
        employeeCardNo: employeeCardNo,
      ),
      workspaceKey: keySpec.key,
      vaultRole: 'portal_queue',
      keyMode: keySpec.envelopeKeyMode,
    );

    final primaryEncryptedPayload =
        isEmployeePortalOnly ? encryptedPortalPayload : encryptedMasterPayload;
    final payloadBytes = utf8.encode(primaryEncryptedPayload);
    final hash = sha256.convert(payloadBytes).toString().substring(0, 12);
    final cacheKey = '${effectiveProfileId}_$hash';

    if (!force && cacheKey == _lastPayloadHash && _lastCachedStatus != null) {
      return _lastCachedStatus!.copyWith(
        lastSyncTime: now,
        lastHash: hash,
        cloudProfileId: effectiveProfileId,
        lastOperation: operationLabel,
      );
    }

    final effectiveFolder = await _transport.resolveEffectiveSyncFolder(settings.syncFolderPath);
    final mirrorOutcome = await _transport.writeLocalMirror(
      primaryEncryptedPayload, effectiveFolder,
      primaryFileName: primaryFileName, masterFileName: masterFileName, portalFileName: portalFileName,
      masterVaultEncrypted: isEmployeePortalOnly ? null : encryptedMasterPayload,
      portalQueueEncrypted: encryptedPortalPayload,
    );
    _lastSyncAttempt = now;
    _lastPayloadHash = cacheKey;
    return _uploadAndFinalizePush(
      now: now, deviceName: deviceName, gmail: gmail, effectiveProfileId: effectiveProfileId,
      primaryFileName: primaryFileName, targetRemoteName: isEmployeePortalOnly ? portalFileName : primaryFileName,
      primaryEncryptedPayload: primaryEncryptedPayload, payloadBytes: payloadBytes, hash: hash,
      operationLabel: operationLabel, mirrorOutcome: mirrorOutcome,
    );
  }

  DriveSyncStatus _buildPushStatus({
    required DriveSyncStage stage,
    required DateTime now,
    required String deviceName,
    required String hash,
    required String gmail,
    required bool isCloudApiVerified,
    required bool isDriveFolderMirrored,
    required String syncedFilePath,
    required int syncedBytes,
    required String effectiveProfileId,
    required String operationLabel,
    required String message,
  }) =>
      DriveSyncStatus(
        stage: stage,
        lastSyncTime: now,
        lastDeviceName: deviceName,
        lastHash: hash,
        connectedGmail: gmail,
        isCloudApiVerified: isCloudApiVerified,
        isDriveFolderMirrored: isDriveFolderMirrored,
        syncedFilePath: syncedFilePath,
        syncedBytes: syncedBytes,
        cloudProfileId: effectiveProfileId,
        lastOperation: operationLabel,
        message: message,
      );

  Future<DriveSyncStatus> _uploadAndFinalizePush({
    required DateTime now,
    required String deviceName,
    required String gmail,
    required String effectiveProfileId,
    required String primaryFileName,
    required String targetRemoteName,
    required String primaryEncryptedPayload,
    required List<int> payloadBytes,
    required String hash,
    required String operationLabel,
    required MirrorWriteOutcome mirrorOutcome,
  }) async {
    String? token;
    try {
      token = await getAccessToken();
    } catch (e) {
      _lastSyncWarning = e.toString();
      debugPrint('GoogleDriveSyncService: getAccessToken hatası: $e');
    }
    final cleanToken = (token ?? '').trim();
    if (cleanToken.startsWith('ya29.')) {
      try {
        await _transport.runWithTokenRefresh<void>(
          cleanToken,
          (activeToken) => _transport.uploadEncryptedPayload(
            activeToken,
            targetRemoteName: targetRemoteName,
            primaryEncryptedPayload: primaryEncryptedPayload,
            payloadBytes: payloadBytes,
            now: now,
          ),
        );
        final status = _buildPushStatus(
          stage: DriveSyncStage.synced, now: now, deviceName: deviceName, hash: hash, gmail: gmail,
          isCloudApiVerified: true, isDriveFolderMirrored: mirrorOutcome.wroteDriveFolder,
          syncedFilePath: mirrorOutcome.primaryPath, syncedBytes: payloadBytes.length,
          effectiveProfileId: effectiveProfileId, operationLabel: operationLabel,
          message: 'Google Drive AES-256-GCM (${gmail.isEmpty ? "OAuth 2.0" : gmail} • Profil: $effectiveProfileId) buluta şifreli yüklendi (#$hash • ${(payloadBytes.length / 1024).toStringAsFixed(1)} KB)',
        );
        _lastCachedStatus = status;
        await _watermarkObserver?.call(status);
        return status;
      } catch (e) {
        _lastSyncWarning = e.toString();
        return _finalizeMirrorOrOfflinePush(
          now: now, deviceName: deviceName, gmail: gmail, effectiveProfileId: effectiveProfileId,
          primaryFileName: primaryFileName, hash: hash, operationLabel: operationLabel,
          mirrorOutcome: mirrorOutcome, apiUploadFailed: true,
        );
      }
    }
    return _finalizeMirrorOrOfflinePush(
      now: now, deviceName: deviceName, gmail: gmail, effectiveProfileId: effectiveProfileId,
      primaryFileName: primaryFileName, hash: hash, operationLabel: operationLabel,
      mirrorOutcome: mirrorOutcome, apiUploadFailed: false,
    );
  }

  Future<DriveSyncStatus> _finalizeMirrorOrOfflinePush({
    required DateTime now,
    required String deviceName,
    required String gmail,
    required String effectiveProfileId,
    required String primaryFileName,
    required String hash,
    required String operationLabel,
    required MirrorWriteOutcome mirrorOutcome,
    required bool apiUploadFailed,
  }) async {
    if (mirrorOutcome.wroteDriveFolder) {
      final msg = apiUploadFailed
          ? 'Google API anahtarı süresi doldu ancak Google Drive klasörüne AES-256-GCM şifreli eşitlendi (${mirrorOutcome.driveFilePath} • #$hash)'
          : 'Google Drive Klasörüne AES-256-GCM şifreli eşitlendi (${mirrorOutcome.driveFilePath} • #$hash • ${(mirrorOutcome.bytesWritten / 1024).toStringAsFixed(1)} KB)';
      final status = _buildPushStatus(
        stage: DriveSyncStage.synced, now: now, deviceName: deviceName, hash: hash, gmail: gmail,
        isCloudApiVerified: false, isDriveFolderMirrored: true, syncedFilePath: mirrorOutcome.driveFilePath,
        syncedBytes: mirrorOutcome.bytesWritten, effectiveProfileId: effectiveProfileId,
        operationLabel: operationLabel, message: msg,
      );
      _lastCachedStatus = status;
      await _watermarkObserver?.call(status);
      return status;
    }
    final offlineMsg = apiUploadFailed
        ? 'Google Drive API yüklemesi başarısız. Yalnızca yerel AES-256-GCM şifreli yedek alındı (#$hash).'
        : gmail.isNotEmpty
            ? 'Google OAuth 2.0 girişi doğrulanmadı ($gmail). Yerel AES-256-GCM yedek alındı ($primaryFileName • #$hash).'
            : 'Yerel AES-256-GCM şifreli yedek alındı ($primaryFileName • #$hash). Google OAuth 2.0 veya Drive klasörü bağlandığında buluta eşitlenir.';
    final status = _buildPushStatus(
      stage: DriveSyncStage.offlineSaved, now: now, deviceName: deviceName, hash: hash, gmail: gmail,
      isCloudApiVerified: false, isDriveFolderMirrored: false, syncedFilePath: mirrorOutcome.localFilePath,
      syncedBytes: mirrorOutcome.bytesWritten, effectiveProfileId: effectiveProfileId,
      operationLabel: operationLabel, message: offlineMsg,
    );
    _lastCachedStatus = status;
    return status;
  }

  /// Google Drive'dan (veya yerel paylaşılan `.enc` yedek dosyasından) seçili profilin
  /// şifreli paketini indirip `AES-256-GCM` şifresini çözer ve yerel SQLite ile birleştirir.
  Future<({DriveSyncStatus status, CloudRestoreSummary? summary})> restoreFromCloud({
    String? profileId,
    CloudRestoreMode mode = CloudRestoreMode.merge,
    bool isEmployeePortalOnly = false,
    bool cloudOnly = false,
    String? overrideWorkspaceKey,
    bool skipDriveFolderFallback = false,
  }) async {
    final now = DateTime.now();
    final settings = db.getCompanySettings();
    final gmail = settings.syncGmailAccount.trim();
    final effectiveProfileId = normalizeCloudProfileId(profileId ?? settings.cloudProfileId);
    final primaryFileName = backupFileNameForProfile(effectiveProfileId);

    try {
      final fetched = await _fetchRestoreSource(
        settings: settings, effectiveProfileId: effectiveProfileId, primaryFileName: primaryFileName,
        isEmployeePortalOnly: isEmployeePortalOnly, cloudOnly: cloudOnly, skipDriveFolderFallback: skipDriveFolderFallback,
      );
      final rawPayload = fetched.rawPayload;
      if (rawPayload == null || rawPayload.isEmpty) {
        return _handleEmptyRestoreSource(
          now: now, gmail: gmail, effectiveProfileId: effectiveProfileId, primaryFileName: primaryFileName,
          mode: mode, isEmployeePortalOnly: isEmployeePortalOnly, cloudOnly: cloudOnly,
          skipDriveFolderFallback: skipDriveFolderFallback, overrideWorkspaceKey: overrideWorkspaceKey,
          cloudApiAuthExpired: fetched.cloudApiAuthExpired, isDirectGoogleApiToken: fetched.isDirectGoogleApiToken,
        );
      }
      final decoded = await _decryptRestorePayload(
        rawPayload: rawPayload, effectiveProfileId: effectiveProfileId,
        gmail: gmail, overrideWorkspaceKey: overrideWorkspaceKey,
      );
      if (decoded == null) {
        return (
          status: DriveSyncStatus(
            stage: DriveSyncStage.error, lastSyncTime: now, connectedGmail: gmail,
            isCloudApiVerified: fetched.fromCloudApi, isDriveFolderMirrored: fetched.fromDriveFolder,
            cloudProfileId: effectiveProfileId, lastOperation: 'restore', isDecryptionKeyMismatch: true,
            message: 'Bulut yedeği çözülemedi: Bu yedek farklı bir Bulut Şifreleme Parolası veya Çalışma Alanı Anahtarı (Workspace Key) ile şifrelenmiş. Ortak parolanızı veya diğer cihazdan aldığınız anahtarı girip tekrar deneyin.',
          ),
          summary: null,
        );
      }
      return _applyRestoreAndBuildStatus(
        decoded: decoded, rawPayload: rawPayload, now: now, gmail: gmail, effectiveProfileId: effectiveProfileId,
        mode: mode, isEmployeePortalOnly: isEmployeePortalOnly, skipDriveFolderFallback: skipDriveFolderFallback,
        overrideWorkspaceKey: overrideWorkspaceKey, fromCloudApi: fetched.fromCloudApi,
        fromDriveFolder: fetched.fromDriveFolder, cloudApiAuthExpired: fetched.cloudApiAuthExpired, sourcePath: fetched.sourcePath,
      );
    } catch (e) {
      return (
        status: DriveSyncStatus(
          stage: DriveSyncStage.error, lastSyncTime: now, connectedGmail: gmail,
          cloudProfileId: effectiveProfileId, lastOperation: 'restore', message: 'Buluttan yükleme hatası: $e',
        ),
        summary: null,
      );
    }
  }

  Future<({String? rawPayload, bool fromCloudApi, bool fromDriveFolder, bool cloudApiAuthExpired, bool isDirectGoogleApiToken, String sourcePath})> _fetchRestoreSource({
    required CompanySettings settings,
    required String effectiveProfileId,
    required String primaryFileName,
    required bool isEmployeePortalOnly,
    required bool cloudOnly,
    required bool skipDriveFolderFallback,
  }) async {
    final masterFileName = masterVaultFileNameForProfile(effectiveProfileId);
    final portalFileName = portalQueueFileNameForProfile(effectiveProfileId);
    final preferredFile = isEmployeePortalOnly ? portalFileName : primaryFileName;
    String? token;
    try {
      token = await getAccessToken();
      if ((token ?? '').trim().isEmpty && _mobileSilentRefreshCallback != null) token = await refreshAccessToken();
    } catch (e) {
      _lastSyncWarning = e.toString();
      debugPrint('GoogleDriveSyncService: getAccessToken indirme uyarısı: $e');
    }
    String? rawPayload;
    var fromCloudApi = false, fromDriveFolder = false, cloudApiAuthExpired = false, sourcePath = '';
    final cleanToken = (token ?? '').trim();
    final isDirectGoogleApiToken = cleanToken.startsWith('ya29.');
    if (isDirectGoogleApiToken) {
      final cloudRes = await _tryDownloadCloudRestore(
        cleanToken: cleanToken, preferredFile: preferredFile,
        masterFileName: masterFileName, includeLegacyDefault: effectiveProfileId == 'default',
      );
      rawPayload = cloudRes.rawPayload;
      fromCloudApi = cloudRes.fromCloudApi;
      cloudApiAuthExpired = cloudRes.authExpired;
      sourcePath = cloudRes.sourcePath;
    }
    final candidateNames = <String>[
      preferredFile,
      if (masterFileName != preferredFile) masterFileName,
      if (primaryFileName != preferredFile) primaryFileName,
      if (effectiveProfileId == 'default') _legacyBackupFileName,
    ];
    final effectiveFolder = await _transport.resolveEffectiveSyncFolder(settings.syncFolderPath);
    if ((rawPayload == null || rawPayload.isEmpty) && !skipDriveFolderFallback && effectiveFolder.isNotEmpty) {
      for (final candidateName in candidateNames) {
        final driveFile = File(p.join(effectiveFolder, candidateName));
        if (await driveFile.exists()) {
          rawPayload = await driveFile.readAsString();
          fromDriveFolder = true;
          sourcePath = driveFile.path;
          break;
        }
      }
    }
    if (!cloudOnly && (rawPayload == null || rawPayload.isEmpty)) {
      rawPayload = await _transport.readLocalMirror('', candidateNames: candidateNames);
      if (rawPayload != null && rawPayload.isNotEmpty) {
        try {
          sourcePath = p.join((await getApplicationSupportDirectory()).path, primaryFileName);
        } catch (e) {
          _lastSyncWarning = e.toString();
          sourcePath = primaryFileName;
        }
      }
    }
    return (
      rawPayload: rawPayload, fromCloudApi: fromCloudApi, fromDriveFolder: fromDriveFolder,
      cloudApiAuthExpired: cloudApiAuthExpired, isDirectGoogleApiToken: isDirectGoogleApiToken, sourcePath: sourcePath,
    );
  }

  Future<({String? rawPayload, bool fromCloudApi, bool authExpired, String sourcePath})> _tryDownloadCloudRestore({
    required String cleanToken,
    required String preferredFile,
    required String masterFileName,
    required bool includeLegacyDefault,
  }) async {
    try {
      final cloudPayload = await _transport.runWithTokenRefresh<({String rawPayload, String fileId})?>(
        cleanToken,
        (t) => _transport.downloadEncryptedPayload(t, preferredFile: preferredFile, fallbackMasterFile: masterFileName, includeLegacyDefault: includeLegacyDefault),
      );
      if (cloudPayload != null) {
        return (rawPayload: cloudPayload.rawPayload, fromCloudApi: true, authExpired: false, sourcePath: 'Google Drive Cloud (${cloudPayload.fileId})');
      }
    } on DioException catch (e) {
      _lastSyncWarning = e.toString();
      debugPrint('GoogleDriveSyncService: Bulut indirme başarısız (${e.response?.statusCode}), yerel yedeğe geçiliyor: $e');
      return (rawPayload: null, fromCloudApi: false, authExpired: e.response?.statusCode == 401, sourcePath: '');
    } catch (e) {
      _lastSyncWarning = e.toString();
      debugPrint('GoogleDriveSyncService: Bulut indirme başarısız, yerel yedeğe geçiliyor: $e');
    }
    return (rawPayload: null, fromCloudApi: false, authExpired: false, sourcePath: '');
  }

  Future<({DriveSyncStatus status, CloudRestoreSummary? summary})>
      _handleEmptyRestoreSource({
    required DateTime now,
    required String gmail,
    required String effectiveProfileId,
    required String primaryFileName,
    required CloudRestoreMode mode,
    required bool isEmployeePortalOnly,
    required bool cloudOnly,
    required bool skipDriveFolderFallback,
    required String? overrideWorkspaceKey,
    required bool cloudApiAuthExpired,
    required bool isDirectGoogleApiToken,
  }) async {
    if (!isEmployeePortalOnly) {
      final branchRes = await _tryMergeBranchInboxesOnEmpty(
        now: now, gmail: gmail, effectiveProfileId: effectiveProfileId, mode: mode,
        skipDriveFolderFallback: skipDriveFolderFallback, overrideWorkspaceKey: overrideWorkspaceKey,
        cloudApiAuthExpired: cloudApiAuthExpired,
      );
      if (branchRes != null) return branchRes;
    }
    final errMsg = cloudApiAuthExpired
        ? 'Google Drive oturum süresi doldu (401). Lütfen "Google ile Hızlı Bağlan" üzerinden yeniden giriş yapın.'
        : (cloudOnly && !isDirectGoogleApiToken)
            ? 'Google Drive OAuth 2.0 oturumu bulunamadı. Lütfen "Google ile Hızlı Bağlan" ile giriş yapın.'
            : cloudOnly
                ? 'Google Drive bulutunda "$effectiveProfileId" profiline ait şifreli yedek ($primaryFileName) bulunamadı.'
                : 'Henüz bulut veya yerel şifreli yedek dosyası bulunamadı.';
    final stage = (cloudApiAuthExpired || cloudOnly) ? DriveSyncStage.error : DriveSyncStage.idle;
    return (
      status: DriveSyncStatus(stage: stage, lastSyncTime: now, connectedGmail: gmail, cloudProfileId: effectiveProfileId, lastOperation: 'restore', message: errMsg),
      summary: null,
    );
  }

  Future<({DriveSyncStatus status, CloudRestoreSummary? summary})?> _tryMergeBranchInboxesOnEmpty({
    required DateTime now,
    required String gmail,
    required String effectiveProfileId,
    required CloudRestoreMode mode,
    required bool skipDriveFolderFallback,
    required String? overrideWorkspaceKey,
    required bool cloudApiAuthExpired,
  }) async {
    try {
      final inboxRes = await pullAndMergeBranchInboxes(
        profileId: effectiveProfileId, force: true, overrideWorkspaceKey: overrideWorkspaceKey, cloudApiOnly: skipDriveFolderFallback,
      );
      if (inboxRes.devices.isNotEmpty) {
        final branchSummary = CloudRestoreSummary(
          mode: mode, totalAppliedRecords: inboxRes.totalNewLogsInserted + inboxRes.totalUsersSynced,
          employeesCount: inboxRes.totalUsersSynced, attendanceLogsCount: inboxRes.totalNewLogsInserted,
          sourceDeviceName: inboxRes.devices.first.deviceName, cloudProfileId: effectiveProfileId,
          exportedAtIso: inboxRes.devices.first.modifiedTime?.toUtc().toIso8601String(),
        );
        final warnSuffix = inboxRes.warnings.isNotEmpty ? ' • Uyarı: ${inboxRes.warnings.join(' | ')}' : '';
        final status = DriveSyncStatus(
          stage: DriveSyncStage.synced, lastSyncTime: now, lastDeviceName: inboxRes.devices.first.deviceName,
          connectedGmail: gmail, isCloudApiVerified: inboxRes.devices.any((d) => d.remoteFileId != null),
          isDriveFolderMirrored: inboxRes.devices.any((d) => d.remoteFileId == null),
          cloudProfileId: effectiveProfileId, lastOperation: 'restore',
          message: '${inboxRes.devices.length} şube cihaz kutusu birleştirildi (${inboxRes.totalNewLogsInserted} yeni hareket, ${inboxRes.totalUsersSynced} yeni personel).$warnSuffix',
        );
        _lastCachedStatus = status;
        return (status: status, summary: branchSummary);
      }
      if (inboxRes.warnings.isNotEmpty) {
        final hasKeyMismatch = inboxRes.warnings.any((w) => w.contains('Workspace Key'));
        final hasAuthError = cloudApiAuthExpired || inboxRes.warnings.any((w) => w.contains('401') || w.contains('oturum süresi'));
        return (
          status: DriveSyncStatus(
            stage: DriveSyncStage.error, lastSyncTime: now, connectedGmail: gmail,
            cloudProfileId: effectiveProfileId, lastOperation: 'restore', isDecryptionKeyMismatch: hasKeyMismatch,
            message: hasAuthError
                ? 'Google Drive oturum süresi doldu (401). Lütfen "Google ile Hızlı Bağlan" üzerinden yeniden giriş yapın.'
                : 'Şube cihaz kutuları okunamadı: ${inboxRes.warnings.join(' | ')}',
          ),
          summary: null,
        );
      }
    } catch (e) {
      _lastSyncWarning = e.toString();
    }
    return null;
  }

  Future<Map<String, dynamic>?> _decryptRestorePayload({
    required String rawPayload,
    required String effectiveProfileId,
    required String gmail,
    required String? overrideWorkspaceKey,
  }) async {
    final candidateKeys = <({String key, bool saveAsCustom})>[];
    void addCandidateKey(String key, bool saveAsCustom) {
      final k = key.trim();
      if (k.isEmpty || candidateKeys.any((c) => c.key == k)) return;
      candidateKeys.add((key: k, saveAsCustom: saveAsCustom));
    }

    final cleanOverride = (overrideWorkspaceKey ?? '').trim();
    if (cleanOverride.isNotEmpty) {
      addCandidateKey(cleanOverride, true);
      addCandidateKey(
        HasibuSecurityService.derivePassphraseWorkspaceKey(cleanOverride),
        true,
      );
    } else {
      final activeSpec = await resolveActiveEncryptionKey(profileId: effectiveProfileId);
      addCandidateKey(activeSpec.key, false);
      if (HasibuSecurityService.readEnvelopeKeyMode(rawPayload) == 'account_auto' &&
          gmail.isNotEmpty) {
        addCandidateKey(
          HasibuSecurityService.deriveAccountWorkspaceKey(
            googleEmail: gmail,
            cloudProfileId: effectiveProfileId,
          ),
          false,
        );
      }
      if (await getCloudEncryptionKeyMode() != CloudEncryptionKeyMode.customPassphrase) {
        addCandidateKey(await _credentialStore.readLegacyWorkspaceKey(), false);
      }
    }

    for (final candidate in candidateKeys) {
      try {
        final decoded = await HasibuSecurityService.decryptSyncJsonPayload(
          rawPayload,
          workspaceKey: candidate.key,
        );
        if (candidate.saveAsCustom) await saveWorkspaceKey(candidate.key);
        return decoded;
      } on SecretBoxAuthenticationError {
        continue;
      }
    }
    return null;
  }

  Future<({DriveSyncStatus status, CloudRestoreSummary? summary})>
      _applyRestoreAndBuildStatus({
    required Map<String, dynamic> decoded,
    required String rawPayload,
    required DateTime now,
    required String gmail,
    required String effectiveProfileId,
    required CloudRestoreMode mode,
    required bool isEmployeePortalOnly,
    required bool skipDriveFolderFallback,
    required String? overrideWorkspaceKey,
    required bool fromCloudApi,
    required bool fromDriveFolder,
    required bool cloudApiAuthExpired,
    required String sourcePath,
  }) async {
    final summary = db.restoreCloudSnapshot(decoded, mode: mode);
    var extraBranchNewLogs = 0, extraBranchUsers = 0;
    var branchWarnings = const <String>[];
    if (!isEmployeePortalOnly) {
      try {
        final inboxRes = await pullAndMergeBranchInboxes(
          profileId: effectiveProfileId, force: true, overrideWorkspaceKey: overrideWorkspaceKey, cloudApiOnly: skipDriveFolderFallback,
        );
        extraBranchNewLogs = inboxRes.totalNewLogsInserted;
        extraBranchUsers = inboxRes.totalUsersSynced;
        branchWarnings = inboxRes.warnings;
      } catch (e) {
        _lastSyncWarning = e.toString();
        branchWarnings = <String>[e.toString()];
      }
    }
    final effectiveSummary = (extraBranchNewLogs > 0 || extraBranchUsers > 0)
        ? CloudRestoreSummary(
            mode: summary.mode, totalAppliedRecords: summary.totalAppliedRecords + extraBranchNewLogs + extraBranchUsers,
            branchesCount: summary.branchesCount, shiftsCount: summary.shiftsCount, departmentsCount: summary.departmentsCount,
            employeesCount: summary.employeesCount + extraBranchUsers, attendanceLogsCount: summary.attendanceLogsCount + extraBranchNewLogs,
            leaveRecordsCount: summary.leaveRecordsCount, hrRequestsCount: summary.hrRequestsCount, documentsCount: summary.documentsCount,
            appUsersCount: summary.appUsersCount, accountingCount: summary.accountingCount, sourceDeviceName: summary.sourceDeviceName,
            cloudProfileId: summary.cloudProfileId, exportedAtIso: summary.exportedAtIso,
          )
        : summary;
    final trulySynced = fromCloudApi || fromDriveFolder;
    final sourceLabel = fromCloudApi ? 'Google Drive Bulut API' : fromDriveFolder ? 'Yerel Drive Klasörü ($sourcePath)' : 'Cihaz Yerel Önbelleği';
    final branchParts = <String>[
      if (extraBranchNewLogs > 0) '$extraBranchNewLogs yeni şube hareketi',
      if (extraBranchUsers > 0) '$extraBranchUsers yeni şube personeli',
    ];
    final suffix = '${branchParts.isNotEmpty ? ' + ${branchParts.join(', ')}' : ''}'
        '${(fromDriveFolder && cloudApiAuthExpired) ? ' • Uyarı: Google Drive Bulut API oturumu süresi dolduğu için yerel Drive klasöründen yüklendi.' : ''}'
        '${branchWarnings.isNotEmpty ? ' • Şube kutusu uyarısı: ${branchWarnings.join(' | ')}' : ''}';
    final status = DriveSyncStatus(
      stage: trulySynced ? DriveSyncStage.synced : DriveSyncStage.offlineSaved,
      lastSyncTime: now, lastDeviceName: summary.sourceDeviceName, connectedGmail: gmail,
      isCloudApiVerified: fromCloudApi, isDriveFolderMirrored: fromDriveFolder,
      syncedFilePath: sourcePath, syncedBytes: utf8.encode(rawPayload).length,
      cloudProfileId: effectiveProfileId, lastOperation: 'restore',
      message: trulySynced
          ? 'Buluttan yüklendi ($sourceLabel • ${mode.label} • ${summary.sourceDeviceName} • Profil: $effectiveProfileId): ${effectiveSummary.toTurkishSummary()}$suffix'
          : 'Yerel yedekten yüklendi ($sourceLabel • ${mode.label} • ${summary.sourceDeviceName}): ${effectiveSummary.toTurkishSummary()}$suffix',
    );
    _lastCachedStatus = status;
    if (trulySynced) await _watermarkObserver?.call(status, exportedAtIso: effectiveSummary.exportedAtIso);
    return (status: status, summary: effectiveSummary);
  }

  /// Uygulama yeniden açıldığında kayıtlı Gmail, OAuth2 token / refresh token
  /// veya Google Drive masaüstü klasörü bilgisinden bulut oturumunu geri yükler.
  Future<DriveSyncStatus?> restorePersistedGoogleSession() async {
    final settings = db.getCompanySettings();
    final gmail = settings.syncGmailAccount.trim();
    if (gmail.isEmpty) return null;

    String? accessToken;
    try {
      accessToken = await getAccessToken();
    } catch (e) {
      _lastSyncWarning = e.toString();
    }
    final refreshToken = await _credentialStore.getRefreshToken();
    var folderExists = false;
    try {
      final effectiveFolder =
          await _transport.resolveEffectiveSyncFolder(settings.syncFolderPath);
      if (effectiveFolder.isNotEmpty) {
        folderExists = Directory(effectiveFolder).existsSync();
      }
    } catch (e) {
      _lastSyncWarning = e.toString();
    }

    final hasAccessToken =
        accessToken != null && accessToken.trim().startsWith('ya29.');
    if (hasAccessToken || refreshToken.isNotEmpty) {
      final status = DriveSyncStatus(
        stage: DriveSyncStage.synced,
        connectedGmail: gmail,
        isCloudApiVerified: true,
        isDriveFolderMirrored: folderExists,
        cloudProfileId: settings.cloudProfileId,
        lastOperation: 'session_restored',
        message: 'Google Bulut oturumu açık ($gmail)',
      );
      _lastCachedStatus = status;
      return status;
    }
    if (folderExists) {
      final status = DriveSyncStatus(
        stage: DriveSyncStage.synced,
        connectedGmail: gmail,
        isCloudApiVerified: false,
        isDriveFolderMirrored: true,
        cloudProfileId: settings.cloudProfileId,
        lastOperation: 'session_restored',
        message: 'Google Drive klasörü aktif ($gmail)',
      );
      _lastCachedStatus = status;
      return status;
    }
    return null;
  }

  /// Google OAuth 2.0 erişim anahtarını ve/veya yerel Google Drive klasörü yazma erişimini doğrular.
  Future<DriveSyncStatus> verifyCloudConnection({
    DriveSyncStatus? previousStatus,
    bool tokenAlreadyVerified = false,
  }) async {
    final now = DateTime.now();
    final settings = db.getCompanySettings();
    final gmail = settings.syncGmailAccount.trim();
    final effectiveProfileId = normalizeCloudProfileId(settings.cloudProfileId);
    final primaryFileName = backupFileNameForProfile(effectiveProfileId);
    final preservedTime = previousStatus?.lastSyncTime ?? now;
    final lastDevice = previousStatus?.lastDeviceName ?? 'İşyeri Laptop (Merkez)';

    try {
      final effectiveFolder =
          await _transport.resolveEffectiveSyncFolder(settings.syncFolderPath);
      final folderCheck = await _probeDriveFolderWritable(
        effectiveFolder: effectiveFolder,
        primaryFileName: primaryFileName,
        now: now,
        initialPath: previousStatus?.syncedFilePath ?? '',
        initialBytes: previousStatus?.syncedBytes ?? 0,
      );
      final apiCheck = tokenAlreadyVerified
          ? (verified: true, email: gmail, warning: '')
          : await _verifyOAuthApiToken(gmail);

      final status = _buildVerifyStatus(
        preservedTime: preservedTime, lastDevice: lastDevice, previousStatus: previousStatus,
        effectiveProfileId: effectiveProfileId, effectiveFolder: effectiveFolder,
        folderCheck: folderCheck, apiCheck: apiCheck,
      );
      _lastCachedStatus = status;
      return status;
    } catch (e) {
      _lastSyncWarning = e.toString();
      debugPrint('GoogleDriveSyncService: verifyCloudConnection hatası: $e');
      return DriveSyncStatus(
        stage: DriveSyncStage.error, lastSyncTime: preservedTime, lastDeviceName: lastDevice,
        lastHash: previousStatus?.lastHash, connectedGmail: gmail,
        syncedFilePath: previousStatus?.syncedFilePath ?? '', syncedBytes: previousStatus?.syncedBytes ?? 0,
        cloudProfileId: effectiveProfileId, lastOperation: 'verify', message: 'Bağlantı doğrulama hatası: $e',
      );
    }
  }

  DriveSyncStatus _buildVerifyStatus({
    required DateTime preservedTime,
    required String lastDevice,
    required DriveSyncStatus? previousStatus,
    required String effectiveProfileId,
    required String effectiveFolder,
    required ({bool verified, String filePath, int bytes, String warning}) folderCheck,
    required ({bool verified, String email, String warning}) apiCheck,
  }) {
    if (apiCheck.verified) {
      final accountLabel = apiCheck.email.isEmpty ? 'OAuth 2.0' : apiCheck.email;
      return DriveSyncStatus(
        stage: DriveSyncStage.synced, lastSyncTime: preservedTime, lastDeviceName: lastDevice,
        lastHash: previousStatus?.lastHash, connectedGmail: apiCheck.email,
        isCloudApiVerified: true, isDriveFolderMirrored: folderCheck.verified,
        syncedFilePath: folderCheck.filePath, syncedBytes: folderCheck.bytes,
        cloudProfileId: effectiveProfileId, lastOperation: 'verify',
        message: folderCheck.verified
            ? 'Google OAuth 2.0 ($accountLabel) ve Drive klasörü doğrulandı.'
            : 'Google OAuth 2.0 ($accountLabel) bağlantısı doğrulandı.',
      );
    }
    if (folderCheck.verified) {
      final noteSuffix = apiCheck.warning.isNotEmpty ? ' • Not: ${apiCheck.warning}' : '';
      return DriveSyncStatus(
        stage: DriveSyncStage.synced, lastSyncTime: preservedTime, lastDeviceName: lastDevice,
        lastHash: previousStatus?.lastHash, connectedGmail: apiCheck.email,
        isCloudApiVerified: false, isDriveFolderMirrored: true,
        syncedFilePath: folderCheck.filePath, syncedBytes: folderCheck.bytes,
        cloudProfileId: effectiveProfileId, lastOperation: 'verify',
        message: 'Google Drive klasörü doğrulandı ($effectiveFolder)$noteSuffix',
      );
    }
    final details = <String>[
      if (apiCheck.warning.isNotEmpty) apiCheck.warning,
      if (folderCheck.warning.isNotEmpty) folderCheck.warning,
    ].join(' • ');
    return DriveSyncStatus(
      stage: DriveSyncStage.offlineSaved, lastSyncTime: preservedTime, lastDeviceName: lastDevice,
      lastHash: previousStatus?.lastHash, connectedGmail: apiCheck.email,
      isCloudApiVerified: false, isDriveFolderMirrored: false,
      syncedFilePath: folderCheck.filePath, syncedBytes: folderCheck.bytes,
      cloudProfileId: effectiveProfileId, lastOperation: 'verify',
      message: details.isNotEmpty
          ? 'Google OAuth 2.0 veya Drive klasörü doğrulanamadı: $details'
          : 'Google OAuth 2.0 girişi veya erişilebilir bir Google Drive klasörü doğrulanamadı.',
    );
  }

  Future<({bool verified, String filePath, int bytes, String warning})>
      _probeDriveFolderWritable({
    required String effectiveFolder,
    required String primaryFileName,
    required DateTime now,
    required String initialPath,
    required int initialBytes,
  }) async {
    var verified = false;
    var warning = '';
    var filePath = initialPath;
    var bytes = initialBytes;
    if (effectiveFolder.isEmpty) {
      return (verified: false, filePath: filePath, bytes: bytes, warning: '');
    }
    try {
      final rootPrefix = p.rootPrefix(effectiveFolder);
      if (rootPrefix.isNotEmpty && !Directory(rootPrefix).existsSync()) {
        return (
          verified: false,
          filePath: filePath,
          bytes: bytes,
          warning: 'Drive sürücüsü erişilebilir değil ($rootPrefix).',
        );
      }
      final dir = Directory(effectiveFolder);
      await dir.create(recursive: true);
      final probeFile =
          File(p.join(dir.path, '.hasibu_verify_${now.microsecondsSinceEpoch}.tmp'));
      try {
        await probeFile.writeAsString('ok', flush: true);
        verified = true;
      } finally {
        if (await probeFile.exists()) {
          try {
            await probeFile.delete();
          } catch (e) {
            _lastSyncWarning = e.toString();
          }
        }
      }
      final existingFile = File(p.join(dir.path, primaryFileName));
      if (await existingFile.exists()) {
        final len = await existingFile.length();
        if (len > 0) {
          filePath = existingFile.path;
          bytes = len;
        }
      }
    } catch (e) {
      _lastSyncWarning = e.toString();
      warning = 'Drive klasörü yazma testi başarısız: $e';
    }
    return (verified: verified, filePath: filePath, bytes: bytes, warning: warning);
  }

  Future<({bool verified, String email, String warning})> _verifyOAuthApiToken(
    String gmail,
  ) async {
    var resolvedEmail = gmail;
    var apiWarning = '';
    String? token;
    try {
      token = await getAccessToken();
    } catch (e) {
      _lastSyncWarning = e.toString();
      apiWarning = e.toString();
    }
    final cleanToken = (token ?? '').trim();
    if (cleanToken.startsWith('ya29.')) {
      var verification = await verifyGoogleAccessToken(cleanToken);
      if (!verification.isValid) {
        apiWarning = verification.errorMessage;
        final refreshed = await refreshAccessToken();
        if (refreshed != null && refreshed.trim().isNotEmpty) {
          verification = await verifyGoogleAccessToken(refreshed.trim());
        }
      }
      if (verification.isValid) {
        return (
          verified: true,
          email: verification.email.isNotEmpty ? verification.email : resolvedEmail,
          warning: '',
        );
      }
      if (verification.errorMessage.isNotEmpty) apiWarning = verification.errorMessage;
      return (verified: false, email: resolvedEmail, warning: apiWarning);
    }
    final refreshed = await refreshAccessToken();
    if (refreshed != null && refreshed.trim().isNotEmpty) {
      final verification = await verifyGoogleAccessToken(refreshed.trim());
      if (verification.isValid) {
        return (
          verified: true,
          email: verification.email.isNotEmpty ? verification.email : resolvedEmail,
          warning: '',
        );
      }
      if (verification.errorMessage.isNotEmpty) apiWarning = verification.errorMessage;
    }
    return (verified: false, email: resolvedEmail, warning: apiWarning);
  }

  Future<DriveSyncStatus> pullAndReconcile({
    bool isEmployeePortalOnly = false,
  }) async {
    final result = await restoreFromCloud(
      mode: CloudRestoreMode.merge,
      isEmployeePortalOnly: isEmployeePortalOnly,
    );
    return result.status;
  }

  Future<DriveSyncStatus> pushBranchInboxSnapshot({
    required String deviceSlug,
    required int branchId,
    required String branchCode,
    required String branchName,
    required String deviceName,
    required List<AttendanceLog> logs,
    List<Map<String, dynamic>> deviceUsers = const <Map<String, dynamic>>[],
    String? profileId,
  }) =>
      _branchInboxService.pushBranchInboxSnapshot(
        deviceSlug: deviceSlug,
        branchId: branchId,
        branchCode: branchCode,
        branchName: branchName,
        deviceName: deviceName,
        logs: logs,
        deviceUsers: deviceUsers,
        profileId: profileId,
      );

  Future<({bool cloudUploaded, bool mirrorWritten})> uploadEncryptedAuxiliaryFile({
    required String fileName,
    required String encryptedPayload,
  }) =>
      _branchInboxService.uploadEncryptedAuxiliaryFile(
        fileName: fileName,
        encryptedPayload: encryptedPayload,
      );

  Future<String?> downloadEncryptedAuxiliaryFile({required String fileName}) =>
      _branchInboxService.downloadEncryptedAuxiliaryFile(fileName: fileName);

  Future<BranchInboxPullResult> pullAndMergeBranchInboxes({
    String? profileId,
    bool force = false,
    String? overrideWorkspaceKey,
    bool cloudApiOnly = false,
  }) =>
      _branchInboxService.pullAndMergeBranchInboxes(
        profileId: profileId,
        force: force,
        overrideWorkspaceKey: overrideWorkspaceKey,
        cloudApiOnly: cloudApiOnly,
      );

  /// Bağlı Google Drive hesabında ve yerel/Drive klasörlerinde bulunan yedek profillerini listeler.
  Future<List<CloudBackupProfileInfo>> listAvailableCloudBackups({
    bool includeLocalMirrors = true,
  }) async {
    final byProfile = <String, CloudBackupProfileInfo>{};
    final settings = db.getCompanySettings();
    String? token;
    try {
      token = await getAccessToken();
      if ((token ?? '').trim().isEmpty) token = await refreshAccessToken();
    } catch (e) {
      _lastSyncWarning = e.toString();
    }
    final cleanToken = (token ?? '').trim();
    if (cleanToken.startsWith('ya29.')) {
      try {
        final files = await _transport.runWithTokenRefresh<List<dynamic>>(
          cleanToken,
          _transport.listDriveFiles,
        );
        for (final raw in files) {
          if (raw is! Map) continue;
          final f = Map<String, dynamic>.from(raw);
          final name = (f['name'] as String? ?? '').trim();
          final profileId = parseProfileIdFromFileName(name);
          if (profileId == null || byProfile.containsKey(profileId)) continue;
          byProfile[profileId] = CloudBackupProfileInfo(
            profileId: profileId,
            fileName: name,
            remoteFileId: f['id'] as String?,
            modifiedTime: DateTime.tryParse((f['modifiedTime'] as String? ?? '').trim()),
            sizeBytes: int.tryParse((f['size'] ?? '0').toString()) ?? 0,
            source: 'Google Drive Bulut',
          );
        }
      } catch (e) {
        _lastSyncWarning = e.toString();
        debugPrint('GoogleDriveSyncService: listAvailableCloudBackups API uyarısı: $e');
      }
    }
    if (!includeLocalMirrors) {
      return List<CloudBackupProfileInfo>.unmodifiable(byProfile.values);
    }
    final effectiveFolder =
        await _transport.resolveEffectiveSyncFolder(settings.syncFolderPath);
    if (effectiveFolder.isNotEmpty) {
      await _transport.collectDirectoryBackupProfiles(
        Directory(effectiveFolder),
        source: 'Google Drive Klasörü',
        byProfile: byProfile,
      );
    }
    try {
      await _transport.collectDirectoryBackupProfiles(
        await getApplicationSupportDirectory(),
        source: 'Yerel Yedek',
        byProfile: byProfile,
      );
    } catch (e) {
      _lastSyncWarning = e.toString();
    }
    final sorted = byProfile.values.toList()
      ..sort((a, b) {
        if (a.modifiedTime == null && b.modifiedTime == null) {
          return a.profileId.compareTo(b.profileId);
        }
        if (a.modifiedTime == null) return 1;
        if (b.modifiedTime == null) return -1;
        return b.modifiedTime!.compareTo(a.modifiedTime!);
      });
    return List<CloudBackupProfileInfo>.unmodifiable(sorted);
  }
}
