import 'package:flutter/foundation.dart';

import 'dictionary_entry.dart';

/// Exact 27 Turkish letters used in the "27 Harf, 27 Soru" alphabet wheel
/// (29-letter Turkish alphabet excluding Ğ and J).
const List<String> kDailyChallengeLetters = [
  'A', 'B', 'C', 'Ç', 'D', 'E', 'F', 'G', 'H',
  'I', 'İ', 'K', 'L', 'M', 'N', 'O', 'Ö', 'P',
  'R', 'S', 'Ş', 'T', 'U', 'Ü', 'V', 'Y', 'Z',
];

@immutable
class DailyQuestionItem {
  const DailyQuestionItem({
    required this.index,
    required this.letter,
    required this.target,
    required this.options,
  });

  final int index;
  final String letter;
  final DictionaryEntry target;
  final List<DictionaryEntry> options;
}
