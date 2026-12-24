/// Expected QPS phonetic representation derived from a single Uthmani/Diyanet word.
class ExpectedWordQps {
  final String expectedPhonemes;
  final String consonantSkeleton;
  final String expectedHarakah;
  final bool expectsMadd;
  final bool expectsGhunnah;

  const ExpectedWordQps({
    required this.expectedPhonemes,
    required this.consonantSkeleton,
    required this.expectedHarakah,
    required this.expectsMadd,
    required this.expectsGhunnah,
  });
}

/// Converts Uthmani/Diyanet Arabic words into approximate QPS phoneme skeletons
/// and extracts consonant/vowel sequences for alignment and tajweed checks.
abstract final class HifzPhonemeQpsExtractor {
  static final RegExp _waqfAndPunct = RegExp(
    r'[0-9\u0660-\u0669۝۞\uFD3E\uFD3F﴿﴾\.,،؛:!\?ـ\(\)\[\]\u06D6-\u06ED\u200B-\u200F\u0640]',
  );
  static const String fatha = '\u064E';
  static const String damma = '\u064F';
  static const String kasra = '\u0650';
  static const String _shadda = '\u0651';
  static const String _sukun = '\u0652';
  static const String _fathatan = '\u064B';
  static const String _dammatan = '\u064C';
  static const String _kasratan = '\u064D';
  static const String _daggerAlef = '\u0670';
  static const String _maddah = '\u0653';

  static const Set<String> vowelMarks = <String>{fatha, damma, kasra};
  static const Set<String> maddChars = <String>{'ا', 'ۦ', 'ۥ', 'ٲ'};
  static const Set<String> ghunnahChars = <String>{'ں', '۾'};
  static const Set<String> skipChars = <String>{'۪', 'ـ', 'ۜ', 'ؙ', 'ڇ', ' ', '\t', '\n'};
  static const Set<String> consonants = <String>{
    'ء', 'ب', 'ت', 'ث', 'ج', 'ح', 'خ', 'د', 'ذ', 'ر', 'ز', 'س', 'ش', 'ص',
    'ض', 'ط', 'ظ', 'ع', 'غ', 'ف', 'ق', 'ك', 'ل', 'م', 'ن', 'ه', 'و', 'ي',
  };

  /// Converts an Uthmani/Diyanet Arabic word into an approximate expected QPS skeleton.
  static ExpectedWordQps uthmaniToExpectedQps(String rawWord) {
    final cleaned = rawWord
        .replaceAll(_waqfAndPunct, '')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'[أإآٱؤئ]'), 'ء')
        .replaceAll('ى', 'ا')
        .trim();
    if (cleaned.isEmpty) {
      return const ExpectedWordQps(
        expectedPhonemes: '',
        consonantSkeleton: '',
        expectedHarakah: '',
        expectsMadd: false,
        expectsGhunnah: false,
      );
    }

    final phonemes = StringBuffer();
    final skeleton = StringBuffer();
    final harakah = StringBuffer();
    var expectsMadd = cleaned.contains(_maddah) || cleaned.contains(_daggerAlef);
    var expectsGhunnah = false;

    String? lastBase;
    for (var i = 0; i < cleaned.length; i++) {
      final ch = cleaned[i];
      if (ch == fatha || ch == damma || ch == kasra) {
        phonemes.write(ch);
        harakah.write(ch);
      } else if (ch == _fathatan || ch == _dammatan || ch == _kasratan) {
        final baseVowel = ch == _fathatan
            ? fatha
            : (ch == _dammatan ? damma : kasra);
        phonemes.write(baseVowel);
        harakah.write(baseVowel);
        expectsGhunnah = true;
      } else if (ch == _daggerAlef) {
        phonemes.write('ا');
        expectsMadd = true;
      } else if (ch == _shadda && lastBase != null) {
        if (lastBase == 'ن' || lastBase == 'م') {
          phonemes.write('ں');
          expectsGhunnah = true;
        }
      } else if (ch == _sukun || ch == _maddah) {
        continue;
      } else if (ch == 'ا') {
        phonemes.write('ا');
        expectsMadd = true;
        lastBase = ch;
      } else if (ch == 'و' || ch == 'ي') {
        phonemes.write(ch);
        skeleton.write(ch);
        if (i > 0 && cleaned[i - 1] == (ch == 'و' ? damma : kasra)) {
          expectsMadd = true;
        }
        lastBase = ch;
      } else if (consonants.contains(ch)) {
        phonemes.write(ch);
        skeleton.write(ch);
        lastBase = ch;
      }
    }

    return ExpectedWordQps(
      expectedPhonemes: phonemes.toString(),
      consonantSkeleton: skeleton.toString(),
      expectedHarakah: harakah.toString(),
      expectsMadd: expectsMadd,
      expectsGhunnah: expectsGhunnah,
    );
  }

  /// Extracts consonant skeleton from a raw QPS phoneme stream string.
  static String extractConsonantSkeleton(String qps) {
    final buf = StringBuffer();
    for (var i = 0; i < qps.length; i++) {
      final ch = qps[i];
      if (consonants.contains(ch)) buf.write(ch);
    }
    return buf.toString();
  }

  static String stripSkips(String input) {
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (!skipChars.contains(ch)) buf.write(ch);
    }
    return buf.toString();
  }

  static String extractMatching(String input, Set<String> chars) {
    final buf = StringBuffer();
    for (var i = 0; i < input.length; i++) {
      final ch = input[i];
      if (chars.contains(ch)) buf.write(ch);
    }
    return buf.toString();
  }

  static bool containsAny(String input, Set<String> chars) {
    for (var i = 0; i < input.length; i++) {
      if (chars.contains(input[i])) return true;
    }
    return false;
  }
}
