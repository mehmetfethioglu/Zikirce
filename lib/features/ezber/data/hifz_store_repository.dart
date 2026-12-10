import 'dart:convert';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/database/app_database.dart';
import '../../../core/session/user_session.dart';
import '../domain/hifz_fsrs_models.dart';
import '../domain/hifz_fsrs_scheduler.dart';

/// Immutable snapshot of session-scoped FSRS states, curriculum config, and streak.
class HifzPersistenceSnapshot {
  final Map<int, HifzFsrsState> fsrsStates;
  final HifzCurriculumConfig config;
  final int streakDays;

  const HifzPersistenceSnapshot({
    this.fsrsStates = const {},
    this.config = const HifzCurriculumConfig(),
    this.streakDays = 0,
  });
}

/// Session-scoped repository coordinating Drift hifz tables, FSRS JSON state,
/// streak tracking, and Golden Day memorization counters.
class HifzStoreRepository {
  static const String _fsrsKeyBase = 'Hifz_FsrsStates_v1';
  static const String _configKeyBase = 'Hifz_CurriculumConfig_v1';
  static const String _streakCountBase = 'Hifz_CurrentStreak';
  static const String _streakBestBase = 'Hifz_BestStreak';
  static const String _streakLastDateBase = 'Hifz_LastStreakDate';

  const HifzStoreRepository();

  bool _isDefault(String sessionId) =>
      sessionId.isEmpty || sessionId == UserSession.defaultSessionId;

  String _scopedKey(String base, String sessionId) =>
      _isDefault(sessionId) ? base : '${base}_$sessionId';

  static String formatDateStr(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';

  Future<String?> _readString(
    SharedPreferences prefs,
    String base,
    String sessionId,
  ) async {
    final scoped = prefs.getString(_scopedKey(base, sessionId));
    if (scoped != null || !_isDefault(sessionId)) return scoped;
    return prefs.getString(base);
  }

  Future<void> _writeString(
    SharedPreferences prefs,
    String base,
    String sessionId,
    String value,
  ) async {
    await prefs.setString(_scopedKey(base, sessionId), value);
    if (_isDefault(sessionId)) {
      await prefs.setString(base, value);
    }
  }

  Future<Map<int, HifzFsrsState>> loadFsrsStates(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = await _readString(prefs, _fsrsKeyBase, sessionId);
    if (raw == null || raw.isEmpty) return {};
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        final result = <int, HifzFsrsState>{};
        for (final entry in decoded.entries) {
          if (entry.value is Map<String, dynamic>) {
            final parsed = HifzFsrsState.tryFromJson(
              entry.value as Map<String, dynamic>,
            );
            if (parsed != null) result[parsed.pageId] = parsed;
          }
        }
        return result;
      }
    } catch (e) {
      debugPrint('[HifzStoreRepository] Failed decoding FSRS states: $e');
    }
    return {};
  }

  Future<void> saveFsrsStates(
    String sessionId,
    Map<int, HifzFsrsState> states,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final payload = <String, dynamic>{
      for (final entry in states.entries)
        entry.key.toString(): entry.value.toJson(),
    };
    await _writeString(prefs, _fsrsKeyBase, sessionId, jsonEncode(payload));
  }

  Future<HifzCurriculumConfig> loadCurriculumConfig(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = await _readString(prefs, _configKeyBase, sessionId);
    if (raw == null || raw.isEmpty) return const HifzCurriculumConfig();
    try {
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        return HifzCurriculumConfig.fromJson(decoded);
      }
    } catch (e) {
      debugPrint('[HifzStoreRepository] Failed decoding curriculum config: $e');
    }
    return const HifzCurriculumConfig();
  }

  Future<void> saveCurriculumConfig(
    String sessionId,
    HifzCurriculumConfig config,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await _writeString(
      prefs,
      _configKeyBase,
      sessionId,
      jsonEncode(config.toJson()),
    );
  }

  Future<int> resolveActiveStreak(String sessionId, DateTime now) async {
    final prefs = await SharedPreferences.getInstance();
    final todayStr = formatDateStr(now);
    final yesterdayStr = formatDateStr(now.subtract(const Duration(days: 1)));
    final lastDate = await _readString(prefs, _streakLastDateBase, sessionId);
    if (lastDate == todayStr || lastDate == yesterdayStr) {
      return prefs.getInt(_scopedKey(_streakCountBase, sessionId)) ?? 0;
    }
    return 0;
  }

  Future<int> loadBestStreak(String sessionId) async {
    final prefs = await SharedPreferences.getInstance();
    final scoped = prefs.getInt(_scopedKey(_streakBestBase, sessionId));
    if (scoped != null) return scoped;
    if (_isDefault(sessionId)) return prefs.getInt(_streakBestBase) ?? 0;
    return 0;
  }

  Future<void> clearPageMistakes(String sessionId, int pageId) async {
    final states = await loadFsrsStates(sessionId);
    final existing = states[pageId];
    if (existing == null || existing.mistakeAyahs.isEmpty) return;
    states[pageId] = existing.copyWith(mistakeAyahs: const []);
    await saveFsrsStates(sessionId, states);
  }

  Future<int> recordActivityDay(String sessionId, DateTime now) async {
    final prefs = await SharedPreferences.getInstance();
    final todayStr = formatDateStr(now);
    final yesterdayStr = formatDateStr(now.subtract(const Duration(days: 1)));
    final lastDate = await _readString(prefs, _streakLastDateBase, sessionId);
    final current = prefs.getInt(_scopedKey(_streakCountBase, sessionId)) ?? 0;

    int nextStreak;
    if (lastDate == todayStr) {
      nextStreak = current > 0 ? current : 1;
    } else if (lastDate == yesterdayStr) {
      nextStreak = current + 1;
    } else {
      nextStreak = 1;
    }

    await prefs.setInt(_scopedKey(_streakCountBase, sessionId), nextStreak);
    final prevBest = await loadBestStreak(sessionId);
    if (nextStreak > prevBest) {
      await prefs.setInt(_scopedKey(_streakBestBase, sessionId), nextStreak);
      if (_isDefault(sessionId)) {
        await prefs.setInt(_streakBestBase, nextStreak);
      }
    }
    await _writeString(prefs, _streakLastDateBase, sessionId, todayStr);
    return nextStreak;
  }

  Future<void> incrementTodayGoldenDayEzberCount(
    String sessionId,
    DateTime now,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    final todayStr = formatDateStr(now);
    final baseKey = 'TodayCompletedMemorizations_$todayStr';
    final scopedKey = _isDefault(sessionId) ? baseKey : '${baseKey}_$sessionId';
    final nextVal = (prefs.getInt(scopedKey) ?? 0) + 1;
    await prefs.setInt(scopedKey, nextVal);
    if (_isDefault(sessionId)) {
      await prefs.setInt(baseKey, nextVal);
    }
  }

  Future<HifzPersistenceSnapshot> loadSnapshot(
    String sessionId, {
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final states = await loadFsrsStates(sessionId);
    final config = await loadCurriculumConfig(sessionId);
    final streak = await resolveActiveStreak(sessionId, clock);
    return HifzPersistenceSnapshot(
      fsrsStates: states,
      config: config,
      streakDays: streak,
    );
  }

  /// Records a completed review across Drift (`MemorizationPlans`, `HafizlikDailyLogs`),
  /// session FSRS JSON, streak counter, and Golden Day daily goal counter.
  Future<HifzScheduleOutcome> recordFsrsReview({
    required AppDatabase db,
    required String sessionId,
    required int pageId,
    required int? surahId,
    required HifzReviewGrade grade,
    List<int>? mistakeAyahs,
    DateTime? now,
  }) async {
    final clock = now ?? DateTime.now();
    final existingPlan = await (db.select(db.memorizationPlans)
          ..where((t) => t.pageId.equals(pageId)))
        .getSingleOrNull();
    final fsrsStates = await loadFsrsStates(sessionId);

    final currentStage = existingPlan == null
        ? HifzStage.ham
        : HifzStage.fromDbState(existingPlan.state);
    final currentFsrs = fsrsStates[pageId] ??
        (existingPlan != null
            ? HifzFsrsState.fromLegacyPlan(existingPlan)
            : HifzFsrsState(pageId: pageId));

    final outcome = HifzFsrsScheduler.scheduleReview(
      currentStage: currentStage,
      currentFsrs: currentFsrs,
      grade: grade,
      now: clock,
      mistakeAyahs: mistakeAyahs,
    );

    final nextTimesReviewed = (existingPlan?.timesReviewed ?? 0) + 1;
    await db.into(db.memorizationPlans).insertOnConflictUpdate(
          MemorizationPlansCompanion(
            pageId: Value(pageId),
            surahId: Value(surahId ?? existingPlan?.surahId),
            state: Value(outcome.nextStage.dbValue),
            timesReviewed: Value(nextTimesReviewed),
            intervalDays: Value(outcome.intervalDays),
            easeFactor: Value(outcome.easeFactorProxy),
            scheduledReviewDate: Value(outcome.nextReviewDate),
            lastReviewedDate: Value(clock),
          ),
        );

    fsrsStates[pageId] = outcome.nextFsrs;
    await saveFsrsStates(sessionId, fsrsStates);

    await _markDailyTaskDoneForStage(
      db: db,
      stage: currentStage,
      now: clock,
    );
    await recordActivityDay(sessionId, clock);
    await incrementTodayGoldenDayEzberCount(sessionId, clock);

    return outcome;
  }

  Future<void> _markDailyTaskDoneForStage({
    required AppDatabase db,
    required HifzStage stage,
    required DateTime now,
  }) async {
    final dateStr = formatDateStr(now);
    final existing = await (db.select(db.hafizlikDailyLogs)
          ..where((t) => t.dateStr.equals(dateStr)))
        .getSingleOrNull();

    final markHam = stage == HifzStage.newPage || stage == HifzStage.ham;
    final markPismis = stage == HifzStage.pismis;
    final markHas = stage == HifzStage.has;

    if (existing == null) {
      await db.into(db.hafizlikDailyLogs).insert(
            HafizlikDailyLogsCompanion(
              dateStr: Value(dateStr),
              isHamDone: Value(markHam),
              isPismisDone: Value(markPismis),
              isHasDone: Value(markHas),
              isAsgariVirdDone: const Value(false),
            ),
          );
    } else {
      await (db.update(db.hafizlikDailyLogs)
            ..where((t) => t.dateStr.equals(dateStr)))
          .write(
        HafizlikDailyLogsCompanion(
          isHamDone: Value(existing.isHamDone || markHam),
          isPismisDone: Value(existing.isPismisDone || markPismis),
          isHasDone: Value(existing.isHasDone || markHas),
        ),
      );
    }
  }

  /// Applies balanced due dates to overdue `Has` pages to prevent review avalanche.
  Future<int> rebalanceOverdueReviews({
    required AppDatabase db,
    required List<HifzPageStatus> overdueHasPages,
    int dailyCap = 4,
    DateTime? now,
  }) async {
    final updates = HifzFsrsScheduler.rebalanceOverdueDates(
      overdueHasPages: overdueHasPages,
      dailyCap: dailyCap,
      now: now,
    );
    for (final entry in updates.entries) {
      await (db.update(db.memorizationPlans)
            ..where((t) => t.pageId.equals(entry.key)))
          .write(
        MemorizationPlansCompanion(
          scheduledReviewDate: Value(entry.value),
        ),
      );
    }
    return updates.length;
  }
}
