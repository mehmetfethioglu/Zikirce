import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:cryptography/cryptography.dart';
import 'package:dio/dio.dart';
import 'package:path/path.dart' as p;

import '../../features/pdks/domain/pdks_models.dart';
import '../database/hasibu_database.dart';
import '../security/hasibu_security_service.dart';
import 'cloud_sync_models.dart';
import 'google_drive_file_transport.dart';
import 'google_oauth_credential_store.dart';

typedef _InboxCandidate = ({
  String slug,
  String? fileId,
  DateTime? modifiedTime,
  String signature,
  File? localFile,
  String source,
});

class BranchInboxDriveService {
  static const String branchInboxPrefix = 'hasibu_branch_inbox_';
  static const String branchCommandsPrefix = 'hasibu_branch_commands_';

  final HasibuDatabase db;
  final GoogleOAuthCredentialStore credentialStore;
  final GoogleDriveFileTransport transport;
  final void Function(String warning)? onWarning;

  final Map<String, String> _processedBranchInboxSignatures = <String, String>{};
  final Map<String, BranchInboxDeviceStatus> _cachedBranchInboxStatuses = <String, BranchInboxDeviceStatus>{};

  BranchInboxDriveService({
    required this.db,
    required this.credentialStore,
    required this.transport,
    this.onWarning,
  });

  static String branchInboxFileNameForDevice({required String deviceSlug, String? profileId}) =>
      _deviceFileName(branchInboxPrefix, deviceSlug, profileId);

  static String branchCommandsFileNameForDevice({required String deviceSlug, String? profileId}) =>
      _deviceFileName(branchCommandsPrefix, deviceSlug, profileId);

  static String _deviceFileName(String prefix, String deviceSlug, String? profileId) {
    final pId = CloudSyncSlug.normalizeProfileId(profileId);
    final slug = CloudSyncSlug.normalizeDeviceSlug(deviceSlug);
    return pId == 'default' ? '$prefix$slug.enc' : '$prefix${pId}__$slug.enc';
  }

  static String? parseBranchInboxDeviceSlug(String fileName, {String? profileId}) {
    final clean = fileName.trim();
    if (!clean.startsWith(branchInboxPrefix) || !clean.endsWith('.enc')) return null;
    final body = clean.substring(branchInboxPrefix.length, clean.length - 4);
    if (body.isEmpty) return null;
    final expectedProfile = CloudSyncSlug.normalizeProfileId(profileId);
    final sepIdx = body.indexOf('__');
    if (sepIdx >= 0) {
      final fileProfile = CloudSyncSlug.normalizeProfileId(body.substring(0, sepIdx));
      final rawSlug = body.substring(sepIdx + 2);
      if (fileProfile != expectedProfile || rawSlug.isEmpty) return null;
      return CloudSyncSlug.normalizeDeviceSlug(rawSlug);
    }
    return expectedProfile == 'default' ? CloudSyncSlug.normalizeDeviceSlug(body) : null;
  }

  void clearRuntimeSyncCaches() {
    _processedBranchInboxSignatures.clear();
    _cachedBranchInboxStatuses.clear();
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
  }) async {
    final now = DateTime.now();
    final settings = db.getCompanySettings();
    final effectiveProfileId = CloudSyncSlug.normalizeProfileId(profileId ?? settings.cloudProfileId);
    final cleanSlug = CloudSyncSlug.normalizeDeviceSlug(deviceSlug);
    final fileName = branchInboxFileNameForDevice(deviceSlug: cleanSlug, profileId: effectiveProfileId);
    final keySpec = await credentialStore.resolveActiveEncryptionKey(profileId: effectiveProfileId);
    final sanitizedLogs = logs.map((l) => l.copyWith(integrityHash: '').toJson()..['integrityHash'] = '').toList(growable: false);
    final encryptedPayload = await HasibuSecurityService.encryptSyncJsonPayload(
      <String, dynamic>{
        'schemaVersion': 1,
        'vaultRole': 'branch_inbox',
        'cloudProfileId': effectiveProfileId,
        'deviceSlug': cleanSlug,
        'branchId': branchId,
        'branchCode': branchCode,
        'branchName': branchName,
        'deviceName': deviceName,
        'exportedAt': now.toUtc().toIso8601String(),
        'attendanceLogs': sanitizedLogs,
        'deviceUsers': deviceUsers,
      },
      workspaceKey: keySpec.key,
      vaultRole: 'branch_inbox',
      keyMode: keySpec.envelopeKeyMode,
    );
    final payloadBytes = utf8.encode(encryptedPayload);
    final hash = sha256.convert(payloadBytes).toString().substring(0, 12);
    final effectiveFolder = await transport.resolveEffectiveSyncFolder(settings.syncFolderPath);
    final mirrorOutcome = await transport.writeLocalMirror(encryptedPayload, effectiveFolder, primaryFileName: fileName);
    final cloudUploaded = await _tryUploadBranchPayload(fileName, encryptedPayload, payloadBytes, now);

    return DriveSyncStatus(
      stage: (cloudUploaded || mirrorOutcome.wroteDriveFolder) ? DriveSyncStage.synced : DriveSyncStage.offlineSaved,
      lastSyncTime: now,
      lastDeviceName: deviceName,
      lastHash: hash,
      connectedGmail: settings.syncGmailAccount.trim(),
      isCloudApiVerified: cloudUploaded,
      isDriveFolderMirrored: mirrorOutcome.wroteDriveFolder,
      syncedFilePath: mirrorOutcome.primaryPath,
      syncedBytes: payloadBytes.length,
      cloudProfileId: effectiveProfileId,
      lastOperation: 'branch_inbox_push',
      message: cloudUploaded
          ? 'Şube kutusu ($fileName) Google Drive\'a yüklendi (${sanitizedLogs.length} kayıt).'
          : mirrorOutcome.wroteDriveFolder
              ? 'Şube kutusu Drive klasörüne yazıldı ($fileName).'
              : 'Şube kutusu yerel önbelleğe kaydedildi ($fileName).',
    );
  }

  Future<bool> _tryUploadBranchPayload(String fileName, String encryptedPayload, List<int> payloadBytes, DateTime now) async {
    String? token;
    try {
      token = await credentialStore.getAccessToken();
    } catch (e) {
      onWarning?.call(e.toString());
    }
    final cleanToken = (token ?? '').trim();
    if (!cleanToken.startsWith('ya29.')) return false;
    try {
      await transport.runWithTokenRefresh<void>(
        cleanToken,
        (t) => transport.uploadEncryptedPayload(t, targetRemoteName: fileName, primaryEncryptedPayload: encryptedPayload, payloadBytes: payloadBytes, now: now),
      );
      return true;
    } catch (e) {
      onWarning?.call(e.toString());
      return false;
    }
  }

  Future<({bool cloudUploaded, bool mirrorWritten})> uploadEncryptedAuxiliaryFile({
    required String fileName,
    required String encryptedPayload,
  }) async {
    final folder = await transport.resolveEffectiveSyncFolder(db.getCompanySettings().syncFolderPath);
    final mirror = await transport.writeLocalMirror(encryptedPayload, folder, primaryFileName: fileName);
    final token = (await credentialStore.getAccessToken() ?? '').trim();
    if (!token.startsWith('ya29.')) return (cloudUploaded: false, mirrorWritten: mirror.wroteDriveFolder);
    await transport.runWithTokenRefresh<void>(
      token,
      (t) => transport.uploadEncryptedPayload(t, targetRemoteName: fileName, primaryEncryptedPayload: encryptedPayload, payloadBytes: utf8.encode(encryptedPayload), now: DateTime.now()),
    );
    return (cloudUploaded: true, mirrorWritten: mirror.wroteDriveFolder);
  }

  Future<String?> downloadEncryptedAuxiliaryFile({required String fileName}) async {
    final token = (await credentialStore.getAccessToken() ?? '').trim();
    if (token.startsWith('ya29.')) {
      final res = await transport.runWithTokenRefresh(
        token,
        (t) => transport.downloadEncryptedPayload(t, preferredFile: fileName, fallbackMasterFile: fileName, includeLegacyDefault: false),
      );
      if (res != null) return res.rawPayload;
    }
    final folder = await transport.resolveEffectiveSyncFolder(db.getCompanySettings().syncFolderPath);
    final f = File(p.join(folder, fileName));
    return (folder.isNotEmpty && await f.exists()) ? f.readAsString() : null;
  }

  Future<BranchInboxPullResult> pullAndMergeBranchInboxes({
    String? profileId,
    bool force = false,
    String? overrideWorkspaceKey,
    bool cloudApiOnly = false,
  }) async {
    final settings = db.getCompanySettings();
    final effectiveProfileId = CloudSyncSlug.normalizeProfileId(profileId ?? settings.cloudProfileId);
    final candidateKeys = await _buildCandidateKeys(effectiveProfileId, settings.syncGmailAccount.trim(), overrideWorkspaceKey);
    final warnings = <String>[];
    final candidates = <String, _InboxCandidate>{};
    final cleanToken = await _resolvePullAccessToken();
    final hasOAuth = cleanToken.startsWith('ya29.');

    if (hasOAuth) await _collectRemoteInboxCandidates(cleanToken, effectiveProfileId, candidates, warnings);
    if (!cloudApiOnly) await _collectLocalInboxCandidates(settings.syncFolderPath, effectiveProfileId, candidates);
    if (!hasOAuth && candidates.isEmpty && cloudApiOnly && warnings.isEmpty) {
      warnings.add('Google Drive OAuth 2.0 oturumu bulunamadı; lütfen Google ile Hızlı Bağlan yapın.');
    }

    final statuses = <BranchInboxDeviceStatus>[];
    var totalLogsRead = 0, totalNewLogsInserted = 0, totalUsersSynced = 0;
    for (final entry in candidates.entries) {
      final status = await _processInboxCandidate(entry.key, entry.value, candidateKeys, hasOAuth, cleanToken, force, warnings);
      if (status == null) continue;
      statuses.add(status);
      totalLogsRead += status.logCount;
      totalNewLogsInserted += status.newlyInsertedCount;
      totalUsersSynced += status.syncedUsersCount;
    }
    return BranchInboxPullResult(devices: statuses, totalLogsRead: totalLogsRead, totalNewLogsInserted: totalNewLogsInserted, totalUsersSynced: totalUsersSynced, warnings: warnings);
  }

  Future<List<String>> _buildCandidateKeys(String effectiveProfileId, String gmail, String? overrideWorkspaceKey) async {
    final candidateKeys = <String>[];
    void addKey(String key) {
      final trimmed = key.trim();
      if (trimmed.isNotEmpty && !candidateKeys.contains(trimmed)) candidateKeys.add(trimmed);
    }

    final cleanOverride = (overrideWorkspaceKey ?? '').trim();
    if (cleanOverride.isNotEmpty) {
      addKey(cleanOverride);
      addKey(HasibuSecurityService.derivePassphraseWorkspaceKey(cleanOverride));
    }
    addKey((await credentialStore.resolveActiveEncryptionKey(profileId: effectiveProfileId)).key);
    if (gmail.isNotEmpty) {
      addKey(HasibuSecurityService.deriveAccountWorkspaceKey(googleEmail: gmail, cloudProfileId: effectiveProfileId));
    }
    addKey(await credentialStore.readLegacyWorkspaceKey());
    return candidateKeys;
  }

  Future<String> _resolvePullAccessToken() async {
    try {
      var token = await credentialStore.getAccessToken();
      if ((token ?? '').trim().isEmpty && credentialStore.mobileSilentRefreshCallback != null) {
        token = await credentialStore.refreshAccessToken();
      }
      return (token ?? '').trim();
    } catch (e) {
      onWarning?.call(e.toString());
      return '';
    }
  }

  Future<void> _collectRemoteInboxCandidates(
    String cleanToken,
    String effectiveProfileId,
    Map<String, _InboxCandidate> candidates,
    List<String> warnings,
  ) async {
    try {
      final files = await transport.runWithTokenRefresh<List<dynamic>>(cleanToken, transport.listDriveFiles);
      for (final raw in files) {
        if (raw is! Map) continue;
        final f = Map<String, dynamic>.from(raw);
        final name = (f['name'] as String? ?? '').trim();
        final slug = parseBranchInboxDeviceSlug(name, profileId: effectiveProfileId);
        if (slug == null || candidates.containsKey(name)) continue;
        final modIso = (f['modifiedTime'] as String? ?? '').trim();
        final sizeStr = (f['size'] ?? '0').toString();
        candidates[name] = (slug: slug, fileId: f['id'] as String?, modifiedTime: DateTime.tryParse(modIso), signature: '$modIso|$sizeStr', localFile: null, source: 'Google Drive Bulut');
      }
    } on DioException catch (e) {
      onWarning?.call(e.toString());
      warnings.add(e.response?.statusCode == 401
          ? 'Google Drive oturum süresi doldu (401); lütfen Google ile yeniden bağlanın.'
          : 'Drive şube kutuları listelenemedi: ${e.message ?? e}');
    } catch (e) {
      onWarning?.call(e.toString());
      warnings.add('Drive şube kutuları listelenemedi: $e');
    }
  }

  Future<void> _collectLocalInboxCandidates(
    String syncFolderPath,
    String effectiveProfileId,
    Map<String, _InboxCandidate> candidates,
  ) async {
    final effectiveFolder = await transport.resolveEffectiveSyncFolder(syncFolderPath);
    if (effectiveFolder.isEmpty) return;
    try {
      final dir = Directory(effectiveFolder);
      if (!await dir.exists()) return;
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        final slug = parseBranchInboxDeviceSlug(name, profileId: effectiveProfileId);
        if (slug == null || candidates.containsKey(name)) continue;
        final stat = await entity.stat();
        candidates[name] = (slug: slug, fileId: null, modifiedTime: stat.modified, signature: '${stat.modified.toUtc().toIso8601String()}|${stat.size}', localFile: entity, source: 'Google Drive Klasörü');
      }
    } catch (e) {
      onWarning?.call(e.toString());
    }
  }

  Future<BranchInboxDeviceStatus?> _processInboxCandidate(
    String fileName,
    _InboxCandidate item,
    List<String> candidateKeys,
    bool hasOAuth,
    String cleanToken,
    bool force,
    List<String> warnings,
  ) async {
    final cached = _cachedBranchInboxStatuses[fileName];
    if (!force && item.signature.isNotEmpty && _processedBranchInboxSignatures[fileName] == item.signature && cached != null) {
      return BranchInboxDeviceStatus(
        deviceSlug: cached.deviceSlug,
        branchId: cached.branchId,
        branchCode: cached.branchCode,
        branchName: cached.branchName,
        deviceName: cached.deviceName,
        fileName: cached.fileName,
        remoteFileId: cached.remoteFileId,
        modifiedTime: cached.modifiedTime,
        logCount: cached.logCount,
        source: cached.source,
      );
    }
    try {
      final rawPayload = (item.fileId != null && hasOAuth)
          ? await transport.runWithTokenRefresh<String?>(cleanToken, (t) => transport.downloadRemoteFileText(t, item.fileId!))
          : (item.localFile != null ? await item.localFile!.readAsString() : null);
      if (rawPayload == null || rawPayload.trim().isEmpty) return null;

      Map<String, dynamic>? decoded;
      for (final candidateKey in candidateKeys) {
        try {
          decoded = await HasibuSecurityService.decryptSyncJsonPayload(rawPayload, workspaceKey: candidateKey, expectedVaultRole: 'branch_inbox');
          break;
        } on SecretBoxAuthenticationError {
          continue;
        }
      }
      if (decoded == null) {
        warnings.add('$fileName çözülemedi: Çalışma Alanı Anahtarı (Workspace Key) uyumsuz.');
        return null;
      }
      final merged = db.mergeBranchInboxSnapshot(decoded);
      final exportedAt = DateTime.tryParse((decoded['exportedAt'] as String? ?? '').trim());
      final status = BranchInboxDeviceStatus(
        deviceSlug: (decoded['deviceSlug'] as String? ?? item.slug).trim(),
        branchId: (decoded['branchId'] as num?)?.toInt() ?? 1,
        branchCode: (decoded['branchCode'] as String? ?? '').trim(),
        branchName: (decoded['branchName'] as String? ?? '').trim(),
        deviceName: (decoded['deviceName'] as String? ?? '').trim(),
        fileName: fileName,
        remoteFileId: item.fileId,
        modifiedTime: item.modifiedTime ?? exportedAt,
        logCount: merged.totalLogs,
        newlyInsertedCount: merged.newLogs,
        syncedUsersCount: merged.syncedUsers,
        source: item.source,
      );
      _processedBranchInboxSignatures[fileName] = item.signature;
      _cachedBranchInboxStatuses[fileName] = status;
      return status;
    } on SecretBoxAuthenticationError {
      warnings.add('$fileName çözülemedi: Çalışma Alanı Anahtarı (Workspace Key) uyumsuz.');
      return null;
    } catch (e) {
      warnings.add('$fileName okuma/birleştirme hatası: $e');
      return null;
    }
  }
}
