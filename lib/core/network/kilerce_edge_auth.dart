import 'dart:convert';
import 'dart:math';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Shared anonymous Edge user ID generator and canonical HMAC-SHA256 signer
/// matching `edge_worker/src/security.js`.
class KilerceEdgeAuth {
  const KilerceEdgeAuth._();

  static const String appUserIdPrefsKey = 'kilerce_app_user_id_v1';
  static String? _cachedAppUserId;

  @visibleForTesting
  static void resetCacheForTesting() {
    _cachedAppUserId = null;
  }

  /// Generates canonical HMAC-SHA256 hex digest matching `edge_worker/src/security.js`.
  static String signCanonicalRequest({
    required String secret,
    required int timestampSec,
    required String method,
    required String wirePathAndQuery,
    String body = '',
  }) {
    final canonical =
        '$timestampSec.${method.toUpperCase()}.$wirePathAndQuery.$body';
    final key = utf8.encode(secret);
    final payload = utf8.encode(canonical);
    return Hmac(sha256, key).convert(payload).toString();
  }

  /// Returns a stable anonymous `kilerce_<hex>` identifier persisted in SharedPreferences.
  static Future<String> getOrCreateAppUserId({bool useCache = true}) async {
    if (useCache && _cachedAppUserId != null && _cachedAppUserId!.isNotEmpty) {
      return _cachedAppUserId!;
    }
    try {
      final prefs = await SharedPreferences.getInstance().timeout(
        const Duration(milliseconds: 250),
      );
      final existing = (prefs.getString(appUserIdPrefsKey) ?? '').trim();
      if (existing.isNotEmpty) {
        if (useCache) _cachedAppUserId = existing;
        return existing;
      }
      final rng = Random.secure();
      final bytes = List<int>.generate(12, (_) => rng.nextInt(256));
      final hex =
          bytes.map((b) => b.toRadixString(16).padLeft(2, '0')).join();
      final generated = 'kilerce_$hex';
      await prefs
          .setString(appUserIdPrefsKey, generated)
          .timeout(const Duration(milliseconds: 250));
      if (useCache) _cachedAppUserId = generated;
      return generated;
    } catch (e) {
      debugPrint('KilerceEdgeAuth.getOrCreateAppUserId fallback: $e');
      return 'kilerce_guest_session';
    }
  }
}
