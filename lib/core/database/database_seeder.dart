import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:sqflite/sqflite.dart';

const List<Map<String, Object?>> _starterPantryTemplates = [
  {
    'barcode': null,
    'name': 'Yumurta (Organik Köy)',
    'normalized_tag': 'yumurta',
    'brand': 'Doğal Çiftlik',
    'category': 'Et, Tavuk & Yumurta',
    'storage_zone': 'FRIDGE',
    'quantity_level': 'FULL',
    'unit_label': '10 Adet',
    'health_score': 96,
    'expires_days': 14,
  },
  {
    'barcode': null,
    'name': 'Domates',
    'normalized_tag': 'domates',
    'brand': 'Taze Manav',
    'category': 'Sebze & Meyve',
    'storage_zone': 'FRIDGE',
    'quantity_level': 'FULL',
    'unit_label': '1 Kg',
    'health_score': 98,
    'expires_days': 2,
  },
  {
    'barcode': null,
    'name': 'Sivri Biber',
    'normalized_tag': 'biber',
    'brand': 'Taze Manav',
    'category': 'Sebze & Meyve',
    'storage_zone': 'FRIDGE',
    'quantity_level': 'HALF',
    'unit_label': '500 gr',
    'health_score': 97,
    'expires_days': 3,
  },
  {
    'barcode': null,
    'name': 'Kuru Soğan',
    'normalized_tag': 'sogan',
    'brand': 'Yerel Üretim',
    'category': 'Sebze & Meyve',
    'storage_zone': 'PANTRY',
    'quantity_level': 'FULL',
    'unit_label': '2 Kg',
    'health_score': 98,
    'expires_days': 30,
  },
  {
    'barcode': null,
    'name': 'Sızma Zeytinyağı',
    'normalized_tag': 'zeytinyagi',
    'brand': 'Ege Sızma',
    'category': 'Sos, Yağ & Baharat',
    'storage_zone': 'PANTRY',
    'quantity_level': 'FULL',
    'unit_label': '1 Litre',
    'health_score': 99,
    'expires_days': 180,
  },
  {
    'barcode': null,
    'name': 'Kırmızı Mercimek',
    'normalized_tag': 'kirmizi_mercimek',
    'brand': 'Anadolu Bakliyat',
    'category': 'Bakliyat & Tahıl',
    'storage_zone': 'PANTRY',
    'quantity_level': 'FULL',
    'unit_label': '1 Kg',
    'health_score': 95,
    'expires_days': 180,
  },
];

/// Seeds initial reference data, validates GS1 barcodes, and repairs empty tables.
class DatabaseSeeder {
  DatabaseSeeder._();

  /// Normalizes an E-number asset/JSON entry into the SQLite `e_numbers` schema.
  static Map<String, Object?> mapENumberRow(Map<String, dynamic> item) {
    final String rawHazards =
        (item['health_hazards'] ?? item['health_impact'] ?? 'Bilgi yok').toString().trim();
    final String rawCategory =
        (item['category'] ?? item['description'] ?? 'Gıda Katkısı').toString().trim();
    return {
      'code': (item['code'] ?? '').toString().trim(),
      'name': (item['name'] ?? '').toString().trim(),
      'risk_level': (item['risk_level'] ?? 'LOW').toString().trim(),
      'health_hazards': rawHazards.isEmpty ? 'Bilgi yok' : rawHazards,
      'category': rawCategory.isEmpty ? 'Gıda Katkısı' : rawCategory,
    };
  }

  /// Validates GS1 EAN-8 / EAN-13 Modulo-10 check digit and rejects in-store PLU (20-29) & synthetic 8690772000 prefixes.
  static bool isValidGs1Barcode(String barcode) {
    final String cleaned = barcode.trim();
    if (cleaned.length != 8 && cleaned.length != 13) return false;
    for (int i = 0; i < cleaned.length; i++) {
      final int unit = cleaned.codeUnitAt(i);
      if (unit < 0x30 || unit > 0x39) return false;
    }
    if (RegExp(r'^0+$').hasMatch(cleaned) || cleaned.startsWith('8690772000')) {
      return false;
    }
    if (cleaned.length == 13) {
      final int prefix2 = int.parse(cleaned.substring(0, 2));
      if (prefix2 >= 20 && prefix2 <= 29) return false;
    }

    int sum = 0;
    final int dataLen = cleaned.length - 1;
    for (int i = dataLen - 1; i >= 0; i--) {
      final int digit = cleaned.codeUnitAt(i) - 0x30;
      final int posFromRight = (dataLen - 1) - i;
      sum += digit * (posFromRight.isEven ? 3 : 1);
    }
    final int expectedCheck = (10 - (sum % 10)) % 10;
    final int actualCheck = cleaned.codeUnitAt(dataLen) - 0x30;
    return expectedCheck == actualCheck;
  }

  static Future<void> seedInitialData(Database db) async {
    await seedENumbers(db);
    await seedBoycottBrands(db);
    await seedDefaultFamilyProfiles(db);
    try {
      await syncSnapshotsWithDb(db);
    } catch (e) {
      debugPrint('Snapshots seed note: $e');
    }
    await seedTaklitTagsis(db);
  }

  static Future<void> seedStarterPantryItems(Database db) async {
    final existingCount =
        Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM pantry_items')) ?? 0;
    if (existingCount > 0) return;

    final int now = DateTime.now().millisecondsSinceEpoch;
    const int dayMs = 86400000;
    final batch = db.batch();
    for (final template in _starterPantryTemplates) {
      final int expiresDays = template['expires_days'] as int;
      final row = Map<String, Object?>.from(template)..remove('expires_days');
      row['added_at'] = now;
      row['expires_at'] = now + (expiresDays * dayMs);
      batch.insert('pantry_items', row);
    }
    await batch.commit(noResult: true);
  }

  static Future<void> seedENumbers(Database db) async {
    try {
      final rawJson = await rootBundle.loadString('assets/data/e_numbers.json');
      final List<dynamic> items = jsonDecode(rawJson) as List<dynamic>;
      final batch = db.batch();
      for (final raw in items) {
        if (raw is! Map) continue;
        final row = mapENumberRow(Map<String, dynamic>.from(raw));
        if ((row['code'] as String).isEmpty) continue;
        batch.insert('e_numbers', row, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    } catch (e) {
      debugPrint('E-numbers seed note: $e');
    }
  }

  static Future<void> seedBoycottBrands(Database db) async {
    try {
      final rawJson = await rootBundle.loadString('assets/data/boycott_list.json');
      final List<dynamic> items = jsonDecode(rawJson) as List<dynamic>;
      final batch = db.batch();
      for (final raw in items) {
        if (raw is! Map) continue;
        final item = Map<String, dynamic>.from(raw);
        batch.insert('boycott_brands', {
          'brand_name': item['brand_name'],
          'parent_company': item['parent_company'] ?? item['brand_name'],
          'status_flag': item['boycott_status'] ?? 'FLAGGED',
          'reason': item['reason'],
          'evidence_url': item['evidence_url'],
          'category': item['category'],
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    } catch (e) {
      debugPrint('Boycott seed note: $e');
    }
  }

  static Future<void> seedDefaultFamilyProfiles(Database db) async {
    try {
      await db.insert('family_profiles', {
        'profile_name': 'Çocuk Profili (Katkı Maddesiz & Şekersiz)',
        'is_active': 1,
        'restrictions_json': jsonEncode(['SYNTHETIC_COLORS', 'HIGH_SUGAR', 'PALM_OIL']),
      }, conflictAlgorithm: ConflictAlgorithm.replace);

      await db.insert('family_profiles', {
        'profile_name': 'Kendi Profilim (Glutensiz & Helal)',
        'is_active': 0,
        'restrictions_json': jsonEncode(['GLUTEN', 'HALAL']),
      }, conflictAlgorithm: ConflictAlgorithm.replace);
    } catch (e) {
      debugPrint('Family profiles seed note: $e');
    }
  }

  static Future<void> seedTaklitTagsis(Database db) async {
    final int now = DateTime.now().millisecondsSinceEpoch;
    try {
      final rawJson = await rootBundle.loadString('assets/data/taklit_tagsis_list.json');
      final List<dynamic> items = jsonDecode(rawJson) as List<dynamic>;
      final batch = db.batch();
      for (final raw in items) {
        if (raw is! Map) continue;
        final item = Map<String, dynamic>.from(raw);
        batch.insert('taklit_tagsis', {
          'company_name': item['company_name'],
          'brand_name': item['brand_name'],
          'product_name': item['product_name'],
          'reason': item['reason'],
          'category': item['category'] ?? 'Gıda',
          'announced_at': item['announced_at'] ?? now,
        }, conflictAlgorithm: ConflictAlgorithm.replace);
      }
      await batch.commit(noResult: true);
    } catch (e) {
      debugPrint('Tagsis seed note: $e');
    }
  }

  static Future<void> purgeInvalidSnapshots(Database db) async {
    await db.delete('offline_ai_snapshots', where: 'barcode LIKE ?', whereArgs: ['8690772000%']);
    final existing = await db.query('offline_ai_snapshots', columns: ['barcode']);
    if (existing.isEmpty) return;

    final Batch purgeBatch = db.batch();
    int invalidCount = 0;
    for (final row in existing) {
      final String bc = (row['barcode']?.toString() ?? '').trim();
      if (!isValidGs1Barcode(bc)) {
        purgeBatch.delete('offline_ai_snapshots', where: 'barcode = ?', whereArgs: [row['barcode']]);
        invalidCount++;
      }
    }
    if (invalidCount > 0) {
      await purgeBatch.commit(noResult: true);
    }
  }

  static Future<int> syncSnapshotsWithDb(Database db) async {
    final rawJson = await rootBundle.loadString('assets/data/top_turkiye_ai_snapshots.json');
    final List<dynamic> items = jsonDecode(rawJson) as List<dynamic>;
    final int now = DateTime.now().millisecondsSinceEpoch;
    final Batch batch = db.batch();
    int validSynced = 0;

    for (final dynamic rawItem in items) {
      if (rawItem is! Map) continue;
      final String barcode = (rawItem['barcode']?.toString() ?? '').trim();
      if (!isValidGs1Barcode(barcode)) continue;

      final dynamic rawSummary = rawItem['ai_summary_json'];
      final String encodedSummary = rawSummary is String
          ? rawSummary
          : jsonEncode(rawSummary ?? const <String, dynamic>{});

      batch.insert(
        'offline_ai_snapshots',
        {
          'barcode': barcode,
          'product_name': rawItem['product_name']?.toString() ?? '',
          'brand': rawItem['brand']?.toString() ?? '',
          'ai_summary_json': encodedSummary,
          'synced_at': now,
        },
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
      validSynced++;
    }
    await batch.commit(noResult: true);
    return validSynced;
  }

  static Future<void> repairEmptySeedTables(Database db) async {
    if (await _tableCount(db, 'e_numbers') == 0) await seedENumbers(db);
    if (await _tableCount(db, 'boycott_brands') == 0) await seedBoycottBrands(db);
    if (await _tableCount(db, 'family_profiles') == 0) await seedDefaultFamilyProfiles(db);
    if (await _tableCount(db, 'offline_ai_snapshots') == 0) {
      try {
        await syncSnapshotsWithDb(db);
      } catch (e) {
        debugPrint('DB v16 snapshots repair note: $e');
      }
    }
    if (await _tableCount(db, 'taklit_tagsis') == 0) await seedTaklitTagsis(db);
  }

  static Future<int> _tableCount(Database db, String table) async {
    return Sqflite.firstIntValue(await db.rawQuery('SELECT COUNT(*) FROM $table')) ?? 0;
  }
}
