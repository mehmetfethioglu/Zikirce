import 'package:sqflite/sqflite.dart';

import 'database_seeder.dart';

/// Defines SQLite DDL table schemas, indexes, and initial database creation.
class DatabaseSchema {
  DatabaseSchema._();

  static Future<void> onCreate(Database db, int version) async {
    await createSafetyTables(db);
    await createScanTables(db);
    await createKilerceTables(db);
    await createMealModuleTables(db);
    await createMealLifecycleTables(db);
    await createIndexes(db);
    await DatabaseSeeder.seedInitialData(db);
    await DatabaseSeeder.seedStarterPantryItems(db);
  }

  static Future<void> createSafetyTables(Database db) async {
    await db.execute('''
      CREATE TABLE e_numbers (
        code TEXT PRIMARY KEY,
        name TEXT NOT NULL,
        risk_level TEXT CHECK(risk_level IN ('LOW', 'MODERATE', 'HIGH', 'TOXIC')),
        health_hazards TEXT NOT NULL,
        category TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE boycott_brands (
        brand_name TEXT PRIMARY KEY,
        parent_company TEXT NOT NULL,
        status_flag TEXT CHECK(status_flag IN ('CLEAR', 'CAUTION', 'FLAGGED')),
        reason TEXT NOT NULL,
        evidence_url TEXT,
        category TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE family_profiles (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        profile_name TEXT NOT NULL UNIQUE,
        is_active INTEGER DEFAULT 0,
        restrictions_json TEXT NOT NULL,
        sensitivity_json TEXT
      )
    ''');

    await db.execute('''
      CREATE TABLE taklit_tagsis (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        company_name TEXT NOT NULL,
        brand_name TEXT NOT NULL,
        product_name TEXT NOT NULL,
        reason TEXT NOT NULL,
        category TEXT,
        announced_at INTEGER
      )
    ''');
  }

  static Future<void> createScanTables(Database db) async {
    await db.execute('''
      CREATE TABLE offline_ai_snapshots (
        barcode TEXT PRIMARY KEY,
        product_name TEXT,
        brand TEXT,
        ai_summary_json TEXT NOT NULL,
        synced_at INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE product_history (
        barcode TEXT PRIMARY KEY,
        product_name TEXT,
        brand TEXT,
        organicscore INTEGER,
        nova_group INTEGER,
        raw_ingredients TEXT,
        scanned_at INTEGER
      )
    ''');

    await db.execute('''
      CREATE TABLE crowdsourced_queue (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        type TEXT NOT NULL,
        barcode TEXT NOT NULL,
        payload_json TEXT NOT NULL,
        status TEXT DEFAULT 'PENDING'
      )
    ''');
  }

  static Future<void> createKilerceTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS pantry_items (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        barcode TEXT,
        name TEXT NOT NULL,
        normalized_tag TEXT NOT NULL,
        brand TEXT,
        category TEXT NOT NULL,
        storage_zone TEXT NOT NULL,
        quantity_level TEXT NOT NULL,
        unit_label TEXT,
        health_score INTEGER DEFAULT 88,
        added_at INTEGER NOT NULL,
        expires_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS shopping_list (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        name TEXT NOT NULL,
        normalized_tag TEXT NOT NULL,
        category TEXT NOT NULL,
        is_checked INTEGER DEFAULT 0,
        source_note TEXT,
        added_at INTEGER NOT NULL
      )
    ''');
  }

  static Future<void> createMealModuleTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS meal_plan_entries (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_date TEXT NOT NULL,
        meal_slot TEXT NOT NULL,
        recipe_id TEXT NOT NULL,
        servings INTEGER NOT NULL DEFAULT 2,
        is_cooked INTEGER NOT NULL DEFAULT 0,
        added_at INTEGER NOT NULL,
        UNIQUE(plan_date, meal_slot, recipe_id)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS recipe_favorites (
        recipe_id TEXT PRIMARY KEY,
        saved_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS recipe_cook_log (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        recipe_id TEXT NOT NULL,
        recipe_title TEXT NOT NULL,
        servings INTEGER NOT NULL DEFAULT 2,
        cooked_at INTEGER NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS custom_recipes (
        id TEXT PRIMARY KEY,
        title TEXT NOT NULL,
        subtitle TEXT NOT NULL,
        emoji TEXT NOT NULL,
        category TEXT NOT NULL,
        prep_minutes INTEGER NOT NULL,
        cook_minutes INTEGER NOT NULL DEFAULT 0,
        servings INTEGER NOT NULL DEFAULT 2,
        calories INTEGER NOT NULL DEFAULT 280,
        protein_grams INTEGER NOT NULL DEFAULT 12,
        payload_json TEXT NOT NULL,
        created_at INTEGER NOT NULL
      )
    ''');
  }

  static Future<void> createMealLifecycleTables(Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS meal_slot_checkins (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        plan_date TEXT NOT NULL,
        meal_slot TEXT NOT NULL,
        resolution_type TEXT NOT NULL,
        note TEXT,
        resolved_at INTEGER NOT NULL,
        UNIQUE(plan_date, meal_slot)
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS recipe_photo_overrides (
        recipe_id TEXT PRIMARY KEY,
        local_path TEXT NOT NULL,
        updated_at INTEGER NOT NULL
      )
    ''');
  }

  static Future<void> createIndexes(Database db) async {
    const statements = [
      'CREATE INDEX IF NOT EXISTS idx_pantry_tag_zone ON pantry_items(normalized_tag, storage_zone)',
      'CREATE INDEX IF NOT EXISTS idx_pantry_expires ON pantry_items(expires_at)',
      'CREATE INDEX IF NOT EXISTS idx_shopping_checked ON shopping_list(is_checked, added_at)',
      'CREATE INDEX IF NOT EXISTS idx_snapshots_name ON offline_ai_snapshots(product_name)',
      'CREATE INDEX IF NOT EXISTS idx_snapshots_brand ON offline_ai_snapshots(brand)',
      'CREATE INDEX IF NOT EXISTS idx_tagsis_brand ON taklit_tagsis(brand_name)',
      'CREATE INDEX IF NOT EXISTS idx_tagsis_announced ON taklit_tagsis(announced_at)',
      'CREATE INDEX IF NOT EXISTS idx_history_scanned ON product_history(scanned_at)',
      'CREATE INDEX IF NOT EXISTS idx_crowd_status_type ON crowdsourced_queue(status, type)',
      'CREATE INDEX IF NOT EXISTS idx_meal_plan_date_slot ON meal_plan_entries(plan_date, meal_slot)',
    ];
    for (final sql in statements) {
      await db.execute(sql);
    }
  }
}
