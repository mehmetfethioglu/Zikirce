import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import '../../../core/session/user_session.dart';
import '../domain/irfan_models.dart';
import 'irfan_storage_ports.dart';

/// Session-scoped persistence store for İrfan streaks, mastery sets, and SM-2 cards.
class IrfanProgressStore {
  static const int maxBoundedEntries = 512;

  final IrfanStoragePort storage;
  final IrfanQuestionSource source;

  const IrfanProgressStore({
    required this.storage,
    required this.source,
  });

  bool isDefaultSession(String sessionId) =>
      sessionId.isEmpty || sessionId == UserSession.defaultSessionId;

  String key(String base, String sessionId) =>
      isDefaultSession(sessionId) ? base : '${base}_$sessionId';

  static String formatDateKey(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<String?> readString(String base, String sessionId) async {
    final primary = await storage.getString(key(base, sessionId));
    if (primary != null || !isDefaultSession(sessionId)) return primary;
    return storage.getString(base);
  }

  Future<void> writeString(String base, String sessionId, String value) async {
    await storage.setString(key(base, sessionId), value);
    if (isDefaultSession(sessionId)) await storage.setString(base, value);
  }

  Future<int> readInt(String base, String sessionId) async {
    final primary = await storage.getInt(key(base, sessionId));
    if (primary != null) return primary;
    if (isDefaultSession(sessionId)) return (await storage.getInt(base)) ?? 0;
    return 0;
  }

  Future<void> writeInt(String base, String sessionId, int value) async {
    await storage.setInt(key(base, sessionId), value);
    if (isDefaultSession(sessionId)) await storage.setInt(base, value);
  }

  Future<bool> readBool(String base, String sessionId) async {
    final primary = await storage.getBool(key(base, sessionId));
    if (primary != null) return primary;
    if (isDefaultSession(sessionId)) {
      return (await storage.getBool(base)) ?? false;
    }
    return false;
  }

  Future<void> writeBool(String base, String sessionId, bool value) async {
    await storage.setBool(key(base, sessionId), value);
    if (isDefaultSession(sessionId)) await storage.setBool(base, value);
  }

  Future<List<String>> loadStringList(String base, String sessionId) async {
    final raw = await readString(base, sessionId);
    if (raw == null || raw.isEmpty) return <String>[];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is List) return decoded.whereType<String>().toList();
    } catch (e) {
      debugPrint('[IrfanRepository] Failed decoding list $base: $e');
    }
    return <String>[];
  }

  Future<Set<String>> loadStringSet(String base, String sessionId) async =>
      (await loadStringList(base, sessionId)).toSet();

  Future<void> saveStringList(
    String base,
    String sessionId,
    List<String> items,
  ) async {
    final bounded = items.length > maxBoundedEntries
        ? items.sublist(items.length - maxBoundedEntries)
        : items;
    await writeString(base, sessionId, jsonEncode(bounded));
  }

  Future<void> saveBoundedStringSet(
    String base,
    String sessionId,
    Set<String> items,
  ) async {
    await saveStringList(base, sessionId, items.toList());
  }

  Future<Map<String, IrfanSm2CardRecord>> loadSm2Cards(String sessionId) async {
    final raw = await readString('Irfan_Sm2Cards', sessionId);
    if (raw == null || raw.isEmpty) return <String, IrfanSm2CardRecord>{};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final result = <String, IrfanSm2CardRecord>{};
        for (final entry in decoded.entries) {
          final val = entry.value;
          if (val is Map<String, dynamic>) {
            final record = IrfanSm2CardRecord.tryFromJson(val);
            if (record != null) result[entry.key] = record;
          }
        }
        return result;
      }
    } catch (e) {
      debugPrint('[IrfanRepository] Failed decoding SM-2 cards: $e');
    }
    return <String, IrfanSm2CardRecord>{};
  }

  Future<void> saveSm2Cards(
    String sessionId,
    Map<String, IrfanSm2CardRecord> cards,
  ) async {
    var entries = cards.entries.toList();
    if (entries.length > maxBoundedEntries) {
      entries.sort(
        (a, b) => a.value.lastReviewedAt.compareTo(b.value.lastReviewedAt),
      );
      entries = entries.sublist(entries.length - maxBoundedEntries);
    }
    final serializable = <String, dynamic>{
      for (final entry in entries) entry.key: entry.value.toJson(),
    };
    await writeString('Irfan_Sm2Cards', sessionId, jsonEncode(serializable));
  }

  Future<int> resolveActiveStreak(String sessionId, DateTime clock) async {
    final todayStr = formatDateKey(clock);
    final yesterdayStr = formatDateKey(clock.subtract(const Duration(days: 1)));
    final lastDate = await readString('Irfan_LastStreakDate', sessionId);
    if (lastDate == todayStr || lastDate == yesterdayStr) {
      return readInt('Irfan_CurrentStreak', sessionId);
    }
    return 0;
  }

  Future<Set<String>> evaluateEligibleBadges({
    required String sessionId,
    required int totalSolved,
    required int totalCorrect,
    required int ilmihalCorrect,
    required int sm2Reviews,
    required Set<String> masteredSet,
    required DateTime clock,
  }) async {
    final bestStreak = await readInt('Irfan_BestStreak', sessionId);
    final activeStreak = await resolveActiveStreak(sessionId, clock);
    final effectiveStreak = max(bestStreak, activeStreak);

    final ilmihalAll = source.allQuestions
        .where((q) => q.topic == IrfanTopic.ilmihal32Farz)
        .toList();
    final masteredIlmihalCount =
        ilmihalAll.where((q) => masteredSet.contains(q.id)).length;

    final eligible = <String>{};
    if (totalSolved >= 1) eligible.add('irfan_first_step');
    if (effectiveStreak >= 7) eligible.add('irfan_daily_7');
    if (ilmihalCorrect >= 25 ||
        (ilmihalAll.isNotEmpty &&
            masteredIlmihalCount >= (ilmihalAll.length * 0.75).ceil())) {
      eligible.add('irfan_farz_32');
    }
    if (totalCorrect >= 50) eligible.add('irfan_scholar_50');
    if (sm2Reviews >= 10 || totalCorrect >= 100) {
      eligible.add('irfan_sm2_master');
    }
    return eligible;
  }
}
