import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../providers/database_provider.dart';
import '../providers/google_drive_backup_provider.dart';
import '../session/session_providers.dart';
import 'cloud_sync_provider_invalidator.dart';
import 'cloud_sync_state.dart';
import 'cloud_sync_transfer_helper.dart';
import 'data_reconciliation_service.dart';
import 'google_drive_backup_service.dart';

export 'cloud_sync_state.dart' show CloudSyncStatus, CloudSyncState, CloudSyncNotifier;

final cloudSyncProvider =
    StateNotifierProvider<CloudSyncNotifier, CloudSyncState>((ref) {
  CloudSyncEngine.instance.setAppRef(ref);
  return CloudSyncNotifier(ref);
});

/// Çoklu Cihaz Akıllı Senkronizasyon Motoru (Multi-Device Cloud Sync Engine)
class CloudSyncEngine {
  CloudSyncEngine._();
  static final CloudSyncEngine instance = CloudSyncEngine._();

  static const String syncFileName = CloudSyncTransferHelper.syncFileName;
  static const String snapshotPrefix = CloudSyncTransferHelper.snapshotPrefix;
  static const int maxSnapshots = CloudSyncTransferHelper.maxSnapshots;

  Timer? _debounceTimer;
  Timer? _periodicSyncTimer;
  String? _cachedSyncFileId;
  bool _isSyncInProgress = false;
  bool _useDriveRootFallback = false;

  void setContainer(ProviderContainer container) =>
      CloudSyncRefStore.setContainer(container);

  void setAppRef(Ref ref) => CloudSyncRefStore.setAppRef(ref);

  T? read<T>(ProviderListenable<T> provider) =>
      CloudSyncRefStore.safeRead(null, provider);

  void invalidateAllUiProviders(dynamic ref) =>
      CloudSyncProviderInvalidator.invalidateAll(ref);

  Future<String> getDeviceId() => CloudSyncTransferHelper.getDeviceId();
  String getDeviceName() => CloudSyncTransferHelper.getDeviceName();

  Future<void> takeLocalSafetySnapshot(AppDatabase db, String? sessionId) =>
      CloudSyncTransferHelper.takeLocalSafetySnapshot(db, sessionId);

  void triggerDebouncedSync(
    dynamic ref, {
    Duration delay = const Duration(seconds: 3),
  }) {
    try {
      CloudSyncRefStore.safeRead(ref, cloudSyncProvider.notifier)
          ?.markPendingChanges();
    } catch (e) {
      debugPrint('[CloudSyncEngine] triggerDebouncedSync markPendingChanges notice: $e');
    }

    _debounceTimer?.cancel();
    _debounceTimer = Timer(delay, () {
      try {
        pushCurrentState(CloudSyncRefStore.resolveRef(ref), rotateSnapshot: false);
      } catch (e, st) {
        debugPrint('[CloudSyncEngine] Debounce timer push notice: $e\n$st');
      }
    });
  }

  Future<void> syncOnAppResume(dynamic ref) async {
    try {
      final effectiveRef = CloudSyncRefStore.resolveRef(ref);
      debugPrint('[CloudSyncEngine] App Resumed -> Sessiz bulut senkronizasyonu denetleniyor...');
      await pullAndMerge(effectiveRef, isBackground: true);
    } catch (e) {
      debugPrint('[CloudSyncEngine] syncOnAppResume uyarısı: $e');
    }
  }

  void startPeriodicSync(dynamic ref) {
    _periodicSyncTimer?.cancel();
    _periodicSyncTimer = Timer.periodic(const Duration(minutes: 5), (_) {
      try {
        pullAndMerge(CloudSyncRefStore.resolveRef(ref), isBackground: true);
      } catch (e) {
        debugPrint('[CloudSyncEngine] Periodic sync notice: $e');
      }
    });
  }

  void stopPeriodicSync() {
    _periodicSyncTimer?.cancel();
    _periodicSyncTimer = null;
  }

  Future<void> syncOnAppPause(dynamic ref) async {
    try {
      final effectiveRef = CloudSyncRefStore.resolveRef(ref);
      final hasPending =
          CloudSyncRefStore.safeRead(effectiveRef, cloudSyncProvider)?.hasPendingChanges ??
              false;
      if (_debounceTimer?.isActive == true || hasPending) {
        _debounceTimer?.cancel();
        debugPrint('[CloudSyncEngine] App Paused -> Bekleyen değişiklikler buluta anında gönderiliyor...');
        if (effectiveRef != null) {
          await pushCurrentState(effectiveRef, rotateSnapshot: false);
        }
      }
    } catch (e) {
      debugPrint('[CloudSyncEngine] syncOnAppPause uyarısı: $e');
    }
  }

  Future<bool> pullAndMerge(
    dynamic ref, {
    bool force = false,
    bool isBackground = false,
  }) async {
    if (_isSyncInProgress) return false;
    CloudSyncNotifier? notifier;
    try {
      final effectiveRef = CloudSyncRefStore.resolveRef(ref);
      if (effectiveRef == null) return false;
      final db = CloudSyncRefStore.safeRead(effectiveRef, databaseProvider);
      final activeSession = CloudSyncRefStore.safeRead(effectiveRef, activeSessionProvider);
      final driveService = CloudSyncRefStore.safeRead(effectiveRef, googleDriveBackupServiceProvider);
      notifier = CloudSyncRefStore.safeRead(effectiveRef, cloudSyncProvider.notifier);
      if (db == null || activeSession == null || driveService == null || notifier == null) {
        return false;
      }
      if (!await driveService.isSignedIn()) return false;

      _isSyncInProgress = true;
      notifier.setStatus(CloudSyncStatus.checking);
      final token = await driveService.getValidAccessToken();
      if (token == null || token.isEmpty) {
        notifier.setStatus(CloudSyncStatus.idle);
        return false;
      }

      return await _executePullCycle(
        effectiveRef: effectiveRef,
        db: db,
        sessionId: activeSession.id,
        notifier: notifier,
        token: token,
        force: force,
      );
    } catch (e, st) {
      debugPrint('[CloudSyncEngine] pullAndMerge hatası: $e\n$st');
      notifier?.setStatus(CloudSyncStatus.error, error: e.toString());
      return false;
    } finally {
      _isSyncInProgress = false;
    }
  }

  Future<bool> _executePullCycle({
    required dynamic effectiveRef,
    required AppDatabase db,
    required String sessionId,
    required CloudSyncNotifier notifier,
    required String token,
    required bool force,
  }) async {
    final dio = Dio();
    final searchRes = await CloudSyncTransferHelper.querySyncFiles(
      dio,
      token,
      appDataQuery: "name = '$syncFileName' and 'appDataFolder' in parents and trashed = false",
      driveRootQuery: "name = '$syncFileName' and trashed = false",
      useDriveRootFallback: _useDriveRootFallback,
      onFallbackToDriveRoot: () => _useDriveRootFallback = true,
      fields: 'files(id, name, modifiedTime, size, md5Checksum)',
    );
    if (searchRes == null || searchRes.statusCode != 200 || searchRes.data == null) {
      notifier.setStatus(CloudSyncStatus.idle);
      return false;
    }

    final files = searchRes.data['files'] as List?;
    if (files == null || files.isEmpty) {
      _isSyncInProgress = false;
      await pushCurrentState(effectiveRef, rotateSnapshot: true);
      return true;
    }

    final remoteFile = files.first as Map<String, dynamic>;
    final remoteFileId = remoteFile['id']?.toString() ?? '';
    if (remoteFileId.isNotEmpty) _cachedSyncFileId = remoteFileId;
    final remoteModified = DateTime.tryParse(remoteFile['modifiedTime']?.toString() ?? '');
    final prefs = await SharedPreferences.getInstance();
    final lastLocalSyncMs = prefs.getInt('CloudSync_LastRemoteSyncTimeMs') ?? 0;

    if (force || remoteModified == null || remoteModified.millisecondsSinceEpoch > lastLocalSyncMs) {
      notifier.setStatus(CloudSyncStatus.syncing);
      final merged = await _downloadAndReconcileRemoteFile(
        dio: dio,
        token: token,
        remoteFileId: remoteFileId,
        remoteModified: remoteModified,
        effectiveRef: effectiveRef,
        db: db,
        sessionId: sessionId,
        notifier: notifier,
        prefs: prefs,
        force: force,
      );
      if (merged) return true;
    }

    notifier.setStatus(CloudSyncStatus.idle);
    return true;
  }

  Future<bool> _downloadAndReconcileRemoteFile({
    required Dio dio,
    required String token,
    required String remoteFileId,
    required DateTime? remoteModified,
    required dynamic effectiveRef,
    required AppDatabase db,
    required String sessionId,
    required CloudSyncNotifier notifier,
    required SharedPreferences prefs,
    required bool force,
  }) async {
    final downloadRes = await dio.get(
      '${GoogleDriveBackupService.driveFilesEndpoint}/$remoteFileId?alt=media',
      options: Options(headers: {'Authorization': 'Bearer $token'}, responseType: ResponseType.plain),
    );
    if (downloadRes.statusCode != 200 || downloadRes.data == null) return false;
    final parsed = jsonDecode(downloadRes.data.toString());
    if (parsed is! Map<String, dynamic>) return false;

    final remoteDeviceId = parsed['SyncMetadata']?['DeviceId']?.toString();
    final remoteDeviceName = parsed['SyncMetadata']?['DeviceName']?.toString() ?? 'Diğer Cihaz';
    final myDeviceId = await getDeviceId();
    if (remoteDeviceId == myDeviceId && !force) {
      if (remoteModified != null) {
        await prefs.setInt('CloudSync_LastRemoteSyncTimeMs', remoteModified.millisecondsSinceEpoch);
      }
      return false;
    }

    await takeLocalSafetySnapshot(db, sessionId);
    final success = await DataReconciliationService.smartMergeCloudPayload(
      db,
      parsed,
      sessionId: sessionId,
    );
    if (!success) return false;

    final nowMs = remoteModified?.millisecondsSinceEpoch ?? DateTime.now().millisecondsSinceEpoch;
    await prefs.setInt('CloudSync_LastRemoteSyncTimeMs', nowMs);
    await prefs.setInt('CloudSync_LastSyncTimestamp', DateTime.now().millisecondsSinceEpoch);
    await prefs.setString('CloudSync_LastSyncedDevice', remoteDeviceName);
    notifier.setStatus(CloudSyncStatus.success, device: remoteDeviceName);
    invalidateAllUiProviders(effectiveRef);
    await pushCurrentState(effectiveRef, rotateSnapshot: false);
    return true;
  }

  Future<bool> pushCurrentState(dynamic ref, {bool rotateSnapshot = false}) async {
    CloudSyncNotifier? notifier;
    try {
      final effectiveRef = CloudSyncRefStore.resolveRef(ref);
      if (effectiveRef == null) return false;
      final driveService = CloudSyncRefStore.safeRead(effectiveRef, googleDriveBackupServiceProvider);
      notifier = CloudSyncRefStore.safeRead(effectiveRef, cloudSyncProvider.notifier);
      if (driveService == null || notifier == null || !await driveService.isSignedIn()) {
        return false;
      }

      notifier.setStatus(CloudSyncStatus.syncing);
      final token = await driveService.getValidAccessToken();
      if (token == null || token.isEmpty) {
        notifier.setStatus(CloudSyncStatus.idle);
        return false;
      }

      final dio = Dio();
      final myDeviceId = await getDeviceId();
      final myDeviceName = getDeviceName();
      final data = jsonDecode(await driveService.createBackupJson()) as Map<String, dynamic>;
      data['SyncMetadata'] = {
        'DeviceId': myDeviceId,
        'DeviceName': myDeviceName,
        'Timestamp': DateTime.now().toIso8601String(),
        'TimestampMs': DateTime.now().millisecondsSinceEpoch,
        'Version': 2,
      };
      final payloadJson = jsonEncode(data);

      await _patchOrCreateSyncFile(dio, token, payloadJson);
      if (rotateSnapshot) {
        await _rotateSnapshot(dio, token, myDeviceId, payloadJson);
      }

      final prefs = await SharedPreferences.getInstance();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt('CloudSync_LastRemoteSyncTimeMs', nowMs);
      await prefs.setInt('CloudSync_LastSyncTimestamp', nowMs);
      await prefs.setString('CloudSync_LastSyncedDevice', myDeviceName);

      notifier.clearPendingChanges();
      notifier.setStatus(CloudSyncStatus.success, device: myDeviceName);
      return true;
    } catch (e, st) {
      debugPrint('[CloudSyncEngine] pushCurrentState hatası: $e\n$st');
      notifier?.setStatus(CloudSyncStatus.error, error: e.toString());
      return false;
    }
  }

  Future<void> _patchOrCreateSyncFile(Dio dio, String token, String payloadJson) async {
    String? targetFileId = _cachedSyncFileId;
    if (targetFileId == null || targetFileId.isEmpty) {
      final res = await CloudSyncTransferHelper.querySyncFiles(
        dio,
        token,
        appDataQuery: "name = '$syncFileName' and 'appDataFolder' in parents and trashed = false",
        driveRootQuery: "name = '$syncFileName' and trashed = false",
        useDriveRootFallback: _useDriveRootFallback,
        onFallbackToDriveRoot: () => _useDriveRootFallback = true,
      );
      final files = res?.statusCode == 200 ? (res?.data?['files'] as List?) : null;
      if (files != null && files.isNotEmpty) {
        targetFileId = files.first['id']?.toString();
        _cachedSyncFileId = targetFileId;
      }
    }

    if (targetFileId != null && targetFileId.isNotEmpty) {
      try {
        final patchRes = await dio.patch(
          '${GoogleDriveBackupService.driveUploadEndpoint}/$targetFileId?uploadType=media',
          data: payloadJson,
          options: Options(headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json; charset=UTF-8'}),
        );
        if (patchRes.statusCode == 200) return;
      } catch (e) {
        debugPrint('[CloudSyncEngine] Cached PATCH uyarısı (yeniden aranacak): $e');
        _cachedSyncFileId = null;
      }
    }

    await CloudSyncTransferHelper.uploadMultipart(
      dio,
      token,
      syncFileName,
      payloadJson,
      useDriveRootFallback: _useDriveRootFallback,
      onFallbackToDriveRoot: () => _useDriveRootFallback = true,
    );
  }

  Future<void> _rotateSnapshot(Dio dio, String token, String myDeviceId, String payloadJson) async {
    final now = DateTime.now();
    final nowStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    await CloudSyncTransferHelper.uploadMultipart(
      dio,
      token,
      '$snapshotPrefix${nowStr}_$myDeviceId.json',
      payloadJson,
      useDriveRootFallback: _useDriveRootFallback,
      onFallbackToDriveRoot: () => _useDriveRootFallback = true,
    );
    await CloudSyncTransferHelper.cleanupOldSnapshots(
      dio,
      token,
      useDriveRootFallback: _useDriveRootFallback,
      onFallbackToDriveRoot: () => _useDriveRootFallback = true,
    );
  }

  Future<List<CloudBackupInfo>> listRollbackSnapshots(dynamic ref) async {
    final effectiveRef = CloudSyncRefStore.resolveRef(ref);
    final driveService = effectiveRef != null
        ? CloudSyncRefStore.safeRead(effectiveRef, googleDriveBackupServiceProvider)
        : null;
    final token = await driveService?.getValidAccessToken();
    if (token == null || token.isEmpty) return [];
    try {
      final res = await CloudSyncTransferHelper.querySyncFiles(
        Dio(),
        token,
        appDataQuery: "name contains '$snapshotPrefix' and 'appDataFolder' in parents and trashed = false",
        driveRootQuery: "name contains '$snapshotPrefix' and trashed = false",
        useDriveRootFallback: _useDriveRootFallback,
        onFallbackToDriveRoot: () => _useDriveRootFallback = true,
        fields: 'files(id, name, modifiedTime, size)',
        orderBy: 'createdTime desc',
        pageSize: 15,
      );
      return res?.statusCode == 200
          ? CloudSyncTransferHelper.parseRollbackSnapshots(res?.data)
          : [];
    } catch (e) {
      debugPrint('[CloudSyncEngine] listRollbackSnapshots hatası: $e');
      return [];
    }
  }

  Future<bool> restoreRollbackSnapshot(dynamic ref, String fileId) async {
    final effectiveRef = CloudSyncRefStore.resolveRef(ref);
    final driveService = effectiveRef != null
        ? CloudSyncRefStore.safeRead(effectiveRef, googleDriveBackupServiceProvider)
        : null;
    if (driveService == null) return false;
    return (await driveService.restoreFromCloud(fileId: fileId)) > 0;
  }
}
