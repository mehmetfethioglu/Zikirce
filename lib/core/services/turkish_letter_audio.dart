const String voiceAudioCacheFolder = 'cuhela_audio_v2';
const String legacyVoiceAudioCacheFolder = 'cuhela_audio';
const String voiceAudioUrlVersionQuery = 'v=2';
const Duration meaningToInitialLetterGap = Duration(milliseconds: 220);

const Map<String, String> _turkishLetterSlugs = {
  'A': 'a',
  'Â': 'a',
  'B': 'b',
  'C': 'c',
  'Ç': 'ch',
  'D': 'd',
  'E': 'e',
  'F': 'f',
  'G': 'g',
  'Ğ': 'gh',
  'H': 'h',
  'I': 'ih',
  'İ': 'i',
  'Î': 'i',
  'J': 'j',
  'K': 'k',
  'L': 'l',
  'M': 'm',
  'N': 'n',
  'O': 'o',
  'Ö': 'oe',
  'P': 'p',
  'R': 'r',
  'S': 's',
  'Ş': 'sh',
  'T': 't',
  'U': 'u',
  'Û': 'u',
  'Ü': 'ue',
  'V': 'v',
  'Y': 'y',
  'Z': 'z',
};

const Map<String, String> _lowercaseToTurkishUpper = {
  'a': 'A',
  'â': 'Â',
  'b': 'B',
  'c': 'C',
  'ç': 'Ç',
  'd': 'D',
  'e': 'E',
  'f': 'F',
  'g': 'G',
  'ğ': 'Ğ',
  'h': 'H',
  'ı': 'I',
  'i': 'İ',
  'î': 'Î',
  'j': 'J',
  'k': 'K',
  'l': 'L',
  'm': 'M',
  'n': 'N',
  'o': 'O',
  'ö': 'Ö',
  'p': 'P',
  'r': 'R',
  's': 'S',
  'ş': 'Ş',
  't': 'T',
  'u': 'U',
  'û': 'Û',
  'ü': 'Ü',
  'v': 'V',
  'y': 'Y',
  'z': 'Z',
};

/// Resolves the bundled initial-letter asset path (`audio/letters/<slug>.m4a`) for [wordKey].
String? resolveTurkishInitialLetterAsset(String wordKey) {
  for (final rune in wordKey.trim().runes) {
    final ch = String.fromCharCode(rune);
    final upper = _lowercaseToTurkishUpper[ch] ?? ch.toUpperCase();
    final slug = _turkishLetterSlugs[upper];
    if (slug != null) return 'audio/letters/$slug.m4a';
  }
  return null;
}
