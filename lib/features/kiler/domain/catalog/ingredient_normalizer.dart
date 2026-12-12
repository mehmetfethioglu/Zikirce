import '../kiler_core_models.dart';
import 'quick_ingredient_catalog.dart';
import 'quick_ingredient_template.dart';

/// Normalizes Turkish ingredient names and resolves them to catalog metadata.
class IngredientNormalizer {
  /// Public ASCII-folded Turkish lowercase helper (zero cross-feature imports).
  static String asciiLower(String input) {
    return input
        .toLowerCase()
        .replaceAll('ı', 'i')
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .replaceAll('ğ', 'g')
        .replaceAll('Ğ', 'g')
        .replaceAll('ü', 'u')
        .replaceAll('Ü', 'u')
        .replaceAll('ş', 's')
        .replaceAll('Ş', 's')
        .replaceAll('ö', 'o')
        .replaceAll('Ö', 'o')
        .replaceAll('ç', 'c')
        .replaceAll('Ç', 'c')
        .replaceAll('\u0307', '')
        .trim();
  }

  /// Resolves a raw product name into a matched QuickIngredientTemplate or inferred metadata.
  static QuickIngredientTemplate resolveMetadata(
    String rawName, {
    int? healthScore,
  }) {
    final clean = asciiLower(rawName);

    QuickIngredientTemplate? bestMatch;
    int bestScore = -1;

    for (final tpl in QuickIngredientCatalog.templates) {
      if (clean == tpl.tag) {
        return tpl;
      }
      for (final kw in tpl.keywords) {
        if (clean.contains(kw)) {
          final normalizedKw = kw.replaceAll(' ', '_');
          final int score = (kw.length * 10) +
              (normalizedKw == tpl.tag ? 5 : 0) +
              (clean == kw ? 100 : 0);
          if (score > bestScore) {
            bestScore = score;
            bestMatch = tpl;
          }
        }
      }
    }

    if (bestMatch != null) {
      return bestMatch;
    }

    // Fallback inference by keywords
    if (clean.contains('dondurulmus') || clean.contains('buzluk')) {
      return QuickIngredientTemplate(
        tag: clean.replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
        name: rawName.trim(),
        emoji: '🧊',
        category: 'Bakliyat & Tahıl',
        defaultZone: StorageZone.freezer,
        defaultShelfDays: 90,
        defaultUnit: '1 Paket',
        defaultHealthScore: healthScore ?? 85,
      );
    }

    if (clean.contains('peynir') ||
        clean.contains('sut') ||
        clean.contains('yogurt') ||
        clean.contains('ayran')) {
      return QuickIngredientTemplate(
        tag: clean.replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
        name: rawName.trim(),
        emoji: '🥛',
        category: 'Süt & Kahvaltılık',
        defaultZone: StorageZone.fridge,
        defaultShelfDays: 10,
        defaultUnit: '1 Paket',
        defaultHealthScore: healthScore ?? 88,
      );
    }

    return QuickIngredientTemplate(
      tag: clean.replaceAll(RegExp(r'[^a-z0-9]+'), '_'),
      name: rawName.trim(),
      emoji: '📦',
      category: 'Bakliyat & Tahıl',
      defaultZone: StorageZone.pantry,
      defaultShelfDays: 60,
      defaultUnit: '1 Paket',
      defaultHealthScore: healthScore ?? 85,
    );
  }
}
