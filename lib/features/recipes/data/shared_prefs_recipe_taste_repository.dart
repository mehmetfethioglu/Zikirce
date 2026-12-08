import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/recipe_taste_profile.dart';
import '../domain/recipe_taste_repository.dart';

/// SharedPreferences-backed implementation of [RecipeTasteRepository].
class SharedPrefsRecipeTasteRepository implements RecipeTasteRepository {
  static const String storageKey = 'kilerce_recipe_taste_profile_v1';
  static const Duration _prefsTimeout = Duration(milliseconds: 250);

  @override
  Future<RecipeTasteProfile> loadProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(_prefsTimeout);
      final String? raw = prefs.getString(storageKey);
      if (raw == null || raw.trim().isEmpty) {
        return RecipeTasteProfile.empty;
      }
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) {
        return RecipeTasteProfile.empty;
      }
      return RecipeTasteProfile.fromJsonMap(decoded);
    } catch (e) {
      debugPrint('SharedPrefsRecipeTasteRepository.loadProfile fallback: $e');
      return RecipeTasteProfile.empty;
    }
  }

  @override
  Future<void> saveProfile(RecipeTasteProfile profile) async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(_prefsTimeout);
      await prefs.setString(storageKey, jsonEncode(profile.toJsonMap()));
    } catch (e) {
      debugPrint('SharedPrefsRecipeTasteRepository.saveProfile fallback: $e');
    }
  }

  @override
  Future<void> clearProfile() async {
    try {
      final prefs = await SharedPreferences.getInstance().timeout(_prefsTimeout);
      await prefs.remove(storageKey);
    } catch (e) {
      debugPrint('SharedPrefsRecipeTasteRepository.clearProfile fallback: $e');
    }
  }
}

/// LSP-compliant in-memory implementation of [RecipeTasteRepository] for tests.
class InMemoryRecipeTasteRepository implements RecipeTasteRepository {
  RecipeTasteProfile _profile;

  InMemoryRecipeTasteRepository({
    RecipeTasteProfile initialProfile = RecipeTasteProfile.empty,
  }) : _profile = initialProfile;

  @override
  Future<RecipeTasteProfile> loadProfile() async => _profile;

  @override
  Future<void> saveProfile(RecipeTasteProfile profile) async {
    _profile = profile;
  }

  @override
  Future<void> clearProfile() async {
    _profile = RecipeTasteProfile.empty;
  }
}
