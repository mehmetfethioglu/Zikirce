/// Pure natural-food classifier and Turkish normalization helper shared across
/// offline snapshot scoring and OpenFoodFacts enrichment without import cycles.
class NaturalFoodClassifier {
  const NaturalFoodClassifier._();

  static const List<String> _processedFoodBlocklist = [
    'sucuk',
    'salam',
    'sosis',
    'cikolata',
    'biskuvi',
    'gofret',
    'cips',
    'kraker',
    'kek',
    'pasta',
    'seker',
    'gevrek',
    'susam',
    'sos',
    'surup',
    'arom',
    'tatli',
    'dondurma',
    'kola',
    'gazoz',
    'enerji',
    'krem',
    'bar',
    'karisim',
    'hazir',
    'pogaca',
    'borek',
    'margar',
  ];

  static const List<String> _pureNaturalKeywords = [
    'zeytinyagi',
    'sizma zeytinyagi',
    'makarna',
    'yulaf',
    'yulaf ezmesi',
    'mercimek',
    'kirmizi mercimek',
    'yesil mercimek',
    'nohut',
    'fasulye',
    'kuru fasulye',
    'bulgur',
    'un',
    'tam bugday unu',
    'irmik',
    'pirinc',
    'su',
    'maden suyu',
    'sut',
    'yogurt',
    'cay',
    'bal',
    'yumurta',
  ];

  /// Normalizes Turkish characters and punctuation for strict matching.
  static String normalizeForMatching(String input) {
    if (input.trim().isEmpty) return '';
    var text = input.replaceAll('İ', 'i').replaceAll('I', 'ı').toLowerCase();
    const map = {
      'ı': 'i',
      'ş': 's',
      'ğ': 'g',
      'ü': 'u',
      'ö': 'o',
      'ç': 'c',
    };
    map.forEach((k, v) => text = text.replaceAll(k, v));
    text = text.replaceAll(RegExp(r'[^a-z0-9]'), ' ');
    return text.replaceAll(RegExp(r'\s+'), ' ').trim();
  }

  /// Word-boundary aware check that avoids false positives like "Sucuk" matching "su"
  /// or "Sütlü Çikolata" matching "süt".
  static bool isPureNaturalFoodName(
    String productName, {
    String ingredientsText = '',
  }) {
    final String normName = normalizeForMatching(productName);
    if (normName.isEmpty) return false;

    final String normIng = normalizeForMatching(ingredientsText);
    final String combined = '$normName $normIng';

    for (final String blocked in _processedFoodBlocklist) {
      if (combined.contains(blocked)) {
        return false;
      }
    }

    for (final String keyword in _pureNaturalKeywords) {
      final RegExp pattern = RegExp('(^|\\s)${RegExp.escape(keyword)}(\\s|\$)');
      if (pattern.hasMatch(normName)) {
        return true;
      }
    }
    return false;
  }
}
