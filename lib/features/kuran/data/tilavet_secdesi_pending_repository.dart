import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/session/user_session.dart';
import 'tilavet_secdesi_data.dart';

/// Okuma oturumu tamamlanmadan kapanırsa saklanan tilâvet secdesi kaydı.
class PendingTilavetSecdeRecord {
  final List<int> pages;
  final String source;
  final DateTime updatedAt;

  const PendingTilavetSecdeRecord({
    required this.pages,
    required this.source,
    required this.updatedAt,
  });

  bool get isEmpty => pages.isEmpty;
  bool get isNotEmpty => pages.isNotEmpty;

  List<TilavetSecdeItem> get items => pages
      .map(TilavetSecdesiData.getSecdeForPage)
      .whereType<TilavetSecdeItem>()
      .toList(growable: false);

  Map<String, dynamic> toJson() => {
        'pages': pages,
        'source': source,
        'updatedAt': updatedAt.toIso8601String(),
      };

  static PendingTilavetSecdeRecord? fromJson(Map<String, dynamic> json) {
    final rawPages = json['pages'];
    if (rawPages is! List) return null;
    final validPages = rawPages
        .whereType<num>()
        .map((n) => n.toInt())
        .where(TilavetSecdesiData.isSecdePage)
        .toSet()
        .toList()
      ..sort();
    if (validPages.isEmpty) return null;

    final rawSource = json['source']?.toString();
    final source = (rawSource == 'mukabele' || rawSource == 'mushaf')
        ? rawSource!
        : 'mushaf';
    final parsedDate = DateTime.tryParse(json['updatedAt']?.toString() ?? '') ??
        DateTime.now();

    return PendingTilavetSecdeRecord(
      pages: List<int>.unmodifiable(validPages),
      source: source,
      updatedAt: parsedDate,
    );
  }
}

/// Yarım kalan tilâvet secdesi oturumlarını kalıcı olarak saklayan depo.
class TilavetSecdesiPendingRepository {
  static const String _baseKey = 'PendingTilavetSecdeSession';

  const TilavetSecdesiPendingRepository();

  String _storageKey(String sessionId) {
    final isDefault = sessionId == UserSession.defaultSessionId;
    return isDefault ? _baseKey : '${_baseKey}_$sessionId';
  }

  Future<PendingTilavetSecdeRecord?> loadPending(String sessionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_storageKey(sessionId));
      if (raw == null || raw.isEmpty) return null;
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      return PendingTilavetSecdeRecord.fromJson(decoded);
    } catch (e) {
      debugPrint('[TilavetSecdesiPendingRepository] loadPending error: $e');
      return null;
    }
  }

  Future<void> savePending({
    required String sessionId,
    required Set<int> pages,
    required String source,
  }) async {
    final validPages = pages.where(TilavetSecdesiData.isSecdePage).toSet().toList()
      ..sort();
    if (validPages.isEmpty) {
      await clearPending(sessionId);
      return;
    }

    try {
      final prefs = await SharedPreferences.getInstance();
      final record = PendingTilavetSecdeRecord(
        pages: validPages,
        source: source,
        updatedAt: DateTime.now(),
      );
      final encoded = jsonEncode(record.toJson());
      await prefs.setString(_storageKey(sessionId), encoded);
      if (sessionId == UserSession.defaultSessionId) {
        await prefs.setString(_baseKey, encoded);
      }
    } catch (e) {
      debugPrint('[TilavetSecdesiPendingRepository] savePending error: $e');
    }
  }

  Future<void> clearPending(String sessionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_storageKey(sessionId));
      if (sessionId == UserSession.defaultSessionId) {
        await prefs.remove(_baseKey);
      }
    } catch (e) {
      debugPrint('[TilavetSecdesiPendingRepository] clearPending error: $e');
    }
  }
}

final tilavetSecdesiPendingRepositoryProvider =
    Provider<TilavetSecdesiPendingRepository>((ref) {
  return const TilavetSecdesiPendingRepository();
});
