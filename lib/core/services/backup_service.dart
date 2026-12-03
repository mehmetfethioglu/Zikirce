import 'dart:convert';
import 'dart:io';
import 'package:archive/archive.dart';
import 'package:crypto/crypto.dart';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import '../services/google_drive_backup_service.dart';
import '../utils/pref_utils.dart';
import '../utils/share_utils.dart';
import 'backup_data_collector.dart';
import 'backup_data_restorer.dart';
import 'cloud_sync_payload_codec.dart';

/// Sonuç modeli
class BackupOperationResult {
  final bool success;
  final String message;
  final String? filePath;
  final DateTime? backupDate;

  BackupOperationResult({
    required this.success,
    required this.message,
    this.filePath,
    this.backupDate,
  });
}

/// .NET MAUI 1:1 Uyumlu Yerel Yedekleme ve Geri Yükleme Servisi
class BackupService {
  static const String backupFileNamePrefix = 'Zikirce_Yedek_';
  static const String autoBackupFileName = 'Zikirce_OtomatikYedek.zikirback';
  static const String autoBackupJsonFileName = 'Zikirce_OtomatikYedek.json';

  static DateTime _lastAutoBackupTime = DateTime.fromMillisecondsSinceEpoch(0);
  static const Duration _minBackupInterval = Duration(seconds: 30);

  static Future<Map<String, dynamic>> collectBackupData(AppDatabase db) =>
      BackupDataCollector.collect(db);

  static Future<String?> createBackupFile(AppDatabase db) async {
    try {
      final backupDataMap = await collectBackupData(db);
      final jsonContent = await CloudSyncPayloadCodec.encodeJsonOffMainIsolate(
        backupDataMap,
        pretty: false,
      );
      final prefs = await SharedPreferences.getInstance();
      final tempDir = await getTemporaryDirectory();
      final now = DateTime.now();
      final dateStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}_${now.hour.toString().padLeft(2, '0')}-${now.minute.toString().padLeft(2, '0')}';

      final zipBytes = await BackupDataCollector.buildArchiveBytes(jsonContent, prefs);
      final file = File('${tempDir.path}/$backupFileNamePrefix$dateStr.zikirback');
      if (zipBytes != null) {
        await file.writeAsBytes(zipBytes);
      } else {
        await file.writeAsString(jsonContent);
      }

      await ShareUtils.shareXFiles(
        [XFile(file.path)],
        text: 'Zikirce Yedek Dosyası ($dateStr)',
        subject: 'Zikirce Yedek Dosyası',
      );
      return file.path;
    } catch (e) {
      debugPrint('[BackupService] createBackupFile Hatası: $e');
      return null;
    }
  }

  static Future<String?> createAutoBackup(AppDatabase db, {bool force = false}) async {
    try {
      final now = DateTime.now();
      if (!force && now.difference(_lastAutoBackupTime) < _minBackupInterval) {
        debugPrint('[BackupService] Auto backup debounced.');
        return null;
      }
      _lastAutoBackupTime = now;

      final backupDataMap = await collectBackupData(db);
      final jsonContent = await CloudSyncPayloadCodec.encodeJsonOffMainIsolate(
        backupDataMap,
        pretty: false,
      );
      final prefs = await SharedPreferences.getInstance();
      final targetDir = await _resolveAutoBackupDir();

      final autoBackupPath = p.join(targetDir, autoBackupFileName);
      final autoBackupJsonPath = p.join(targetDir, autoBackupJsonFileName);

      final zipBytes = await BackupDataCollector.buildArchiveBytes(jsonContent, prefs);
      if (zipBytes != null) {
        await File(autoBackupPath).writeAsBytes(zipBytes);
      }
      await File(autoBackupJsonPath).writeAsString(jsonContent);
      await prefs.setInt('LastLocalBackupTicks', now.millisecondsSinceEpoch);

      debugPrint('[BackupService] ✅ Yerel otomatik yedekleme başarılı: $autoBackupPath');
      return autoBackupPath;
    } catch (e) {
      debugPrint('[BackupService] createAutoBackup Hatası: $e');
      return null;
    }
  }

  static Future<String> _resolveAutoBackupDir() async {
    if (Platform.isAndroid) {
      final extDir = await getExternalStorageDirectory();
      if (extDir != null) {
        final downloadsDir = Directory('/storage/emulated/0/Download');
        return downloadsDir.existsSync() ? downloadsDir.path : extDir.path;
      }
    }
    return (await getApplicationDocumentsDirectory()).path;
  }

  static void triggerAutoBackupBackground(AppDatabase db, {bool force = false, String? sessionId}) {
    Future.microtask(() async {
      try {
        final prefs = await SharedPreferences.getInstance();
        final isAutoLocal = PrefUtils.getBoolFromKeys(prefs, ['IsAutoLocalBackupEnabled', 'IsAutoBackupEnabled'], false);
        if (isAutoLocal || force) {
          await createAutoBackup(db, force: force);
        }
        GoogleDriveBackupService.triggerAutoBackupBackground(db, force: force, sessionId: sessionId);
      } catch (e) {
        debugPrint('[BackupService] triggerAutoBackupBackground Hatası: $e');
      }
    });
  }

  static Future<BackupOperationResult> pickAndRestoreBackup(AppDatabase db) async {
    try {
      final result = await FilePicker.platform.pickFiles(
        type: FileType.custom,
        allowedExtensions: ['zikirback', 'json', 'zikirce', 'zip'],
      );
      if (result == null || result.files.single.path == null) {
        return BackupOperationResult(success: false, message: 'Dosya seçilmedi.');
      }
      return await restoreBackupFile(result.files.single.path!, db);
    } catch (e) {
      return BackupOperationResult(success: false, message: 'Dosya seçilirken hata oluştu: $e');
    }
  }

  static Future<BackupOperationResult> restoreBackupFile(String filePath, AppDatabase db) async {
    try {
      final file = File(filePath);
      if (!file.existsSync()) {
        return BackupOperationResult(success: false, message: 'Yedek dosyası bulunamadı: $filePath');
      }

      final ext = p.extension(filePath).toLowerCase();
      String jsonString = (ext == '.zikirback' || ext == '.zip')
          ? await _extractJsonFromArchive(file)
          : await file.readAsString();

      jsonString = jsonString.trim();
      if (jsonString.startsWith('\uFEFF')) jsonString = jsonString.substring(1);

      final parsed = jsonDecode(jsonString);
      if (parsed is! Map<String, dynamic>) {
        return BackupOperationResult(success: false, message: 'Geçersiz yedek dosya formatı.');
      }

      if (parsed.containsKey('checksum') && parsed.containsKey('data')) {
        final rawData = parsed['data'] as String;
        if (sha256.convert(utf8.encode(rawData)).toString() != parsed['checksum'] as String) {
          return BackupOperationResult(success: false, message: 'Doğrulama (checksum) hatası.');
        }
        final innerMap = jsonDecode(rawData) as Map<String, dynamic>;
        final count = await BackupDataRestorer.restoreFromDataMap(innerMap, db);
        return BackupOperationResult(
          success: true,
          message: 'Eski format yedek başarıyla aktarıldı ($count kayıt).',
          backupDate: DateTime.now(),
        );
      }

      final count = await BackupDataRestorer.restoreFromDataMap(parsed, db);
      final backupDateStr = parsed['BackupDate']?.toString();
      return BackupOperationResult(
        success: true,
        message: 'Yedekleme başarıyla geri yüklendi ($count kayıt aktarıldı).',
        backupDate: backupDateStr != null ? DateTime.tryParse(backupDateStr) : DateTime.now(),
      );
    } catch (e) {
      debugPrint('[BackupService] Restore hatası: $e');
      return BackupOperationResult(success: false, message: 'Geri yükleme hatası: $e');
    }
  }

  static Future<String> _extractJsonFromArchive(File file) async {
    final bytes = await file.readAsBytes();
    try {
      final archive = ZipDecoder().decodeBytes(bytes);
      ArchiveFile? dataFile;
      ArchiveFile? imageFile;
      for (final f in archive) {
        final lower = f.name.toLowerCase();
        if (lower == 'profileimage.jpg' || lower == 'profileimage.png' || lower == 'avatar.jpg' || lower == 'avatar.png') {
          imageFile = f;
        } else if (dataFile == null && (lower == 'backup.json' || lower == 'metadata.json' || lower.endsWith('.json'))) {
          dataFile = f;
        }
      }
      if (imageFile != null) {
        try {
          final docDir = await getApplicationDocumentsDirectory();
          final targetExt = p.extension(imageFile.name).isNotEmpty ? p.extension(imageFile.name) : '.jpg';
          final imgFile = File(p.join(docDir.path, 'profile_restored_${DateTime.now().millisecondsSinceEpoch}$targetExt'));
          await imgFile.writeAsBytes(imageFile.content as List<int>);
          final prefs = await SharedPreferences.getInstance();
          await prefs.setString('UserProfileImage', imgFile.path);
          await prefs.setString('avatar', imgFile.path);
        } catch (e) {
          debugPrint('[BackupService] ProfileImage archive extract warning: $e');
        }
      }
      return dataFile != null ? utf8.decode(dataFile.content as List<int>) : utf8.decode(bytes);
    } catch (_) {
      return await file.readAsString();
    }
  }
}
