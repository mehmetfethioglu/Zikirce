import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:path/path.dart';
import 'package:sqflite/sqflite.dart';

import 'database_migrations.dart';
import 'database_schema.dart';
import 'database_seeder.dart';

/// Singleton SQLite facade exposing database initialization and verified catalog queries.
class DatabaseHelper {
  static final DatabaseHelper _instance = DatabaseHelper._internal();
  factory DatabaseHelper() => _instance;
  DatabaseHelper._internal();

  static Database? _database;

  Future<Database> get database async {
    if (_database != null) return _database!;
    _database = await _initDatabase();
    return _database!;
  }

  Future<Database> _initDatabase() async {
    final dbPath = await getDatabasesPath();
    final path = join(dbPath, 'organicscore.db');

    return await openDatabase(
      path,
      version: 16,
      onCreate: DatabaseSchema.onCreate,
      onUpgrade: DatabaseMigrations.onUpgrade,
    );
  }

  /// Normalizes an E-number asset/JSON entry into the SQLite `e_numbers` schema.
  static Map<String, Object?> mapENumberRow(Map<String, dynamic> item) =>
      DatabaseSeeder.mapENumberRow(item);

  /// Validates GS1 EAN-8 / EAN-13 Modulo-10 check digit and rejects in-store PLU (20-29) & synthetic 8690772000 prefixes.
  static bool isValidGs1Barcode(String barcode) => DatabaseSeeder.isValidGs1Barcode(barcode);

  /// Inserts or updates an individual verified product snapshot in local SQLite.
  Future<void> saveSnapshot({
    required String barcode,
    required String productName,
    required String brand,
    required Map<String, dynamic> aiSummaryJson,
  }) async {
    final String cleanBarcode = barcode.trim();
    if (!isValidGs1Barcode(cleanBarcode)) {
      debugPrint('Skipped saving snapshot with invalid GS1 barcode: $cleanBarcode');
      return;
    }
    final db = await database;
    await db.insert('offline_ai_snapshots', {
      'barcode': cleanBarcode,
      'product_name': productName,
      'brand': brand,
      'ai_summary_json': jsonEncode(aiSummaryJson),
      'synced_at': DateTime.now().millisecondsSinceEpoch,
    }, conflictAlgorithm: ConflictAlgorithm.replace);
  }

  /// Returns total count of verified offline product snapshots.
  Future<int> getVerifiedProductsCount() async {
    final db = await database;
    return _countTable(db, 'offline_ai_snapshots');
  }

  /// Forces a re-sync of offline snapshots from the bundled asset.
  Future<int> syncSnapshotsFromAsset() async {
    final db = await database;
    try {
      await DatabaseSeeder.purgeInvalidSnapshots(db);
      return await DatabaseSeeder.syncSnapshotsWithDb(db);
    } catch (e) {
      debugPrint('Sync snapshots from asset error: $e');
      return 0;
    }
  }

  /// Searches verified offline product snapshots by barcode, product name, brand, or market chain.
  Future<List<Map<String, dynamic>>> searchVerifiedProducts(
    String query, {
    String? marketChain,
    int limit = 30,
  }) async {
    final db = await database;
    final String trimmed = query.trim();
    final String? trimmedMarket = marketChain?.trim();
    final int safeLimit = limit.clamp(1, 200);

    final List<String> conditions = [];
    final List<Object?> args = [];

    if (trimmed.isNotEmpty) {
      final String likePattern = '%$trimmed%';
      conditions.add('(barcode LIKE ? OR product_name LIKE ? OR brand LIKE ?)');
      args.addAll([likePattern, likePattern, likePattern]);
    }

    if (trimmedMarket != null && trimmedMarket.isNotEmpty) {
      conditions.add('ai_summary_json LIKE ?');
      args.add('%$trimmedMarket%');
    }

    return await db.query(
      'offline_ai_snapshots',
      where: conditions.isEmpty ? null : conditions.join(' AND '),
      whereArgs: args.isEmpty ? null : args,
      orderBy: 'synced_at DESC, product_name ASC',
      limit: safeLimit,
    );
  }

  /// Returns all E-numbers and additives sorted by code from SQLite.
  Future<List<Map<String, dynamic>>> getAllENumbers() async {
    final db = await database;
    return await db.query('e_numbers', orderBy: 'code ASC');
  }

  /// Returns real live row counts across the local food safety tables.
  Future<Map<String, int>> getDatabaseStats() async {
    final db = await database;
    return {
      'products': await _countTable(db, 'offline_ai_snapshots'),
      'e_numbers': await _countTable(db, 'e_numbers'),
      'taklit_tagsis': await _countTable(db, 'taklit_tagsis'),
      'boycott_brands': await _countTable(db, 'boycott_brands'),
      'product_history': await _countTable(db, 'product_history'),
    };
  }

  Future<void> clearProductHistory() async {
    final db = await database;
    await db.delete('product_history');
  }

  Future<List<Map<String, dynamic>>> getScanHistory({int limit = 50}) async {
    final db = await database;
    return await db.query(
      'product_history',
      orderBy: 'scanned_at DESC',
      limit: limit,
    );
  }

  Future<int> _countTable(Database db, String table) async {
    final res = await db.rawQuery('SELECT COUNT(*) FROM $table');
    return Sqflite.firstIntValue(res) ?? 0;
  }
}
