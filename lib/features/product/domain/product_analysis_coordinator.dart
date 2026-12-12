import 'dart:convert';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../family_profiles/domain/family_profile_engine.dart';
import '../../monetization/domain/subscription_service.dart';
import '../../network/domain/edge_worker_sync_service.dart';
import '../../network/domain/offline_fallback_manager.dart';
import '../../network/domain/turkish_market_resolver_service.dart';
import '../../ocr/domain/ingredient_parser.dart';
import '../../scoring/domain/organic_score_calculator.dart';
import '../../taklit_tagsis/domain/taklit_tagsis_service.dart';
import 'alternative_recommendation_engine.dart';

/// Immutable snapshot of all evaluated safety, nutrition, and score data for a scanned product.
class ProductAnalysisData {
  final String? barcode;
  final String? ingredientsOcrText;
  final String productName;
  final String brand;
  final OrganicScoreResult? scoreResult;
  final PersonalMatchResult? personalMatch;
  final IngredientParseResult? ocrResult;
  final List<ProfileViolation> profileViolations;
  final Map<String, String> boycottInfo;
  final ProductAnalysisResponse? snapshotResponse;
  final FamilyProfile? activeProfile;
  final TaklitTagsisItem? tagsisMatch;

  const ProductAnalysisData({
    this.barcode,
    this.ingredientsOcrText,
    this.productName = 'Analiz Edilen Ürün',
    this.brand = 'Genel Ürün',
    this.scoreResult,
    this.personalMatch,
    this.ocrResult,
    this.profileViolations = const [],
    this.boycottInfo = const {'status_flag': 'CLEAR', 'reason': 'Temiz'},
    this.snapshotResponse,
    this.activeProfile,
    this.tagsisMatch,
  });

  bool get isIncomplete {
    if (ingredientsOcrText != null) return false;
    if (scoreResult != null && scoreResult!.isDataIncomplete) return true;
    if (snapshotResponse == null) return true;
    if (snapshotResponse!.isDataIncomplete ||
        snapshotResponse!.organicScore < 0) {
      return true;
    }
    final summary = snapshotResponse!.aiSummary.toLowerCase();
    if (productName.contains('Barkodlu Ürün') ||
        brand.contains('Bilinmeyen Marka') ||
        brand.contains('Doğrulanmamış')) {
      return true;
    }
    return !summary.contains('içindekiler:');
  }

  bool get hasMarketMetadata {
    final snap = snapshotResponse;
    if (snap == null) return false;
    return snap.nutriments.isNotEmpty ||
        snap.ingredientsText.trim().isNotEmpty ||
        snap.marketChains.isNotEmpty ||
        snap.allergens.isNotEmpty ||
        (snap.netQuantity?.trim().isNotEmpty ?? false) ||
        (snap.legalProducer?.trim().isNotEmpty ?? false) ||
        (snap.referencePriceTry != null && snap.referencePriceTry! > 0);
  }
}

/// Coordinates barcode lookup, OCR parsing, score calculation, family profile checks,
/// and voluntary enrichment persistence outside UI widgets.
class ProductAnalysisCoordinator {
  const ProductAnalysisCoordinator._();

  static double? lookupNutriment(
    Map<String, double> map,
    List<String> keys,
  ) {
    for (final String key in keys) {
      final double? val = map[key];
      if (val != null && val.isFinite && val >= 0) {
        return val;
      }
    }
    return null;
  }

  /// Runs the full product analysis pipeline for [barcode] and/or [ingredientsOcrText].
  static Future<ProductAnalysisData> analyzeProduct({
    String? barcode,
    String? ingredientsOcrText,
  }) async {
    final FamilyProfile? activeProfile =
        await FamilyProfileEngine.getActiveProfile();
    final bool online = await OfflineFallbackManager.isOnline();

    String productName = 'Analiz Edilen Ürün';
    String brand = 'Genel Ürün';
    OrganicScoreResult? scoreResult;
    IngredientParseResult? ocrResult;
    List<ProfileViolation> profileViolations = const [];
    Map<String, String> boycottInfo = const {
      'status_flag': 'CLEAR',
      'reason': 'Temiz',
    };
    ProductAnalysisResponse? snapshotResponse;
    TaklitTagsisItem? tagsisMatch;

    if (barcode != null) {
      final barcodeRes = await _analyzeBarcode(
        barcode: barcode,
        online: online,
        activeProfile: activeProfile,
      );
      productName = barcodeRes.productName;
      brand = barcodeRes.brand;
      scoreResult = barcodeRes.scoreResult;
      ocrResult = barcodeRes.ocrResult;
      profileViolations = barcodeRes.profileViolations;
      boycottInfo = barcodeRes.boycottInfo;
      snapshotResponse = barcodeRes.snapshotResponse;
      tagsisMatch = barcodeRes.tagsisMatch;
    }

    if (ingredientsOcrText != null) {
      final ocrRes = await _analyzeOcrText(
        ingredientsOcrText: ingredientsOcrText,
        snapshotResponse: snapshotResponse,
        activeProfile: activeProfile,
      );
      productName = 'İçindekiler OCR Analizi';
      ocrResult = ocrRes.ocrResult;
      scoreResult = ocrRes.scoreResult;
      profileViolations = ocrRes.profileViolations;
    }

    final PersonalMatchResult? personalMatch = _buildPersonalMatch(
      scoreResult: scoreResult,
      activeProfile: activeProfile,
      ocrResult: ocrResult,
      ingredientsOcrText: ingredientsOcrText,
      snapshotResponse: snapshotResponse,
    );

    return ProductAnalysisData(
      barcode: barcode,
      ingredientsOcrText: ingredientsOcrText,
      productName: productName,
      brand: brand,
      scoreResult: scoreResult,
      personalMatch: personalMatch,
      ocrResult: ocrResult,
      profileViolations: profileViolations,
      boycottInfo: boycottInfo,
      snapshotResponse: snapshotResponse,
      activeProfile: activeProfile,
      tagsisMatch: tagsisMatch,
    );
  }

  static Future<({
    String productName,
    String brand,
    OrganicScoreResult? scoreResult,
    IngredientParseResult? ocrResult,
    List<ProfileViolation> profileViolations,
    Map<String, String> boycottInfo,
    ProductAnalysisResponse? snapshotResponse,
    TaklitTagsisItem? tagsisMatch,
  })> _analyzeBarcode({
    required String barcode,
    required bool online,
    required FamilyProfile? activeProfile,
  }) async {
    ProductAnalysisResponse? snapshot =
        await OfflineFallbackManager.getLocalSnapshot(
      barcode,
      isOnlineMode: online,
    );
    if (snapshot == null && online) {
      snapshot = await TurkishMarketResolverService.resolveByBarcode(barcode);
    }

    String productName = 'Ürün (Barkod: $barcode)';
    String brand = 'Doğrulanmamış Marka';
    IngredientParseResult? ocrResult;
    List<ProfileViolation> profileViolations = const [];
    OrganicScoreResult scoreResult = OrganicScoreResult.incomplete(
      reason:
          'Bu barkodun içindekiler ve besin bilgisi veritabanında henüz doğrulanmamıştır.',
    );

    if (snapshot != null) {
      productName = snapshot.productName;
      brand = snapshot.brand;
      final String resolvedIngredients = snapshot.ingredientsText.isNotEmpty
          ? snapshot.ingredientsText
          : snapshot.aiSummary;
      ocrResult = await IngredientParser.parseIngredients(resolvedIngredients);
      final List<String> risks =
          ocrResult.additives.map((a) => a.riskLevel).toList();
      final nutrition = _extractNutriments(snapshot.nutriments);

      scoreResult = _computeBarcodeScore(
        snapshot: snapshot,
        risks: risks,
        nutrition: nutrition,
      );

      if (activeProfile != null && !snapshot.isDataIncomplete) {
        profileViolations = FamilyProfileEngine.evaluateViolations(
          activeProfile: activeProfile,
          ingredientsText: resolvedIngredients,
          detectedRiskLevels: risks,
          sugarPer100g: nutrition.sugar ?? 0.0,
          sodiumPer100g: nutrition.sodium ?? 0.0,
        );
      }
    }

    final boycottInfo = await OfflineFallbackManager.getBoycottStatus(
      productName: productName,
      brandName: brand,
    );
    final tagsisMatch = await TaklitTagsisService.checkTaklitTagsisStatus(
      productName: productName,
      brandName: brand,
    );

    return (
      productName: productName,
      brand: brand,
      scoreResult: scoreResult,
      ocrResult: ocrResult,
      profileViolations: profileViolations,
      boycottInfo: boycottInfo,
      snapshotResponse: snapshot,
      tagsisMatch: tagsisMatch,
    );
  }

  static ({
    double? sugar,
    double? satFat,
    double? sodium,
    double? fiber,
    double? protein,
  }) _extractNutriments(Map<String, double> nutriments) {
    final double? salt = lookupNutriment(
      nutriments,
      const <String>['salt_g', 'salt_100g'],
    );
    return (
      sugar: lookupNutriment(
        nutriments,
        const <String>['sugars_g', 'sugars_100g', 'sugar_g'],
      ),
      satFat: lookupNutriment(
        nutriments,
        const <String>[
          'saturated_fat_g',
          'saturated-fat_100g',
          'saturated_fat_100g',
        ],
      ),
      sodium: lookupNutriment(
            nutriments,
            const <String>['sodium_g', 'sodium_100g'],
          ) ??
          (salt != null ? salt / 2.5 : null),
      fiber: lookupNutriment(
        nutriments,
        const <String>['fiber_g', 'fiber_100g'],
      ),
      protein: lookupNutriment(
        nutriments,
        const <String>['protein_g', 'proteins_100g', 'protein_100g'],
      ),
    );
  }

  static OrganicScoreResult _computeBarcodeScore({
    required ProductAnalysisResponse snapshot,
    required List<String> risks,
    required ({
      double? sugar,
      double? satFat,
      double? sodium,
      double? fiber,
      double? protein,
    }) nutrition,
  }) {
    if (snapshot.isDataIncomplete ||
        (snapshot.organicScore < 0 && snapshot.nutriments.isEmpty)) {
      return OrganicScoreResult.incomplete(reason: snapshot.novaVerdict);
    }
    if (snapshot.nutriments.isNotEmpty) {
      return OrganicScoreCalculator.calculate(
        riskLevels: risks,
        sugarGramsPer100g: nutrition.sugar ?? 0.0,
        satFatGramsPer100g: nutrition.satFat ?? 0.0,
        sodiumGramsPer100g: nutrition.sodium ?? 0.0,
        fiberGramsPer100g: nutrition.fiber ?? 0.0,
        proteinGramsPer100g: nutrition.protein ?? 0.0,
        novaGroup: snapshot.novaGroup > 0
            ? snapshot.novaGroup
            : (risks.contains('TOXIC') || risks.contains('HIGH') ? 4 : 3),
      );
    }
    return OrganicScoreCalculator.fromDirectScore(
      snapshot.organicScore,
      snapshot.novaGroup,
      verdict: snapshot.novaVerdict,
    );
  }

  static Future<({
    IngredientParseResult ocrResult,
    OrganicScoreResult scoreResult,
    List<ProfileViolation> profileViolations,
  })> _analyzeOcrText({
    required String ingredientsOcrText,
    required ProductAnalysisResponse? snapshotResponse,
    required FamilyProfile? activeProfile,
  }) async {
    final ocrResult =
        await IngredientParser.parseIngredients(ingredientsOcrText);
    final List<String> risks =
        ocrResult.additives.map((a) => a.riskLevel).toList();
    final nutrition = _extractNutriments(
      snapshotResponse?.nutriments ?? const <String, double>{},
    );
    final double ocrSugar = nutrition.sugar ??
        (ingredientsOcrText.toLowerCase().contains('glikoz') ? 22.0 : 5.0);
    final double ocrSatFat = nutrition.satFat ?? 6.0;
    final double ocrSodium = nutrition.sodium ?? 0.5;
    final double ocrFiber = nutrition.fiber ?? 1.0;
    final double ocrProtein = nutrition.protein ?? 2.0;

    final scoreResult = OrganicScoreCalculator.calculate(
      riskLevels: risks,
      sugarGramsPer100g: ocrSugar,
      satFatGramsPer100g: ocrSatFat,
      sodiumGramsPer100g: ocrSodium,
      fiberGramsPer100g: ocrFiber,
      proteinGramsPer100g: ocrProtein,
      novaGroup: risks.contains('TOXIC') || risks.contains('HIGH') ? 4 : 3,
    );

    final List<ProfileViolation> violations = activeProfile == null
        ? const []
        : FamilyProfileEngine.evaluateViolations(
            activeProfile: activeProfile,
            ingredientsText: ingredientsOcrText,
            detectedRiskLevels: risks,
            sugarPer100g: ocrSugar,
            sodiumPer100g: ocrSodium,
          );

    return (
      ocrResult: ocrResult,
      scoreResult: scoreResult,
      profileViolations: violations,
    );
  }

  static PersonalMatchResult? _buildPersonalMatch({
    required OrganicScoreResult? scoreResult,
    required FamilyProfile? activeProfile,
    required IngredientParseResult? ocrResult,
    required String? ingredientsOcrText,
    required ProductAnalysisResponse? snapshotResponse,
  }) {
    if (scoreResult == null || activeProfile == null) return null;
    final List<String> risks =
        ocrResult?.additives.map((a) => a.riskLevel).toList() ?? const [];
    final String rawText = ingredientsOcrText ??
        (snapshotResponse != null
            ? (snapshotResponse.ingredientsText.isNotEmpty
                ? snapshotResponse.ingredientsText
                : snapshotResponse.aiSummary)
            : '');
    return OrganicScoreCalculator.evaluatePersonalMatch(
      scoreResult: scoreResult,
      sensitivity: activeProfile.sensitivity,
      profileName: activeProfile.profileName,
      rawIngredients: rawText,
      riskLevels: risks,
      activeProfileRestrictions: activeProfile.restrictions,
    );
  }

  /// Scores OCR-captured label text, stores local/cloud snapshots, and grants contribution reward.
  static Future<({ProductAnalysisData data, String rewardMessage})>
      scoreAndPersistQuickSnap({
    required String? barcode,
    required String rawText,
    required ProductAnalysisData currentData,
  }) async {
    final ocrResult = await IngredientParser.parseIngredients(rawText);
    final List<String> risks =
        ocrResult.additives.map((a) => a.riskLevel).toList();
    final lowerText = rawText.toLowerCase();
    final bool hasGlucose =
        lowerText.contains('glikoz') || lowerText.contains('fruktoz');
    final bool hasPalm =
        lowerText.contains('palm') || lowerText.contains('margarin');

    final scoreResult = OrganicScoreCalculator.calculate(
      riskLevels: risks,
      sugarGramsPer100g: hasGlucose ? 24.0 : 6.0,
      satFatGramsPer100g: hasPalm ? 12.0 : 3.0,
      sodiumGramsPer100g: 0.3,
      fiberGramsPer100g: 2.0,
      proteinGramsPer100g: 3.0,
      novaGroup: risks.contains('TOXIC') ||
              risks.contains('HIGH') ||
              hasGlucose ||
              hasPalm
          ? 4
          : (risks.isNotEmpty ? 3 : 2),
    );

    if (barcode != null) {
      await _persistQuickSnapToDb(
        barcode: barcode,
        productName: currentData.productName,
        brand: currentData.brand,
        rawText: rawText,
        risks: risks,
        scoreResult: scoreResult,
      );
    }

    final reward = await SubscriptionService.instance.rewardContribution();
    final updated = ProductAnalysisData(
      barcode: currentData.barcode,
      ingredientsOcrText: currentData.ingredientsOcrText,
      productName: currentData.productName,
      brand: currentData.brand,
      scoreResult: scoreResult,
      personalMatch: currentData.personalMatch,
      ocrResult: ocrResult,
      profileViolations: currentData.profileViolations,
      boycottInfo: currentData.boycottInfo,
      snapshotResponse: currentData.snapshotResponse,
      activeProfile: currentData.activeProfile,
      tagsisMatch: currentData.tagsisMatch,
    );
    return (data: updated, rewardMessage: reward.message);
  }

  static Future<void> _persistQuickSnapToDb({
    required String barcode,
    required String productName,
    required String brand,
    required String rawText,
    required List<String> risks,
    required OrganicScoreResult scoreResult,
  }) async {
    final db = await DatabaseHelper().database;
    final int now = DateTime.now().millisecondsSinceEpoch;
    final Map<String, dynamic> snapshotPayload = {
      'organic_score': scoreResult.overallScore,
      'nova_group': risks.contains('TOXIC') || risks.contains('HIGH') ? 4 : 3,
      'verdict': scoreResult.novaVerdict,
      'summary':
          '$brand üreticisine ait $productName. Gönüllü OCR etiketi ile analiz edildi. İçindekiler: $rawText',
      'warnings':
          risks.contains('TOXIC') ? ['Zararlı Katkı Maddesi İçerir'] : [],
      'alternatives': [],
    };
    await db.insert('offline_ai_snapshots', {
      'barcode': barcode,
      'product_name': productName,
      'brand': brand,
      'ai_summary_json': jsonEncode(snapshotPayload),
      'synced_at': now,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
    await db.insert('crowdsourced_queue', {
      'type': 'ALTERNATIVE_SUGGESTION',
      'barcode': barcode,
      'payload_json': jsonEncode({
        'product_name': productName,
        'brand': brand,
        'ingredients_text': rawText,
        'organic_score': scoreResult.overallScore,
        'submitted_at': now,
      }),
      'status': 'PENDING',
    });
    EdgeWorkerSyncService.syncPendingQueue();
  }

  /// Computes category-aware healthier product alternatives for [data].
  static RecommendationResult getCategoryRecommendations(
    ProductAnalysisData data,
  ) {
    return AlternativeRecommendationEngine.getRecommendations(
      currentBarcode: data.barcode ?? '',
      currentProductName: data.productName,
      currentBrand: data.brand,
      currentScore: data.scoreResult?.overallScore ?? 50,
      currentBoycottStatus: data.boycottInfo['status_flag'] ?? 'CLEAR',
      rawIngredients: data.ingredientsOcrText ??
          (data.snapshotResponse != null
              ? (data.snapshotResponse!.ingredientsText.isNotEmpty
                  ? data.snapshotResponse!.ingredientsText
                  : data.snapshotResponse!.aiSummary)
              : null),
    );
  }
}
