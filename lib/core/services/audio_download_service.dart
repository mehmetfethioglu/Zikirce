import 'dart:async';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path/path.dart' as p;
import 'audio_download_storage.dart';
import 'audio_sync_service.dart';
import 'local_notification_service.dart';

export 'audio_download_storage.dart' show AudioDownloadProgress;

class AudioDownloadService {
  static final AudioDownloadService _instance = AudioDownloadService._internal();
  factory AudioDownloadService() => _instance;

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 15),
      receiveTimeout: const Duration(seconds: 25),
      sendTimeout: const Duration(seconds: 15),
      headers: {'User-Agent': 'Zikirce/2.0 (Android/iOS; QuranAudioDownloader)'},
    ),
  );

  bool _isCancelled = false;
  bool _isPaused = false;
  bool _isDownloading = false;

  static final Map<String, Future<bool>> _inFlightDownloads = {};
  final StreamController<AudioDownloadProgress> _progressController =
      StreamController<AudioDownloadProgress>.broadcast();

  Stream<AudioDownloadProgress> get progressStream => _progressController.stream;
  bool get isDownloading => _isDownloading;
  bool get isPaused => _isPaused;

  AudioDownloadService._internal();

  static Future<Directory> getSoundsDirectory() =>
      AudioDownloadStorage.getSoundsDirectory();
  static Future<String> getLocalAudioPath(int surahId, int ayahId) =>
      AudioDownloadStorage.getLocalAudioPath(surahId, ayahId);
  static bool isValidDiyanetAudioFile(File file) =>
      AudioDownloadStorage.isValidDiyanetAudioFile(file);
  static bool isAudioFileDownloaded(String soundsDirPath, int surahId, int ayahId) =>
      AudioDownloadStorage.isAudioFileDownloaded(soundsDirPath, surahId, ayahId);
  static Future<bool> isAudioDownloaded(int surahId, int ayahId) =>
      AudioDownloadStorage.isAudioDownloaded(surahId, ayahId);
  static String getDiyanetAudioUrl(int surahId, int ayahId, {int? pageId}) =>
      AudioDownloadStorage.getDiyanetAudioUrl(surahId, ayahId, pageId: pageId);
  static String getDiyanetSecondaryAudioUrl(int surahId, int ayahId) =>
      AudioDownloadStorage.getDiyanetSecondaryAudioUrl(surahId, ayahId);
  static String getFallbackAudioUrl(int surahId, int ayahId) =>
      AudioDownloadStorage.getFallbackAudioUrl(surahId, ayahId);
  static Future<int> getDownloadedAudioCount() =>
      AudioDownloadStorage.getDownloadedAudioCount();
  static Future<double> getTotalStorageSizeMb() =>
      AudioDownloadStorage.getTotalStorageSizeMb();
  static Future<void> deleteAllAudios() =>
      AudioDownloadStorage.deleteAllAudios();
  static Future<void> deleteJuzAudios(int juzNumber) =>
      AudioDownloadStorage.deleteJuzAudios(juzNumber);
  static Future<({int downloaded, int total})> getJuzDownloadStatus(int juzNumber) =>
      AudioDownloadStorage.getJuzDownloadStatus(juzNumber);

  void cancelDownload() {
    _isCancelled = true;
    _isPaused = false;
    _isDownloading = false;
    LocalNotificationService.cancelDownloadNotification();
    _progressController.add(
      const AudioDownloadProgress(
        isDownloading: false,
        statusText: 'İndirme iptal edildi.',
      ),
    );
  }

  void togglePause() {
    if (_isDownloading) _isPaused = !_isPaused;
  }

  Future<bool> downloadAllQuran({
    void Function(AudioDownloadProgress progress)? onProgress,
  }) async {
    final verses = await AudioSyncService.getAllDistinctVerses();
    if (verses.isEmpty) return false;
    return downloadVerses(verses: verses, onProgress: onProgress, title: "Tüm Kur'an-ı Kerim");
  }

  Future<bool> downloadJuz(
    int juzNumber, {
    void Function(AudioDownloadProgress progress)? onProgress,
  }) async {
    final verses = await AudioSyncService.getVersesByJuz(juzNumber);
    if (verses.isEmpty) return false;
    return downloadVerses(verses: verses, onProgress: onProgress, title: '$juzNumber. Cüz');
  }

  Future<bool> downloadPageAudios({
    required int pageNumber,
    void Function(AudioDownloadProgress progress)? onProgress,
  }) async {
    final verses = await AudioSyncService.getVersesByPage(pageNumber);
    if (verses.isEmpty) return false;
    return downloadVerses(verses: verses, onProgress: onProgress, title: 'Sayfa $pageNumber');
  }

  Future<bool> downloadSurahAudios({
    required int surahId,
    String? surahName,
    void Function(AudioDownloadProgress progress)? onProgress,
  }) async {
    final allVerses = await AudioSyncService.getAllDistinctVerses();
    final surahVerses = allVerses.where((v) => v.surahId == surahId).toList();
    if (surahVerses.isEmpty) return false;
    return downloadVerses(
      verses: surahVerses,
      onProgress: onProgress,
      title: surahName ?? '$surahId. Sûre',
    );
  }

  Future<bool> downloadVerses({
    required List<VerseAudioInfo> verses,
    void Function(AudioDownloadProgress progress)? onProgress,
    String title = 'Ses Dosyaları',
  }) async {
    if (_isDownloading) return false;
    _isDownloading = true;
    _isCancelled = false;
    _isPaused = false;

    final soundsDirPath = (await getSoundsDirectory()).path;
    final total = verses.length;
    final missingVerses = <VerseAudioInfo>[];
    int completed = 0;
    for (final v in verses) {
      if (isAudioFileDownloaded(soundsDirPath, v.surahId, v.ayahId)) {
        completed++;
      } else {
        missingVerses.add(v);
      }
    }

    final initialPct = total > 0 ? (completed / total) : 1.0;
    var progress = AudioDownloadProgress(
      completed: completed,
      total: total,
      progress: initialPct,
      statusText: '%${(initialPct * 100).toInt()} indiriliyor...',
      isDownloading: true,
    );
    _emitProgress(progress, onProgress);
    await LocalNotificationService.showDownloadProgressNotification(
      current: completed,
      total: total,
      statusText: progress.statusText,
    );

    if (missingVerses.isEmpty) {
      _emitProgress(
        progress.copyWith(
          completed: total,
          progress: 1.0,
          statusText: 'Tüm ses dosyaları zaten mevcut.',
          isDownloading: false,
        ),
        onProgress,
      );
      _isDownloading = false;
      await LocalNotificationService.showDownloadCompletedNotification(total: total);
      return true;
    }

    await _runWorkerPool(
      missingVerses: missingVerses,
      soundsDirPath: soundsDirPath,
      total: total,
      initialCompleted: completed,
      onProgress: onProgress,
    );

    _isDownloading = false;
    if (_isCancelled) {
      await LocalNotificationService.cancelDownloadNotification();
      return false;
    }
    return _finalizeDownloadRun(total, onProgress);
  }

  Future<void> _runWorkerPool({
    required List<VerseAudioInfo> missingVerses,
    required String soundsDirPath,
    required int total,
    required int initialCompleted,
    required void Function(AudioDownloadProgress)? onProgress,
  }) async {
    const int concurrency = 4;
    int index = 0;
    int activeWorkers = 0;
    int completed = initialCompleted;
    final completer = Completer<void>();
    DateTime lastNotifyAt = DateTime.now();

    void dispatchNext() {
      if (_isCancelled || index >= missingVerses.length) {
        if (activeWorkers == 0 && !completer.isCompleted) completer.complete();
        return;
      }
      while (activeWorkers < concurrency && index < missingVerses.length && !_isCancelled) {
        final verse = missingVerses[index++];
        activeWorkers++;
        _downloadSingleVerseFile(verse, soundsDirPath).then((ok) async {
          activeWorkers--;
          if (ok) completed++;
          final pct = (completed / total).clamp(0.0, 1.0);
          _emitProgress(
            AudioDownloadProgress(
              completed: completed,
              total: total,
              progress: pct,
              statusText: '%${(pct * 100).toInt()} ($completed/$total)',
              isDownloading: true,
              currentItem: '${verse.surahId}. Sûre ${verse.ayahId}. Âyet',
            ),
            onProgress,
          );
          final now = DateTime.now();
          if (now.difference(lastNotifyAt).inMilliseconds > 1500 || completed == total) {
            lastNotifyAt = now;
            await LocalNotificationService.showDownloadProgressNotification(
              current: completed,
              total: total,
              statusText: '%${(pct * 100).toInt()} ($completed / $total)',
            );
          }
          await Future.delayed(const Duration(milliseconds: 25));
          dispatchNext();
        }).catchError((err) {
          activeWorkers--;
          debugPrint('[AudioDownloadService] Error on ${verse.surahId}:${verse.ayahId}: $err');
          dispatchNext();
        });
      }
    }

    dispatchNext();
    await completer.future;
  }

  Future<bool> _finalizeDownloadRun(
    int total,
    void Function(AudioDownloadProgress)? onProgress,
  ) async {
    final actualCount = await getDownloadedAudioCount();
    final isComplete = actualCount >= total;
    _emitProgress(
      AudioDownloadProgress(
        completed: actualCount,
        total: total,
        progress: (actualCount / total).clamp(0.0, 1.0),
        statusText: isComplete
            ? 'Tüm ses dosyaları başarıyla indirildi ($actualCount/$total).'
            : '$actualCount / $total ses dosyası indirildi.',
        isDownloading: false,
      ),
      onProgress,
    );
    if (isComplete) {
      await LocalNotificationService.showDownloadCompletedNotification(total: total);
    } else {
      await LocalNotificationService.showDownloadProgressNotification(
        current: actualCount,
        total: total,
        statusText: '$actualCount / $total indirildi (Kalan: ${total - actualCount})',
      );
    }
    return isComplete;
  }

  void _emitProgress(
    AudioDownloadProgress progress,
    void Function(AudioDownloadProgress)? onProgress,
  ) {
    _progressController.add(progress);
    onProgress?.call(progress);
  }

  Future<bool> _downloadSingleVerseFile(VerseAudioInfo verse, String soundsDirPath) async {
    final key = '${verse.surahId}_${verse.ayahId}';
    final existing = _inFlightDownloads[key];
    if (existing != null) return existing;
    final future = _performSingleVerseDownload(verse, soundsDirPath);
    _inFlightDownloads[key] = future;
    try {
      return await future;
    } finally {
      _inFlightDownloads.remove(key);
    }
  }

  Future<bool> _performSingleVerseDownload(VerseAudioInfo verse, String soundsDirPath) async {
    final finalPath = p.join(soundsDirPath, 'audio_${verse.surahId}_${verse.ayahId}.mp3');
    final tmpPath = '$finalPath.${DateTime.now().microsecondsSinceEpoch}.tmp';
    if (isValidDiyanetAudioFile(File(finalPath))) return true;

    final diyanetUrl = getDiyanetAudioUrl(verse.surahId, verse.ayahId, pageId: verse.pageId);
    bool ok = await _tryDownloadUrl(diyanetUrl, tmpPath, timeoutSec: 15);
    if (!ok) {
      await Future.delayed(const Duration(milliseconds: 250));
      ok = await _tryDownloadUrl(diyanetUrl, tmpPath, timeoutSec: 12);
    }
    if (!ok) {
      await Future.delayed(const Duration(milliseconds: 500));
      ok = await _tryDownloadUrl(diyanetUrl, tmpPath, timeoutSec: 15);
    }

    final tmpFile = File(tmpPath);
    if (ok && tmpFile.existsSync() && tmpFile.lengthSync() > 500) {
      if (File(finalPath).existsSync()) _safeDelete(File(finalPath));
      try {
        tmpFile.renameSync(finalPath);
        return true;
      } catch (e) {
        debugPrint('[AudioDownloadService] Rename tmp failed: $e');
      }
    }
    if (tmpFile.existsSync()) _safeDelete(tmpFile);
    return false;
  }

  void _safeDelete(File file) {
    try {
      file.deleteSync();
    } catch (e) {
      debugPrint('[audio_download_service.dart] suppressed error: $e');
    }
  }

  Future<bool> _tryDownloadUrl(String url, String tmpPath, {int timeoutSec = 10}) async {
    for (int retry = 0; retry < 2; retry++) {
      if (_isCancelled) return false;
      try {
        final response = await _dio.download(
          url,
          tmpPath,
          options: Options(
            headers: const {'Connection': 'close', 'User-Agent': 'Mozilla/5.0'},
            responseType: ResponseType.bytes,
            followRedirects: true,
            receiveTimeout: Duration(seconds: timeoutSec),
            sendTimeout: Duration(seconds: timeoutSec),
            validateStatus: (status) => status != null && status >= 200 && status < 300,
          ),
        );
        if (response.statusCode == 200 &&
            File(tmpPath).existsSync() &&
            File(tmpPath).lengthSync() > 500) {
          return true;
        }
      } catch (_) {
        if (retry == 0) await Future.delayed(const Duration(milliseconds: 200));
      }
    }
    return false;
  }

  static Future<String?> ensureVerseDownloaded(int surahId, int ayahId, {int? pageId}) async {
    try {
      final soundsDir = await getSoundsDirectory();
      final localPath = p.join(soundsDir.path, 'audio_${surahId}_$ayahId.mp3');
      if (isValidDiyanetAudioFile(File(localPath))) return localPath;

      final ok = await AudioDownloadService()._downloadSingleVerseFile(
        VerseAudioInfo(pageId: pageId ?? 1, surahId: surahId, ayahId: ayahId),
        soundsDir.path,
      );
      if (ok && isValidDiyanetAudioFile(File(localPath))) return localPath;
    } catch (e) {
      debugPrint('[AudioDownloadService] ensureVerseDownloaded error: $e');
    }
    return null;
  }
}

final audioDownloadServiceProvider = Provider<AudioDownloadService>(
  (ref) => AudioDownloadService(),
);

final audioDownloadProgressStreamProvider = StreamProvider<AudioDownloadProgress>(
  (ref) => ref.watch(audioDownloadServiceProvider).progressStream,
);
