import 'package:flutter/foundation.dart';
import '../../../../core/database/hasibu_database.dart';
import '../../../../core/security/hasibu_security_service.dart';
import '../../../../core/services/google_auth_adapter.dart';
import '../../../../core/services/google_drive_sync_service.dart';
import '../../domain/pdks_models.dart';
import 'pdks_dashboard_state.dart';

/// Google (Gmail) OAuth oturumu, hesap geçişi ve bağlantı kesme akışlarını yönetir.
class PdksCloudAuthController {
  final HasibuDatabase _db;
  final GoogleDriveSyncService _syncService;
  final GoogleAuthAdapter _googleAuthAdapter;
  final PdksDashboardState Function() _readState;
  final void Function(PdksDashboardState) _writeState;
  final bool Function() _isMounted;
  final void Function() _refreshDashboard;
  final Future<void> Function() _syncWithGoogleDriveNow;

  PdksCloudAuthController({
    required HasibuDatabase db,
    required GoogleDriveSyncService syncService,
    required GoogleAuthAdapter googleAuthAdapter,
    required PdksDashboardState Function() readState,
    required void Function(PdksDashboardState) writeState,
    required bool Function() isMounted,
    required void Function() refreshDashboard,
    required Future<void> Function() syncWithGoogleDriveNow,
  })  : _db = db, _syncService = syncService, _googleAuthAdapter = googleAuthAdapter,
        _readState = readState, _writeState = writeState, _isMounted = isMounted,
        _refreshDashboard = refreshDashboard, _syncWithGoogleDriveNow = syncWithGoogleDriveNow;

  void _setSyncStatus(String message, {DriveSyncStage? stage}) {
    if (!_isMounted()) return;
    final st = _readState();
    _writeState(st.copyWith(syncStatus: st.syncStatus.copyWith(stage: stage, message: message)));
  }

  DriveSyncStatus _buildErrorStatus(String gmail, String message) => DriveSyncStatus(
        stage: DriveSyncStage.error, lastSyncTime: DateTime.now(), connectedGmail: gmail,
        isCloudApiVerified: false, isDriveFolderMirrored: false, message: message,
      );

  BrowserGoogleSignInResult _signInOutcome(BrowserGoogleSignInResult r, String gmail,
          {required bool requiresLogin, String? suggestedUser, required String msg}) =>
      BrowserGoogleSignInResult(
        success: true, accessToken: r.accessToken, refreshToken: r.refreshToken,
        email: gmail, displayName: r.displayName, requiresUserLogin: requiresLogin,
        suggestedUsername: suggestedUser, message: msg,
      );

  void _clearAuthSessionForLoginPrompt() {
    if (!_isMounted()) return;
    final st = _readState();
    _writeState(st.copyWith(
      authSession: st.authSession.copyWith(isAuthenticated: false, errorMessage: () => null)));
  }

  /// Google (Gmail) bulut eşitleme hesabını, yerel Drive klasörünü ve OAuth anahtarını doğrular ve kaydeder.
  Future<DriveSyncStatus> saveGmailSyncAccount({
    required String gmailAccount,
    required String syncFolderPath,
    String? accessToken,
    bool syncAfterVerify = false,
  }) async {
    var cleanGmail = gmailAccount.trim();
    if (cleanGmail.isNotEmpty && !cleanGmail.contains('@')) cleanGmail = '$cleanGmail@gmail.com';
    var cleanFolder = syncFolderPath.trim();
    if (cleanFolder.isEmpty) cleanFolder = GoogleDriveSyncService.detectDefaultGoogleDrivePath();

    final initial = _readState();
    _writeState(initial.copyWith(
      isCloudBusy: true,
      syncStatus: initial.syncStatus.copyWith(
        stage: DriveSyncStage.syncing, message: 'Google OAuth 2.0 & Drive bağlantısı doğrulanıyor...'),
    ));

    try {
      final tokenRes = await _handleSaveAccessToken(accessToken, cleanGmail);
      if (tokenRes.errorStatus != null) return tokenRes.errorStatus!;
      cleanGmail = tokenRes.resolvedGmail;

      if (!_isMounted()) return _readState().syncStatus;
      _db.saveCompanySettings(_readState().companySettings.copyWith(
          syncGmailAccount: cleanGmail, syncFolderPath: cleanFolder));
      if (cleanGmail.isNotEmpty) await _syncService.setLastSyncedGmailAccount(cleanGmail);
      _refreshDashboard();

      if (syncAfterVerify) {
        await _syncWithGoogleDriveNow();
        return _readState().syncStatus;
      }
      return await _verifyAndFinalizeAccount(tokenRes.tokenPreVerified);
    } catch (e) {
      debugPrint('PdksProviders: saveGmailSyncAccount hatası: $e');
      final errStatus = _buildErrorStatus(cleanGmail, 'Google bağlantı doğrulama hatası: $e');
      if (_isMounted()) _writeState(_readState().copyWith(syncStatus: errStatus));
      return errStatus;
    } finally {
      if (_isMounted()) _writeState(_readState().copyWith(isCloudBusy: false));
    }
  }

  Future<({bool tokenPreVerified, String resolvedGmail, DriveSyncStatus? errorStatus})>
      _handleSaveAccessToken(String? accessToken, String cleanGmail) async {
    if (accessToken == null) {
      return (tokenPreVerified: false, resolvedGmail: cleanGmail, errorStatus: null);
    }
    final cleanToken = accessToken.trim();
    if (cleanToken.isEmpty) {
      try {
        await _syncService.clearTokens();
      } catch (e) {
        debugPrint('PdksProviders: clearTokens uyarısı: $e');
        _setSyncStatus('Token temizleme uyarısı: $e');
      }
      return (tokenPreVerified: false, resolvedGmail: cleanGmail, errorStatus: null);
    }

    _setSyncStatus('Google OAuth 2.0 erişim anahtarı doğrulanıyor...', stage: DriveSyncStage.syncing);
    final verification = await _syncService.verifyGoogleAccessToken(cleanToken);
    if (!verification.isValid) {
      final errStatus = _buildErrorStatus(cleanGmail, verification.errorMessage);
      if (_isMounted()) _writeState(_readState().copyWith(syncStatus: errStatus));
      return (tokenPreVerified: false, resolvedGmail: cleanGmail, errorStatus: errStatus);
    }

    final resolvedGmail = verification.email.isNotEmpty ? verification.email : cleanGmail;
    try {
      await _syncService.saveOAuthTokens(accessToken: cleanToken);
    } catch (e) {
      debugPrint('PdksProviders: saveOAuthTokens uyarısı: $e');
      _setSyncStatus('Token saklama uyarısı: $e');
    }
    return (tokenPreVerified: true, resolvedGmail: resolvedGmail, errorStatus: null);
  }

  Future<DriveSyncStatus> _verifyAndFinalizeAccount(bool tokenPreVerified) async {
    final verifiedStatus = await _syncService.verifyCloudConnection(
      previousStatus: _readState().syncStatus, tokenAlreadyVerified: tokenPreVerified);
    if (!_isMounted()) return verifiedStatus;

    final resolvedEmail = verifiedStatus.connectedGmail.trim();
    if (resolvedEmail.isNotEmpty) {
      await _syncService.setLastSyncedGmailAccount(resolvedEmail);
      final settings = _readState().companySettings;
      if (resolvedEmail != settings.syncGmailAccount.trim()) {
        _db.saveCompanySettings(settings.copyWith(syncGmailAccount: resolvedEmail));
        _refreshDashboard();
      }
    }
    if (_isMounted()) _writeState(_readState().copyWith(syncStatus: verifiedStatus));
    return verifiedStatus;
  }

  /// Platforma uygun Google OAuth 2.0 akışını başlatır.
  Future<BrowserGoogleSignInResult> signInWithGoogleViaBrowser({
    String? emailHint,
    String? customClientId,
    String? customClientSecret,
    String? syncFolderPath,
    bool authenticateAppSession = false,
  }) async {
    _setSyncStatus(
      _googleAuthAdapter.isNativePlatform
          ? 'Google oturumu açılıyor, cihaz onayı bekleniyor...'
          : 'Edge tarayıcıda Google OAuth 2.0 oturumu açıldı, onay bekleniyor...',
      stage: DriveSyncStage.syncing,
    );

    final result = await _googleAuthAdapter.signIn(
      loginHintEmail: emailHint, customClientId: customClientId, customClientSecret: customClientSecret);
    if (!result.success) {
      final st = _readState();
      _writeState(st.copyWith(
        syncStatus: st.syncStatus.copyWith(stage: DriveSyncStage.error, message: result.message),
        authSession: authenticateAppSession
            ? st.authSession.copyWith(isAuthenticated: false, errorMessage: () => result.message)
            : st.authSession,
      ));
      return result;
    }

    await _saveBrowserTokens(result);
    final settings = _readState().companySettings;
    final resolvedGmail =
        result.email.isNotEmpty ? result.email : (emailHint?.trim() ?? settings.syncGmailAccount);
    final resolvedFolder = (syncFolderPath != null && syncFolderPath.trim().isNotEmpty)
        ? syncFolderPath.trim()
        : (settings.syncFolderPath.isNotEmpty
            ? settings.syncFolderPath
            : GoogleDriveSyncService.detectDefaultGoogleDrivePath());

    final isSwitching =
        await _applyAccountSwitchOrSettings(resolvedGmail, resolvedFolder, authenticateAppSession);
    if (!_isMounted()) return result;
    if (resolvedGmail.trim().isNotEmpty) {
      await _syncService.setLastSyncedGmailAccount(resolvedGmail);
    }

    final earlyOutcome = await _pullAndReconcileAfterSignIn(
        result, resolvedGmail, syncFolderPath, isSwitching, authenticateAppSession);
    if (earlyOutcome != null) return earlyOutcome;
    if (!_isMounted()) return result;

    if (authenticateAppSession) {
      final loginPrompt = _authenticateAppSessionFromGoogle(result, resolvedGmail);
      if (loginPrompt != null) return loginPrompt;
    }
    return result;
  }

  Future<void> _saveBrowserTokens(BrowserGoogleSignInResult result) async {
    if (result.accessToken.trim().isEmpty) return;
    try {
      await _syncService.saveOAuthTokens(
        accessToken: result.accessToken,
        refreshToken: result.refreshToken.trim().isEmpty ? null : result.refreshToken,
      );
    } catch (e) {
      debugPrint('PdksProviders: saveOAuthTokens oturum uyarısı: $e');
      _setSyncStatus('OAuth token saklama hatası: $e');
    }
  }

  Future<bool> _applyAccountSwitchOrSettings(
      String resolvedGmail, String resolvedFolder, bool authenticateAppSession) async {
    final prevSettingsGmail = _readState().companySettings.syncGmailAccount.trim().toLowerCase();
    final prevStoredGmail = (await _syncService.getLastSyncedGmailAccount()).trim().toLowerCase();
    final effectivePrevGmail = prevSettingsGmail.isNotEmpty ? prevSettingsGmail : prevStoredGmail;
    final normalizedNew = resolvedGmail.trim().toLowerCase();
    final isSwitching = effectivePrevGmail.isNotEmpty &&
        normalizedNew.isNotEmpty &&
        effectivePrevGmail != normalizedNew;

    if (isSwitching) {
      await _syncService.resetWorkspaceEncryptionToAccountAuto();
      await _syncService.clearLocalAppSupportMirrors();
      _syncService.clearRuntimeSyncCaches();
      _db.resetForCloudAccountSwitch(
        newGmailAccount: resolvedGmail, syncFolderPath: resolvedFolder, previousGmailAccount: effectivePrevGmail);
      if (!_isMounted()) return true;
      final st = _readState();
      _writeState(st.copyWith(
        branchInboxStatuses: const <BranchInboxDeviceStatus>[],
        lastRestoreSummary: () => null,
        authSession: authenticateAppSession ? const AuthSession() : st.authSession,
      ));
      _refreshDashboard();
      return true;
    }

    _db.saveCompanySettings(_readState().companySettings.copyWith(
        syncGmailAccount: resolvedGmail, syncFolderPath: resolvedFolder));
    _refreshDashboard();
    return false;
  }

  Future<BrowserGoogleSignInResult?> _pullAndReconcileAfterSignIn(
    BrowserGoogleSignInResult result,
    String resolvedGmail,
    String? syncFolderPath,
    bool isSwitching,
    bool authenticateAppSession,
  ) async {
    final pullRes = await _syncService.restoreFromCloud(
      mode: CloudRestoreMode.merge, isEmployeePortalOnly: false, cloudOnly: isSwitching,
      skipDriveFolderFallback:
          isSwitching && (syncFolderPath == null || syncFolderPath.trim().isEmpty),
    );
    if (!_isMounted()) return result;
    _refreshDashboard();

    final isMissingRemote = isSwitching &&
        pullRes.summary == null &&
        !pullRes.status.isDecryptionKeyMismatch &&
        pullRes.status.stage == DriveSyncStage.error &&
        pullRes.status.message.contains('bulunamadı');

    if (pullRes.status.stage == DriveSyncStage.error && !isMissingRemote) {
      if (_isMounted()) _writeState(_readState().copyWith(syncStatus: pullRes.status));
      if (authenticateAppSession) _clearAuthSessionForLoginPrompt();
      return _signInOutcome(result, resolvedGmail,
          requiresLogin: authenticateAppSession, msg: pullRes.status.message);
    }

    var finalStatus = pullRes.status;
    if (pullRes.summary == null) {
      finalStatus = isSwitching
          ? DriveSyncStatus(
              stage: DriveSyncStage.synced, lastSyncTime: DateTime.now(), connectedGmail: resolvedGmail,
              isCloudApiVerified: result.accessToken.trim().isNotEmpty, isDriveFolderMirrored: false,
              cloudProfileId: _readState().companySettings.cloudProfileId, lastOperation: 'account_switch',
              message:
                  'Google bulut oturumu açıldı ($resolvedGmail). Bulutta henüz yedek bulunamadı; temiz çalışma alanı hazır.',
            )
          : await _syncService.pushToCloud(
              deviceName: 'Hasibu İlk Bulut Eşitleme', force: true, operationLabel: 'sync');
    }
    if (finalStatus.connectedGmail.trim().isEmpty && resolvedGmail.isNotEmpty) {
      finalStatus = finalStatus.copyWith(connectedGmail: resolvedGmail);
    }
    if (_isMounted()) _writeState(_readState().copyWith(syncStatus: finalStatus));
    return null;
  }

  BrowserGoogleSignInResult? _authenticateAppSessionFromGoogle(
      BrowserGoogleSignInResult result, String resolvedGmail) {
    final activeUsers = _readState().appUsers.where((u) => u.isActive).toList(growable: false);
    if (activeUsers.isNotEmpty) {
      AppUserAccount? matched;
      final targetEmail = resolvedGmail.trim().toLowerCase();
      if (targetEmail.isNotEmpty) {
        for (final u in activeUsers) {
          if ((u.linkedGmail ?? '').trim().toLowerCase() == targetEmail) {
            matched = u;
            break;
          }
        }
      }
      _clearAuthSessionForLoginPrompt();
      return _signInOutcome(
        result, resolvedGmail, requiresLogin: true, suggestedUser: matched?.username,
        msg:
            'Google bulut oturumu açık ($resolvedGmail). Devam etmek için kullanıcı adınız ve parolanızla giriş yapın.',
      );
    }

    HasibuSecurityService.setFlagSecureEnabled(true);
    final disp = result.displayName.trim().isNotEmpty
        ? '${result.displayName.trim()} ($resolvedGmail)'
        : (resolvedGmail.isNotEmpty ? resolvedGmail : 'Google Yönetici');
    _writeState(_readState().copyWith(
      authSession: AuthSession(
        isAuthenticated: true,
        username: resolvedGmail.isNotEmpty ? resolvedGmail : 'google_admin',
        displayName: disp,
        role: UserRole.admin,
        allowedModules: HasibuModule.activePhaseModules,
      ),
      activeModule: HasibuModule.pdksHr,
      selectedBranchId: () => null,
    ));
    _refreshDashboard();
    return null;
  }

  /// Bağlı Google (Gmail) hesabının bağlantısını keser.
  Future<void> disconnectGmailSyncAccount() async {
    final previousGmail = _readState().companySettings.syncGmailAccount.trim();
    if (previousGmail.isNotEmpty) await _syncService.setLastSyncedGmailAccount(previousGmail);
    _db.saveCompanySettings(_readState().companySettings.copyWith(syncGmailAccount: ''));
    try {
      await _googleAuthAdapter.signOut();
    } catch (e) {
      debugPrint('PdksProviders: disconnect signOut uyarısı: $e');
    }
    try {
      await _syncService.clearTokens();
    } catch (e) {
      debugPrint('PdksProviders: disconnect clearTokens uyarısı: $e');
      _setSyncStatus('Token silme uyarısı: $e');
    }
    _syncService.clearRuntimeSyncCaches();
    if (!_isMounted()) return;
    _refreshDashboard();
    _writeState(_readState().copyWith(
      branchInboxStatuses: const <BranchInboxDeviceStatus>[],
      syncStatus: const DriveSyncStatus(
        stage: DriveSyncStage.idle, connectedGmail: '', message: 'Google hesap bağlantısı kaldırıldı.'),
    ));
  }
}
