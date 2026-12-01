import 'dart:io';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/sqlite3.dart' as sql;
import 'audio_sync_timestamp_aligner.dart';
import 'ios_now_playing_service.dart';

export 'audio_sync_timestamp_aligner.dart' show WordTimestamp;

class VerseAudioInfo {
  final int pageId;
  final int surahId;
  final int ayahId;

  const VerseAudioInfo({
    required this.pageId,
    required this.surahId,
    required this.ayahId,
  });

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is VerseAudioInfo &&
          runtimeType == other.runtimeType &&
          surahId == other.surahId &&
          ayahId == other.ayahId;

  @override
  int get hashCode => surahId.hashCode ^ ayahId.hashCode;
}

class AudioSyncService {
  static const int _expectedDbUserVersion = 20261031;
  static sql.Database? _db;
  static final Map<String, List<WordTimestamp>> _ayahCache = {};
  static final Set<String> _weightedCacheKeys = {};

  /// Initializes the SQLite audio sync database by copying it from assets if needed.
  static Future<void> initialize() async {
    await configureAudioSession();
    if (_db != null) return;

    try {
      final docDir = await getApplicationDocumentsDirectory();
      final dbPath = p.join(docDir.path, 'ZikirceAudioSync.db');
      final dbFile = File(dbPath);
      final byteData = await rootBundle.load('assets/raw/ZikirceAudioSync.db');
      final assetBytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );

      bool needsCopy =
          !dbFile.existsSync() || dbFile.lengthSync() != assetBytes.length;
      if (!needsCopy) {
        try {
          final probeDb = sql.sqlite3.open(dbPath);
          final res = probeDb.select('PRAGMA user_version;');
          final currentVer =
              res.isNotEmpty ? (res.first['user_version'] as int? ?? 0) : 0;
          probeDb.dispose();
          if (currentVer != _expectedDbUserVersion) needsCopy = true;
        } catch (_) {
          needsCopy = true;
        }
      }

      if (needsCopy) {
        await dbFile.writeAsBytes(assetBytes, flush: true);
        _ayahCache.clear();
      }
      _db = sql.sqlite3.open(dbPath);
    } catch (e) {
      debugPrint('[AudioSyncService] Error initializing AudioSync database: $e');
    }
  }

  /// Configures the global audio session for reliable foreground & background playback.
  static Future<void> configureAudioSession() async {
    try {
      final session = await AudioSession.instance;
      await session.configure(const AudioSessionConfiguration.music());
      await session.setActive(true);
      await IosNowPlayingService.activateSession();
    } catch (e) {
      debugPrint('[AudioSyncService] configureAudioSession error: $e');
    }
  }

  static Future<List<VerseAudioInfo>> getAllDistinctVerses() async {
    await initialize();
    if (_db == null) return [];
    try {
      final stmt = _db!.prepare('''
        SELECT DISTINCT PageId, SurahId, AyahId
        FROM AudioTimestamps
        ORDER BY SurahId ASC, AyahId ASC;
      ''');
      final rows = stmt.select([]);
      stmt.dispose();
      return _mapVerseRows(rows, fallbackPageId: 1);
    } catch (e) {
      debugPrint('[AudioSyncService] getAllDistinctVerses error: $e');
      return [];
    }
  }

  static Future<List<VerseAudioInfo>> getVersesByPage(int pageId) async {
    await initialize();
    if (_db == null) return [];
    try {
      final stmt = _db!.prepare('''
        SELECT DISTINCT PageId, SurahId, AyahId
        FROM AudioTimestamps
        WHERE PageId = ?
        ORDER BY SurahId ASC, AyahId ASC;
      ''');
      final rows = stmt.select([pageId]);
      stmt.dispose();
      return _mapVerseRows(rows, fallbackPageId: pageId);
    } catch (e) {
      debugPrint('[AudioSyncService] getVersesByPage error: $e');
      return [];
    }
  }

  static (int startPage, int endPage) getJuzPageRange(int juzNumber) {
    if (juzNumber <= 1) return (1, 21);
    if (juzNumber >= 30) return (582, 604);
    return ((juzNumber - 1) * 20 + 2, juzNumber * 20 + 1);
  }

  static Future<List<VerseAudioInfo>> getVersesByJuz(int juzNumber) async {
    await initialize();
    if (_db == null) return [];
    final (startPage, endPage) = getJuzPageRange(juzNumber);
    try {
      final stmt = _db!.prepare('''
        SELECT DISTINCT PageId, SurahId, AyahId
        FROM AudioTimestamps
        WHERE PageId >= ? AND PageId <= ?
        ORDER BY SurahId ASC, AyahId ASC;
      ''');
      final rows = stmt.select([startPage, endPage]);
      stmt.dispose();
      return _mapVerseRows(rows, fallbackPageId: startPage);
    } catch (e) {
      debugPrint('[AudioSyncService] getVersesByJuz error: $e');
      return [];
    }
  }

  static List<VerseAudioInfo> _mapVerseRows(
    sql.ResultSet rows, {
    required int fallbackPageId,
  }) {
    return rows
        .map(
          (r) => VerseAudioInfo(
            pageId: r['PageId'] as int? ?? fallbackPageId,
            surahId: r['SurahId'] as int? ?? 1,
            ayahId: r['AyahId'] as int? ?? 1,
          ),
        )
        .toList();
  }

  /// Gets all word timestamps for an ayah (cached + optional phonetic weighting).
  static List<WordTimestamp> getAyahTimestamps(
    int surahId,
    int ayahId, {
    List<String>? ayahWords,
  }) {
    final cacheKey = '${surahId}_$ayahId';
    final hasWords = ayahWords != null && ayahWords.isNotEmpty;
    if (_ayahCache.containsKey(cacheKey) &&
        (!hasWords || _weightedCacheKeys.contains(cacheKey))) {
      return _ayahCache[cacheKey]!;
    }
    if (_db == null) return [];

    try {
      final stmt = _db!.prepare('''
        SELECT SurahId, AyahId, PageId, WordOrder, StartTime
        FROM AudioTimestamps
        WHERE SurahId = ? AND AyahId = ?
        ORDER BY WordOrder ASC;
      ''');
      final rows = stmt.select([surahId, ayahId]);
      stmt.dispose();

      final rawList = <WordTimestamp>[];
      for (int i = 0; i < rows.length; i++) {
        final r = rows[i];
        final start = (r['StartTime'] as num?)?.toDouble() ?? 0.0;
        final nextStart = i < rows.length - 1
            ? (rows[i + 1]['StartTime'] as num?)?.toDouble() ?? (start + 1000.0)
            : (start + 3000.0);
        rawList.add(WordTimestamp(
          surahId: r['SurahId'] as int? ?? surahId,
          ayahId: r['AyahId'] as int? ?? ayahId,
          pageId: r['PageId'] as int? ?? 1,
          wordOrder: r['WordOrder'] as int? ?? (i + 1),
          startTime: start,
          endTime: nextStart > start ? nextStart : (start + 1000.0),
        ));
      }

      final list = AudioSyncTimestampAligner.normalizeAyahWordOrders(
        surahId,
        ayahId,
        rawList,
      );
      AudioSyncTimestampAligner.splitCoincidentStartTimes(list, ayahWords);

      if (list.isNotEmpty) {
        _ayahCache[cacheKey] = list;
        if (hasWords) _weightedCacheKeys.add(cacheKey);
      }
      return list;
    } catch (e) {
      debugPrint('[AudioSyncService] getAyahTimestamps error: $e');
      return [];
    }
  }

  static int getActiveWordOrder(
    int surahId,
    int ayahId,
    double currentMs, {
    int? renderedWordCount,
    List<String>? ayahWords,
  }) =>
      AudioSyncTimestampAligner.resolveActiveWordOrder(
        getAyahTimestamps(surahId, ayahId, ayahWords: ayahWords),
        currentMs,
        renderedWordCount: renderedWordCount,
      );

  static WordTimestamp? getWordTimestamp(
    int surahId,
    int ayahId,
    int wordOrder, {
    List<String>? ayahWords,
  }) =>
      AudioSyncTimestampAligner.findWordTimestamp(
        getAyahTimestamps(surahId, ayahId, ayahWords: ayahWords),
        wordOrder,
      );

  static int getWordDurationMs(
    int surahId,
    int ayahId,
    int wordOrder, {
    List<String>? ayahWords,
    int? trackDurationMs,
  }) =>
      AudioSyncTimestampAligner.computeWordDurationMs(
        getAyahTimestamps(surahId, ayahId, ayahWords: ayahWords),
        wordOrder,
        trackDurationMs: trackDurationMs,
      );
}
