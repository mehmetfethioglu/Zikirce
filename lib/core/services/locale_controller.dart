import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists and broadcasts the user's explicit TR/EN/DE language override.
/// When [value] is null, MaterialApp falls back to the device locale.
class LocaleController extends ValueNotifier<Locale?> {
  LocaleController._() : super(null);

  static final LocaleController instance = LocaleController._();

  static const String _prefsKey = 'kilerce_app_locale_v1';
  static const List<String> supportedLanguageCodes = ['tr', 'en', 'de'];

  /// Returns `''` when following system locale, otherwise `'tr' | 'en' | 'de'`.
  String get currentCode => value?.languageCode ?? '';

  /// Loads the previously saved language override from SharedPreferences.
  Future<void> loadSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_prefsKey)?.trim().toLowerCase() ?? '';
    if (supportedLanguageCodes.contains(saved)) {
      value = Locale(saved);
    } else {
      value = null;
    }
  }

  /// Sets the active app locale (`'tr'`, `'en'`, `'de'`, or `''` for system).
  Future<void> setLanguageCode(String code) async {
    final normalized = code.trim().toLowerCase();
    final prefs = await SharedPreferences.getInstance();
    if (!supportedLanguageCodes.contains(normalized)) {
      value = null;
      await prefs.remove(_prefsKey);
      return;
    }
    value = Locale(normalized);
    await prefs.setString(_prefsKey, normalized);
  }

  @visibleForTesting
  void resetForTesting() {
    value = null;
  }
}
