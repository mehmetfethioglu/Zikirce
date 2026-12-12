import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Persists notification preference toggles shared across core and feature layers.
class KilerceNotificationPrefs {
  const KilerceNotificationPrefs._();

  static const String prefSktEnabled = 'skt_reminders_enabled';

  static Future<bool> isSktEnabled() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getBool(prefSktEnabled) ?? true;
    } catch (e) {
      debugPrint('KilerceNotificationPrefs.isSktEnabled error: $e');
      return true;
    }
  }

  static Future<void> setSktEnabled(bool enabled) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setBool(prefSktEnabled, enabled);
    } catch (e) {
      debugPrint('KilerceNotificationPrefs.setSktEnabled error: $e');
    }
  }
}
