import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../monetization/domain/subscription_service.dart';
import '../../network/domain/edge_worker_sync_service.dart';
import '../../network/domain/open_food_facts_service.dart';
import '../../ocr/domain/cloud_vision_ocr_service.dart';

/// Persistence, product lookup, and OCR helpers for community product contributions.
class CrowdsourceRepository {
  const CrowdsourceRepository._();

  static final RegExp _riskRegex = RegExp(r'\b[Ee][\s\-\.]?\d{3,4}\b');
  static final RegExp _ingredientsHeaderRegex = RegExp(
    r'(i̇çi̇ndeki̇ler|içindekiler|icindekiler|ingredients|bileşenler)\s*[:\-\s]?',
    caseSensitive: false,
  );

  static Future<void> queueEthicsOrAlternativeReport({
    required String reportType,
    required String barcode,
    required String details,
  }) async {
    final Database db = await DatabaseHelper().database;
    await db.insert('crowdsourced_queue', {
      'type': reportType,
      'barcode': barcode,
      'payload_json': jsonEncode({'details': details.trim()}),
      'status': 'PENDING',
    });
  }

  /// Checks whether [barcode] is already stored locally or in Open Food Facts.
  static Future<Map<String, dynamic>?> lookupBarcodeAndCheckExistence(
    String barcode,
  ) async {
    final code = barcode.trim();
    if (code.isEmpty) return null;

    try {
      final Database db = await DatabaseHelper().database;
      final results = await db.query(
        'offline_ai_snapshots',
        where: 'barcode = ?',
        whereArgs: [code],
        limit: 1,
      );

      if (results.isNotEmpty) {
        final row = results.first;
        final summaryJson = row['ai_summary_json'] as String? ?? '';
        String ingredients = '';
        if (summaryJson.isNotEmpty) {
          try {
            final map = jsonDecode(summaryJson);
            ingredients = _extractIngredientsTail(map['summary'] as String? ?? '');
          } catch (e) {
            debugPrint('CrowdsourceRepository snapshot decode note ($code): $e');
          }
        }
        return {
          'exists': true,
          'product_name': row['product_name'] as String? ?? '',
          'brand': row['brand'] as String? ?? '',
          'ingredients': ingredients,
          'source': 'Yerel Veritabanı',
        };
      }

      final res = await OpenFoodFactsService.fetchProductByBarcode(code);
      if (res != null) {
        return {
          'exists': true,
          'product_name': res.productName,
          'brand': res.brand,
          'ingredients': _extractIngredientsTail(res.aiSummary),
          'source': 'Bulut API Veritabanı',
        };
      }
    } catch (e) {
      debugPrint('CrowdsourceRepository.lookupBarcode error ($code): $e');
    }
    return {'exists': false};
  }

  static String _extractIngredientsTail(String summary) {
    if (!summary.contains('İçindekiler:')) return '';
    final parts = summary.split('İçindekiler:');
    return parts.length > 1 ? parts[1].trim() : '';
  }

  static Future<ContributionRewardResult> submitProductContribution({
    required String barcode,
    required String name,
    required String brand,
    required String ingText,
    required bool hasBarcodePhoto,
    required bool hasPackagingPhoto,
    required bool hasIngredientsPhoto,
  }) async {
    final Database db = await DatabaseHelper().database;
    await db.execute('''
      CREATE TABLE IF NOT EXISTS crowdsourced_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        barcode TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        status TEXT DEFAULT 'PENDING'
      )
    ''');

    final finalBarcode =
        barcode.isNotEmpty ? barcode : 'CROWD_${DateTime.now().millisecondsSinceEpoch}';
    final scoreMeta = _scoreSubmittedProduct(name: name, ingText: ingText);

    await db.insert('crowdsourced_queue', {
      'type': 'NEW_PRODUCT_SUBMISSION',
      'barcode': finalBarcode,
      'payload_json': jsonEncode({
        'product_name': name,
        'brand': brand,
        'ingredients_text': ingText,
        'has_barcode_photo': hasBarcodePhoto,
        'has_packaging_photo': hasPackagingPhoto,
        'has_ingredients_photo': hasIngredientsPhoto,
        'submitted_at': DateTime.now().toIso8601String(),
      }),
      'status': 'PENDING',
    });

    await _cacheSnapshotLocally(
      db,
      barcode: finalBarcode,
      name: name,
      brand: brand,
      ingText: ingText,
      calculatedScore: scoreMeta.score,
      novaGrp: scoreMeta.nova,
      novaText: scoreMeta.verdict,
      hasRisks: scoreMeta.hasRisks,
    );

    try {
      final cloudSuccess = await EdgeWorkerSyncService.submitProductToCloud(
        barcode: finalBarcode,
        name: name,
        brand: brand,
        ingredientsText: ingText,
      );
      if (cloudSuccess) {
        await db.update(
          'crowdsourced_queue',
          {'status': 'SYNCED'},
          where: 'barcode = ?',
          whereArgs: [finalBarcode],
        );
      }
    } catch (e) {
      debugPrint('CrowdsourceRepository cloud upload error: $e');
    }

    return SubscriptionService.instance.rewardContribution();
  }

  static ({int score, int nova, String verdict, bool hasRisks}) _scoreSubmittedProduct({
    required String name,
    required String ingText,
  }) {
    final lowerIng = ingText.toLowerCase();
    final lowerName = name.toLowerCase();
    final hasRisks = lowerIng.contains('glikoz') ||
        lowerIng.contains('fruktoz') ||
        lowerIng.contains('palm') ||
        lowerIng.contains('margarin') ||
        lowerIng.contains('tatlandırıcı') ||
        lowerIng.contains('çin tuzu') ||
        lowerIng.contains('msg') ||
        lowerIng.contains('nitrit') ||
        lowerIng.contains('aspartam') ||
        lowerIng.contains('benzoat') ||
        _riskRegex.hasMatch(ingText);

    final isPureNatural = (lowerName.contains('zeytinyağ') ||
            lowerName.contains('makarna') ||
            lowerName.contains('yulaf') ||
            lowerName.contains('mercimek') ||
            lowerName.contains('nohut') ||
            lowerName.contains('fasulye') ||
            lowerName.contains('un') ||
            lowerName.contains('pirinç') ||
            lowerName.contains('su') ||
            lowerName.contains('süt') ||
            lowerName.contains('yoğurt') ||
            lowerName.contains('bulgur')) &&
        !hasRisks;

    final score = hasRisks ? 45 : (isPureNatural ? 95 : 85);
    final nova = hasRisks ? 4 : (isPureNatural ? 1 : 2);
    final verdict = nova == 4
        ? 'Ultra İşlenmiş Gıda (NOVA 4)'
        : (nova == 1 ? 'İşlenmemiş / Organik (NOVA 1)' : 'İşlenmiş Mutfak Malzemesi (NOVA 2)');
    return (score: score, nova: nova, verdict: verdict, hasRisks: hasRisks);
  }

  static Future<void> _cacheSnapshotLocally(
    Database db, {
    required String barcode,
    required String name,
    required String brand,
    required String ingText,
    required int calculatedScore,
    required int novaGrp,
    required String novaText,
    required bool hasRisks,
  }) async {
    try {
      await db.insert(
        'offline_ai_snapshots',
        {
          'barcode': barcode,
          'product_name': name,
          'brand': brand,
          'ai_summary_json': jsonEncode({
            'organic_score': calculatedScore,
            'nova_group': novaGrp,
            'verdict': novaText,
            'summary':
                '$brand üreticisine ait $name. Katkıda bulun bölümü ile topluluk tarafından eklendi.${ingText.isNotEmpty ? " İçindekiler: $ingText" : ""}',
            'warnings': hasRisks ? ['İşlenmiş İçerik / Katkı Maddesi'] : [],
            'alternatives': [],
          }),
          'synced_at': DateTime.now().millisecondsSinceEpoch,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    } catch (e) {
      debugPrint('CrowdsourceRepository snapshot cache error: $e');
    }
  }

  /// Extracts product label text via Cloud Vision OCR with ML Kit on-device fallback.
  static Future<({String rawText, CloudProductLabelResult? cloudResult, bool usedCloudPackaging})>
      extractLabelText({
    required Uint8List imageBytes,
    required String filePath,
    required String mode,
  }) async {
    CloudProductLabelResult? cloudResult;
    try {
      cloudResult = await CloudVisionOcrService.instance.analyzeProductLabelBytes(
        imageBytes,
        mode: mode,
      );
    } catch (e) {
      debugPrint('CrowdsourceRepository cloud OCR fallback note: $e');
    }

    String rawText = '';
    bool usedCloudPackaging = false;
    if (cloudResult != null) {
      if (mode == 'PACKAGING' && cloudResult.hasPackagingData) {
        usedCloudPackaging = true;
        final productWithQty = [
          cloudResult.productName,
          if (cloudResult.netQuantity.isNotEmpty) cloudResult.netQuantity,
        ].where((s) => s.isNotEmpty).join(' ').trim();
        rawText = [
          if (cloudResult.brand.isNotEmpty) cloudResult.brand,
          if (productWithQty.isNotEmpty) productWithQty,
        ].join('\n').trim();
      } else if (mode == 'INGREDIENTS' && cloudResult.ingredientsText.isNotEmpty) {
        rawText = cloudResult.ingredientsText;
      }
    }

    if (rawText.isEmpty) {
      final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
      try {
        final recognized = await recognizer.processImage(InputImage.fromFilePath(filePath));
        rawText = recognized.text.trim();
      } finally {
        await recognizer.close();
      }
    }

    if (rawText.isNotEmpty && mode == 'INGREDIENTS' && cloudResult == null) {
      final match = _ingredientsHeaderRegex.firstMatch(rawText);
      if (match != null) {
        rawText = rawText.substring(match.start).trim();
      }
    }

    return (rawText: rawText, cloudResult: cloudResult, usedCloudPackaging: usedCloudPackaging);
  }
}
