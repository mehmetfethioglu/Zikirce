import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'audio_sync_service.dart';
import 'local_notification_service.dart';

class AudioDownloadProgress {
  final int completed;
  final int total;
  final double progress;
  final String statusText;
  final bool isDownloading;
  final bool isPaused;
  final String? currentItem;

  const AudioDownloadProgress({
    this.completed = 0,
    this.total = 0,
    this.progress = 0.0,
    this.statusText = '',
    this.isDownloading = false,
    this.isPaused = false,
    this.currentItem,
  });

  AudioDownloadProgress copyWith({
    int? completed,
    int? total,
    double? progress,
    String? statusText,
    bool? isDownloading,
    bool? isPaused,
    String? currentItem,
  }) {
    return AudioDownloadProgress(
      completed: completed ?? this.completed,
      total: total ?? this.total,
      progress: progress ?? this.progress,
      statusText: statusText ?? this.statusText,
      isDownloading: isDownloading ?? this.isDownloading,
      isPaused: isPaused ?? this.isPaused,
      currentItem: currentItem ?? this.currentItem,
    );
  }
}

/// Local audio storage, CDN URL resolution, and header validation utilities.
class AudioDownloadStorage {
  AudioDownloadStorage._();

  static Future<Directory> getSoundsDirectory() async {
    final docDir = await getApplicationDocumentsDirectory();
    final soundsDir = Directory(p.join(docDir.path, 'Sounds'));
    if (!soundsDir.existsSync()) soundsDir.createSync(recursive: true);
    return soundsDir;
  }

  static Future<String> getLocalAudioPath(int surahId, int ayahId) async {
    final soundsDir = await getSoundsDirectory();
    return p.join(soundsDir.path, 'audio_${surahId}_$ayahId.mp3');
  }

  /// Validates that [file] exists, is non-empty, and matches Diyanet Hafız Osman Şahin MP3 headers.
  static bool isValidDiyanetAudioFile(File file) {
    try {
      if (!file.existsSync() || file.lengthSync() <= 500) return false;
      final raf = file.openSync(mode: FileMode.read);
      try {
        final header = raf.readSync(4);
        if (header.length >= 4) {
          final isEveryAyahCrc = header[0] == 0xFF && header[1] == 0xFA;
          final isWrongBitrate = header[0] == 0xFF &&
              header[1] == 0xFB &&
              (header[2] & 0xF0) != 0x50;
          final isMehmetCevikId3v23 = header[0] == 0x49 &&
              header[1] == 0x44 &&
              header[2] == 0x33 &&
              header[3] == 0x03;

          if (isEveryAyahCrc || isWrongBitrate || isMehmetCevikId3v23) {
            try {
              raf.closeSync();
              file.deleteSync();
            } catch (e) {
              debugPrint('[audio_download_storage.dart] suppressed error: $e');
            }
            return false;
          }
        }
      } finally {
        try {
          raf.closeSync();
        } catch (e) {
          debugPrint('[audio_download_storage.dart] suppressed error: $e');
        }
      }
      return true;
    } catch (_) {
      return false;
    }
  }

  static bool isAudioFileDownloaded(String soundsDirPath, int surahId, int ayahId) {
    final filePath = p.join(soundsDirPath, 'audio_${surahId}_$ayahId.mp3');
    return isValidDiyanetAudioFile(File(filePath));
  }

  static Future<bool> isAudioDownloaded(int surahId, int ayahId) async {
    final path = await getLocalAudioPath(surahId, ayahId);
    return isValidDiyanetAudioFile(File(path));
  }

  static String getDiyanetAudioUrl(int surahId, int ayahId, {int? pageId}) {
    const baseUrl =
        'https://webdosya.diyanet.gov.tr/kuran/kuranikerim/Sound/ar_osmanSahin';
    return '$baseUrl/${surahId}_$ayahId.mp3';
  }

  static String getDiyanetSecondaryAudioUrl(int surahId, int ayahId) {
    const baseUrl =
        'https://webdosya.diyanet.gov.tr/kuran/kuranikerim/Sound/ar_mehmetCevik';
    return '$baseUrl/${surahId}_$ayahId.mp3';
  }

  static String getFallbackAudioUrl(int surahId, int ayahId) {
    final s = surahId.toString().padLeft(3, '0');
    final a = ayahId.toString().padLeft(3, '0');
    return 'https://everyayah.com/data/Alafasy_128kbps/$s$a.mp3';
  }

  static Future<int> getDownloadedAudioCount() async {
    try {
      final dir = await getSoundsDirectory();
      return dir.listSync().whereType<File>().where((f) {
        final name = p.basename(f.path);
        return name.startsWith('audio_') &&
            name.endsWith('.mp3') &&
            f.lengthSync() > 0;
      }).length;
    } catch (e) {
      debugPrint('[AudioDownloadService] getDownloadedAudioCount error: $e');
      return 0;
    }
  }

  static Future<double> getTotalStorageSizeMb() async {
    try {
      final dir = await getSoundsDirectory();
      int totalBytes = 0;
      for (final f in dir.listSync().whereType<File>()) {
        final name = p.basename(f.path);
        if (name.startsWith('audio_') && name.endsWith('.mp3')) {
          totalBytes += f.lengthSync();
        }
      }
      return totalBytes / (1024 * 1024);
    } catch (e) {
      debugPrint('[AudioDownloadService] getTotalStorageSizeMb error: $e');
      return 0.0;
    }
  }

  static Future<void> deleteAllAudios() async {
    try {
      final dir = await getSoundsDirectory();
      for (final f in dir.listSync().whereType<File>()) {
        final name = p.basename(f.path);
        if ((name.startsWith('audio_') && name.endsWith('.mp3')) ||
            name.endsWith('.tmp')) {
          try {
            f.deleteSync();
          } catch (e) {
            debugPrint('[audio_download_storage.dart] suppressed error: $e');
          }
        }
      }
      await LocalNotificationService.cancelDownloadNotification();
    } catch (e) {
      debugPrint('[AudioDownloadService] deleteAllAudios error: $e');
    }
  }

  static Future<void> deleteJuzAudios(int juzNumber) async {
    try {
      final verses = await AudioSyncService.getVersesByJuz(juzNumber);
      for (final v in verses) {
        final file = File(await getLocalAudioPath(v.surahId, v.ayahId));
        if (file.existsSync()) {
          try {
            file.deleteSync();
          } catch (e) {
            debugPrint('[audio_download_storage.dart] suppressed error: $e');
          }
        }
      }
    } catch (e) {
      debugPrint('[AudioDownloadService] deleteJuzAudios error: $e');
    }
  }

  static Future<({int downloaded, int total})> getJuzDownloadStatus(
    int juzNumber,
  ) async {
    try {
      final dir = await getSoundsDirectory();
      final verses = await AudioSyncService.getVersesByJuz(juzNumber);
      if (verses.isEmpty) return (downloaded: 0, total: 0);
      int downloaded = 0;
      for (final v in verses) {
        if (isAudioFileDownloaded(dir.path, v.surahId, v.ayahId)) {
          downloaded++;
        }
      }
      return (downloaded: downloaded, total: verses.length);
    } catch (e) {
      debugPrint('[AudioDownloadService] getJuzDownloadStatus error: $e');
      return (downloaded: 0, total: 0);
    }
  }
}
