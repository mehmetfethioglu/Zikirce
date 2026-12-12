import 'dart:convert';
import 'dart:io';

import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'cloud_sync_models.dart';

class GoogleDriveFileTransport {
  static const String driveFilesEndpoint = 'https://www.googleapis.com/drive/v3/files';
  static const String driveUploadEndpoint = 'https://www.googleapis.com/upload/drive/v3/files';
  static const String backupFileName = 'hasibu_sync.enc';
  static const String masterVaultFileName = 'hasibu_master_vault.enc';
  static const String portalQueueFileName = 'hasibu_portal_queue.enc';
  static const String legacyBackupFileName = 'Hasibu_CloudSync_v1.json';

  final Dio dio;
  final Future<String?> Function() refreshTokenCallback;
  final void Function(String) onWarning;

  GoogleDriveFileTransport({
    required this.dio,
    required this.refreshTokenCallback,
    required this.onWarning,
  });

  static String? parseProfileIdFromFileName(String fileName) {
    final clean = fileName.trim();
    if (clean == backupFileName) return 'default';
    final match = RegExp(r'^hasibu_sync_([a-z0-9_-]+)\.enc$').firstMatch(clean);
    return match != null ? CloudSyncSlug.normalizeProfileId(match.group(1)) : null;
  }

  static String detectDefaultGoogleDrivePath() {
    try {
      if (!Platform.isWindows) return '';
      final userProfile = Platform.environment['USERPROFILE'];
      final candidates = <String>[
        r"G:\Drive'ım",
        r'G:\My Drive',
        if (userProfile != null) ...[
          p.join(userProfile, 'Google Drive'),
          p.join(userProfile, 'GoogleDrive'),
          p.join(userProfile, "Drive'ım"),
        ],
      ];
      for (final root in candidates) {
        if (Directory(root).existsSync()) return p.join(root, 'Hasibu', 'CloudSync');
      }
    } catch (e) {
      debugPrint('GoogleDriveSyncService: detectDefaultGoogleDrivePath uyarısı: $e');
    }
    return '';
  }

  Future<T> runWithTokenRefresh<T>(String initialToken, Future<T> Function(String token) action) async {
    try {
      return await action(initialToken);
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        final refreshed = await refreshTokenCallback();
        if (refreshed != null && refreshed.isNotEmpty) return await action(refreshed);
      }
      rethrow;
    }
  }

  Future<List<dynamic>> listDriveFiles(String token) async {
    final resp = await dio.get<Map<String, dynamic>>(
      driveFilesEndpoint,
      queryParameters: const {
        'q': 'trashed = false',
        'spaces': 'drive',
        'fields': 'files(id, name, modifiedTime, size)',
        'orderBy': 'modifiedTime desc',
        'pageSize': 100,
      },
      options: Options(headers: {HttpHeaders.authorizationHeader: 'Bearer $token'}),
    );
    return resp.data?['files'] as List<dynamic>? ?? const <dynamic>[];
  }

  Future<String?> downloadRemoteFileText(String token, String fileId) async {
    final resp = await dio.get<String>(
      '$driveFilesEndpoint/$fileId?alt=media',
      options: Options(
        headers: {HttpHeaders.authorizationHeader: 'Bearer $token'},
        responseType: ResponseType.plain,
      ),
    );
    return resp.data;
  }

  Future<void> uploadEncryptedPayload(
    String token, {
    required String targetRemoteName,
    required String primaryEncryptedPayload,
    required List<int> payloadBytes,
    required DateTime now,
  }) async {
    final existingFileId = await findRemoteFileId(token, fileName: targetRemoteName);
    if (existingFileId != null) {
      await dio.patch<void>(
        '$driveUploadEndpoint/$existingFileId?uploadType=media',
        data: Stream.fromIterable([payloadBytes]),
        options: Options(headers: {
          HttpHeaders.authorizationHeader: 'Bearer $token',
          HttpHeaders.contentTypeHeader: 'application/octet-stream',
          HttpHeaders.contentLengthHeader: payloadBytes.length,
        }),
      );
      return;
    }
    final boundary = 'hasibu_sync_${now.millisecondsSinceEpoch}';
    final metaJson = jsonEncode({'name': targetRemoteName, 'mimeType': 'application/octet-stream'});
    final body = '--$boundary\r\n'
        'Content-Type: application/json; charset=UTF-8\r\n\r\n$metaJson\r\n'
        '--$boundary\r\n'
        'Content-Type: application/octet-stream\r\n\r\n$primaryEncryptedPayload\r\n'
        '--$boundary--';
    await dio.post<void>(
      '$driveUploadEndpoint?uploadType=multipart',
      data: body,
      options: Options(headers: {
        HttpHeaders.authorizationHeader: 'Bearer $token',
        HttpHeaders.contentTypeHeader: 'multipart/related; boundary=$boundary',
      }),
    );
  }

  Future<({String rawPayload, String fileId})?> downloadEncryptedPayload(
    String token, {
    required String preferredFile,
    String fallbackMasterFile = masterVaultFileName,
    bool includeLegacyDefault = true,
  }) async {
    var fileId = await findRemoteFileId(token, fileName: preferredFile);
    if (fileId == null && fallbackMasterFile != preferredFile) {
      fileId = await findRemoteFileId(token, fileName: fallbackMasterFile);
    }
    if (fileId == null && includeLegacyDefault) {
      fileId = await findRemoteFileId(token, fileName: legacyBackupFileName);
    }
    if (fileId == null) return null;
    final data = await downloadRemoteFileText(token, fileId);
    return (data != null && data.isNotEmpty) ? (rawPayload: data, fileId: fileId) : null;
  }

  Future<String?> findRemoteFileId(String token, {String fileName = backupFileName}) async {
    final resp = await dio.get<Map<String, dynamic>>(
      driveFilesEndpoint,
      queryParameters: {
        'q': "name = '$fileName' and trashed = false",
        'spaces': 'drive',
        'fields': 'files(id, name, modifiedTime)',
        'pageSize': 1,
      },
      options: Options(headers: {HttpHeaders.authorizationHeader: 'Bearer $token'}),
    );
    final files = resp.data?['files'] as List<dynamic>?;
    return (files == null || files.isEmpty) ? null : (files.first as Map<String, dynamic>)['id'] as String?;
  }

  Future<String> resolveEffectiveSyncFolder(String customFolderPath) async =>
      customFolderPath.trim().isNotEmpty ? customFolderPath.trim() : detectDefaultGoogleDrivePath();

  Future<String> openSyncFolderInExplorer(String configuredFolderPath) async {
    var targetDirPath = await resolveEffectiveSyncFolder(configuredFolderPath);
    if (targetDirPath.isEmpty) {
      try {
        targetDirPath = (await getApplicationSupportDirectory()).path;
      } catch (e) {
        onWarning(e.toString());
        targetDirPath = Directory.current.path;
      }
    }
    final dir = Directory(targetDirPath);
    if (!dir.existsSync()) await dir.create(recursive: true);
    if (Platform.isWindows) await Process.run('explorer.exe', [dir.path]);
    return dir.path;
  }

  Future<File> _writeMirrorFilesToDir(
    Directory dir,
    String jsonPayload,
    String primaryFileName,
    String masterFileName,
    String portalFileName,
    String? masterVaultEncrypted,
    String? portalQueueEncrypted,
  ) async {
    await dir.create(recursive: true);
    final primaryFile = File(p.join(dir.path, primaryFileName));
    await primaryFile.writeAsString(jsonPayload, flush: true);
    if (masterVaultEncrypted != null) {
      await File(p.join(dir.path, masterFileName)).writeAsString(masterVaultEncrypted, flush: true);
    }
    if (portalQueueEncrypted != null) {
      await File(p.join(dir.path, portalFileName)).writeAsString(portalQueueEncrypted, flush: true);
    }
    return primaryFile;
  }

  Future<MirrorWriteOutcome> writeLocalMirror(
    String jsonPayload,
    String customFolderPath, {
    String primaryFileName = backupFileName,
    String masterFileName = masterVaultFileName,
    String portalFileName = portalQueueFileName,
    String? masterVaultEncrypted,
    String? portalQueueEncrypted,
  }) async {
    var wroteDriveFolder = false;
    var driveFilePath = '', localFilePath = '';
    var bytesWritten = utf8.encode(jsonPayload).length;

    try {
      final cleanFolder = customFolderPath.trim();
      final rootPrefix = p.rootPrefix(cleanFolder);
      if (cleanFolder.isNotEmpty && (rootPrefix.isEmpty || Directory(rootPrefix).existsSync())) {
        final customFile = await _writeMirrorFilesToDir(Directory(cleanFolder), jsonPayload, primaryFileName, masterFileName, portalFileName, masterVaultEncrypted, portalQueueEncrypted);
        if (customFile.existsSync() && customFile.lengthSync() > 0) {
          wroteDriveFolder = true;
          driveFilePath = customFile.path;
          bytesWritten = customFile.lengthSync();
        }
      }
    } catch (e) {
      onWarning(e.toString());
      debugPrint('GoogleDriveSyncService: _writeLocalMirror drive klasörü yazma uyarısı: $e');
    }

    try {
      final file = await _writeMirrorFilesToDir(await getApplicationSupportDirectory(), jsonPayload, primaryFileName, masterFileName, portalFileName, masterVaultEncrypted, portalQueueEncrypted);
      if (file.existsSync()) {
        localFilePath = file.path;
        bytesWritten = file.lengthSync();
      }
    } catch (e) {
      onWarning(e.toString());
      debugPrint('GoogleDriveSyncService: _writeLocalMirror yerel dizin uyarısı: $e');
    }

    return MirrorWriteOutcome(wroteDriveFolder: wroteDriveFolder, driveFilePath: driveFilePath, localFilePath: localFilePath, bytesWritten: bytesWritten);
  }

  Future<String?> readLocalMirror(
    String customFolderPath, {
    List<String> candidateNames = const <String>[backupFileName, masterVaultFileName, portalQueueFileName, legacyBackupFileName],
  }) async {
    try {
      if (customFolderPath.trim().isNotEmpty) {
        for (final name in candidateNames) {
          final customFile = File(p.join(customFolderPath.trim(), name));
          if (await customFile.exists()) return await customFile.readAsString();
        }
      }
      final dir = await getApplicationSupportDirectory();
      for (final name in candidateNames) {
        final file = File(p.join(dir.path, name));
        if (await file.exists()) return await file.readAsString();
      }
    } catch (e) {
      onWarning(e.toString());
      debugPrint('GoogleDriveSyncService: _readLocalMirror okuma uyarısı: $e');
    }
    return null;
  }

  Future<void> clearLocalAppSupportMirrors({required String branchInboxPrefix}) async {
    try {
      final dir = await getApplicationSupportDirectory();
      if (!await dir.exists()) return;
      await for (final entity in dir.list(followLinks: false)) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        final isSyncMirror = (name.startsWith('hasibu_sync') && name.endsWith('.enc')) ||
            (name.startsWith('hasibu_master_vault') && name.endsWith('.enc')) ||
            (name.startsWith('hasibu_portal_queue') && name.endsWith('.enc')) ||
            (name.startsWith(branchInboxPrefix) && name.endsWith('.enc')) ||
            name == legacyBackupFileName;
        if (!isSyncMirror) continue;
        try {
          await entity.delete();
        } catch (e) {
          onWarning(e.toString());
        }
      }
    } catch (e) {
      onWarning(e.toString());
      debugPrint('GoogleDriveSyncService: clearLocalAppSupportMirrors uyarısı: $e');
    }
  }

  Future<void> collectDirectoryBackupProfiles(
    Directory dir, {
    required String source,
    required Map<String, CloudBackupProfileInfo> byProfile,
  }) async {
    try {
      if (!await dir.exists()) return;
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        final name = p.basename(entity.path);
        final profileId = parseProfileIdFromFileName(name);
        if (profileId == null || byProfile.containsKey(profileId)) continue;
        final stat = await entity.stat();
        byProfile[profileId] = CloudBackupProfileInfo(profileId: profileId, fileName: name, modifiedTime: stat.modified, sizeBytes: stat.size, source: source);
      }
    } catch (e) {
      onWarning(e.toString());
    }
  }
}
