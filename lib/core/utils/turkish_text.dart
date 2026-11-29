/// Locale-safe Turkish text normalization and helper utilities.
///
/// Never relies on Dart's locale-unaware [String.toUpperCase] or
/// [String.toLowerCase] for Turkish dotted/dotless `i`/`İ`/`ı`/`I` or
/// circumflexed vowels (`â`, `î`, `û`).
abstract final class TurkishText {
  static const Map<String, String> _upperMap = {
    'i': 'İ',
    'İ': 'İ',
    'î': 'İ',
    'Î': 'İ',
    'ı': 'I',
    'I': 'I',
    'a': 'A',
    'A': 'A',
    'â': 'A',
    'Â': 'A',
    'u': 'U',
    'U': 'U',
    'û': 'U',
    'Û': 'U',
    'ç': 'Ç',
    'Ç': 'Ç',
    'ğ': 'Ğ',
    'Ğ': 'Ğ',
    'ö': 'Ö',
    'Ö': 'Ö',
    'ş': 'Ş',
    'Ş': 'Ş',
    'ü': 'Ü',
    'Ü': 'Ü',
  };

  static const Map<String, String> _lowerMap = {
    'İ': 'i',
    'i': 'i',
    'Î': 'î',
    'î': 'î',
    'I': 'ı',
    'ı': 'ı',
    'Â': 'â',
    'â': 'â',
    'Û': 'û',
    'û': 'û',
    'Ç': 'ç',
    'ç': 'ç',
    'Ğ': 'ğ',
    'ğ': 'ğ',
    'Ö': 'ö',
    'ö': 'ö',
    'Ş': 'ş',
    'ş': 'ş',
    'Ü': 'ü',
    'ü': 'ü',
  };

  /// Normalizes [input] to canonical Turkish uppercase without circumflexes.
  static String normalize(String input) {
    final trimmed = input.trim();
    if (trimmed.isEmpty) return '';
    final buffer = StringBuffer();
    for (final rune in trimmed.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_upperMap[ch] ?? ch.toUpperCase());
    }
    return buffer.toString();
  }

  /// Converts [input] to proper Turkish lowercase.
  static String toLower(String input) {
    if (input.isEmpty) return '';
    final buffer = StringBuffer();
    for (final rune in input.runes) {
      final ch = String.fromCharCode(rune);
      buffer.write(_lowerMap[ch] ?? ch.toLowerCase());
    }
    return buffer.toString();
  }

  /// Returns whether normalized [word] can be constructed from [letters] multiset.
  static bool canBuildFrom(String word, List<String> letters) {
    final normalizedWord = normalize(word);
    if (normalizedWord.isEmpty) return false;
    final counts = <String, int>{};
    for (final letter in letters) {
      final key = normalize(letter);
      counts[key] = (counts[key] ?? 0) + 1;
    }
    for (final rune in normalizedWord.runes) {
      final ch = String.fromCharCode(rune);
      final remaining = counts[ch] ?? 0;
      if (remaining <= 0) return false;
      counts[ch] = remaining - 1;
    }
    return true;
  }

  /// Formats [date] as `YYYY-MM-DD` in local calendar date.
  static String dateKey(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }
}
