import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'market_http_gateway.dart';
import 'offline_fallback_manager.dart';

/// Stateless Migros REST & shared TGK string/similarity helpers (leaf module, zero cycle).
class MigrosPayloadParser {
  static const Map<String, String> _nutrimentCustomIdMap = <String, String>{
    'energyKcal': 'energy-kcal_100g', 'fat': 'fat_100g',
    'saturatedFat': 'saturated-fat_100g', 'carbohydrate': 'carbohydrates_100g',
    'glucose': 'sugars_100g', 'fiber': 'fiber_100g',
    'protein': 'proteins_100g', 'salt': 'salt_100g',
  };

  static const List<(String prefixOrSub, bool isPrefix, String key)> _nutrimentNameRules =
      <(String, bool, String)>[
    ('kcal', false, 'energy-kcal_100g'), ('yağ', true, 'fat_100g'), ('yag', true, 'fat_100g'),
    ('doymuş', false, 'saturated-fat_100g'), ('karbonhidrat', false, 'carbohydrates_100g'),
    ('şeker', false, 'sugars_100g'), ('seker', false, 'sugars_100g'), ('lif', true, 'fiber_100g'),
    ('protein', false, 'proteins_100g'), ('tuz', true, 'salt_100g'),
  ];

  static Map<String, dynamic>? selectBestMigrosCandidate({
    required String rawSearchJson, required String barcode,
    String? expectedName, String? expectedBrand, required bool searchedByBarcode,
  }) {
    try {
      final dynamic decoded = jsonDecode(rawSearchJson);
      final dynamic data = decoded is Map ? decoded['data'] : null;
      if (data is! Map) return null;
      final dynamic searchInfo = data['searchInfo'];
      final List<dynamic> infos = (searchInfo is Map && searchInfo['storeProductInfos'] is List)
          ? searchInfo['storeProductInfos'] as List<dynamic>
          : (data['products'] is List ? data['products'] as List<dynamic> : const <dynamic>[]);
      if (infos.isEmpty) return null;
      if (searchedByBarcode) return infos.first is Map ? Map<String, dynamic>.from(infos.first as Map) : null;
      if (expectedName == null || expectedName.trim().isEmpty) return null;
      Map<String, dynamic>? bestMap;
      double bestScore = 0.0;
      for (final dynamic candidate in infos.take(8)) {
        if (candidate is! Map) continue;
        final double similarity = computeProductSimilarity(
          expectedName: expectedName, expectedBrand: expectedBrand,
          candidateName: (candidate['name']?.toString() ?? '').trim(),
          candidateBrand: extractBrandName(candidate['brand']) ?? '',
        );
        if (similarity > bestScore) { bestScore = similarity; bestMap = Map<String, dynamic>.from(candidate); }
      }
      return bestScore >= 0.45 ? bestMap : null;
    } catch (e) { debugPrint('selectBestMigrosCandidate error: $e'); return null; }
  }

  static MarketProductDraft? parseMigrosScreenDetail({required String barcode, required String rawDetailJson}) {
    try {
      final dynamic decoded = jsonDecode(rawDetailJson);
      final dynamic data = decoded is Map ? decoded['data'] : null;
      if (data is! Map) return null;
      final Map<dynamic, dynamic> dto = data['storeProductInfoDTO'] is Map
          ? data['storeProductInfoDTO'] as Map<dynamic, dynamic> : data;
      final String? name = nonEmptyOrNull(dto['name']?.toString());
      final String? brand = extractBrandName(dto['brand']);
      String ingredients = '';
      String? netQuantity, legalProducer;
      final List<String> allergens = <String>[];
      final Map<String, double> nutriments = <String, double>{};
      final dynamic propMap = dto['propertyInfosMap'];
      if (propMap is Map) {
        final mainData = _extractMainProps(propMap['MAIN'], allergens);
        ingredients = mainData.ingredients;
        netQuantity = mainData.netQuantity;
        legalProducer = _extractLegalProducer(propMap['LEGAL']);
        _extractNutriments(propMap['NUTRITIONAL'], nutriments);
      }
      final double? rawPrice = parsePositiveDouble(dto['shownPrice']);
      final double? priceTry = rawPrice == null ? null : (rawPrice > 500 ? rawPrice / 100.0 : rawPrice);
      if (name == null && ingredients.isEmpty && nutriments.isEmpty) return null;
      return MarketProductDraft(
        barcode: barcode, productName: name, brand: brand, ingredientsText: ingredients,
        nutriments: nutriments, allergens: allergens, marketChains: const <String>['Migros'],
        netQuantity: netQuantity, legalProducer: legalProducer, referencePriceTry: priceTry,
        resolverOrigins: const <String>['Migros TGK'], resolvedFromTurkishMarket: true,
      );
    } catch (e) { debugPrint('parseMigrosScreenDetail error: $e'); return null; }
  }

  static ({String ingredients, String? netQuantity}) _extractMainProps(
    dynamic mainList, List<String> allergens,
  ) {
    String ingredients = '';
    String? netQuantity;
    if (mainList is! List) return (ingredients: '', netQuantity: null);
    for (final dynamic item in mainList) {
      if (item is! Map) continue;
      final String lowerProp = (item['name']?.toString() ?? '').trim().toLowerCase();
      final String customId = (item['customId']?.toString() ?? '').trim();
      final String propVal = stripHtml(item['value']?.toString() ?? '').trim();
      if (propVal.isEmpty) continue;
      if (lowerProp.contains('içindekiler') || lowerProp.contains('icindekiler')) {
        ingredients = propVal;
      } else if (lowerProp.contains('alerjen')) {
        allergens.addAll(parseAllergenText(propVal));
      } else if (customId == 'netKg' || lowerProp.contains('net miktar')) {
        netQuantity = propVal;
      }
    }
    return (ingredients: ingredients, netQuantity: netQuantity);
  }

  static String? _extractLegalProducer(dynamic legalList) {
    if (legalList is! List) return null;
    for (final dynamic item in legalList) {
      if (item is! Map) continue;
      final String propName = (item['name']?.toString() ?? '').trim().toLowerCase();
      final String customId = (item['customId']?.toString() ?? '').trim();
      final String propVal = stripHtml(item['value']?.toString() ?? '').trim();
      if (propVal.isNotEmpty && (customId == 'productSupplier' ||
          (propName.contains('üretici') && !propName.contains('adres')))) {
        return propVal;
      }
    }
    return null;
  }

  static void _extractNutriments(dynamic nutrList, Map<String, double> nutriments) {
    if (nutrList is! List) return;
    for (final dynamic item in nutrList) {
      if (item is! Map) continue;
      final double? val = parseNonNegativeDouble(item['value']);
      if (val == null) continue;
      final String customId = (item['customId']?.toString() ?? '').trim();
      final String propName = (item['name']?.toString() ?? '').trim().toLowerCase();
      final String? key = _resolveNutrimentKey(customId, propName);
      if (key == null) continue;
      nutriments[key] = val;
      if (key == 'salt_100g') nutriments['sodium_100g'] = val / 2.5;
    }
  }

  static String? _resolveNutrimentKey(String customId, String propName) {
    final String? mapped = _nutrimentCustomIdMap[customId];
    if (mapped != null) return mapped;
    for (final (String needle, bool isPrefix, String key) in _nutrimentNameRules) {
      if (isPrefix ? propName.startsWith(needle) : propName.contains(needle)) return key;
    }
    return null;
  }

  static String? extractBrandName(dynamic rawBrand) => rawBrand is Map
      ? nonEmptyOrNull(rawBrand['name']?.toString())
      : (rawBrand != null ? nonEmptyOrNull(rawBrand.toString()) : null);

  static double computeProductSimilarity({
    required String expectedName, String? expectedBrand,
    required String candidateName, String? candidateBrand,
  }) {
    final String normExpected = OfflineFallbackManager.normalizeForMatching(expectedName);
    final String normCandidate = OfflineFallbackManager.normalizeForMatching(candidateName);
    if (normExpected.isEmpty || normCandidate.isEmpty) return 0.0;
    if (expectedBrand != null && expectedBrand.trim().isNotEmpty &&
        candidateBrand != null && candidateBrand.trim().isNotEmpty) {
      final String b1 = OfflineFallbackManager.normalizeForMatching(expectedBrand);
      final String b2 = OfflineFallbackManager.normalizeForMatching(candidateBrand);
      if (b1.isNotEmpty && b2.isNotEmpty && b1 != b2 && !normCandidate.contains(b1)) return 0.0;
    }
    final Set<String> expTokens = normExpected.split(' ').where((t) => t.length >= 2).toSet();
    final Set<String> candTokens = normCandidate.split(' ').where((t) => t.length >= 2).toSet();
    return (expTokens.isEmpty || candTokens.isEmpty) ? 0.0 : expTokens.intersection(candTokens).length / expTokens.length;
  }

  static List<String> parseAllergenText(String raw) {
    final String cleaned = stripHtml(raw).trim();
    final String lower = cleaned.toLowerCase();
    if (cleaned.isEmpty || lower.contains('alerjen içermez') ||
        lower.contains('alerjen icermez') || lower == 'yok' ||
        lower == 'yoktur' || lower == '-') {
      return const <String>[];
    }
    return <String>[cleaned];
  }

  static String stripHtml(String input) => input
      .replaceAll(RegExp(r'<[^>]*>'), ' ')
      .replaceAll('&nbsp;', ' ').replaceAll('&amp;', '&').replaceAll('&quot;', '"')
      .replaceAll(RegExp(r'\s+'), ' ').trim();

  static String? nonEmptyOrNull(String? value) {
    final String? trimmed = value?.trim();
    return (trimmed == null || trimmed.isEmpty) ? null : trimmed;
  }

  static double? parsePositiveDouble(dynamic raw) {
    final double? val = parseNonNegativeDouble(raw);
    return (val != null && val > 0) ? val : null;
  }

  static double? parseNonNegativeDouble(dynamic raw) {
    if (raw == null) return null;
    if (raw is num) {
      final double d = raw.toDouble();
      return (d.isFinite && d >= 0) ? d : null;
    }
    final String cleaned = raw.toString().replaceAll(RegExp(r'[^0-9,.\-]'), '').replaceAll(',', '.').trim();
    final double? parsed = double.tryParse(cleaned);
    return (parsed == null || !parsed.isFinite || parsed < 0) ? null : parsed;
  }
}
