import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite/sqflite.dart';

import 'database_schema.dart';
import 'database_seeder.dart';

/// Registry-driven SQLite schema & data migrations for versions 1 through 16.
class DatabaseMigrations {
  DatabaseMigrations._();

  static final Map<int, Future<void> Function(Database)> registry = {
    2: _migrateV2,
    3: _migrateV3,
    4: _migrateV4,
    5: _migrateV5,
    6: _migrateV6,
    7: _migrateV7,
    8: _migrateV8,
    9: _migrateV9,
    10: _migrateV10,
    11: _migrateV11,
    12: _migrateV12,
    13: _migrateV13,
    14: _migrateV14,
    15: _migrateV15,
    16: _migrateV16,
  };

  static Future<void> onUpgrade(Database db, int oldVersion, int newVersion) async {
    for (int version = oldVersion + 1; version <= newVersion; version++) {
      final step = registry[version];
      if (step != null) {
        await step(db);
      }
    }
  }

  static Future<void> _runGuarded(String label, Future<void> Function() action) async {
    try {
      await action();
    } catch (e) {
      debugPrint('$label: $e');
    }
  }

  static Future<void> _migrateV2(Database db) => _runGuarded(
        'DB v2 upgrade note',
        () => db.execute('ALTER TABLE offline_ai_snapshots ADD COLUMN brand TEXT'),
      );

  static Future<void> _migrateV3(Database db) => _runGuarded(
        'DB v3 upgrade note',
        () => db.rawDelete(
          'DELETE FROM family_profiles WHERE id NOT IN (SELECT MIN(id) FROM family_profiles GROUP BY profile_name)',
        ),
      );

  static Future<void> _migrateV4(Database db) => _runGuarded('DB v4 upgrade note', () async {
        await db.execute('DROP TABLE IF EXISTS crowdsourced_queue');
        await db.execute('''
          CREATE TABLE crowdsourced_queue (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            barcode TEXT NOT NULL,
            payload_json TEXT NOT NULL,
            status TEXT DEFAULT 'PENDING'
          )
        ''');
      });

  static Future<void> _migrateV5(Database db) => _runGuarded('DB v5 upgrade note', () async {
        await db.delete('taklit_tagsis');
        await _insertTagsisFromAsset(db, ConflictAlgorithm.replace);
      });

  static Future<void> _migrateV6(Database db) => _runGuarded('DB v6 upgrade note', () async {
        final rawJson = await rootBundle.loadString('assets/data/boycott_list.json');
        final List<dynamic> items = jsonDecode(rawJson) as List<dynamic>;
        await db.delete('boycott_brands');
        for (final item in items) {
          await db.insert('boycott_brands', {
            'brand_name': item['brand_name'],
            'parent_company': item['brand_name'],
            'status_flag': item['boycott_status'] ?? 'FLAGGED',
            'reason': item['reason'],
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      });

  static Future<void> _migrateV7(Database db) async {
    await _runGuarded(
      'DB v7 col1 note',
      () => db.execute('ALTER TABLE boycott_brands ADD COLUMN evidence_url TEXT'),
    );
    await _runGuarded(
      'DB v7 col2 note',
      () => db.execute('ALTER TABLE boycott_brands ADD COLUMN category TEXT'),
    );
    await _runGuarded('DB v7 seed note', () async {
      await db.delete('boycott_brands');
      await DatabaseSeeder.seedBoycottBrands(db);
    });
  }

  static Future<void> _migrateV8(Database db) => _runGuarded(
        'DB v8 upgrade note',
        () => db.execute('ALTER TABLE family_profiles ADD COLUMN sensitivity_json TEXT'),
      );

  static Future<void> _migrateV9(Database db) => _runGuarded(
        'DB v9 upgrade note',
        () => _insertTagsisFromAsset(db, ConflictAlgorithm.ignore),
      );

  static Future<void> _migrateV10(Database db) => _runGuarded('DB v10 upgrade note', () async {
        final rawJson = await rootBundle.loadString('assets/data/top_turkiye_ai_snapshots.json');
        final List<dynamic> items = jsonDecode(rawJson) as List<dynamic>;
        final int now = DateTime.now().millisecondsSinceEpoch;
        final batch = db.batch();
        for (final item in items) {
          batch.insert('offline_ai_snapshots', {
            'barcode': item['barcode'],
            'product_name': item['product_name'],
            'brand': item['brand'] ?? '',
            'ai_summary_json': jsonEncode(item['ai_summary_json']),
            'synced_at': now,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await batch.commit(noResult: true);
      });

  static Future<void> _migrateV11(Database db) => _runGuarded('DB v11 upgrade note', () async {
        final rawJson = await rootBundle.loadString('assets/data/e_numbers.json');
        final List<dynamic> items = jsonDecode(rawJson) as List<dynamic>;
        final batch = db.batch();
        for (final item in items) {
          batch.insert('e_numbers', {
            'code': item['code'],
            'name': item['name'],
            'risk_level': item['risk_level'],
            'health_hazards': item['health_impact'],
            'category': item['description'] ?? 'Gıda Katkısı',
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
        await batch.commit(noResult: true);
      });

  static Future<void> _migrateV12(Database db) => _runGuarded('DB v12 Kilerce upgrade note', () async {
        await DatabaseSchema.createKilerceTables(db);
        await DatabaseSeeder.seedStarterPantryItems(db);
      });

  static Future<void> _migrateV13(Database db) =>
      _runGuarded('DB v13 verified snapshots upgrade note', () async {
        await DatabaseSeeder.purgeInvalidSnapshots(db);
        await DatabaseSeeder.syncSnapshotsWithDb(db);
      });

  static Future<void> _migrateV14(Database db) => _runGuarded(
        'DB v14 meal module upgrade note',
        () => DatabaseSchema.createMealModuleTables(db),
      );

  static Future<void> _migrateV15(Database db) => _runGuarded(
        'DB v15 meal lifecycle upgrade note',
        () => DatabaseSchema.createMealLifecycleTables(db),
      );

  static Future<void> _migrateV16(Database db) async {
    await _runGuarded('DB v16 index upgrade note', () => DatabaseSchema.createIndexes(db));
    await DatabaseSeeder.repairEmptySeedTables(db);
  }

  static Future<void> _insertTagsisFromAsset(
    Database db,
    ConflictAlgorithm conflictAlgorithm,
  ) async {
    final rawJson = await rootBundle.loadString('assets/data/taklit_tagsis_list.json');
    final List<dynamic> items = jsonDecode(rawJson) as List<dynamic>;
    final int now = DateTime.now().millisecondsSinceEpoch;
    for (final item in items) {
      await db.insert('taklit_tagsis', {
        'company_name': item['company_name'],
        'brand_name': item['brand_name'],
        'product_name': item['product_name'],
        'reason': item['reason'],
        'category': item['category'] ?? 'Gıda',
        'announced_at': item['announced_at'] ?? now,
      }, conflictAlgorithm: conflictAlgorithm);
    }
  }
}
