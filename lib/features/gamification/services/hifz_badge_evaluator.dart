import 'dart:math';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/session/user_session.dart';
import '../../ezber/data/hifz_store_repository.dart';
import '../../ezber/domain/hifz_fsrs_models.dart';
import '../../ezber/domain/hifz_fsrs_scheduler.dart';
import '../models/badge_models.dart';

/// Evaluates progress and unlock eligibility for all 10 `Hafizlik` badges.
abstract final class HifzBadgeEvaluator {
  static Future<void> evaluate({
    required AppDatabase db,
    required List<Badge> badges,
    required SharedPreferences prefs,
    required String? sessionId,
    required Set<String> dbUnlockedSet,
    required Map<String, DateTime> dbUnlockedMap,
    required DateTime now,
    required Future<void> Function(
      Badge badge,
      DateTime recoveredDate,
      String category,
      Map<String, DateTime> dbUnlockedMap,
    ) markUnlocked,
  }) async {
    final sid = (sessionId == null || sessionId.isEmpty)
        ? UserSession.defaultSessionId
        : sessionId;
    const repo = HifzStoreRepository();
    final plans = await db.select(db.memorizationPlans).get();
    final snapshot = await repo.loadSnapshot(sid, now: now);
    final bestStreak = await repo.loadBestStreak(sid);
    final effectiveStreak = max(snapshot.streakDays, bestStreak);

    final queue = HifzFsrsScheduler.buildDailyQueue(
      plans: plans,
      fsrsStates: snapshot.fsrsStates,
      todayLog: null,
      config: snapshot.config,
      streakDays: snapshot.streakDays,
      now: now,
    );

    final activeMasteredPages = <int>{};
    final hasPages = <int>{};
    int totalReviews = 0;

    for (final p in plans) {
      totalReviews += p.timesReviewed;
      if (p.state >= HifzStage.pismis.dbValue) {
        activeMasteredPages.add(p.pageId);
      }
      if (p.state >= HifzStage.has.dbValue) {
        hasPages.add(p.pageId);
      }
    }

    int countRange(int start, int end) {
      int c = 0;
      for (int p = start; p <= end; p++) {
        if (activeMasteredPages.contains(p)) c++;
      }
      return c;
    }

    final mulkCount = countRange(562, 564);
    final yasinCount = countRange(440, 445);
    final ammaCount = countRange(582, 604);
    final activeCount = activeMasteredPages.length;
    final hasCount = hasPages.length;

    Future<void> check(
      String id, {
      required bool unlocked,
      int? readCount,
      int? streak,
    }) async {
      final badge = badges.where((b) => b.id == id).firstOrNull;
      if (badge == null) return;
      if (readCount != null) badge.totalReadCount = readCount;
      if (streak != null) badge.currentStreak = streak;
      if (unlocked || dbUnlockedSet.contains(id)) {
        await markUnlocked(badge, now, 'Hafizlik', dbUnlockedMap);
      }
    }

    await check('hifz_first_page', unlocked: activeCount >= 1, readCount: activeCount);
    await check('hifz_5_pages', unlocked: activeCount >= 5, readCount: activeCount);
    await check('hifz_first_has', unlocked: hasCount >= 1, readCount: hasCount);
    await check('hifz_mulk_surah', unlocked: mulkCount >= 3, readCount: mulkCount);
    await check('hifz_yasin_surah', unlocked: yasinCount >= 6, readCount: yasinCount);
    await check('hifz_amma_juz', unlocked: ammaCount >= 23, readCount: ammaCount);
    await check(
      'hifz_streak_7',
      unlocked: effectiveStreak >= 7,
      streak: snapshot.streakDays,
    );
    await check(
      'hifz_streak_30',
      unlocked: effectiveStreak >= 30,
      streak: snapshot.streakDays,
    );
    await check(
      'hifz_first_juz',
      unlocked: hasCount >= 20 || activeCount >= 30,
      readCount: max(hasCount, activeCount),
    );
    await check(
      'hifz_mistake_hunter',
      unlocked: totalReviews >= 10 && queue.memoryHealthPercent >= 85,
      readCount: totalReviews,
    );
  }
}
