import 'dart:convert';

import 'package:flutter/foundation.dart';

import 'market_http_gateway.dart';
import 'migros_payload_parser.dart';
import 'offline_fallback_manager.dart';

/// Pure stateless JSON/HTML parsing helpers for Turkish market endpoints (SRP).
class MarketPayloadParser {
  static final RegExp _sokProductSlugRegex = RegExp(r'(/[a-z0-9\-]+-p-\d+)');
  static final RegExp _sokKeyValueRegex = RegExp(
    r'ProductDescriptionTab_key__[^"]*">([^<]+)</p>\s*<p[^>]*ProductDescriptionTab_value__[^"]*">([^<]+)</p>',
    caseSensitive: false,
  );
  static final RegExp _sokAllergenInlineRegex = RegExp(
    r'Alerjen\s+Uyar[ıi]s[ıi]\s*:\s*([^<\n\r]+)',
    caseSensitive: false,
  );
  static final RegExp _sokTitleTagRegex = RegExp(
    r'<h1[^>]*>([^<]+)</h1>',
    caseSensitive: false,
  );

  static const Map<String, String> _marketDisplayMap = <String, String>{
    'bim': 'BİM',
    'a101': 'A101',
    'sok': 'ŞOK',
    'ceptesok': 'ŞOK',
    'migros': 'Migros',
    'carrefour': 'CarrefourSA',
    'carrefoursa': 'CarrefourSA',
    'tarim_kredi': 'Tarım Kredi',
    'tarimkredi': 'Tarım Kredi',
    'hakmar': 'Hakmar',
    'file': 'FİLE',
  };

  static List<String> parseTubitakDepots(String rawJson) {
    try {
      final dynamic decoded = jsonDecode(rawJson);
      if (decoded is! List) return const <String>[];
      final List<String> ids = <String>[];
      for (final dynamic item in decoded) {
        if (item is Map && item['id'] != null) {
          final String id = item['id'].toString().trim();
          if (id.isNotEmpty) {
            ids.add(id);
          }
        }
      }
      return ids;
    } catch (e) {
      debugPrint('parseTubitakDepots error: $e');
      return const <String>[];
    }
  }

  static MarketProductDraft? parseTubitakSearchByIdentity({
    required String barcode,
    required String rawJson,
  }) {
    try {
      final dynamic decoded = jsonDecode(rawJson);
      if (decoded is! Map) return null;
      final dynamic content = decoded['content'];
      if (content is! List || content.isEmpty) return null;

      final dynamic firstItem = content.first;
      if (firstItem is! Map) return null;

      final String title = (firstItem['title']?.toString() ?? '').trim();
      if (title.isEmpty) return null;

      final String brand = (firstItem['brand']?.toString() ?? '').trim();
      final String? netQuantity = MigrosPayloadParser.nonEmptyOrNull(
        firstItem['refinedVolumeOrWeight']?.toString(),
      );

      final Set<String> chains = <String>{};
      final List<double> prices = <double>[];

      final dynamic depotList = firstItem['productDepotInfoList'];
      if (depotList is List) {
        for (final dynamic depot in depotList) {
          if (depot is! Map) continue;
          final String rawMarket =
              (depot['marketAdi']?.toString() ?? '').trim().toLowerCase();
          if (rawMarket.isNotEmpty) {
            chains.add(_marketDisplayMap[rawMarket] ?? _titleCase(rawMarket));
          }
          final double? price = MigrosPayloadParser.parsePositiveDouble(depot['price']);
          if (price != null) {
            prices.add(price);
          }
        }
      }

      double? referencePrice;
      if (prices.isNotEmpty) {
        prices.sort();
        referencePrice = prices[prices.length ~/ 2];
      }

      return MarketProductDraft(
        barcode: barcode,
        productName: title,
        brand: brand.isNotEmpty ? brand : null,
        marketChains: chains.toList(),
        netQuantity: netQuantity,
        referencePriceTry: referencePrice,
        resolverOrigins: const <String>['TÜBİTAK MarketFiyatı'],
        resolvedFromTurkishMarket: true,
      );
    } catch (e) {
      debugPrint('parseTubitakSearchByIdentity error: $e');
      return null;
    }
  }

  static Map<String, dynamic>? selectBestMigrosCandidate({
    required String rawSearchJson,
    required String barcode,
    String? expectedName,
    String? expectedBrand,
    required bool searchedByBarcode,
  }) =>
      MigrosPayloadParser.selectBestMigrosCandidate(
        rawSearchJson: rawSearchJson,
        barcode: barcode,
        expectedName: expectedName,
        expectedBrand: expectedBrand,
        searchedByBarcode: searchedByBarcode,
      );

  static MarketProductDraft? parseMigrosScreenDetail({
    required String barcode,
    required String rawDetailJson,
  }) =>
      MigrosPayloadParser.parseMigrosScreenDetail(
        barcode: barcode,
        rawDetailJson: rawDetailJson,
      );

  static String? selectBestCepteSokPath({
    required String html,
    String? expectedName,
    String? expectedBrand,
    required bool searchedByBarcode,
  }) {
    final Iterable<RegExpMatch> matches = _sokProductSlugRegex.allMatches(html);
    final List<String> uniquePaths = <String>[];
    final Set<String> seen = <String>{};
    for (final RegExpMatch m in matches) {
      final String? slug = m.group(1);
      if (slug != null && seen.add(slug)) {
        uniquePaths.add(slug);
      }
      if (uniquePaths.length >= 8) break;
    }
    if (uniquePaths.isEmpty) return null;

    if (searchedByBarcode) {
      return uniquePaths.first;
    }
    if (expectedName == null || expectedName.trim().isEmpty) {
      return null;
    }

    String? bestPath;
    double bestScore = 0.0;
    for (final String path in uniquePaths) {
      final String slugWords = path
          .replaceAll(RegExp(r'-p-\d+$'), '')
          .replaceAll('/', ' ')
          .replaceAll('-', ' ');
      final double score = computeProductSimilarity(
        expectedName: expectedName,
        expectedBrand: expectedBrand,
        candidateName: slugWords,
        candidateBrand: expectedBrand,
      );
      if (score > bestScore) {
        bestScore = score;
        bestPath = path;
      }
    }
    return bestScore >= 0.45 ? bestPath : null;
  }

  static MarketProductDraft? parseCepteSokDetailHtml({
    required String barcode,
    required String html,
    String? fallbackTitle,
    String? fallbackBrand,
  }) {
    try {
      String ingredients = '';
      String? legalProducer;
      String? netQuantity;
      final List<String> allergens = <String>[];

      for (final RegExpMatch match in _sokKeyValueRegex.allMatches(html)) {
        final String key =
            MigrosPayloadParser.stripHtml(match.group(1) ?? '').trim().toLowerCase();
        final String val = MigrosPayloadParser.stripHtml(match.group(2) ?? '').trim();
        if (val.isEmpty) continue;

        if (key.contains('içindekiler') || key.contains('icindekiler')) {
          ingredients = val;
        } else if (key.contains('işletmeci') || key.contains('üretici')) {
          legalProducer = val;
        } else if (key.contains('net miktar')) {
          netQuantity = val;
        } else if (key.contains('alerjen')) {
          allergens.addAll(MigrosPayloadParser.parseAllergenText(val));
        }
      }

      if (allergens.isEmpty) {
        final RegExpMatch? inlineAllergen = _sokAllergenInlineRegex.firstMatch(html);
        if (inlineAllergen != null) {
          allergens.addAll(
            MigrosPayloadParser.parseAllergenText(inlineAllergen.group(1) ?? ''),
          );
        }
      }

      String? pageTitle = fallbackTitle;
      if (pageTitle == null || pageTitle.trim().isEmpty) {
        final RegExpMatch? h1Match = _sokTitleTagRegex.firstMatch(html);
        if (h1Match != null) {
          pageTitle = MigrosPayloadParser.stripHtml(h1Match.group(1) ?? '').trim();
        }
      }

      if ((pageTitle == null || pageTitle.isEmpty) && ingredients.isEmpty) {
        return null;
      }

      return MarketProductDraft(
        barcode: barcode,
        productName: pageTitle,
        brand: fallbackBrand,
        ingredientsText: ingredients,
        allergens: allergens,
        marketChains: const <String>['ŞOK'],
        netQuantity: netQuantity,
        legalProducer: legalProducer,
        resolverOrigins: const <String>['Cepte ŞOK TGK'],
        resolvedFromTurkishMarket: true,
      );
    } catch (e) {
      debugPrint('parseCepteSokDetailHtml error: $e');
      return null;
    }
  }

  static String buildCleanSearchQuery({
    required String productName,
    String? brand,
  }) {
    final String cleaned = productName
        .replaceAll(RegExp(r'[()\[\],/]'), ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    if (brand != null &&
        brand.trim().isNotEmpty &&
        !OfflineFallbackManager.normalizeForMatching(cleaned)
            .contains(OfflineFallbackManager.normalizeForMatching(brand))) {
      return '${brand.trim()} $cleaned'.trim();
    }
    return cleaned;
  }

  static double computeProductSimilarity({
    required String expectedName,
    String? expectedBrand,
    required String candidateName,
    String? candidateBrand,
  }) =>
      MigrosPayloadParser.computeProductSimilarity(
        expectedName: expectedName,
        expectedBrand: expectedBrand,
        candidateName: candidateName,
        candidateBrand: candidateBrand,
      );

  static String _titleCase(String raw) {
    if (raw.isEmpty) return raw;
    return raw[0].toUpperCase() + raw.substring(1);
  }
}
