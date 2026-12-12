import 'dart:async';

import 'package:flutter/foundation.dart';

import 'market_http_gateway.dart';
import 'market_payload_parser.dart';
import 'offline_fallback_manager.dart';
import 'open_food_facts_service.dart';

/// Strategy 1: TÜBİTAK MarketFiyatı (`api.marketfiyati.org.tr/api/v2/{nearest,searchByIdentity}`).
class TubitakMarketFiyatiStrategy implements MarketResolverStrategy {
  static final Uri _nearestUri =
      Uri.parse('https://api.marketfiyati.org.tr/api/v2/nearest');
  static final Uri _searchByIdentityUri =
      Uri.parse('https://api.marketfiyati.org.tr/api/v2/searchByIdentity');

  static const List<Map<String, double>> _hubCoordinates = <Map<String, double>>[
    {'latitude': 41.0082, 'longitude': 28.9784}, // İstanbul
    {'latitude': 39.9208, 'longitude': 32.8541}, // Ankara
  ];

  static List<String> _cachedDepots = const <String>[];
  static DateTime? _depotsCachedAt;
  static const Duration _depotCacheTtl = Duration(minutes: 30);
  static const int _maxDepotIds = 60;

  static const Map<String, String> _headers = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile Safari/537.36',
    'Accept': 'application/json',
    'Content-Type': 'application/json',
  };

  @override
  String get strategyId => 'tubitak_market_fiyati';

  @override
  Future<MarketProductDraft?> resolve({
    required String barcode,
    MarketProductDraft? currentDraft,
    required MarketHttpGateway httpGateway,
  }) async {
    try {
      final List<String> depots = await _resolveNearestDepots(httpGateway);
      final Map<String, dynamic> payload = <String, dynamic>{
        'identity': barcode,
        'identityType': 'barcode',
        if (depots.isNotEmpty) 'depots': depots,
      };

      final MarketHttpResponse? response = await httpGateway.postJson(
        _searchByIdentityUri,
        payload: payload,
        headers: _headers,
        timeout: const Duration(seconds: 5),
      );
      if (response == null || !response.isOk) {
        return null;
      }

      return MarketPayloadParser.parseTubitakSearchByIdentity(
        barcode: barcode,
        rawJson: response.body,
      );
    } catch (e) {
      debugPrint('TubitakMarketFiyatiStrategy error ($barcode): $e');
      return null;
    }
  }

  Future<List<String>> _resolveNearestDepots(MarketHttpGateway httpGateway) async {
    final DateTime now = DateTime.now();
    if (_cachedDepots.isNotEmpty &&
        _depotsCachedAt != null &&
        now.difference(_depotsCachedAt!) < _depotCacheTtl) {
      return _cachedDepots;
    }

    final Set<String> collectedDepots = <String>{};
    for (final Map<String, double> hub in _hubCoordinates) {
      final MarketHttpResponse? resp = await httpGateway.postJson(
        _nearestUri,
        payload: <String, dynamic>{
          'latitude': hub['latitude'],
          'longitude': hub['longitude'],
          'distance': 10,
        },
        headers: _headers,
        timeout: const Duration(milliseconds: 4200),
      );
      if (resp != null && resp.isOk) {
        final List<String> parsed = MarketPayloadParser.parseTubitakDepots(resp.body);
        for (final String id in parsed) {
          if (collectedDepots.length >= _maxDepotIds) break;
          collectedDepots.add(id);
        }
      }
      if (collectedDepots.length >= 24) {
        break;
      }
    }

    if (collectedDepots.isNotEmpty) {
      _cachedDepots = List<String>.unmodifiable(collectedDepots);
      _depotsCachedAt = now;
    }
    return collectedDepots.toList();
  }
}

/// Strategy 2: Migros REST (`/rest/search/screens/products` + `/rest/products/screens/{id}`, `X-PWA: true`)
/// for TGK Ingredients, Allergens, Legal Producer & 100g Nutritional Values enrichment.
class MigrosTgkStrategy implements MarketResolverStrategy {
  static const Map<String, String> _pwaHeaders = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile Safari/537.36',
    'Accept': 'application/json',
    'Accept-Language': 'tr-TR,tr;q=0.9',
    'X-PWA': 'true',
    'X-FORWARDED-REST': 'true',
  };

  @override
  String get strategyId => 'migros_tgk_rest';

  @override
  Future<MarketProductDraft?> resolve({
    required String barcode,
    MarketProductDraft? currentDraft,
    required MarketHttpGateway httpGateway,
  }) async {
    if (currentDraft != null && currentDraft.isFullyEnriched) {
      return null;
    }

    try {
      final List<String> searchQueries = <String>[
        barcode,
        if (currentDraft != null && currentDraft.hasIdentity)
          MarketPayloadParser.buildCleanSearchQuery(
            productName: currentDraft.productName!,
            brand: currentDraft.brand,
          ),
      ];

      Map<String, dynamic>? matchedCandidate;
      for (final String query in searchQueries) {
        if (query.trim().isEmpty) continue;
        final Uri searchUri = Uri.https(
          'www.migros.com.tr',
          '/rest/search/screens/products',
          <String, String>{'q': query},
        );
        final MarketHttpResponse? searchResp = await httpGateway.getText(
          searchUri,
          headers: _pwaHeaders,
          timeout: const Duration(seconds: 5),
        );
        if (searchResp == null || !searchResp.isOk) continue;

        matchedCandidate = MarketPayloadParser.selectBestMigrosCandidate(
          rawSearchJson: searchResp.body,
          barcode: barcode,
          expectedName: currentDraft?.productName,
          expectedBrand: currentDraft?.brand,
          searchedByBarcode: query == barcode,
        );
        if (matchedCandidate != null) break;
      }

      final String? productId = matchedCandidate?['id']?.toString();
      if (productId == null || productId.isEmpty) return null;

      final Uri detailUri =
          Uri.parse('https://www.migros.com.tr/rest/products/screens/$productId');
      final MarketHttpResponse? detailResp = await httpGateway.getText(
        detailUri,
        headers: _pwaHeaders,
        timeout: const Duration(seconds: 5),
      );
      if (detailResp == null || !detailResp.isOk) return null;

      return MarketPayloadParser.parseMigrosScreenDetail(
        barcode: barcode,
        rawDetailJson: detailResp.body,
      );
    } catch (e) {
      debugPrint('MigrosTgkStrategy error ($barcode): $e');
      return null;
    }
  }
}

/// Strategy 3: Cepte ŞOK TGK (`www.sokmarket.com.tr`) for TGK Ingredients & Producer enrichment.
class CepteSokTgkStrategy implements MarketResolverStrategy {
  static const Map<String, String> _sokHeaders = <String, String>{
    'User-Agent':
        'Mozilla/5.0 (Linux; Android 14) AppleWebKit/537.36 Chrome/124.0.0.0 Mobile Safari/537.36',
    'Accept': 'text/html,application/json;q=0.9,*/*;q=0.8',
    'Accept-Language': 'tr-TR,tr;q=0.9',
  };

  @override
  String get strategyId => 'cepte_sok_tgk';

  @override
  Future<MarketProductDraft?> resolve({
    required String barcode,
    MarketProductDraft? currentDraft,
    required MarketHttpGateway httpGateway,
  }) async {
    if (currentDraft != null && currentDraft.isFullyEnriched) {
      return null;
    }

    try {
      final List<String> queries = <String>[
        if (currentDraft != null && currentDraft.hasIdentity)
          MarketPayloadParser.buildCleanSearchQuery(
            productName: currentDraft.productName!,
            brand: currentDraft.brand,
          )
        else
          barcode,
      ];

      for (final String query in queries) {
        if (query.trim().isEmpty) continue;
        final Uri searchUri = Uri.https(
          'www.sokmarket.com.tr',
          '/arama',
          <String, String>{'q': query},
        );
        final MarketHttpResponse? searchResp = await httpGateway.getText(
          searchUri,
          headers: _sokHeaders,
          timeout: const Duration(seconds: 5),
        );
        if (searchResp == null || !searchResp.isOk) continue;

        final String? bestPath = MarketPayloadParser.selectBestCepteSokPath(
          html: searchResp.body,
          expectedName: currentDraft?.productName,
          expectedBrand: currentDraft?.brand,
          searchedByBarcode: query == barcode,
        );
        if (bestPath == null) continue;

        final Uri detailUri = Uri.parse('https://www.sokmarket.com.tr$bestPath');
        final MarketHttpResponse? detailResp = await httpGateway.getText(
          detailUri,
          headers: _sokHeaders,
          timeout: const Duration(seconds: 5),
        );
        if (detailResp == null || !detailResp.isOk) continue;

        final MarketProductDraft? parsed = MarketPayloadParser.parseCepteSokDetailHtml(
          barcode: barcode,
          html: detailResp.body,
          fallbackTitle: currentDraft?.productName,
          fallbackBrand: currentDraft?.brand,
        );
        if (parsed != null) return parsed;
      }
    } catch (e) {
      debugPrint('CepteSokTgkStrategy error ($barcode): $e');
    }
    return null;
  }
}

/// Strategy 4: OpenFoodFacts fallback / TGK enrichment via [OpenFoodFactsService.fetchProductByBarcode].
class OpenFoodFactsFallbackStrategy implements MarketResolverStrategy {
  static final RegExp _summaryIngredientsRegex = RegExp(
    r'[İiIı]çindekiler\s*:\s*(.+)$',
    dotAll: true,
  );

  @override
  String get strategyId => 'open_food_facts';

  @override
  Future<MarketProductDraft?> resolve({
    required String barcode,
    MarketProductDraft? currentDraft,
    required MarketHttpGateway httpGateway,
  }) async {
    if (currentDraft != null && currentDraft.isFullyEnriched) {
      return null;
    }

    try {
      final ProductAnalysisResponse? offResponse = await OpenFoodFactsService
          .fetchProductByBarcode(barcode)
          .timeout(const Duration(seconds: 7));
      if (offResponse == null) return null;

      String extractedIngredients = offResponse.ingredientsText.trim();
      if (extractedIngredients.isEmpty) {
        final RegExpMatch? match =
            _summaryIngredientsRegex.firstMatch(offResponse.aiSummary);
        if (match != null) {
          extractedIngredients = (match.group(1) ?? '').trim();
        }
      }

      return MarketProductDraft(
        barcode: barcode,
        productName: offResponse.productName,
        brand: offResponse.brand,
        ingredientsText: extractedIngredients,
        nutriments: offResponse.nutriments,
        allergens: offResponse.allergens,
        netQuantity: offResponse.netQuantity,
        legalProducer: offResponse.legalProducer,
        resolverOrigins: const <String>['Open Food Facts'],
        resolvedFromTurkishMarket: false,
      );
    } on TimeoutException catch (e) {
      debugPrint('OpenFoodFactsFallbackStrategy timeout ($barcode): $e');
      return null;
    } catch (e) {
      debugPrint('OpenFoodFactsFallbackStrategy error ($barcode): $e');
      return null;
    }
  }
}
