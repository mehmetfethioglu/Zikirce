import 'dart:convert';
import 'dart:io';
import 'dart:isolate';
import 'dart:math';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../../core/utils/turkish_text.dart';
import '../models/dictionary_entry.dart';

abstract interface class DictionaryRepository {
  Future<void> ensureLoaded();
  int get totalCount;
  DictionaryEntry? lookup(String normalizedKey);
  List<DictionaryEntry> search(String query, {int limit = 100});
  List<DictionaryEntry> getAll({int limit = 200});
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4});
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count);
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter);
}

List<DictionaryEntry> _parseGzipDictionaryInIsolate(Uint8List gzBytes) {
  final rawBytes = gzip.decode(gzBytes);
  final text = utf8.decode(rawBytes);
  final lines = text.split('\n');
  final entries = <DictionaryEntry>[];

  for (final line in lines) {
    if (line.isEmpty) continue;
    final parts = line.split('\t');
    if (parts.length < 5) continue;
    final clue = parts[2];
    entries.add(
      DictionaryEntry(
        key: parts[0],
        display: parts[1],
        clue: clue,
        meaning: parts[3],
        tier: int.tryParse(parts[4].trim()) ?? 2,
        normalizedClue: TurkishText.normalize(clue),
      ),
    );
  }
  return entries;
}

class AssetDictionaryRepository implements DictionaryRepository {
  AssetDictionaryRepository({AssetBundle? bundle})
      : _bundle = bundle ?? rootBundle;

  static const Set<String> _stopwords = {
    'OLAN', 'İÇİN', 'VEYA', 'GİBİ', 'DAHA', 'KADAR', 'ÜZERE', 'EDİLEN',
    'ETMEK', 'OLMAK', 'BİR', 'ŞEY', 'HALİ', 'DURUMU', 'KİMSE', 'KİŞİ',
    'YAPMA', 'ETME', 'OLMA', 'SAHİBİ', 'ÜZERİNE', 'BAŞKA',
  };

  static final RegExp _tokenSplitter = RegExp(r'[^A-ZÇĞİÖŞÜÂÎÛa-zçğıöşüâîû]+');

  final AssetBundle _bundle;
  final Map<String, DictionaryEntry> _byKey = {};
  final Map<String, List<DictionaryEntry>> _byFirstLetter = {};
  final List<DictionaryEntry> _entries = [];
  final List<DictionaryEntry> _tierOneEntries = [];
  Future<void>? _loadingFuture;

  @override
  int get totalCount => _entries.length;

  @override
  Future<void> ensureLoaded() {
    return _loadingFuture ??= _load();
  }

  Future<void> _load() async {
    try {
      final byteData = await _bundle.load('assets/data/dictionary.tsv.gz');
      final gzBytes = byteData.buffer.asUint8List(
        byteData.offsetInBytes,
        byteData.lengthInBytes,
      );
      final parsed = await Isolate.run(() => _parseGzipDictionaryInIsolate(gzBytes));
      _byKey.clear();
      _byFirstLetter.clear();
      _entries.clear();
      _tierOneEntries.clear();
      for (final entry in parsed) {
        _byKey[entry.key] = entry;
        _entries.add(entry);
        if (entry.key.isNotEmpty) {
          (_byFirstLetter[entry.key[0]] ??= []).add(entry);
        }
        if (entry.tier == 1) {
          _tierOneEntries.add(entry);
        }
      }
    } catch (e) {
      debugPrint('AssetDictionaryRepository load error: $e');
      _loadingFuture = null;
      rethrow;
    }
  }

  @override
  DictionaryEntry? lookup(String normalizedKey) {
    return _byKey[TurkishText.normalize(normalizedKey)];
  }

  @override
  List<DictionaryEntry> getAll({int limit = 200}) {
    if (_entries.length <= limit) return List.unmodifiable(_entries);
    return List.unmodifiable(_entries.take(limit));
  }

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) {
    final normQuery = TurkishText.normalize(query);
    if (normQuery.isEmpty) return getAll(limit: limit);

    final prefixMatches = <DictionaryEntry>[];
    final containsMatches = <DictionaryEntry>[];

    for (final entry in _entries) {
      if (entry.key.startsWith(normQuery)) {
        prefixMatches.add(entry);
      } else if (entry.key.contains(normQuery) ||
          (entry.normalizedClue.isNotEmpty
                  ? entry.normalizedClue
                  : TurkishText.normalize(entry.clue))
              .contains(normQuery)) {
        containsMatches.add(entry);
      }
      if (prefixMatches.length >= limit) break;
    }

    final remaining = limit - prefixMatches.length;
    if (remaining > 0) {
      prefixMatches.addAll(containsMatches.take(remaining));
    }
    return List.unmodifiable(prefixMatches);
  }

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) {
    final tokens = _extractTokens(entry.clue);
    if (tokens.isEmpty) return const [];

    final pool = _tierOneEntries.isNotEmpty ? _tierOneEntries : _entries;
    final scored = <(int, DictionaryEntry)>[];

    for (final cand in pool) {
      if (cand.key == entry.key) continue;
      final candClueNorm = cand.normalizedClue.isNotEmpty
          ? cand.normalizedClue
          : TurkishText.normalize(cand.clue);
      var score = 0;
      for (final token in tokens) {
        if (cand.key == token) {
          score += 3;
        } else if (candClueNorm.contains(token)) {
          score += 1;
        }
      }
      if (score > 0) {
        scored.add((score, cand));
      }
    }

    scored.sort((a, b) => b.$1.compareTo(a.$1));
    return List<DictionaryEntry>.unmodifiable(
      scored.take(limit).map((e) => e.$2),
    );
  }

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) {
    final normExclude = TurkishText.normalize(excludeKey);
    final pool = _tierOneEntries.isNotEmpty ? _tierOneEntries : _entries;
    if (pool.isEmpty) return const [];
    final rng = Random();
    final chosen = <DictionaryEntry>[];
    final seen = <String>{normExclude};
    var attempts = 0;
    while (chosen.length < count && attempts < count * 12) {
      attempts += 1;
      final cand = pool[rng.nextInt(pool.length)];
      if (seen.add(cand.key)) {
        chosen.add(cand);
      }
    }
    return List<DictionaryEntry>.unmodifiable(chosen);
  }

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) {
    final norm = TurkishText.normalize(normalizedLetter);
    if (norm.isEmpty) return const [];
    return List<DictionaryEntry>.unmodifiable(
      _byFirstLetter[norm[0]] ?? const <DictionaryEntry>[],
    );
  }

  Set<String> _extractTokens(String text) {
    final result = <String>{};
    for (final part in text.split(_tokenSplitter)) {
      final norm = TurkishText.normalize(part);
      if (norm.length >= 4 && !_stopwords.contains(norm)) {
        result.add(norm);
      }
    }
    return result;
  }
}
