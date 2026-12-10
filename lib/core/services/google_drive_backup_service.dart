import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../session/session_manager_service.dart';
import '../session/user_session.dart';
import '../utils/pref_utils.dart';
import '../utils/share_utils.dart';
import 'cloud_sync_payload_codec.dart';
import 'data_reconciliation_service.dart';
import 'google_drive_auth_helper.dart';
import 'google_drive_backup_exporter.dart';
import 'google_drive_cloud_files.dart';
import 'google_drive_error_mapper.dart';
import 'google_drive_restore_profile_streak.dart';
import 'google_drive_restore_settings.dart';
import 'google_drive_restore_tables.dart';
import 'google_oauth_constants.dart';
import 'widget_sync_service.dart';

export 'google_drive_auth_helper.dart' show CloudBackupInfo;

class GoogleDriveBackupService {
  AppDatabase db;
  final String? sessionId;
  static final Dio _sharedDio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );
  Dio get _dio => _sharedDio;

  static const String clientId = GoogleOAuthConstants.clientId;
  static const String tokenEndpoint = GoogleDriveAuthHelper.tokenEndpoint;
  static const String driveFilesEndpoint =
      GoogleDriveCloudFiles.driveFilesEndpoint;
  static const String driveUploadEndpoint =
      GoogleDriveCloudFiles.driveUploadEndpoint;

  static const String accessTokenKey = GoogleDriveAuthHelper.accessTokenKey;
  static const String refreshTokenKey = GoogleDriveAuthHelper.refreshTokenKey;
  static const String tokenExpiryKey = GoogleDriveAuthHelper.tokenExpiryKey;
  static const String userEmailKey = GoogleDriveAuthHelper.userEmailKey;
  static const String userNameKey = GoogleDriveAuthHelper.userNameKey;
  static const String lastBackupTicksKey =
      GoogleDriveAuthHelper.lastBackupTicksKey;
  static const String autoBackupEnabledKey =
      GoogleDriveAuthHelper.autoBackupEnabledKey;
  static const String backupFileName = GoogleDriveCloudFiles.backupFileName;

  static DateTime _lastAutoCloudBackupTime =
      DateTime.fromMillisecondsSinceEpoch(0);
  static const Duration _minAutoBackupInterval = Duration(seconds: 30);
  static bool _isAutoBackingUp = false;
  static final CloudSyncAuthBackoff _autoBackupBackoff = CloudSyncAuthBackoff();

  static void resetAutoBackupBackoff() => _autoBackupBackoff.reset();

  GoogleDriveBackupService({required this.db, this.sessionId});

  GoogleDriveBackupPrefsHelper get _sp =>
      GoogleDriveBackupPrefsHelper(sessionId);
  GoogleDriveAuthHelper get _auth =>
      GoogleDriveAuthHelper(dio: _dio, sp: _sp);
  GoogleDriveCloudFiles get _cloudFiles => GoogleDriveCloudFiles(dio: _dio);

  Future<bool> isSignedIn() => _auth.isSignedIn();
  Future<String?> getUserEmail() => _auth.getUserEmail();
  Future<String?> getUserName() => _auth.getUserName();
  Future<String> getLastBackupTimeFormatted() =>
      _auth.getLastBackupTimeFormatted();
  Future<bool> isAutoBackupEnabled() => _auth.isAutoBackupEnabled();
  Future<void> setAutoBackupEnabled(bool enabled) =>
      _auth.setAutoBackupEnabled(enabled);
  Future<void> signOut() async {
    resetAutoBackupBackoff();
    await _auth.signOut();
  }
  Future<String?> getValidAccessToken({bool forceRefresh = false}) =>
      _auth.getValidAccessToken(forceRefresh: forceRefresh);

  Future<Map<String, dynamic>> createBackupPayload({
    bool includeAvatarBase64 = true,
  }) =>
      GoogleDriveBackupExporter(db: db, sp: _sp)
          .createBackupPayload(includeAvatarBase64: includeAvatarBase64);

  Future<String> createBackupJson({
    bool pretty = false,
    bool includeAvatarBase64 = true,
  }) =>
      GoogleDriveBackupExporter(db: db, sp: _sp).createBackupJson(
        pretty: pretty,
        includeAvatarBase64: includeAvatarBase64,
      );

  Future<int> restoreFromJson(String jsonString) async {
    var cleanedJson = jsonString.trim();
    if (cleanedJson.startsWith('\uFEFF')) {
      cleanedJson = cleanedJson.substring(1).trim();
    }
    dynamic parsed;
    try {
      parsed = jsonDecode(cleanedJson);
      if (parsed is String) parsed = jsonDecode(parsed);
    } catch (e) {
      throw Exception('JSON ayrıştırma hatası: $e');
    }
    if (parsed is! Map<String, dynamic>) {
      throw Exception('Yedek dosyası geçerli bir JSON haritası içermiyor.');
    }

    final prefs = await SharedPreferences.getInstance();
    final settingsRestorer = GoogleDriveSettingsRestorer(sp: _sp);
    final profileRestorer = GoogleDriveProfileAndStreakRestorer(sp: _sp);
    await settingsRestorer.restorePreTableSettings(
        data: parsed, db: db, prefs: prefs);
    await profileRestorer.restoreUserProfile(
        data: parsed, db: db, prefs: prefs);
    await profileRestorer.restoreUserStreak(
        data: parsed, db: db, prefs: prefs);

    final tableResult = await const GoogleDriveTableRestorer()
        .restoreWithRecovery(data: parsed, db: db);
    db = tableResult.activeDb;

    await settingsRestorer.restorePostTableSettings(data: parsed, prefs: prefs);
    await settingsRestorer.reconcileTotalZikirPref(db, prefs);
    await DataReconciliationService.reconcileAll(db, sessionId);
    await WidgetSyncService.syncAll(db, sessionId: sessionId);
    return tableResult.restoredCount;
  }

  Future<bool> restoreLatestBackupIfExists() async {
    try {
      final token = await getValidAccessToken();
      if (token == null || token.isEmpty) return false;
      final targetFileId =
          await _cloudFiles.findPrimaryOrLatestCloudFileId(token);
      if (targetFileId != null && targetFileId.isNotEmpty) {
        final content =
            await _cloudFiles.downloadFileContent(token, targetFileId);
        if (content != null && content.isNotEmpty) {
          await restoreFromJson(content);
          return true;
        }
      }
    } catch (e) {
      debugPrint('[GoogleDrive] restoreLatestBackupIfExists warning: $e');
    }
    return false;
  }

  Future<Map<String, String>?> syncCloudProfileToSession() async {
    try {
      final token = await getValidAccessToken();
      if (token == null || token.isEmpty) return null;
      final targetFileId =
          await _cloudFiles.findPrimaryOrLatestCloudFileId(token);
      if (targetFileId != null && targetFileId.isNotEmpty) {
        final content =
            await _cloudFiles.downloadFileContent(token, targetFileId);
        if (content != null && content.isNotEmpty) {
          await restoreFromJson(content);
          final sid = sessionId ?? UserSession.defaultSessionId;
          final sessions = await SessionManagerService.loadSessions();
          final matching = sessions.firstWhere(
            (s) => s.id == sid,
            orElse: () => sessions.first,
          );
          return {
            'displayName': matching.displayName,
            'avatar': matching.avatar,
          };
        }
      }
    } catch (e) {
      debugPrint('[GoogleDrive] syncCloudProfileToSession error: $e');
    }
    return null;
  }

  Future<List<CloudBackupInfo>> listCloudBackups() async {
    final token = await getValidAccessToken();
    return _cloudFiles.listCloudBackups(token);
  }

  Future<bool> backupToCloud() async {
    final token = await getValidAccessToken();
    final jsonContent = await createBackupJson(pretty: false);
    final docDir = await getApplicationDocumentsDirectory();
    final backupFile = File('${docDir.path}/$backupFileName');
    await backupFile.writeAsString(jsonContent, encoding: utf8);

    final prefs = await SharedPreferences.getInstance();
    if (token != null && token.isNotEmpty) {
      final streak = PrefUtils.getIntFromKeys(
          prefs, ['current_streak', 'CurrentStreak'], 0);
      try {
        await _cloudFiles.uploadBackupContent(
            token: token, jsonContent: jsonContent, streak: streak);
      } on GoogleDriveApiException catch (e) {
        if (e.kind == GoogleDriveErrorKind.unauthenticated) {
          final refreshedToken = await getValidAccessToken(forceRefresh: true);
          if (refreshedToken != null && refreshedToken.isNotEmpty) {
            await _cloudFiles.uploadBackupContent(
                token: refreshedToken, jsonContent: jsonContent, streak: streak);
          } else {
            rethrow;
          }
        } else {
          debugPrint('[GoogleDrive] Upload to Drive error: $e');
          rethrow;
        }
      } catch (e) {
        debugPrint('[GoogleDrive] Upload to Drive error: $e');
        rethrow;
      }
    }
    await _sp.setInt(
        prefs, lastBackupTicksKey, DateTime.now().millisecondsSinceEpoch);
    return true;
  }

  static void triggerAutoBackupBackground(
    AppDatabase db, {
    bool force = false,
    String? sessionId,
  }) {
    Future.microtask(() async {
      String? activeToken;
      try {
        if (_isAutoBackingUp) return;
        final now = DateTime.now();
        if (!force &&
            now.difference(_lastAutoCloudBackupTime) < _minAutoBackupInterval) {
          return;
        }
        final service = GoogleDriveBackupService(db: db, sessionId: sessionId);
        if (!await service.isAutoBackupEnabled() && !force) return;
        if (!await service.isSignedIn()) return;
        activeToken = await service.getValidAccessToken();
        if (!force && _autoBackupBackoff.isBlockedForToken(activeToken)) return;
        _isAutoBackingUp = true;
        _lastAutoCloudBackupTime = now;
        await service.backupToCloud();
      } catch (e) {
        if (CloudSyncAuthBackoff.isAuthDeniedException(e)) {
          _autoBackupBackoff.recordForbidden(activeToken);
        } else if (e is OutOfMemoryError) {
          _autoBackupBackoff.recordOom();
        }
        debugPrint('[GoogleDrive] Background auto cloud backup warning: $e');
      } finally {
        _isAutoBackingUp = false;
      }
    });
  }

  Future<int> restoreFromCloud({String? fileId, String? revisionId}) async {
    if (fileId != null && fileId.startsWith('local:')) {
      return restoreFromLocalFilePath(fileId.substring(6));
    }
    final token = await getValidAccessToken();
    if (token != null && token.isNotEmpty) {
      var targetFileId = fileId ?? '';
      if (targetFileId.isEmpty) {
        final backups = await listCloudBackups();
        if (backups.isNotEmpty) targetFileId = backups.first.fileId;
      }
      if (targetFileId.isNotEmpty && !targetFileId.startsWith('local:')) {
        String? content;
        try {
          content = await _cloudFiles.downloadFileContent(token, targetFileId);
        } on GoogleDriveApiException catch (e) {
          if (e.kind == GoogleDriveErrorKind.unauthenticated) {
            final refreshedToken =
                await getValidAccessToken(forceRefresh: true);
            if (refreshedToken != null && refreshedToken.isNotEmpty) {
              content = await _cloudFiles.downloadFileContent(
                  refreshedToken, targetFileId);
            } else {
              rethrow;
            }
          } else {
            rethrow;
          }
        }
        if (content != null) return restoreFromJson(content);
      }
    }
    final localFiles = await _cloudFiles.findLocalBackupFiles();
    if (localFiles.isNotEmpty && localFiles.first.localFilePath != null) {
      return restoreFromLocalFilePath(localFiles.first.localFilePath!);
    }
    final docDir = await getApplicationDocumentsDirectory();
    final backupFile = File('${docDir.path}/$backupFileName');
    if (backupFile.existsSync()) {
      return restoreFromJson(await backupFile.readAsString(encoding: utf8));
    }
    throw Exception(
        'Google Drive hesabınızda veya yerel hafızada kayıtlı yedek dosyası bulunamadı.');
  }

  Future<int> restoreFromLocalFilePath(String filePath) async {
    final jsonContent = await _cloudFiles.readLocalBackupJson(filePath);
    return restoreFromJson(jsonContent);
  }

  Future<void> shareLocalBackupFile() async {
    final jsonContent = await createBackupJson();
    final tempDir = await getTemporaryDirectory();
    final file = File('${tempDir.path}/$backupFileName');
    await file.writeAsString(jsonContent, encoding: utf8);
    await ShareUtils.shareXFiles(
      [XFile(file.path, mimeType: 'application/json')],
      subject: 'Zikirce Yedek Dosyası',
      text:
          'Zikirce uygulamanızın tam veri yedeği (.NET MAUI & Flutter tam uyumlu).',
    );
  }
}
