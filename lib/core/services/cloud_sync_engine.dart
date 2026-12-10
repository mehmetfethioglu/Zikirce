import 'dart:async';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../providers/database_provider.dart';
import '../providers/google_drive_backup_provider.dart';
import '../session/session_providers.dart';
import 'cloud_sync_payload_codec.dart';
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

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      sendTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
    ),
  );

  Timer? _debounceTimer;
  Timer? _periodicSyncTimer;
  String? _cachedSyncFileId;
  bool _isSyncInProgress = false;
  bool _isPushInProgress = false;
  bool _hasQueuedPush = false;
  bool _useDriveRootFallback = false;
  final CloudSyncAuthBackoff _authBackoff = CloudSyncAuthBackoff();

  bool get isAuthDeniedBlocked =>
      _authBackoff.isBlocked && _authBackoff.blockReason == 'forbidden';

  void resetAuthBackoff() {
    _authBackoff.reset();
    _useDriveRootFallback = false;
    _cachedSyncFileId = null;
  }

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
    if (_isPushInProgress || _authBackoff.isBlocked) return;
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
    if (force) _authBackoff.reset();
    CloudSyncNotifier? notifier;
    String? activeToken;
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
      activeToken = token;
      if (token == null || token.isEmpty || (!force && _authBackoff.isBlockedForToken(token))) {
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
      if (CloudSyncAuthBackoff.isAuthDeniedException(e)) {
        _authBackoff.recordForbidden(activeToken);
      } else if (e is OutOfMemoryError) {
        _authBackoff.recordOom();
      }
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
    final searchRes = await CloudSyncTransferHelper.querySyncFiles(
      _dio,
      token,
      appDataQuery: "name = '$syncFileName' and 'appDataFolder' in parents and trashed = false",
      driveRootQuery: "name = '$syncFileName' and trashed = false",
      useDriveRootFallback: _useDriveRootFallback,
      onFallbackToDriveRoot: () => _useDriveRootFallback = true,
      fields: 'files(id, name, modifiedTime, size, md5Checksum)',
    );
    if (searchRes.isForbidden) {
      _authBackoff.recordForbidden(token);
      notifier.setStatus(CloudSyncStatus.idle);
      return false;
    }
    if (!searchRes.isOk || searchRes.response?.data == null) {
      notifier.setStatus(CloudSyncStatus.idle);
      return false;
    }

    final files = searchRes.response!.data['files'] as List?;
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
    final downloadRes = await _dio.get(
      '${GoogleDriveBackupService.driveFilesEndpoint}/$remoteFileId?alt=media',
      options: Options(headers: {'Authorization': 'Bearer $token'}, responseType: ResponseType.plain),
    );
    if (downloadRes.statusCode != 200 || downloadRes.data == null) return false;
    final parsed = await CloudSyncPayloadCodec.decodeJsonMapOffMainIsolate(downloadRes.data.toString());
    if (parsed == null) return false;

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
    if (_isPushInProgress) {
      _hasQueuedPush = true;
      return false;
    }
    CloudSyncNotifier? notifier;
    String? activeToken;
    dynamic resolvedRef;
    var pushSucceeded = false;
    _isPushInProgress = true;
    try {
      final effectiveRef = CloudSyncRefStore.resolveRef(ref);
      resolvedRef = effectiveRef;
      if (effectiveRef == null) return false;
      final driveService = CloudSyncRefStore.safeRead(effectiveRef, googleDriveBackupServiceProvider);
      notifier = CloudSyncRefStore.safeRead(effectiveRef, cloudSyncProvider.notifier);
      if (driveService == null || notifier == null || !await driveService.isSignedIn()) {
        return false;
      }

      notifier.setStatus(CloudSyncStatus.syncing);
      final token = await driveService.getValidAccessToken();
      activeToken = token;
      if (token == null || token.isEmpty || _authBackoff.isBlockedForToken(token)) {
        notifier.setStatus(CloudSyncStatus.idle);
        return false;
      }

      final myDeviceId = await getDeviceId();
      final myDeviceName = getDeviceName();
      final data = await driveService.createBackupPayload(includeAvatarBase64: false);
      data['SyncMetadata'] = {
        'DeviceId': myDeviceId,
        'DeviceName': myDeviceName,
        'Timestamp': DateTime.now().toIso8601String(),
        'TimestampMs': DateTime.now().millisecondsSinceEpoch,
        'Version': 2,
      };
      final payloadJson = await CloudSyncPayloadCodec.encodeJsonOffMainIsolate(data, pretty: false);
      if (payloadJson.length > CloudSyncPayloadCodec.maxSyncPayloadBytes) {
        debugPrint('[CloudSyncEngine] Sync payload exceeds safety ceiling (${payloadJson.length} chars), skipping upload.');
        notifier.setStatus(CloudSyncStatus.idle);
        return false;
      }

      if (!await _patchOrCreateSyncFile(token, payloadJson)) {
        notifier.setStatus(CloudSyncStatus.idle);
        return false;
      }
      if (rotateSnapshot) {
        await CloudSyncTransferHelper.rotateSnapshot(
          _dio,
          token,
          myDeviceId,
          payloadJson,
          useDriveRootFallback: _useDriveRootFallback,
          onFallbackToDriveRoot: () => _useDriveRootFallback = true,
        );
      }

      final prefs = await SharedPreferences.getInstance();
      final nowMs = DateTime.now().millisecondsSinceEpoch;
      await prefs.setInt('CloudSync_LastRemoteSyncTimeMs', nowMs);
      await prefs.setInt('CloudSync_LastSyncTimestamp', nowMs);
      await prefs.setString('CloudSync_LastSyncedDevice', myDeviceName);

      notifier.clearPendingChanges();
      notifier.setStatus(CloudSyncStatus.success, device: myDeviceName);
      pushSucceeded = true;
      return true;
    } catch (e, st) {
      if (CloudSyncAuthBackoff.isAuthDeniedException(e)) {
        _authBackoff.recordForbidden(activeToken);
      } else if (e is OutOfMemoryError) {
        _authBackoff.recordOom();
      }
      debugPrint('[CloudSyncEngine] pushCurrentState hatası: $e\n$st');
      notifier?.setStatus(CloudSyncStatus.error, error: e.toString());
      return false;
    } finally {
      _isPushInProgress = false;
      if (_hasQueuedPush) {
        _hasQueuedPush = false;
        if (pushSucceeded && !_authBackoff.isBlocked) {
          triggerDebouncedSync(resolvedRef, delay: const Duration(seconds: 5));
        }
      }
    }
  }

  Future<bool> _patchOrCreateSyncFile(String token, String payloadJson) async {
    final result = await CloudSyncTransferHelper.patchOrCreateSyncFile(
      _dio,
      token,
      payloadJson,
      cachedFileId: _cachedSyncFileId,
      useDriveRootFallback: _useDriveRootFallback,
      onFallbackToDriveRoot: () => _useDriveRootFallback = true,
    );
    _cachedSyncFileId = result.cachedFileId;
    if (result.forbidden) {
      _authBackoff.recordForbidden(token);
      return false;
    }
    return result.ok;
  }

  Future<List<CloudBackupInfo>> listRollbackSnapshots(dynamic ref) async {
    final effectiveRef = CloudSyncRefStore.resolveRef(ref);
    final driveService = effectiveRef != null
        ? CloudSyncRefStore.safeRead(effectiveRef, googleDriveBackupServiceProvider)
        : null;
    final token = await driveService?.getValidAccessToken();
    if (token == null || token.isEmpty) return [];
    try {
      return await CloudSyncTransferHelper.fetchRollbackSnapshots(
        _dio,
        token,
        useDriveRootFallback: _useDriveRootFallback,
        onFallbackToDriveRoot: () => _useDriveRootFallback = true,
      );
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
