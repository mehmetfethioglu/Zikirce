import 'dart:async';
import 'package:flutter/foundation.dart';
import '../../../../core/database/hasibu_database.dart';
import '../../../../core/security/hasibu_security_service.dart';
import '../../../../core/services/google_auth_adapter.dart';
import '../../../../core/services/google_drive_sync_service.dart';
import '../../../../core/services/password_recovery_service.dart';
import '../../domain/pdks_models.dart';
import 'pdks_dashboard_state.dart';

/// Şifremi Unuttum / Gmail Kurtarma / Parola Sıfırlama iş mantığını yönetir.
class PdksPasswordRecoveryController {
  final HasibuDatabase _db;
  final GoogleDriveSyncService _syncService;
  final GoogleAuthAdapter _googleAuthAdapter;
  final PasswordRecoveryService _recoveryService;
  final PdksDashboardState Function() _readState;
  final void Function() _refreshDashboard;
  final Future<void> Function(String deviceName) _pushAutoBackupOnChange;

  PdksPasswordRecoveryController({
    required HasibuDatabase db,
    required GoogleDriveSyncService syncService,
    required GoogleAuthAdapter googleAuthAdapter,
    required PasswordRecoveryService passwordRecoveryService,
    required PdksDashboardState Function() readState,
    required void Function() refreshDashboard,
    required Future<void> Function(String deviceName) pushAutoBackupOnChange,
  })  : _db = db, _syncService = syncService, _googleAuthAdapter = googleAuthAdapter,
        _recoveryService = passwordRecoveryService, _readState = readState,
        _refreshDashboard = refreshDashboard, _pushAutoBackupOnChange = pushAutoBackupOnChange;

  PasswordRecoveryAccountLookup _found(String user, String disp, RecoverableAccountKind kind,
      UserRole role, String gmail, String masked, bool hasGmail, String missingMsg) =>
      PasswordRecoveryAccountLookup(
        found: true, hasCompanyGmail: hasGmail, normalizedUsername: user, displayName: disp,
        kind: kind, resolvedRole: role, companyGmail: gmail, maskedCompanyGmail: masked,
        errorMessage: hasGmail ? null : missingMsg,
      );

  PasswordRecoverySendOutcome _failSend(String masked, String msg, {bool fallback = false}) =>
      PasswordRecoverySendOutcome(
        success: false, canUseGoogleIdentityFallback: fallback, maskedEmail: masked, message: msg);

  void _audit(String user, String action, String oldVal, String maskedEmail) {
    _db.appendAuditLog(
      actorEmployeeId: user, actionType: action, targetRecordId: user, oldValue: oldVal,
      newValue: action == 'PASSWORD_RESET_COMPLETED' ? 'updated_pbkdf2' : 'email=$maskedEmail',
    );
    _refreshDashboard();
  }

  /// Şifremi Unuttum akışı için kullanıcı adını/kart numarasını ve kayıtlı şirket Gmail'ini arar.
  PasswordRecoveryAccountLookup lookupRecoverableAccount({required String identifier, UserRole? role}) {
    final settings = _readState().companySettings;
    final gmail = settings.syncGmailAccount.trim();
    final masked = PasswordRecoveryService.maskEmail(gmail);
    final hasGmail = gmail.isNotEmpty && gmail.contains('@');
    final raw = identifier.trim();
    final clean = raw.toLowerCase();
    if (raw.isEmpty) {
      return PasswordRecoveryAccountLookup(
        found: false,
        errorMessage: role == UserRole.employee
            ? 'Lütfen personel kart / sicil numaranızı girin.'
            : 'Lütfen kullanıcı adınızı veya personel kart numaranızı girin.',
      );
    }
    if (role == null || role == UserRole.admin) {
      final adminRes = _lookupAdminOrUser(clean, settings.adminUsername, role, gmail, masked, hasGmail);
      if (adminRes != null) return adminRes;
    }
    return _lookupEmployee(raw, clean, role, gmail, masked, hasGmail);
  }

  PasswordRecoveryAccountLookup? _lookupAdminOrUser(String clean, String adminUsername,
      UserRole? role, String gmail, String masked, bool hasGmail) {
    const noGmailMsg =
        'Şirket Gmail hesabı henüz bağlı değil. Lütfen sağ üstteki bulut simgesinden veya Ayarlar bölümünden şirketin Gmail hesabını bağlayın.';
    if (clean == adminUsername.trim().toLowerCase()) {
      return _found(clean, adminUsername, RecoverableAccountKind.rootAdmin, UserRole.admin,
          gmail, masked, hasGmail, noGmailMsg);
    }
    final appUser = _db.findAppUserByUsername(clean);
    if (appUser != null) {
      if (!appUser.isActive) {
        return PasswordRecoveryAccountLookup(
          found: false,
          errorMessage: 'Kullanıcı hesabınız ($clean) pasif durumda olduğu için parola sıfırlanamaz.',
        );
      }
      return _found(appUser.username, appUser.displayName, RecoverableAccountKind.appUser,
          appUser.role.baseRole, gmail, masked, hasGmail, noGmailMsg);
    }
    if (role == UserRole.admin) {
      return const PasswordRecoveryAccountLookup(
        found: false, errorMessage: 'Bu kullanıcı adına ait kayıtlı bir hesap bulunamadı.');
    }
    return null;
  }

  PasswordRecoveryAccountLookup _lookupEmployee(String raw, String clean, UserRole? role,
      String gmail, String masked, bool hasGmail) {
    final padded = RegExp(r'^\d+$').hasMatch(raw) ? raw.padLeft(5, '0') : raw;
    Employee? matched;
    for (final e in _db.getEmployees()) {
      if (e.cardNo.toLowerCase() == clean || e.cardNo == padded) {
        matched = e;
        break;
      }
    }
    if (matched == null) {
      return PasswordRecoveryAccountLookup(
        found: false,
        errorMessage: role == UserRole.employee
            ? 'Personel Kart No (#$padded) bulunamadı.'
            : 'Bu kullanıcı adı veya kart numarasına ait kayıtlı bir hesap bulunamadı.',
      );
    }
    if (matched.isSeparatedNow) {
      return PasswordRecoveryAccountLookup(
        found: false,
        errorMessage: 'Personel #${matched.cardNo} için işten ayrılış kaydı bulunduğu için parola sıfırlanamaz.',
      );
    }
    return _found(
      matched.cardNo, matched.fullName, RecoverableAccountKind.employee, UserRole.employee,
      gmail, masked, hasGmail,
      'Şirket Gmail hesabı henüz bağlı değil. Parola sıfırlama için yöneticinizden şirket Gmail hesabını bağlamasını isteyin.',
    );
  }

  /// Şirketin kayıtlı Gmail hesabına 6 haneli tek kullanımlık doğrulama kodu gönderir.
  Future<PasswordRecoverySendOutcome> sendPasswordResetCodeToCompanyGmail({
    required String identifier,
    UserRole? role,
    bool allowIncrementalConsent = true,
  }) async {
    final lookup = lookupRecoverableAccount(identifier: identifier, role: role);
    if (!lookup.found || !lookup.hasCompanyGmail) {
      return _failSend(lookup.maskedCompanyGmail, lookup.errorMessage ?? 'Hesap veya şirket Gmail adresi bulunamadı.');
    }
    final effectiveRole = role ?? lookup.resolvedRole ?? UserRole.admin;
    final challenge = _recoveryService.createChallenge(
      username: lookup.normalizedUsername, role: effectiveRole, targetEmail: lookup.companyGmail);
    if (!challenge.ok) return _failSend(lookup.maskedCompanyGmail, challenge.message);

    final companyName = _readState().companySettings.displayCompanyNameForLogin;
    var emailRes = await _sendWithStoredToken(lookup, companyName, challenge.code);
    final needsConsent = emailRes == null ||
        emailRes.errorCode == PasswordResetEmailErrorCode.unauthorized ||
        emailRes.errorCode == PasswordResetEmailErrorCode.insufficientScope;

    if (needsConsent && allowIncrementalConsent) {
      final consent = await _sendViaIncrementalConsent(lookup, companyName, challenge.code);
      if (consent.earlyFailure != null) return consent.earlyFailure!;
      if (consent.emailResult != null) emailRes = consent.emailResult;
    }

    if (emailRes == null || !emailRes.success) {
      _recoveryService.clearChallenge();
      final code = emailRes?.errorCode ?? PasswordResetEmailErrorCode.networkOrOther;
      final allowFallback = code == PasswordResetEmailErrorCode.apiDisabled ||
          code == PasswordResetEmailErrorCode.insufficientScope ||
          code == PasswordResetEmailErrorCode.unauthorized;
      return _failSend(
        lookup.maskedCompanyGmail,
        emailRes?.message ?? 'Doğrulama kodu e-postası gönderilemedi.',
        fallback: allowFallback,
      );
    }

    _audit(lookup.normalizedUsername, 'PASSWORD_RESET_CODE_SENT', 'requested', lookup.maskedCompanyGmail);
    return PasswordRecoverySendOutcome(
      success: true, maskedEmail: lookup.maskedCompanyGmail,
      expiresInMinutes: PasswordRecoveryService.codeValidity.inMinutes,
      message: '6 haneli doğrulama kodu şirketin Gmail hesabına (${lookup.maskedCompanyGmail}) gönderildi.',
    );
  }

  Future<PasswordResetEmailResult?> _sendWithStoredToken(
      PasswordRecoveryAccountLookup lookup, String companyName, String code) async {
    String? token;
    try {
      token = await _syncService.getAccessToken();
      if (token == null || token.trim().isEmpty) token = await _syncService.refreshAccessToken();
    } catch (e) {
      debugPrint('PdksProviders: şifre kurtarma token okuma uyarısı: $e');
    }
    if (token == null || token.trim().isEmpty) return null;

    var res = await _sendChallenge(token, lookup, companyName, code);
    if (res.errorCode == PasswordResetEmailErrorCode.unauthorized) {
      try {
        final refreshed = await _syncService.refreshAccessToken();
        if (refreshed != null && refreshed.trim().isNotEmpty) {
          res = await _sendChallenge(refreshed, lookup, companyName, code);
        }
      } catch (e) {
        debugPrint('PdksProviders: şifre kurtarma token yenileme uyarısı: $e');
      }
    }
    return res;
  }

  Future<({PasswordResetEmailResult? emailResult, PasswordRecoverySendOutcome? earlyFailure})>
      _sendViaIncrementalConsent(
          PasswordRecoveryAccountLookup lookup, String companyName, String code) async {
    final authRes = await _googleAuthAdapter.signIn(
      loginHintEmail: lookup.companyGmail,
      extraScopes: const <String>[PasswordRecoveryService.gmailSendScope],
    );
    if (!authRes.success) {
      _recoveryService.clearChallenge();
      return (emailResult: null, earlyFailure: _failSend(lookup.maskedCompanyGmail, authRes.message, fallback: true));
    }
    final signedEmail = authRes.email.trim().toLowerCase();
    if (signedEmail.isNotEmpty && signedEmail != lookup.companyGmail.toLowerCase()) {
      _recoveryService.clearChallenge();
      return (
        emailResult: null,
        earlyFailure: _failSend(lookup.maskedCompanyGmail,
            'Şirket Gmail hesabı (${lookup.maskedCompanyGmail}) ile eşleşen Google hesabıyla oturum açmalısınız.'),
      );
    }
    if (authRes.accessToken.trim().isEmpty) return (emailResult: null, earlyFailure: null);
    await _trySaveTokens(authRes, 'saveOAuthTokens kurtarma uyarısı');
    final emailResult = await _sendChallenge(authRes.accessToken, lookup, companyName, code);
    return (emailResult: emailResult, earlyFailure: null);
  }

  Future<PasswordResetEmailResult> _sendChallenge(
          String token, PasswordRecoveryAccountLookup lookup, String companyName, String code) =>
      _recoveryService.sendChallengeEmail(
        accessToken: token.trim(), recipientEmail: lookup.companyGmail,
        companyName: companyName, targetUsername: lookup.normalizedUsername, verificationCode: code,
      );

  Future<void> _trySaveTokens(BrowserGoogleSignInResult authRes, String logTag) async {
    if (authRes.accessToken.trim().isEmpty) return;
    try {
      await _syncService.saveOAuthTokens(
        accessToken: authRes.accessToken,
        refreshToken: authRes.refreshToken.trim().isEmpty ? null : authRes.refreshToken,
      );
    } catch (e) {
      debugPrint('PdksProviders: $logTag: $e');
    }
  }

  /// Gmail API etkin olmayan durumlarda şirketin kayıtlı Gmail hesabını canlı Google OAuth ile doğrular.
  Future<PasswordRecoveryVerifyOutcome> verifyCompanyGmailOwnershipViaGoogleOAuth({
    required String identifier,
    UserRole? role,
  }) async {
    final lookup = lookupRecoverableAccount(identifier: identifier, role: role);
    if (!lookup.found || !lookup.hasCompanyGmail) {
      return PasswordRecoveryVerifyOutcome(
        success: false, maskedEmail: lookup.maskedCompanyGmail,
        message: lookup.errorMessage ?? 'Hesap veya şirket Gmail adresi bulunamadı.',
      );
    }
    final effectiveRole = role ?? lookup.resolvedRole ?? UserRole.admin;
    final authRes = await _googleAuthAdapter.signIn(loginHintEmail: lookup.companyGmail);
    if (!authRes.success) {
      return PasswordRecoveryVerifyOutcome(
        success: false, maskedEmail: lookup.maskedCompanyGmail, message: authRes.message);
    }
    final verifiedEmail = authRes.email.trim().toLowerCase();
    if (verifiedEmail.isEmpty || verifiedEmail != lookup.companyGmail.toLowerCase()) {
      return PasswordRecoveryVerifyOutcome(
        success: false, maskedEmail: lookup.maskedCompanyGmail,
        message: 'Doğrulanan Google hesabı şirketin kayıtlı Gmail adresi (${lookup.maskedCompanyGmail}) ile eşleşmiyor.',
      );
    }
    await _trySaveTokens(authRes, 'OAuth sahiplik doğrulama token uyarısı');
    _recoveryService.markVerifiedByGoogleOAuth(
      username: lookup.normalizedUsername, role: effectiveRole, verifiedEmail: verifiedEmail);
    _audit(lookup.normalizedUsername, 'PASSWORD_RESET_GOOGLE_VERIFIED', 'unverified', lookup.maskedCompanyGmail);
    return PasswordRecoveryVerifyOutcome(
      success: true, maskedEmail: lookup.maskedCompanyGmail,
      message: 'Şirket Gmail hesabı (${lookup.maskedCompanyGmail}) doğrulandı. Yeni parolanızı belirleyebilirsiniz.',
    );
  }

  /// Doğrulama kodu veya Google OAuth doğrulaması onaylandıktan sonra yeni parolayı kaydeder.
  Future<String?> completePasswordReset({
    required String identifier,
    UserRole? role,
    String? verificationCode,
    required String newPassword,
  }) async {
    final lookup = lookupRecoverableAccount(identifier: identifier, role: role);
    if (!lookup.found) return lookup.errorMessage ?? 'Hesap bulunamadı.';
    final effectiveRole = role ?? lookup.resolvedRole ?? UserRole.admin;
    final cleanPass = newPassword.trim();
    final err = _validateNewPassword(effectiveRole, lookup.kind!, cleanPass, lookup.normalizedUsername);
    if (err != null) return err;

    final check = _recoveryService.verifyChallenge(
      username: lookup.normalizedUsername, role: effectiveRole, code: verificationCode);
    if (!check.verified) return check.message;

    final persistErr = _persistPassword(
        lookup.kind!, lookup.normalizedUsername, HasibuSecurityService.hashPassword(cleanPass));
    if (persistErr != null) return persistErr;

    _recoveryService.clearChallenge();
    _audit(lookup.normalizedUsername, 'PASSWORD_RESET_COMPLETED', 'recovery_verified', lookup.maskedCompanyGmail);
    final current = _readState();
    if (current.isGoogleCloudConnected || current.companySettings.syncFolderPath.trim().isNotEmpty) {
      unawaited(_pushAutoBackupOnChange('Parola Sıfırlama'));
    }
    return null;
  }

  String? _validateNewPassword(
      UserRole role, RecoverableAccountKind kind, String cleanPass, String username) {
    if (role != UserRole.admin) {
      return cleanPass.length < 4 ? 'Yeni personel parolası en az 4 karakter olmalıdır.' : null;
    }
    if (cleanPass.length < 6) return 'Yeni parola en az 6 karakter olmalıdır.';
    if (kind == RecoverableAccountKind.rootAdmin && cleanPass == CompanySettings.defaultAdminPassword) {
      return 'Güvenliğiniz için varsayılan başlangıç parolası (123) kullanılamaz.';
    }
    if (cleanPass.toLowerCase() == username) return 'Yeni parola kullanıcı adı ile aynı olamaz.';
    return null;
  }

  String? _persistPassword(RecoverableAccountKind kind, String username, String hashed) {
    switch (kind) {
      case RecoverableAccountKind.rootAdmin:
        _db.saveCompanySettings(
          _readState().companySettings.copyWith(adminPassword: hashed, adminPasswordUpdated: true));
        return null;
      case RecoverableAccountKind.appUser:
        final user = _db.findAppUserByUsername(username);
        if (user == null) return 'Yetkili kullanıcı hesabı bulunamadı.';
        _db.upsertAppUser(user.copyWith(passwordHash: hashed));
        return null;
      case RecoverableAccountKind.employee:
        for (final emp in _db.getEmployees()) {
          if (emp.cardNo == username) {
            _db.upsertEmployee(emp.copyWith(password: hashed));
            return null;
          }
        }
        return 'Personel kaydı bulunamadı.';
    }
  }
}
