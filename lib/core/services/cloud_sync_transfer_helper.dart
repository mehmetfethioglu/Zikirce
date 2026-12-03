import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../providers/tv_mode_provider.dart';
import 'cloud_sync_payload_codec.dart';
import 'google_drive_backup_service.dart';

enum SyncQueryStatus { ok, forbidden, error }

class SyncQueryResult {
  final SyncQueryStatus status;
  final Response<dynamic>? response;
  final int? statusCode;

  const SyncQueryResult._({
    required this.status,
    this.response,
    this.statusCode,
  });

  factory SyncQueryResult.ok(Response<dynamic> response) => SyncQueryResult._(
        status: SyncQueryStatus.ok,
        response: response,
        statusCode: response.statusCode,
      );

  factory SyncQueryResult.forbidden(int? statusCode) => SyncQueryResult._(
        status: SyncQueryStatus.forbidden,
        statusCode: statusCode,
      );

  factory SyncQueryResult.error([int? statusCode]) => SyncQueryResult._(
        status: SyncQueryStatus.error,
        statusCode: statusCode,
      );

  bool get isOk => status == SyncQueryStatus.ok;
  bool get isForbidden => status == SyncQueryStatus.forbidden;
}

/// Google Drive senkronizasyon HTTP, snapshot ve cihaz kimliği yardımcıları.
class CloudSyncTransferHelper {
  CloudSyncTransferHelper._();

  static const String syncFileName = 'Zikirce_CloudSync.json';
  static const String snapshotPrefix = 'Zikirce_Sync_Snapshot_';
  static const int maxSnapshots = 10;

  static Future<String> getDeviceId() async {
    final prefs = await SharedPreferences.getInstance();
    var id = prefs.getString('CloudSync_DeviceId');
    if (id == null || id.isEmpty) {
      final rand = Random.secure();
      final bytes = List<int>.generate(16, (_) => rand.nextInt(256));
      id = sha256.convert(bytes).toString().substring(0, 16);
      await prefs.setString('CloudSync_DeviceId', id);
    }
    return id;
  }

  static String getDeviceName() {
    if (Platform.isAndroid) {
      return TvModeService.isHardwareTv ? 'Android TV' : 'Android Cihaz';
    }
    if (Platform.isIOS) return 'Apple Cihaz';
    if (Platform.isWindows) return 'Windows Masaüstü';
    if (Platform.isMacOS) return 'macOS Bilgisayar';
    if (Platform.isLinux) return 'Linux Bilgisayar';
    return 'Zikirce Cihazı';
  }

  static Future<void> takeLocalSafetySnapshot(AppDatabase db, String? sessionId) async {
    try {
      final driveService = GoogleDriveBackupService(db: db, sessionId: sessionId);
      final json = await driveService.createBackupJson(
        pretty: false,
        includeAvatarBase64: false,
      );
      final docDir = await getApplicationDocumentsDirectory();
      final file = File('${docDir.path}/Zikirce_SafetySnapshot_PreSync.json');
      await file.writeAsString(json, encoding: utf8);
      debugPrint('[CloudSyncEngine] 🛡️ Yerel güvenlik kopyası alındı: ${file.path}');
    } catch (e) {
      debugPrint('[CloudSyncEngine] Yerel güvenlik kopyası uyarısı: $e');
    }
  }

  static Future<SyncQueryResult> querySyncFiles(
    Dio dio,
    String token, {
    required String appDataQuery,
    required String driveRootQuery,
    required bool useDriveRootFallback,
    required VoidCallback onFallbackToDriveRoot,
    String? fields,
    String? orderBy,
    int? pageSize,
  }) async {
    if (!useDriveRootFallback) {
      try {
        final res = await dio.get(
          GoogleDriveBackupService.driveFilesEndpoint,
          queryParameters: {
            'spaces': 'appDataFolder',
            'q': appDataQuery,
            if (fields != null) 'fields': fields,
            if (orderBy != null) 'orderBy': orderBy,
            if (pageSize != null) 'pageSize': pageSize,
          },
          options: Options(headers: {'Authorization': 'Bearer $token'}),
        );
        return res.statusCode == 200
            ? SyncQueryResult.ok(res)
            : SyncQueryResult.error(res.statusCode);
      } on DioException catch (e) {
        if (e.response?.statusCode == 403) {
          debugPrint('[CloudSyncEngine] appDataFolder 403 döndü; drive.file (spaces=drive) moduna geçiliyor.');
          onFallbackToDriveRoot();
        } else {
          rethrow;
        }
      }
    }

    try {
      final res = await dio.get(
        GoogleDriveBackupService.driveFilesEndpoint,
        queryParameters: {
          'spaces': 'drive',
          'q': driveRootQuery,
          if (fields != null) 'fields': fields,
          if (orderBy != null) 'orderBy': orderBy,
          if (pageSize != null) 'pageSize': pageSize,
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      return res.statusCode == 200
          ? SyncQueryResult.ok(res)
          : SyncQueryResult.error(res.statusCode);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        debugPrint('[CloudSyncEngine] Drive sorgu yetkisi yetersiz (${e.response?.statusCode}), geri çekilme etkinleştirildi.');
        return SyncQueryResult.forbidden(e.response?.statusCode);
      }
      rethrow;
    }
  }

  static Future<void> uploadMultipart(
    Dio dio,
    String token,
    String filename,
    String content, {
    required bool useDriveRootFallback,
    required VoidCallback onFallbackToDriveRoot,
  }) async {
    Future<void> sendPost({required bool useAppData}) async {
      final boundary = '----WebKitFormBoundary${DateTime.now().millisecondsSinceEpoch}';
      final bodyBytes = CloudSyncPayloadCodec.buildMultipartPayloadBytes(
        boundary: boundary,
        filename: filename,
        content: content,
        useAppData: useAppData,
      );
      await dio.post(
        '${GoogleDriveBackupService.driveUploadEndpoint}?uploadType=multipart',
        data: bodyBytes,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'multipart/related; boundary=$boundary',
            Headers.contentLengthHeader: bodyBytes.length,
          },
        ),
      );
    }

    if (!useDriveRootFallback) {
      try {
        await sendPost(useAppData: true);
        return;
      } on DioException catch (e) {
        if (e.response?.statusCode == 403) {
          debugPrint('[CloudSyncEngine] appDataFolder yükleme 403 döndü; drive.file kök dizinine yükleniyor.');
          onFallbackToDriveRoot();
        } else {
          rethrow;
        }
      }
    }
    await sendPost(useAppData: false);
  }

  static Future<void> cleanupOldSnapshots(
    Dio dio,
    String token, {
    required bool useDriveRootFallback,
    required VoidCallback onFallbackToDriveRoot,
  }) async {
    try {
      final res = await querySyncFiles(
        dio,
        token,
        appDataQuery: "name contains '$snapshotPrefix' and 'appDataFolder' in parents and trashed = false",
        driveRootQuery: "name contains '$snapshotPrefix' and trashed = false",
        useDriveRootFallback: useDriveRootFallback,
        onFallbackToDriveRoot: onFallbackToDriveRoot,
        fields: 'files(id, name, createdTime)',
        orderBy: 'createdTime desc',
      );
      if (!res.isOk) return;
      final files = res.response?.data?['files'] as List?;
      if (files != null && files.length > maxSnapshots) {
        for (int i = maxSnapshots; i < files.length; i++) {
          final oldId = files[i]['id']?.toString();
          if (oldId != null && oldId.isNotEmpty) {
            await dio.delete(
              '${GoogleDriveBackupService.driveFilesEndpoint}/$oldId',
              options: Options(headers: {'Authorization': 'Bearer $token'}),
            );
            debugPrint('[CloudSyncEngine] 10 kuralı gereği eski snapshot silindi: $oldId');
          }
        }
      }
    } catch (e) {
      debugPrint('[CloudSyncEngine] Snapshot temizleme uyarısı: $e');
    }
  }

  static Future<({bool ok, bool forbidden, String? cachedFileId})>
      patchOrCreateSyncFile(
    Dio dio,
    String token,
    String payloadJson, {
    required String? cachedFileId,
    required bool useDriveRootFallback,
    required VoidCallback onFallbackToDriveRoot,
  }) async {
    var targetFileId = cachedFileId;
    if (targetFileId == null || targetFileId.isEmpty) {
      final res = await querySyncFiles(
        dio,
        token,
        appDataQuery:
            "name = '$syncFileName' and 'appDataFolder' in parents and trashed = false",
        driveRootQuery: "name = '$syncFileName' and trashed = false",
        useDriveRootFallback: useDriveRootFallback,
        onFallbackToDriveRoot: onFallbackToDriveRoot,
      );
      if (res.isForbidden) {
        return (ok: false, forbidden: true, cachedFileId: null);
      }
      final files = res.isOk ? (res.response?.data?['files'] as List?) : null;
      if (files != null && files.isNotEmpty) {
        targetFileId = files.first['id']?.toString();
      }
    }

    if (targetFileId != null && targetFileId.isNotEmpty) {
      try {
        final patchRes = await dio.patch(
          '${GoogleDriveBackupService.driveUploadEndpoint}/$targetFileId?uploadType=media',
          data: payloadJson,
          options: Options(headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'application/json; charset=UTF-8',
          }),
        );
        if (patchRes.statusCode == 200) {
          return (ok: true, forbidden: false, cachedFileId: targetFileId);
        }
      } catch (e) {
        if (CloudSyncAuthBackoff.isAuthDeniedException(e)) {
          return (ok: false, forbidden: true, cachedFileId: null);
        }
        debugPrint('[CloudSyncEngine] Cached PATCH uyarısı (yeniden aranacak): $e');
        targetFileId = null;
      }
    }

    await uploadMultipart(
      dio,
      token,
      syncFileName,
      payloadJson,
      useDriveRootFallback: useDriveRootFallback,
      onFallbackToDriveRoot: onFallbackToDriveRoot,
    );
    return (ok: true, forbidden: false, cachedFileId: targetFileId);
  }

  static Future<void> rotateSnapshot(
    Dio dio,
    String token,
    String myDeviceId,
    String payloadJson, {
    required bool useDriveRootFallback,
    required VoidCallback onFallbackToDriveRoot,
  }) async {
    final now = DateTime.now();
    final nowStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    await uploadMultipart(
      dio,
      token,
      '$snapshotPrefix${nowStr}_$myDeviceId.json',
      payloadJson,
      useDriveRootFallback: useDriveRootFallback,
      onFallbackToDriveRoot: onFallbackToDriveRoot,
    );
    await cleanupOldSnapshots(
      dio,
      token,
      useDriveRootFallback: useDriveRootFallback,
      onFallbackToDriveRoot: onFallbackToDriveRoot,
    );
  }

  static Future<List<CloudBackupInfo>> fetchRollbackSnapshots(
    Dio dio,
    String token, {
    required bool useDriveRootFallback,
    required VoidCallback onFallbackToDriveRoot,
  }) async {
    final res = await querySyncFiles(
      dio,
      token,
      appDataQuery:
          "name contains '$snapshotPrefix' and 'appDataFolder' in parents and trashed = false",
      driveRootQuery: "name contains '$snapshotPrefix' and trashed = false",
      useDriveRootFallback: useDriveRootFallback,
      onFallbackToDriveRoot: onFallbackToDriveRoot,
      fields: 'files(id, name, modifiedTime, size)',
      orderBy: 'createdTime desc',
      pageSize: 15,
    );
    return res.isOk ? parseRollbackSnapshots(res.response?.data) : [];
  }

  static List<CloudBackupInfo> parseRollbackSnapshots(dynamic data) {
    final list = <CloudBackupInfo>[];
    final files = data is Map ? data['files'] as List? : null;
    if (files == null) return list;
    for (final f in files) {
      final fileId = f['id']?.toString() ?? '';
      final fileName = f['name']?.toString() ?? '';
      final modStr = f['modifiedTime']?.toString();
      final dt = modStr != null ? DateTime.tryParse(modStr) ?? DateTime.now() : DateTime.now();
      list.add(CloudBackupInfo(
        fileId: fileId,
        fileName: fileName,
        modifiedTime: dt,
        deviceName: fileName.contains('_') ? 'Yedek Snapshot' : 'Bulut Yedeği',
        displayName:
            '${dt.day.toString().padLeft(2, '0')}.${dt.month.toString().padLeft(2, '0')}.${dt.year} ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}',
        sizeBytes: int.tryParse(f['size']?.toString() ?? '0'),
      ));
    }
    return list;
  }
}
