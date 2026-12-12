import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Immutable resolved nutrient item for 100g / 100ml TGK nutrition facts display.
class ResolvedNutrient {
  final String label;
  final String formattedValue;
  final String unit;
  final Color accentColor;
  final IconData icon;

  const ResolvedNutrient({
    required this.label,
    required this.formattedValue,
    required this.unit,
    required this.accentColor,
    required this.icon,
  });
}

/// Declarative Open-Closed specification for mapping raw nutriment keys to UI items.
class _NutrientSpec {
  final List<String> keys;
  final List<String> fallbackKeys;
  final double fallbackMultiplier;
  final String label;
  final String unit;
  final IconData icon;
  final bool isKcal;
  final Color Function(double value) colorResolver;

  const _NutrientSpec({
    required this.keys,
    this.fallbackKeys = const <String>[],
    this.fallbackMultiplier = 1.0,
    required this.label,
    required this.unit,
    required this.icon,
    this.isKcal = false,
    required this.colorResolver,
  });
}

/// Pure normalization and resolution utilities for TGK & Turkish Market metadata.
abstract final class MarketNutritionNormalizer {
  static const Map<String, String> _chainCanonicalMap = <String, String>{
    'bim': 'BİM',
    'bım': 'BİM',
    'bi̇m': 'BİM',
    'a101': 'A101',
    'sok': 'ŞOK',
    'şok': 'ŞOK',
    'ceptesok': 'ŞOK',
    'migros': 'Migros',
    'carrefour': 'CarrefourSA',
    'carrefoursa': 'CarrefourSA',
    'tarim kredi': 'Tarım Kredi',
    'tarım kredi': 'Tarım Kredi',
    'tarim_kredi': 'Tarım Kredi',
    'tarimkredi': 'Tarım Kredi',
    'hakmar': 'Hakmar',
    'file': 'FİLE',
  };

  static const List<_NutrientSpec> _nutrientSpecs = <_NutrientSpec>[
    _NutrientSpec(
      keys: <String>[
        'energy_kcal',
        'energy-kcal_100g',
        'energy_kcal_100g',
        'energy-kcal',
      ],
      label: 'Enerji',
      unit: 'kcal',
      icon: Icons.local_fire_department_rounded,
      isKcal: true,
      colorResolver: _cautionGold,
    ),
    _NutrientSpec(
      keys: <String>['fat_g', 'fat_100g', 'fat'],
      label: 'Toplam Yağ',
      unit: 'g',
      icon: Icons.water_drop_outlined,
      colorResolver: _fatColor,
    ),
    _NutrientSpec(
      keys: <String>[
        'saturated_fat_g',
        'saturated-fat_100g',
        'saturated_fat_100g',
        'saturated-fat',
      ],
      label: 'Doymuş Yağ',
      unit: 'g',
      icon: Icons.opacity_rounded,
      colorResolver: _saturatedFatColor,
    ),
    _NutrientSpec(
      keys: <String>[
        'carbs_g',
        'carbohydrates_100g',
        'carbs_100g',
        'carbohydrates_g',
        'carbohydrates',
      ],
      label: 'Karbonhidrat',
      unit: 'g',
      icon: Icons.grain_rounded,
      colorResolver: _primaryMint,
    ),
    _NutrientSpec(
      keys: <String>['sugars_g', 'sugars_100g', 'sugar_g', 'sugars'],
      label: 'Şekerler',
      unit: 'g',
      icon: Icons.icecream_outlined,
      colorResolver: _sugarColor,
    ),
    _NutrientSpec(
      keys: <String>['fiber_g', 'fiber_100g', 'fiber'],
      label: 'Diyet Lifi',
      unit: 'g',
      icon: Icons.eco_outlined,
      colorResolver: _fiberColor,
    ),
    _NutrientSpec(
      keys: <String>['protein_g', 'proteins_100g', 'protein_100g', 'proteins'],
      label: 'Protein',
      unit: 'g',
      icon: Icons.fitness_center_rounded,
      colorResolver: _proteinColor,
    ),
    _NutrientSpec(
      keys: <String>['salt_g', 'salt_100g', 'salt'],
      fallbackKeys: <String>['sodium_g', 'sodium_100g', 'sodium'],
      fallbackMultiplier: 2.5,
      label: 'Tuz',
      unit: 'g',
      icon: Icons.scatter_plot_outlined,
      colorResolver: _saltColor,
    ),
  ];

  /// Normalizes and deduplicates Turkish supermarket chain names.
  static List<String> normalizeChains(List<String> rawChains) {
    final List<String> result = <String>[];
    final Set<String> seen = <String>{};
    for (final String raw in rawChains) {
      final String trimmed = raw.trim();
      if (trimmed.isEmpty) continue;
      final String mapped = _chainCanonicalMap[trimmed.toLowerCase()] ?? trimmed;
      if (seen.add(mapped.toLowerCase())) {
        result.add(mapped);
      }
    }
    return result;
  }

  /// Normalizes, splits compact comma lists, and filters placeholder allergens.
  static List<String> normalizeAllergens(List<String> rawAllergens) {
    final List<String> result = <String>[];
    final Set<String> seen = <String>{};
    for (final String entry in rawAllergens) {
      final String trimmed = entry.trim();
      if (trimmed.isEmpty) continue;
      final List<String> parts = trimmed.length <= 64 && trimmed.contains(',')
          ? trimmed.split(',')
          : <String>[trimmed];
      for (final String part in parts) {
        final String clean = part.trim();
        if (clean.isEmpty) continue;
        final String lower = clean.toLowerCase();
        if (lower == 'yok' ||
            lower == 'yoktur' ||
            lower == '-' ||
            lower.contains('alerjen içermez') ||
            lower.contains('alerjen icermez')) {
          continue;
        }
        if (seen.add(lower)) {
          result.add(clean);
        }
      }
    }
    return result;
  }

  /// Resolves raw nutriment key/value maps using the OCP [_nutrientSpecs] table.
  static List<ResolvedNutrient> resolveNutrients(Map<String, double> map) {
    if (map.isEmpty) return const <ResolvedNutrient>[];
    final List<ResolvedNutrient> items = <ResolvedNutrient>[];
    for (final _NutrientSpec spec in _nutrientSpecs) {
      double? value = _lookupValue(map, spec.keys);
      if (value == null && spec.fallbackKeys.isNotEmpty) {
        final double? fallback = _lookupValue(map, spec.fallbackKeys);
        if (fallback != null) {
          value = fallback * spec.fallbackMultiplier;
        }
      }
      if (value == null) continue;
      items.add(
        ResolvedNutrient(
          label: spec.label,
          formattedValue: _formatAmount(value, isKcal: spec.isKcal),
          unit: spec.unit,
          accentColor: spec.colorResolver(value),
          icon: spec.icon,
        ),
      );
    }
    return items;
  }

  static double? _lookupValue(Map<String, double> map, List<String> keys) {
    for (final String key in keys) {
      final double? val = map[key];
      if (val != null && val.isFinite && val >= 0) {
        return val;
      }
    }
    return null;
  }

  static String _formatAmount(double value, {bool isKcal = false}) {
    if (isKcal) {
      return (value - value.roundToDouble()).abs() < 0.05
          ? value.round().toString()
          : value.toStringAsFixed(1);
    }
    if ((value - value.roundToDouble()).abs() < 0.005) {
      return value.toStringAsFixed(1);
    }
    final String twoDecimals = value.toStringAsFixed(2);
    return twoDecimals.endsWith('0')
        ? value.toStringAsFixed(1)
        : twoDecimals;
  }

  static Color _cautionGold(double _) => AppColors.cautionGold;
  static Color _primaryMint(double _) => AppColors.primaryMint;
  static Color _fatColor(double v) =>
      v > 17.5 ? AppColors.cautionGold : AppColors.primaryMint;
  static Color _saturatedFatColor(double v) => v > 5.0
      ? AppColors.dangerRed
      : (v > 1.5 ? AppColors.cautionGold : AppColors.primaryEmerald);
  static Color _sugarColor(double v) => v > 15.0
      ? AppColors.dangerRed
      : (v > 5.0 ? AppColors.cautionGold : AppColors.primaryEmerald);
  static Color _fiberColor(double v) =>
      v >= 3.0 ? AppColors.primaryEmerald : AppColors.primaryMint;
  static Color _proteinColor(double v) =>
      v >= 5.0 ? AppColors.primaryEmerald : AppColors.primaryMint;
  static Color _saltColor(double v) => v > 1.5
      ? AppColors.dangerRed
      : (v > 0.75 ? AppColors.cautionGold : AppColors.primaryEmerald);
}
