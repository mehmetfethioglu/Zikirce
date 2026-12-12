import 'dart:async';
import 'dart:collection';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

/// Immutable HTTP response wrapper for [MarketHttpGateway].
class MarketHttpResponse {
  final int statusCode;
  final String body;

  const MarketHttpResponse({
    required this.statusCode,
    required this.body,
  });

  bool get isOk => statusCode >= 200 && statusCode < 300;
}

/// Protocol abstraction for network I/O (DIP).
abstract interface class MarketHttpGateway {
  Future<MarketHttpResponse?> getText(
    Uri uri, {
    Map<String, String>? headers,
    Duration timeout,
  });

  Future<MarketHttpResponse?> postJson(
    Uri uri, {
    required Map<String, dynamic> payload,
    Map<String, String>? headers,
    Duration timeout,
  });

  void close();
}

/// Concrete HTTP client gateway with strict timeouts, UTF-8 decoding, and deterministic close.
class HttpMarketGateway implements MarketHttpGateway {
  final http.Client _client;
  bool _isClosed = false;

  HttpMarketGateway({http.Client? client}) : _client = client ?? http.Client();

  @override
  Future<MarketHttpResponse?> getText(
    Uri uri, {
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    if (_isClosed) return null;
    try {
      final http.Response response = await _client.get(uri, headers: headers).timeout(timeout);
      final String decoded = utf8.decode(response.bodyBytes, allowMalformed: true);
      return MarketHttpResponse(statusCode: response.statusCode, body: decoded);
    } on TimeoutException catch (e) {
      debugPrint('MarketHttpGateway GET timeout ($uri): $e');
      return null;
    } catch (e) {
      debugPrint('MarketHttpGateway GET error ($uri): $e');
      return null;
    }
  }

  @override
  Future<MarketHttpResponse?> postJson(
    Uri uri, {
    required Map<String, dynamic> payload,
    Map<String, String>? headers,
    Duration timeout = const Duration(seconds: 6),
  }) async {
    if (_isClosed) return null;
    try {
      final Map<String, String> mergedHeaders = <String, String>{
        'Content-Type': 'application/json',
        'Accept': 'application/json',
        ...?headers,
      };
      final http.Response response = await _client
          .post(uri, headers: mergedHeaders, body: jsonEncode(payload))
          .timeout(timeout);
      final String decoded = utf8.decode(response.bodyBytes, allowMalformed: true);
      return MarketHttpResponse(statusCode: response.statusCode, body: decoded);
    } on TimeoutException catch (e) {
      debugPrint('MarketHttpGateway POST timeout ($uri): $e');
      return null;
    } catch (e) {
      debugPrint('MarketHttpGateway POST error ($uri): $e');
      return null;
    }
  }

  @override
  void close() {
    if (_isClosed) return;
    _isClosed = true;
    try {
      _client.close();
    } catch (e) {
      debugPrint('MarketHttpGateway close note: $e');
    }
  }
}

/// Accumulated Turkish market & TGK product draft across resolver strategies.
class MarketProductDraft {
  final String barcode;
  final String? productName;
  final String? brand;
  final String ingredientsText;
  final Map<String, double> nutriments;
  final List<String> allergens;
  final List<String> marketChains;
  final String? netQuantity;
  final String? legalProducer;
  final double? referencePriceTry;
  final List<String> resolverOrigins;
  final bool resolvedFromTurkishMarket;

  const MarketProductDraft({
    required this.barcode,
    this.productName,
    this.brand,
    this.ingredientsText = '',
    this.nutriments = const <String, double>{},
    this.allergens = const <String>[],
    this.marketChains = const <String>[],
    this.netQuantity,
    this.legalProducer,
    this.referencePriceTry,
    this.resolverOrigins = const <String>[],
    this.resolvedFromTurkishMarket = false,
  });

  bool get hasIdentity => productName != null && productName!.trim().isNotEmpty;

  bool get hasIngredients => ingredientsText.trim().length > 4;

  bool get hasNutriments => nutriments.isNotEmpty;

  bool get isFullyEnriched => hasIdentity && hasIngredients && hasNutriments;

  MarketProductDraft mergeWith(MarketProductDraft incoming) {
    final Set<String> mergedChains = <String>{...marketChains, ...incoming.marketChains};
    final Set<String> mergedAllergens = <String>{...allergens, ...incoming.allergens};
    final Set<String> mergedOrigins = <String>{...resolverOrigins, ...incoming.resolverOrigins};
    final Map<String, double> mergedNutriments = <String, double>{
      ...incoming.nutriments,
      ...nutriments,
    };

    return MarketProductDraft(
      barcode: barcode,
      productName: hasIdentity ? productName : incoming.productName,
      brand: (brand != null && brand!.trim().isNotEmpty) ? brand : incoming.brand,
      ingredientsText: hasIngredients ? ingredientsText : incoming.ingredientsText,
      nutriments: mergedNutriments,
      allergens: mergedAllergens.toList(),
      marketChains: mergedChains.toList(),
      netQuantity: (netQuantity != null && netQuantity!.trim().isNotEmpty)
          ? netQuantity
          : incoming.netQuantity,
      legalProducer: (legalProducer != null && legalProducer!.trim().isNotEmpty)
          ? legalProducer
          : incoming.legalProducer,
      referencePriceTry: referencePriceTry ?? incoming.referencePriceTry,
      resolverOrigins: mergedOrigins.toList(),
      resolvedFromTurkishMarket:
          resolvedFromTurkishMarket || incoming.resolvedFromTurkishMarket,
    );
  }
}

/// Strategy contract for Turkish & global barcode resolution / TGK enrichment (OCP & DIP).
abstract interface class MarketResolverStrategy {
  String get strategyId;

  Future<MarketProductDraft?> resolve({
    required String barcode,
    MarketProductDraft? currentDraft,
    required MarketHttpGateway httpGateway,
  });
}

/// Bounded in-memory LRU cache with per-entry TTL expiration.
class BoundedTtlLruCache<K, V> {
  final int maxEntries;
  final Duration ttl;
  final LinkedHashMap<K, ({V value, DateTime expiresAt})> _store =
      LinkedHashMap<K, ({V value, DateTime expiresAt})>();

  BoundedTtlLruCache({
    required this.maxEntries,
    required this.ttl,
  });

  V? get(K key) {
    final entry = _store.remove(key);
    if (entry == null) return null;
    if (DateTime.now().isAfter(entry.expiresAt)) {
      return null;
    }
    _store[key] = entry;
    return entry.value;
  }

  void put(K key, V value) {
    _store.remove(key);
    while (_store.length >= maxEntries && _store.isNotEmpty) {
      _store.remove(_store.keys.first);
    }
    _store[key] = (value: value, expiresAt: DateTime.now().add(ttl));
  }
}
