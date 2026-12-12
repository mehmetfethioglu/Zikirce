import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:sqflite/sqflite.dart';
import '../../../core/database/database_helper.dart';
import 'family_profile_engine.dart';

/// Data operations and shared labels for [FamilyProfilesScreen].
class FamilyProfilesRepository {
  const FamilyProfilesRepository._();

  static const Map<String, String> fallbackRestrictionLabels = {
    'SYNTHETIC_COLORS': 'Sentetik Renklendiriciler (Azo Boyaları)',
    'HIGH_SUGAR': 'Yüksek Şeker & Glikoz Şurubu',
    'PALM_OIL': 'Palmiye (Palm) Yağı',
    'GLUTEN': 'Gluten İçeren Tahıllar',
    'LACTOSE': 'Laktoz / Süt Ürünleri',
    'HALAL': 'Helal Hassasiyeti (Jelatin/E120)',
    'HIGH_SODIUM': 'Yüksek Sodyum / Tuz',
    'VEGAN': 'Vejetaryen / Vegan İhlali',
  };

  static String presetDisplayName(String presetId) {
    switch (presetId) {
      case 'diabetes':
        return '🩺 Diyabet & Az Şeker';
      case 'clean_eating':
        return '🌿 Temiz & Katkısız';
      case 'heart_health':
        return '🫀 Kalp & Tansiyon';
      case 'child_safe':
        return '👶 Çocuk Güvenli';
      case 'custom':
      default:
        return '⚙️ Özel Hassasiyet';
    }
  }

  /// Removes duplicate profile names and returns all stored profiles.
  static Future<List<FamilyProfile>> loadProfilesDeduplicated() async {
    final Database db = await DatabaseHelper().database;
    try {
      await db.rawDelete(
        'DELETE FROM family_profiles WHERE id NOT IN '
        '(SELECT MIN(id) FROM family_profiles GROUP BY profile_name)',
      );
    } catch (e) {
      debugPrint('FamilyProfilesRepository.loadProfilesDeduplicated note: $e');
    }
    final List<Map<String, dynamic>> maps = await db.query('family_profiles');
    return maps.map(FamilyProfile.fromMap).toList();
  }

  static Future<void> setActiveProfile(int id) async {
    final Database db = await DatabaseHelper().database;
    await db.update('family_profiles', {'is_active': 0});
    await db.update(
      'family_profiles',
      {'is_active': 1},
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  static Future<void> deleteProfile(int id) async {
    final Database db = await DatabaseHelper().database;
    await db.delete('family_profiles', where: 'id = ?', whereArgs: [id]);
  }

  static Future<void> createProfile({
    required String profileName,
    required List<String> restrictions,
  }) async {
    final Database db = await DatabaseHelper().database;
    await db.insert(
      'family_profiles',
      {
        'profile_name': profileName.trim(),
        'is_active': 0,
        'restrictions_json': jsonEncode(restrictions),
      },
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }
}
