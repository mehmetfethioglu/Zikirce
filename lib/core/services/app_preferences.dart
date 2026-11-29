import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Centralized, injectable wrapper around [SharedPreferences] that caches
/// the resolved instance instead of scattering `getInstance()` calls across services.
class AppPreferences {
  SharedPreferences? _cached;

  AppPreferences([this._cached]);

  Future<SharedPreferences> get instance async {
    return _cached ??= await SharedPreferences.getInstance();
  }

  Future<int?> getInt(String key) async => (await instance).getInt(key);

  Future<bool> setInt(String key, int value) async =>
      (await instance).setInt(key, value);

  Future<double?> getDouble(String key) async => (await instance).getDouble(key);

  Future<bool> setDouble(String key, double value) async =>
      (await instance).setDouble(key, value);

  Future<bool?> getBool(String key) async => (await instance).getBool(key);

  Future<bool> setBool(String key, bool value) async =>
      (await instance).setBool(key, value);

  Future<String?> getString(String key) async => (await instance).getString(key);

  Future<bool> setString(String key, String value) async =>
      (await instance).setString(key, value);

  Future<bool> remove(String key) async => (await instance).remove(key);
}

final appPreferencesProvider = Provider<AppPreferences>((ref) {
  return AppPreferences();
});
