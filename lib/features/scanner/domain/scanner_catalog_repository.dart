import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import '../../network/domain/offline_fallback_manager.dart';

class ShowcaseProduct {
  final String barcode;
  final String name;
  final String brand;
  final int score;
  final String category;
  final int novaGroup;
  final String boycottStatus;
  final String description;
  final List<String> badges;

  const ShowcaseProduct({
    required this.barcode,
    required this.name,
    required this.brand,
    required this.score,
    required this.category,
    required this.novaGroup,
    required this.boycottStatus,
    required this.description,
    required this.badges,
  });
}

class CatalogProductSummary {
  final String barcode;
  final String productName;
  final String brand;
  final int organicScore;
  final String verdict;

  const CatalogProductSummary({
    required this.barcode,
    required this.productName,
    required this.brand,
    required this.organicScore,
    required this.verdict,
  });
}

/// Repository providing cached scanner stats, showcase products, and searchable catalog rows.
class ScannerCatalogRepository {
  const ScannerCatalogRepository._();

  static Future<Map<String, int>> loadDatabaseStats() async {
    return DatabaseHelper().getDatabaseStats();
  }

  static Future<List<ShowcaseProduct>> loadShowcaseProducts({int limit = 120}) async {
    final Database db = await DatabaseHelper().database;
    final boycottRows = await db.query('boycott_brands');
    final results = await db.query(
      'offline_ai_snapshots',
      columns: ['barcode', 'product_name', 'brand', 'ai_summary_json'],
      limit: limit,
    );

    final list = <ShowcaseProduct>[];
    for (final row in results) {
      final summary = jsonDecode(row['ai_summary_json'] as String);
      final String name = row['product_name'] as String? ?? 'Ürün';
      final String brand = row['brand'] as String? ?? '';
      final int score = summary['organic_score'] as int? ?? 50;
      final int nova = summary['nova_group'] as int? ?? 3;
      final boycott = OfflineFallbackManager.evaluateBoycottStatus(
        productName: name,
        brandName: brand,
        boycottBrands: boycottRows,
      );
      final String boycottStatus = boycott['status_flag'] ?? 'CLEAR';
      if (boycottStatus == 'FLAGGED' || boycottStatus == 'CAUTION') {
        continue;
      }

      list.add(
        ShowcaseProduct(
          barcode: row['barcode'] as String,
          name: name,
          brand: brand.isNotEmpty ? brand : 'Genel Marka',
          score: score,
          category: _categoryForScore(score),
          novaGroup: nova,
          boycottStatus: boycottStatus,
          description: summary['summary'] as String? ??
              summary['verdict'] as String? ??
              'İçerik ve besin profili analiz edilmiş ürün.',
          badges: [_novaLabel(nova), 'Boykotsuz'],
        ),
      );
    }

    list.sort((a, b) => b.score.compareTo(a.score));
    return list;
  }

  static Future<List<CatalogProductSummary>> loadCatalogProducts({int limit = 300}) async {
    try {
      final Database db = await DatabaseHelper().database;
      final boycottRows = await db.query('boycott_brands');
      final results = await db.query(
        'offline_ai_snapshots',
        columns: ['barcode', 'product_name', 'brand', 'ai_summary_json'],
        limit: limit,
      );

      final list = <CatalogProductSummary>[];
      for (final row in results) {
        final summary = jsonDecode(row['ai_summary_json'] as String);
        final String name = row['product_name'] as String? ?? 'Ürün';
        final String brand = row['brand'] as String? ?? '';
        final boycott = OfflineFallbackManager.evaluateBoycottStatus(
          productName: name,
          brandName: brand,
          boycottBrands: boycottRows,
        );
        final String boycottStatus = boycott['status_flag'] ?? 'CLEAR';
        if (boycottStatus == 'FLAGGED' || boycottStatus == 'CAUTION') {
          continue;
        }
        list.add(
          CatalogProductSummary(
            barcode: row['barcode'] as String,
            productName: name,
            brand: brand,
            organicScore: (summary['organic_score'] as num?)?.toInt() ?? 50,
            verdict: summary['verdict'] as String? ?? 'Analiz Edilmiş Ürün',
          ),
        );
      }

      list.sort((a, b) => b.organicScore.compareTo(a.organicScore));
      return list;
    } catch (e) {
      debugPrint('ScannerCatalogRepository.loadCatalogProducts error: $e');
      return const [];
    }
  }

  static String _categoryForScore(int score) {
    if (score >= 80) return 'Mükemmel';
    if (score >= 60) return 'İyi';
    if (score < 40) return 'Zararlı';
    return 'Orta';
  }

  static String _novaLabel(int nova) {
    if (nova == 1) return 'NOVA 1 Doğal';
    if (nova == 2) return 'NOVA 2 Temel';
    if (nova == 4) return 'NOVA 4 Ultra-İşlenmiş';
    return 'NOVA $nova';
  }
}
