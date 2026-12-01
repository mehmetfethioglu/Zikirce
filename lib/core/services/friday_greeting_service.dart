import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Cuma günleri ilk uygulama girişinde gösterilecek Hayırlı Cumalar karşılama penceresi durumu.
abstract final class FridayGreetingService {
  static const String prefKeyLastShownDate = 'FridayGreetingLastShownDate_v1';
  static String? _inFlightClaimDate;

  static bool isFriday(DateTime dt) => dt.weekday == DateTime.friday;

  static String formatDateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  static Future<bool> shouldShowToday({
    DateTime? now,
    SharedPreferences? prefsOverride,
  }) async {
    final dt = now ?? DateTime.now();
    if (!isFriday(dt)) return false;

    final prefs = prefsOverride ?? await SharedPreferences.getInstance();
    if (!(prefs.getBool('IsOnboardingCompleted') ?? false)) return false;

    final todayKey = formatDateKey(dt);
    return _inFlightClaimDate != todayKey &&
        prefs.getString(prefKeyLastShownDate) != todayKey;
  }

  static Future<void> markShownToday({
    DateTime? now,
    SharedPreferences? prefsOverride,
  }) async {
    final dt = now ?? DateTime.now();
    final todayKey = formatDateKey(dt);
    _inFlightClaimDate = todayKey;
    final prefs = prefsOverride ?? await SharedPreferences.getInstance();
    await prefs.setString(prefKeyLastShownDate, todayKey);
  }

  /// Atomik olarak bugünkü Cuma gösterimini rezerve eder; aynı gün ikinci kez true dönmez.
  static Future<bool> tryClaimToday({
    DateTime? now,
    SharedPreferences? prefsOverride,
  }) async {
    final dt = now ?? DateTime.now();
    if (!isFriday(dt)) return false;

    final todayKey = formatDateKey(dt);
    if (_inFlightClaimDate == todayKey) return false;

    final prefs = prefsOverride ?? await SharedPreferences.getInstance();
    if (!(prefs.getBool('IsOnboardingCompleted') ?? false)) return false;
    if (prefs.getString(prefKeyLastShownDate) == todayKey) return false;

    _inFlightClaimDate = todayKey;
    await prefs.setString(prefKeyLastShownDate, todayKey);
    return true;
  }

  @visibleForTesting
  static void resetInMemoryStateForTesting() {
    _inFlightClaimDate = null;
  }
}
