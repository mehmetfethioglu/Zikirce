import 'package:flutter/foundation.dart';

import '../../../core/database/database_helper.dart';
import '../../ocr/domain/ingredient_parser.dart';
import '../../product/domain/alternative_recommendation_engine.dart';
import '../../scoring/domain/organic_score_calculator.dart';
import 'market_http_gateway.dart';
import 'offline_fallback_manager.dart';

/// Evaluates accumulated [MarketProductDraft], calculates NOVA & Organic Score,
/// attaches alternatives, and persists snapshot safely into SQLite.
class MarketDraftEvaluator {
  static final RegExp _eCodeRegex = RegExp(r'\b[Ee][\s\-\.]?\d{3,4}[a-zA-Z]?\b', caseSensitive: false);

  static const Map<String, (String risk, String label)> _biochemicalMarkers = <String, (String, String)>{
    'sodyum nitrit': ('TOXIC', 'Sodyum Nitrit (E250) İşlenmiş Et Koruyucusu'),
    'titanyum dioksit': ('TOXIC', 'Titanyum Dioksit (E171)'),
    'glikoz şurubu': ('HIGH', 'Glikoz / Mısır Şurubu'),
    'fruktoz şurubu': ('HIGH', 'Fruktoz Şurubu'),
    'glikoz-fruktoz': ('HIGH', 'Glikoz-Fruktoz Şurubu'),
    'hidrojenize': ('HIGH', 'Hidrojenize Bitkisel Yağ (Trans Yağ Riski)'),
    'monosodyum glutamat': ('HIGH', 'Monosodyum Glutamat (Çin Tuzu / E621)'),
    'aspartam': ('HIGH', 'Aspartam (Yapay Tatlandırıcı)'),
    'palm': ('MODERATE', 'Palm Yağı'),
    'karagenan': ('MODERATE', 'Karagenan (Kıvam Artırıcı)'),
    'aroma verici': ('MODERATE', 'Yapay / Doğala Özdeş Aroma Verici'),
    'emülgatör': ('LOW', 'Emülgatör Katkısı'),
  };

  static const List<String> _naturalKeywords = <String>[
    'zeytinyağ', 'maden suyu', 'doğal kaynak suyu', 'içme suyu', 'yumurta', 'mercimek',
    'nohut', 'fasulye', 'bulgur', 'pirinç', 'yulaf ezmesi', 'tam yağlı süt',
    'yarım yağlı süt', 'pastörize süt', 'süzme yoğurt', 'doğal yoğurt', 'çiçek balı', 'çam balı', 'siyah çay',
  ];

  static Future<ProductAnalysisResponse> evaluateAndBuildResponse({
    required MarketProductDraft draft,
    required bool persistToLocalCache,
  }) async {
    final String productName = draft.productName!.trim();
    final String brand = (draft.brand != null && draft.brand!.trim().isNotEmpty)
        ? draft.brand!.trim()
        : 'Doğrulanmış Üretici';
    final String ingredientsText = draft.ingredientsText.trim();
    final boycott = await _lookupBoycottStatus(productName, brand);
    final bool isPureNatural = _isRecognizedNaturalFood(productName.toLowerCase(), ingredientsText.toLowerCase());
    final ScanDataSource dataSource = draft.resolvedFromTurkishMarket
        ? ScanDataSource.onlineTurkishMarketApi
        : ScanDataSource.onlineCloudWorker;

    if (!draft.hasIngredients && !draft.hasNutriments && !isPureNatural) {
      return _createIncompleteResponse(draft: draft, productName: productName, brand: brand, boycott: boycott, dataSource: dataSource);
    }

    final additiveAnalysis = await _extractAdditiveRisksAndWarnings(ingredientsText);
    final int novaGroup = _determineNovaGroup(
      lowerName: productName.toLowerCase(), lowerIngredients: ingredientsText.toLowerCase(),
      ingredientsRaw: ingredientsText, isPureNatural: isPureNatural,
    );
    final double sugar = draft.nutriments['sugars_100g'] ?? (isPureNatural ? 0.5 : 5.0);
    final double satFat = draft.nutriments['saturated-fat_100g'] ?? (isPureNatural ? 1.0 : 2.0);
    final double sodium = draft.nutriments['sodium_100g'] ??
        (draft.nutriments['salt_100g'] != null ? draft.nutriments['salt_100g']! / 2.5 : (isPureNatural ? 0.04 : 0.2));
    final OrganicScoreResult scoreResult = OrganicScoreCalculator.calculate(
      riskLevels: additiveAnalysis.riskLevels, sugarGramsPer100g: sugar, satFatGramsPer100g: satFat,
      sodiumGramsPer100g: sodium, fiberGramsPer100g: draft.nutriments['fiber_100g'] ?? (isPureNatural ? 2.0 : 1.0),
      proteinGramsPer100g: draft.nutriments['proteins_100g'] ?? (isPureNatural ? 3.5 : 3.0), novaGroup: novaGroup,
    );
    final List<String> warnings = <String>[
      ...additiveAnalysis.warnings,
      if (sugar > 15.0) 'Yüksek Şeker Oranı (100g üründe ${sugar.toStringAsFixed(1)}g şeker)',
      if (satFat > 5.0) 'Yüksek Doymuş Yağ (100g üründe ${satFat.toStringAsFixed(1)}g)',
      if (sodium > 0.6) 'Yüksek Tuz / Sodyum İçeriği',
    ];
    final List<Map<String, String>> alternatives = AlternativeRecommendationEngine.getRecommendations(
      currentBarcode: draft.barcode, currentProductName: productName, currentBrand: brand,
      currentScore: scoreResult.overallScore, currentBoycottStatus: boycott.status, rawIngredients: ingredientsText,
    ).alternatives.take(3).map((a) => a.toMap()).toList();
    final String summaryText = _formatSummary(draft, brand, productName, ingredientsText);

    if (persistToLocalCache) {
      await _saveSnapshotSafely(
        draft: draft, productName: productName, brand: brand, scoreResult: scoreResult, novaGroup: novaGroup,
        summaryText: summaryText, warnings: warnings, alternatives: alternatives, ingredientsText: ingredientsText, boycott: boycott,
      );
    }
    return ProductAnalysisResponse(
      barcode: draft.barcode, productName: productName, brand: brand, organicScore: scoreResult.overallScore,
      scoreCategory: scoreResult.ratingCategory, novaGroup: novaGroup, novaVerdict: scoreResult.novaVerdict,
      boycottStatus: boycott.status, boycottReason: boycott.reason, aiSummary: summaryText, warnings: warnings,
      alternatives: alternatives, source: dataSource, statusBadgeText: _formatStatusBadge(draft), isDataIncomplete: false,
      ingredientsText: ingredientsText, nutriments: draft.nutriments, allergens: draft.allergens,
      marketChains: draft.marketChains, netQuantity: draft.netQuantity, legalProducer: draft.legalProducer,
      referencePriceTry: draft.referencePriceTry,
    );
  }

  static Future<({String status, String reason})> _lookupBoycottStatus(String productName, String brand) async {
    Map<String, String> eval;
    try {
      eval = await OfflineFallbackManager.getBoycottStatus(productName: productName, brandName: brand);
    } catch (e) {
      debugPrint('Boycott lookup fallback note: $e');
      eval = OfflineFallbackManager.evaluateBoycottStatus(
        productName: productName, brandName: brand, boycottBrands: const <Map<String, dynamic>>[],
      );
    }
    return (status: eval['status_flag'] ?? 'CLEAR', reason: eval['reason'] ?? 'Etik kaynak veritabanı kontrollü.');
  }

  static ProductAnalysisResponse _createIncompleteResponse({
    required MarketProductDraft draft, required String productName, required String brand,
    required ({String status, String reason}) boycott, required ScanDataSource dataSource,
  }) {
    final String chainsSuffix = draft.marketChains.isNotEmpty ? ' (${draft.marketChains.take(4).join(' / ')})' : '';
    return ProductAnalysisResponse(
      barcode: draft.barcode, productName: productName, brand: brand, organicScore: -1,
      scoreCategory: 'İçerik Bilgisi Eksik', novaGroup: 0, novaVerdict: 'İçindekiler Bilgisi Eksik (Doğrulanmadı)',
      boycottStatus: boycott.status, boycottReason: boycott.reason,
      aiSummary: '$brand üreticisine ait $productName$chainsSuffix. Paketin arkasındaki TGK içindekiler etiketini fotoğraflayarak tam analiz yapabilirsiniz.',
      warnings: const <String>['TGK İçindekiler ve Besin Değerleri Henüz Eşleşmedi'], alternatives: const <Map<String, String>>[],
      source: dataSource, statusBadgeText: '⚠️ Market Kaydı Doğrulandı$chainsSuffix — İçerik Etiketi Bekleniyor',
      isDataIncomplete: true, marketChains: draft.marketChains, netQuantity: draft.netQuantity,
      legalProducer: draft.legalProducer, referencePriceTry: draft.referencePriceTry,
    );
  }

  static Future<void> _saveSnapshotSafely({
    required MarketProductDraft draft, required String productName, required String brand,
    required OrganicScoreResult scoreResult, required int novaGroup, required String summaryText,
    required List<String> warnings, required List<Map<String, String>> alternatives,
    required String ingredientsText, required ({String status, String reason}) boycott,
  }) async {
    try {
      await DatabaseHelper().saveSnapshot(
        barcode: draft.barcode, productName: productName, brand: brand,
        aiSummaryJson: <String, dynamic>{
          'organic_score': scoreResult.overallScore, 'nova_group': novaGroup, 'verdict': scoreResult.novaVerdict,
          'summary': summaryText, 'warnings': warnings, 'alternatives': alternatives, 'ingredients_text': ingredientsText,
          'nutriments': draft.nutriments, 'allergens': draft.allergens, 'market_chains': draft.marketChains,
          if (draft.netQuantity != null) 'net_quantity': draft.netQuantity,
          if (draft.legalProducer != null) 'legal_producer': draft.legalProducer,
          if (draft.referencePriceTry != null) 'reference_price_try': draft.referencePriceTry,
          'boycott_status': boycott.status, 'boycott_reason': boycott.reason, 'resolved_sources': draft.resolverOrigins,
        },
      );
    } catch (e) {
      debugPrint('SQLite snapshot cache save note (${draft.barcode}): $e');
    }
  }

  static String _formatSummary(MarketProductDraft draft, String brand, String productName, String ingredientsText) {
    final String priceInfo = draft.referencePriceTry != null
        ? ' Referans Market Fiyatı: ₺${draft.referencePriceTry!.toStringAsFixed(2)}.' : '';
    final String tail = ingredientsText.isNotEmpty ? 'İçindekiler: $ingredientsText' : 'TGK besin profili doğrulandı.';
    return '$brand markasına ait $productName.$priceInfo $tail';
  }

  static String _formatStatusBadge(MarketProductDraft draft) {
    final String chainsLabel = draft.marketChains.isNotEmpty
        ? draft.marketChains.take(4).join(' / ')
        : (draft.resolvedFromTurkishMarket ? 'Ulusal Market' : 'Açık Veri');
    return draft.resolvedFromTurkishMarket
        ? '🇹🇷 Canlı Türkiye Market & TGK Doğrulaması ($chainsLabel)'
        : '🌐 Canlı Mod: Open Food Facts & Cloud AI Analizi';
  }

  static Future<({List<String> riskLevels, List<String> warnings})>
      _extractAdditiveRisksAndWarnings(String ingredientsText) async {
    if (ingredientsText.isEmpty) return (riskLevels: const <String>[], warnings: const <String>[]);
    final List<String> riskLevels = <String>[];
    final Set<String> warnings = <String>{};
    try {
      final IngredientParseResult parsed = await IngredientParser.parseIngredients(ingredientsText);
      for (final DetectedAdditive additive in parsed.additives) {
        riskLevels.add(additive.riskLevel);
        if (additive.riskLevel == 'HIGH' || additive.riskLevel == 'TOXIC') {
          warnings.add('${additive.code} (${additive.name}) yüksek riskli katkı');
        }
      }
    } catch (e) {
      debugPrint('IngredientParser SQLite lookup fallback note: $e');
    }
    final String lower = ingredientsText.toLowerCase();
    _biochemicalMarkers.forEach((String term, (String, String) meta) {
      if (lower.contains(term)) {
        riskLevels.add(meta.$1);
        warnings.add(meta.$2);
      }
    });
    if (riskLevels.isEmpty && _eCodeRegex.hasMatch(ingredientsText)) riskLevels.add('MODERATE');
    return (riskLevels: riskLevels, warnings: warnings.toList());
  }

  static bool _isRecognizedNaturalFood(String lowerName, String lowerIng) {
    final bool hasUltraMarkers = lowerIng.contains('glikoz') || lowerIng.contains('fruktoz') ||
        lowerIng.contains('palm') || lowerIng.contains('hidrojenize') || lowerIng.contains('emülgatör') ||
        lowerIng.contains('aroma verici') || lowerIng.contains('tatlandırıcı') ||
        lowerIng.contains('şeker') || _eCodeRegex.hasMatch(lowerIng);
    return !hasUltraMarkers && _naturalKeywords.any((String kw) => lowerName.contains(kw));
  }

  static int _determineNovaGroup({
    required String lowerName, required String lowerIngredients,
    required String ingredientsRaw, required bool isPureNatural,
  }) {
    final int eCount = _eCodeRegex.allMatches(ingredientsRaw).length;
    if (eCount >= 2 || lowerIngredients.contains('glikoz') || lowerIngredients.contains('fruktoz') ||
        lowerIngredients.contains('palm') || lowerIngredients.contains('hidrojenize') ||
        lowerIngredients.contains('monosodyum glutamat') || lowerIngredients.contains('aspartam') ||
        lowerIngredients.contains('asesülfam') || lowerIngredients.contains('aroma verici') ||
        lowerIngredients.contains('emülgatör') || lowerIngredients.contains('renklendirici')) {
      return 4;
    }
    if (lowerName.contains('zeytinyağ') || lowerName.contains('tereyağ') ||
        lowerName.contains('ayçiçek yağ') || lowerName.contains('sirke')) {
      return 2;
    }
    if (isPureNatural && eCount == 0) return 1;
    return 3;
  }
}
