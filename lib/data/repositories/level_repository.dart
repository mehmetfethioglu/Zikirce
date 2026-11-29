import 'dart:convert';
import 'dart:io';
import 'dart:isolate';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/config/cloud_config.dart';
import '../models/puzzle_level.dart';

abstract interface class LevelRepository {
  Future<void> ensureLoaded();
  Future<void> reloadFromCache();
  int get corpusVersion;
  List<QuotePack> get packs;
  List<PuzzleLevel> get levels;
  List<PuzzleLevel> levelsInPack(String packId);
  QuotePack? packById(String id);
  PuzzleLevel getLevel(int id);
  PuzzleLevel getDailyLevel(DateTime date);
}

(List<QuotePack>, List<PuzzleLevel>) _parseCorpusInIsolate(Uint8List gzBytes) {
  final rawBytes = gzip.decode(gzBytes);
  final text = utf8.decode(rawBytes);
  final decoded = jsonDecode(text) as Map<String, dynamic>;
  final packs = ((decoded['packs'] as List<dynamic>?) ?? const [])
      .map((e) => QuotePack.fromJson(e as Map<String, dynamic>))
      .toList(growable: false);

  final rawQuotes = (decoded['quotes'] as List<dynamic>?) ?? const [];
  final levels = <PuzzleLevel>[];
  for (final item in rawQuotes) {
    final map = item as Map<String, dynamic>;
    final rawWords = (map['w'] as List<dynamic>?) ?? const [];
    final words = <PlacedWord>[];
    for (var i = 0; i < rawWords.length; i++) {
      final w = rawWords[i] as List<dynamic>;
      words.add(
        PlacedWord(
          index: i,
          word: w[0] as String,
          display: w[1] as String,
          surface: w[2] as String,
          clue: w[3] as String,
          row: 0,
          col: 0,
        ),
      );
    }
    levels.add(
      PuzzleLevel(
        id: map['i'] as int,
        packId: map['p'] as String,
        tier: 1,
        author: 'Bediüzzaman Said Nursî',
        source: (map['s'] as String?) ?? '',
        template: (map['t'] as String?) ?? '',
        letters: const [],
        rows: 0,
        cols: 0,
        gridRows: const [],
        words: List<PlacedWord>.unmodifiable(words),
      ),
    );
  }
  return (packs, levels);
}

class AssetLevelRepository implements LevelRepository {
  AssetLevelRepository({
    AssetBundle? bundle,
    Future<File?> Function()? corpusFileResolver,
    int Function()? corpusVersionResolver,
  })  : _bundle = bundle ?? rootBundle,
        _corpusResolver = corpusFileResolver,
        _versionResolver = corpusVersionResolver;

  final AssetBundle _bundle;
  final Future<File?> Function()? _corpusResolver;
  final int Function()? _versionResolver;
  final List<QuotePack> _packs = [];
  final List<PuzzleLevel> _levels = [];
  final Map<String, List<PuzzleLevel>> _levelsByPack = {};
  Future<void>? _loadingFuture;
  int _activeCorpusVersion = CloudConfig.bundledCorpusVersion;

  @override
  int get corpusVersion => _activeCorpusVersion;

  @override
  List<QuotePack> get packs => List.unmodifiable(_packs);

  @override
  List<PuzzleLevel> get levels => List.unmodifiable(_levels);

  @override
  List<PuzzleLevel> levelsInPack(String packId) {
    return _levelsByPack[packId] ?? const [];
  }

  @override
  QuotePack? packById(String id) {
    for (final p in _packs) {
      if (p.id == id) return p;
    }
    return null;
  }

  @override
  Future<void> ensureLoaded() {
    return _loadingFuture ??= _load();
  }

  @override
  Future<void> reloadFromCache() {
    _loadingFuture = _load();
    return _loadingFuture!;
  }

  Future<(Uint8List bytes, int version)> _readPreferredBytes() async {
    final resolver = _corpusResolver;
    if (resolver != null) {
      try {
        final cachedFile = await resolver();
        if (cachedFile != null && await cachedFile.exists()) {
          final bytes = await cachedFile.readAsBytes();
          final version =
              _versionResolver?.call() ?? CloudConfig.bundledCorpusVersion;
          return (bytes, version);
        }
      } on Exception catch (error) {
        debugPrint('Cached corpus read failed, falling back to bundled asset: $error');
      }
    }

    final byteData = await _bundle.load('assets/data/risale_corpus.json.gz');
    final gzBytes = byteData.buffer.asUint8List(
      byteData.offsetInBytes,
      byteData.lengthInBytes,
    );
    return (gzBytes, CloudConfig.bundledCorpusVersion);
  }

  Future<void> _load() async {
    try {
      var (gzBytes, version) = await _readPreferredBytes();
      (List<QuotePack>, List<PuzzleLevel>) parsed;
      try {
        parsed = await Isolate.run(() => _parseCorpusInIsolate(gzBytes));
      } on Exception catch (error) {
        if (version > CloudConfig.bundledCorpusVersion) {
          debugPrint('Cached corpus corrupt, falling back to asset: $error');
          final byteData = await _bundle.load('assets/data/risale_corpus.json.gz');
          gzBytes = byteData.buffer.asUint8List(
            byteData.offsetInBytes,
            byteData.lengthInBytes,
          );
          version = CloudConfig.bundledCorpusVersion;
          parsed = await Isolate.run(() => _parseCorpusInIsolate(gzBytes));
        } else {
          rethrow;
        }
      }

      final (parsedPacks, parsedLevels) = parsed;
      _activeCorpusVersion = version;
      _packs
        ..clear()
        ..addAll(parsedPacks);
      _levels
        ..clear()
        ..addAll(parsedLevels);

      _levelsByPack.clear();
      final buckets = <String, List<PuzzleLevel>>{};
      for (final level in parsedLevels) {
        (buckets[level.packId] ??= []).add(level);
      }
      for (final entry in buckets.entries) {
        _levelsByPack[entry.key] = List<PuzzleLevel>.unmodifiable(entry.value);
      }
    } catch (e) {
      debugPrint('AssetLevelRepository load error: $e');
      _loadingFuture = null;
      rethrow;
    }
  }

  @override
  PuzzleLevel getLevel(int id) {
    if (_levels.isEmpty) {
      throw StateError('Levels have not been loaded yet.');
    }
    for (final lvl in _levels) {
      if (lvl.id == id) return lvl;
    }
    final index = (id - 1) % _levels.length;
    return _levels[index < 0 ? 0 : index];
  }

  @override
  PuzzleLevel getDailyLevel(DateTime date) {
    if (_levels.isEmpty) {
      throw StateError('Levels have not been loaded yet.');
    }
    final daySeed = date.year * 10000 + date.month * 100 + date.day;
    final hash = ((daySeed * 2654435761) & 0x7fffffff) % _levels.length;
    return _levels[hash];
  }
}
