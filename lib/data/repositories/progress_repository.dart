import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/player_progress.dart';

abstract interface class ProgressRepository {
  PlayerProgress loadProgress();
  Future<void> saveProgress(PlayerProgress progress);
  ThemeMode loadThemeMode();
  Future<void> saveThemeMode(ThemeMode mode);
}

class SharedPreferencesProgressRepository implements ProgressRepository {
  SharedPreferencesProgressRepository(this._prefs);

  static const _progressKey = 'lugat_progress_v2';
  static const _themeKey = 'lugat_theme_mode_v2';

  final SharedPreferences _prefs;

  @override
  PlayerProgress loadProgress() {
    try {
      final raw = _prefs.getString(_progressKey);
      if (raw == null || raw.isEmpty) return PlayerProgress.initial();
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      return PlayerProgress.fromJson(decoded);
    } on FormatException catch (error) {
      debugPrint('Corrupt progress JSON ignored: $error');
      return PlayerProgress.initial();
    } on TypeError catch (error) {
      debugPrint('Incompatible progress schema ignored: $error');
      return PlayerProgress.initial();
    }
  }

  @override
  Future<void> saveProgress(PlayerProgress progress) async {
    try {
      await _prefs.setString(_progressKey, jsonEncode(progress.toJson()));
      await _prefs.setInt(
        'lugat_local_updated_at_v1',
        DateTime.now().millisecondsSinceEpoch,
      );
    } on Exception catch (error) {
      debugPrint('Failed to save progress: $error');
    }
  }

  @override
  ThemeMode loadThemeMode() {
    try {
      final value = _prefs.getString(_themeKey);
      return switch (value) {
        'light' => ThemeMode.light,
        'dark' => ThemeMode.dark,
        'system' => ThemeMode.system,
        _ => ThemeMode.light,
      };
    } on Exception catch (error) {
      debugPrint('Failed to read theme mode: $error');
      return ThemeMode.light;
    }
  }

  @override
  Future<void> saveThemeMode(ThemeMode mode) async {
    try {
      final serialized = switch (mode) {
        ThemeMode.light => 'light',
        ThemeMode.dark => 'dark',
        ThemeMode.system => 'system',
      };
      await _prefs.setString(_themeKey, serialized);
    } on Exception catch (error) {
      debugPrint('Failed to persist theme mode: $error');
    }
  }
}
