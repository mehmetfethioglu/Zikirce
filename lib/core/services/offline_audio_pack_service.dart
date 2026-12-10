import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:path_provider/path_provider.dart';

import 'turkish_letter_audio.dart';
import 'voice_narration_service.dart';

class OfflineAudioPackService {
  OfflineAudioPackService({
    required VoiceNarrationService voiceService,
    Future<Directory> Function()? cacheDirResolver,
  })  : _voice = voiceService,
        _cacheDirResolver = cacheDirResolver ?? getApplicationSupportDirectory;

  static const int freePreviewWordLimit = 15;

  final VoiceNarrationService _voice;
  final Future<Directory> Function() _cacheDirResolver;

  Future<int> measureCacheBytes() async {
    if (kIsWeb) return 0;
    try {
      final rootDir = await _cacheDirResolver();
      final audioRoot = Directory(
        '${rootDir.path}${Platform.pathSeparator}$voiceAudioCacheFolder',
      );
      if (!await audioRoot.exists()) return 0;
      var total = 0;
      await for (final entity
          in audioRoot.list(recursive: true, followLinks: false)) {
        if (entity is! File || !entity.path.endsWith('.m4a')) continue;
        final stat = await entity.stat();
        if (stat.type == FileSystemEntityType.file) {
          total += stat.size;
        }
      }
      return total;
    } catch (_) {
      return 0;
    }
  }

  Future<int> downloadWords(
    Iterable<String> wordKeys, {
    void Function(int completed, int total)? onProgress,
    bool Function()? isCancelled,
  }) async {
    final seen = <String>{};
    final unique = <String>[];
    for (final raw in wordKeys) {
      final trimmed = raw.trim();
      if (trimmed.isNotEmpty && seen.add(trimmed)) {
        unique.add(trimmed);
      }
    }
    if (unique.isEmpty) {
      onProgress?.call(0, 0);
      return 0;
    }

    const batchSize = 4;
    var completed = 0;
    onProgress?.call(0, unique.length);
    for (var i = 0; i < unique.length; i += batchSize) {
      if (isCancelled?.call() ?? false) break;
      final end = (i + batchSize < unique.length) ? i + batchSize : unique.length;
      final batch = unique.sublist(i, end);
      await _voice.prefetchWords(batch);
      completed = end;
      onProgress?.call(completed, unique.length);
    }
    return completed;
  }

  Future<void> clearCache() => _voice.clearCache();
}
