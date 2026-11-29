import 'package:flutter/foundation.dart';

/// Immutable dictionary record parsed from `assets/data/dictionary.tsv.gz`.
@immutable
class DictionaryEntry {
  const DictionaryEntry({
    required this.key,
    required this.display,
    required this.clue,
    required this.meaning,
    required this.tier,
    this.normalizedClue = '',
  });

  final String key;
  final String display;
  final String clue;
  final String meaning;
  final int tier;
  final String normalizedClue;
}
