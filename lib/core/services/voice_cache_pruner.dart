import 'dart:io';

/// Enforces an LRU byte budget on cached `.m4a` voice clips.
Future<void> pruneVoiceCache(
  Directory audioRootDir, {
  required int maxBytes,
  Set<String> keepPaths = const {},
}) async {
  if (maxBytes <= 0 || !await audioRootDir.exists()) return;
  try {
    final records = <({File file, int size, DateTime modified})>[];
    var totalBytes = 0;

    await for (final entity in audioRootDir.list(recursive: true, followLinks: false)) {
      if (entity is! File || !entity.path.endsWith('.m4a')) continue;
      final stat = await entity.stat();
      if (stat.type != FileSystemEntityType.file) continue;
      totalBytes += stat.size;
      records.add((file: entity, size: stat.size, modified: stat.modified));
    }

    if (totalBytes <= maxBytes) return;

    records.sort((a, b) => a.modified.compareTo(b.modified));
    for (final rec in records) {
      if (totalBytes <= maxBytes) break;
      if (keepPaths.contains(rec.file.path)) continue;
      try {
        await rec.file.delete();
        totalBytes -= rec.size;
      } catch (_) {}
    }
  } catch (_) {}
}

/// Removes all cached voice audio files from [audioRootDir].
Future<void> clearVoiceCacheDir(Directory audioRootDir) async {
  try {
    if (await audioRootDir.exists()) {
      await audioRootDir.delete(recursive: true);
    }
  } catch (_) {}
}
