import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';
import 'cloud_sync_payload_codec.dart';
import 'google_drive_auth_helper.dart';
import 'google_drive_error_mapper.dart';

class GoogleDriveCloudFiles {
  static const String driveFilesEndpoint =
      'https://www.googleapis.com/drive/v3/files';
  static const String driveUploadEndpoint =
      'https://www.googleapis.com/upload/drive/v3/files';
  static const String backupFileName = 'Zikirce_CloudBackup.json';

  final Dio dio;

  const GoogleDriveCloudFiles({required this.dio});

  Future<String?> findPrimaryOrLatestCloudFileId(String token) async {
    final searchRes = await dio.get(
      driveFilesEndpoint,
      queryParameters: {
        'spaces': 'appDataFolder',
        'q':
            "name = '$backupFileName' and 'appDataFolder' in parents and trashed = false",
        'fields': 'files(id, name, modifiedTime)',
      },
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    String? targetFileId;
    if (searchRes.statusCode == 200 && searchRes.data != null) {
      final files = searchRes.data['files'] as List?;
      if (files != null && files.isNotEmpty) {
        targetFileId = files.first['id']?.toString();
      }
    }
    if (targetFileId == null || targetFileId.isEmpty) {
      final allBackups = await listCloudBackups(token);
      final cloudOnly = allBackups
          .where((b) => !b.isLocal && !b.fileId.startsWith('local:'))
          .toList();
      if (cloudOnly.isNotEmpty) targetFileId = cloudOnly.first.fileId;
    }
    return targetFileId;
  }

  Future<String?> downloadFileContent(String token, String fileId) async {
    try {
      final res = await dio.get(
        '$driveFilesEndpoint/$fileId?alt=media',
        options: Options(
          headers: {'Authorization': 'Bearer $token'},
          responseType: ResponseType.plain,
          followRedirects: true,
        ),
      );
      if (res.statusCode == 200 && res.data != null) {
        return res.data.toString();
      }
      throw Exception('Drive indirme başarısız: HTTP ${res.statusCode}');
    } on DioException catch (e) {
      throw GoogleDriveErrorMapper.fromDioException(e);
    }
  }

  Future<List<CloudBackupInfo>> listCloudBackups(String? token) async {
    final list = <CloudBackupInfo>[];
    if (token != null && token.isNotEmpty) {
      await _fetchAppDataBackups(token, list);
      await _fetchDriveRootBackups(token, list);
    }
    try {
      final localFiles = await findLocalBackupFiles();
      for (final lf in localFiles) {
        if (!list.any((item) => item.fileName == lf.fileName)) list.add(lf);
      }
    } catch (e) {
      debugPrint('[GoogleDrive] Local backup files scan error: $e');
    }
    list.sort((a, b) => b.modifiedTime.compareTo(a.modifiedTime));
    return list;
  }

  Future<void> _fetchAppDataBackups(
    String token,
    List<CloudBackupInfo> list,
  ) async {
    try {
      final res = await dio.get(
        driveFilesEndpoint,
        queryParameters: {
          'spaces': 'appDataFolder',
          'fields': 'files(id, name, modifiedTime, size)',
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (res.statusCode != 200 || res.data == null) return;
      final files = res.data['files'] as List?;
      if (files == null || files.isEmpty) return;
      for (final f in files) {
        list.add(_parseAppDataBackupItem(f));
      }
    } catch (e) {
      debugPrint('[GoogleDrive] All appData search error: $e');
    }
  }

  CloudBackupInfo _parseAppDataBackupItem(dynamic f) {
    final id = f['id']?.toString() ?? '';
    final name = f['name']?.toString() ?? '';
    final modTime =
        DateTime.tryParse(f['modifiedTime']?.toString() ?? '')?.toLocal() ??
            DateTime.now();
    final size = GoogleDriveBackupPrefsHelper.tryParseInt(f['size']);
    if (name == backupFileName) {
      return CloudBackupInfo(
        fileId: id,
        fileName: backupFileName,
        modifiedTime: modTime,
        deviceName: 'Ana Sürüm (.NET MAUI / Flutter)',
        displayName: 'Otomatik Bulut Yedeği (En Son)',
        sizeBytes: size,
      );
    }
    int? streak;
    int? zikirCount;
    var devName = 'Bulut Cihazı';
    var dispName = 'Geçmiş Yedek';
    if (name.startsWith('Zikirce_Backup_') && name.endsWith('.json')) {
      final parts = name.substring(0, name.length - 5).split('_');
      if (parts.length >= 7) {
        if (parts[4].startsWith('S')) streak = int.tryParse(parts[4].substring(1));
        if (parts[5].startsWith('Z')) {
          zikirCount = int.tryParse(parts[5].substring(1));
        }
        devName = parts.sublist(6).join(' ').replaceAll('_', ' ');
        dispName =
            'Geçmiş Yedek (Seri: ${streak ?? 0}, Zikir: ${zikirCount ?? 0})';
      }
    }
    return CloudBackupInfo(
      fileId: id,
      fileName: name,
      modifiedTime: modTime,
      deviceName: devName,
      displayName: dispName,
      streakCount: streak,
      zikirCount: zikirCount,
      sizeBytes: size,
    );
  }

  Future<void> _fetchDriveRootBackups(
    String token,
    List<CloudBackupInfo> list,
  ) async {
    try {
      final res = await dio.get(
        driveFilesEndpoint,
        queryParameters: {
          'spaces': 'drive',
          'q':
              "(name contains 'Zikirce' or name contains 'zikir') and trashed = false",
          'fields': 'files(id, name, modifiedTime, size)',
          'orderBy': 'modifiedTime desc',
        },
        options: Options(headers: {'Authorization': 'Bearer $token'}),
      );
      if (res.statusCode != 200 || res.data == null) return;
      final files = res.data['files'] as List?;
      if (files == null) return;
      for (final f in files) {
        final id = f['id']?.toString() ?? '';
        final name = f['name']?.toString() ?? '';
        if (list.any((item) => item.fileId == id)) continue;
        final modTime =
            DateTime.tryParse(f['modifiedTime']?.toString() ?? '')?.toLocal() ??
                DateTime.now();
        list.add(CloudBackupInfo(
          fileId: id,
          fileName: name,
          modifiedTime: modTime,
          deviceName: 'Google Drive',
          displayName: 'Drive Yedeği ($name)',
          sizeBytes: GoogleDriveBackupPrefsHelper.tryParseInt(f['size']),
        ));
      }
    } catch (e) {
      debugPrint('[GoogleDrive] Drive root search error: $e');
    }
  }

  Future<List<CloudBackupInfo>> findLocalBackupFiles() async {
    final localList = <CloudBackupInfo>[];
    final candidateDirs = <Directory>[];
    try {
      candidateDirs.add(await getApplicationDocumentsDirectory());
    } catch (e) {
      debugPrint('[google_drive_cloud_files.dart] suppressed error: $e');
    }
    if (Platform.isAndroid) {
      candidateDirs.add(Directory('/storage/emulated/0/Download'));
      candidateDirs.add(Directory('/sdcard/Download'));
    }
    for (final dir in candidateDirs) {
      if (!dir.existsSync()) continue;
      try {
        for (final entity in dir.listSync()) {
          if (entity is! File) continue;
          final name = entity.uri.pathSegments.last;
          if (name.startsWith('Zikirce_') &&
              (name.endsWith('.json') || name.endsWith('.zikirback'))) {
            final stat = entity.statSync();
            localList.add(CloudBackupInfo(
              fileId: 'local:${entity.path}',
              fileName: name,
              modifiedTime: stat.modified,
              deviceName: 'Cihaz Hafızası (İndirilenler)',
              displayName: 'Yerel Yedek ($name)',
              sizeBytes: stat.size,
              isLocal: true,
              localFilePath: entity.path,
            ));
          }
        }
      } catch (e) {
        debugPrint('[GoogleDrive] Directory scan error for ${dir.path}: $e');
      }
    }
    return localList;
  }

  Future<void> uploadBackupContent({
    required String token,
    required String jsonContent,
    required int streak,
  }) async {
    try {
      await _uploadToSpace(
        token: token,
        jsonContent: jsonContent,
        streak: streak,
        useAppData: true,
      );
    } on DioException catch (e) {
      final mapped = GoogleDriveErrorMapper.fromDioException(e);
      if (e.response?.statusCode == 403 &&
          mapped.kind != GoogleDriveErrorKind.storageQuotaExceeded &&
          mapped.kind != GoogleDriveErrorKind.apiNotEnabled &&
          mapped.kind != GoogleDriveErrorKind.rateLimited) {
        debugPrint(
          '[GoogleDrive] appDataFolder 403 (${mapped.apiReason ?? 'unknown'}); drive.file kök dizinine yükleniyor.',
        );
        try {
          await _uploadToSpace(
            token: token,
            jsonContent: jsonContent,
            streak: streak,
            useAppData: false,
          );
          return;
        } on DioException catch (fallbackErr) {
          throw GoogleDriveErrorMapper.fromDioException(fallbackErr);
        }
      }
      throw mapped;
    }
  }

  Future<void> _uploadToSpace({
    required String token,
    required String jsonContent,
    required int streak,
    required bool useAppData,
  }) async {
    final searchRes = await dio.get(
      driveFilesEndpoint,
      queryParameters: {
        'spaces': useAppData ? 'appDataFolder' : 'drive',
        'q': useAppData
            ? "name = '$backupFileName' and 'appDataFolder' in parents and trashed = false"
            : "name = '$backupFileName' and trashed = false",
      },
      options: Options(headers: {'Authorization': 'Bearer $token'}),
    );
    String? existingFileId;
    if (searchRes.statusCode == 200 && searchRes.data != null) {
      final files = searchRes.data['files'] as List?;
      if (files != null && files.isNotEmpty) {
        existingFileId = files.first['id']?.toString();
      }
    }
    if (existingFileId != null && existingFileId.isNotEmpty) {
      final contentBytes = utf8.encode(jsonContent);
      try {
        await dio.patch(
          '$driveUploadEndpoint/$existingFileId?uploadType=media',
          data: contentBytes,
          options: Options(
            headers: {
              'Authorization': 'Bearer $token',
              'Content-Type': 'application/json; charset=UTF-8',
              Headers.contentLengthHeader: contentBytes.length,
            },
          ),
        );
      } on DioException catch (patchErr) {
        if (patchErr.response?.statusCode == 404 ||
            GoogleDriveErrorMapper.isFilePermissionError(patchErr)) {
          await _uploadMultipart(
            token,
            backupFileName,
            jsonContent,
            useAppData: useAppData,
          );
        } else {
          rethrow;
        }
      }
    } else {
      await _uploadMultipart(
        token,
        backupFileName,
        jsonContent,
        useAppData: useAppData,
      );
    }
    final now = DateTime.now();
    final nowStr =
        '${now.year}${now.month.toString().padLeft(2, '0')}${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}${now.minute.toString().padLeft(2, '0')}${now.second.toString().padLeft(2, '0')}';
    final timestampedName =
        'Zikirce_Backup_${nowStr}_S${streak}_Z0_${Platform.operatingSystem}.json';
    await _uploadMultipart(
      token,
      timestampedName,
      jsonContent,
      useAppData: useAppData,
    );
  }

  Future<void> _uploadMultipart(
    String token,
    String filename,
    String content, {
    bool useAppData = true,
  }) async {
    final boundary =
        '----WebKitFormBoundary${DateTime.now().millisecondsSinceEpoch}';
    final bodyBytes = CloudSyncPayloadCodec.buildMultipartPayloadBytes(
      boundary: boundary,
      filename: filename,
      content: content,
      useAppData: useAppData,
    );
    await dio.post(
      '$driveUploadEndpoint?uploadType=multipart',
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

  Future<String> readLocalBackupJson(String filePath) async {
    final file = File(filePath);
    if (!file.existsSync()) {
      throw Exception('Yedek dosyası bulunamadı: $filePath');
    }
    final isZip = filePath.endsWith('.zikirback') || filePath.endsWith('.zip');
    if (!isZip) {
      return await file.readAsString(encoding: utf8);
    }
    final bytes = await file.readAsBytes();
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      for (final entry in archive) {
        if (entry.isFile &&
            (entry.name == 'backup.json' ||
                entry.name == 'metadata.json' ||
                entry.name.endsWith('.json'))) {
          return utf8.decode(entry.content as List<int>);
        }
      }
    } catch (zipErr) {
      debugPrint(
          '[GoogleDrive] Not a valid ZIP, attempting direct JSON parse: $zipErr');
      return utf8.decode(bytes);
    }
    throw Exception('Yedek paketi içinde geçerli JSON verisi bulunamadı.');
  }
}
