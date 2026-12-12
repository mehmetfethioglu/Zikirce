import 'package:flutter/foundation.dart';

import '../../../core/database/database_helper.dart';
import 'market_draft_evaluator.dart';
import 'market_http_gateway.dart';
import 'market_resolver_strategies.dart';
import 'offline_fallback_manager.dart';

export 'market_http_gateway.dart';
export 'market_payload_parser.dart';
export 'market_resolver_strategies.dart';

/// Orchestrator service resolving Turkish market barcodes via OCP strategy chain,
/// scoring with [OrganicScoreCalculator.calculate], and caching into SQLite.
class TurkishMarketResolverService {
  static final BoundedTtlLruCache<String, ProductAnalysisResponse> _memoryCache =
      BoundedTtlLruCache<String, ProductAnalysisResponse>(
    maxEntries: 128,
    ttl: const Duration(minutes: 20),
  );

  static final List<MarketResolverStrategy> _defaultStrategies =
      List<MarketResolverStrategy>.unmodifiable(<MarketResolverStrategy>[
    TubitakMarketFiyatiStrategy(),
    MigrosTgkStrategy(),
    CepteSokTgkStrategy(),
    OpenFoodFactsFallbackStrategy(),
  ]);

  /// Validates GS1 EAN-8 / EAN-13 Modulo-10 check digit and rejects 13-digit PLU (20-29) & synthetic `8690772000` barcodes.
  static bool isValidGs1Barcode(String barcode) {
    return DatabaseHelper.isValidGs1Barcode(barcode);
  }

  /// Resolves [barcode] sequentially through TÜBİTAK MarketFiyatı -> Migros TGK -> Cepte ŞOK TGK -> OpenFoodFacts,
  /// scores with [OrganicScoreCalculator.calculate], and caches into SQLite via [DatabaseHelper.saveSnapshot].
  static Future<ProductAnalysisResponse?> resolveByBarcode(
    String barcode, {
    bool persistToLocalCache = true,
    List<MarketResolverStrategy>? strategies,
    MarketHttpGateway? httpGateway,
  }) async {
    final String cleanBarcode = barcode.trim();
    if (!isValidGs1Barcode(cleanBarcode)) {
      return null;
    }

    final ProductAnalysisResponse? cached = _memoryCache.get(cleanBarcode);
    if (cached != null) {
      return cached;
    }

    final bool ownsGateway = httpGateway == null;
    final MarketHttpGateway gateway = httpGateway ?? HttpMarketGateway();
    final List<MarketResolverStrategy> activeStrategies =
        strategies ?? _defaultStrategies;

    MarketProductDraft? accumulatedDraft;
    try {
      for (final MarketResolverStrategy strategy in activeStrategies) {
        final MarketProductDraft? partial = await strategy.resolve(
          barcode: cleanBarcode,
          currentDraft: accumulatedDraft,
          httpGateway: gateway,
        );
        if (partial != null) {
          accumulatedDraft = accumulatedDraft == null
              ? partial
              : accumulatedDraft.mergeWith(partial);
        }
        if (accumulatedDraft != null && accumulatedDraft.isFullyEnriched) {
          break;
        }
      }
    } catch (e) {
      debugPrint('TurkishMarketResolverService pipeline error ($cleanBarcode): $e');
    } finally {
      if (ownsGateway) {
        gateway.close();
      }
    }

    if (accumulatedDraft == null || !accumulatedDraft.hasIdentity) {
      return null;
    }

    final ProductAnalysisResponse response =
        await MarketDraftEvaluator.evaluateAndBuildResponse(
      draft: accumulatedDraft,
      persistToLocalCache: persistToLocalCache,
    );

    if (!response.isDataIncomplete) {
      _memoryCache.put(cleanBarcode, response);
    }
    return response;
  }
}
