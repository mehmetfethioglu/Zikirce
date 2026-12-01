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
import 'google_drive_backup_service.dart';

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
      final json = await driveService.createBackupJson();
      final docDir = await getApplicationDocumentsDirectory();
      final file = File('${docDir.path}/Zikirce_SafetySnapshot_PreSync.json');
      await file.writeAsString(json, encoding: utf8);
      debugPrint('[CloudSyncEngine] 🛡️ Yerel güvenlik kopyası alındı: ${file.path}');
    } catch (e) {
      debugPrint('[CloudSyncEngine] Yerel güvenlik kopyası uyarısı: $e');
    }
  }

  static Future<Response<dynamic>?> querySyncFiles(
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
        return await dio.get(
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
      return await dio.get(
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
    } on DioException catch (e) {
      if (e.response?.statusCode == 401 || e.response?.statusCode == 403) {
        debugPrint('[CloudSyncEngine] Drive sorgu yetkisi yetersiz (${e.response?.statusCode}), sessizce atlanıyor.');
        return null;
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
      final metadataJson = jsonEncode(<String, dynamic>{
        'name': filename,
        if (useAppData) 'parents': ['appDataFolder'],
      });
      final body = '--$boundary\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n'
          '$metadataJson\r\n'
          '--$boundary\r\n'
          'Content-Type: application/json; charset=UTF-8\r\n\r\n'
          '$content\r\n'
          '--$boundary--\r\n';
      await dio.post(
        '${GoogleDriveBackupService.driveUploadEndpoint}?uploadType=multipart',
        data: body,
        options: Options(
          headers: {
            'Authorization': 'Bearer $token',
            'Content-Type': 'multipart/related; boundary=$boundary',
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
      final files = res?.statusCode == 200 ? (res?.data?['files'] as List?) : null;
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
