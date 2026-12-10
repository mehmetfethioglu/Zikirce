import 'dart:async';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/session/session_providers.dart';
import '../../dashboard/providers/share_reminder_provider.dart';
import '../../gamification/providers/gamification_providers.dart';
import '../../settings/providers/settings_provider.dart';
import '../data/hifz_store_repository.dart';
import '../data/hifz_widget_sync_service.dart';
import '../domain/hifz_fsrs_models.dart';
import '../domain/hifz_fsrs_scheduler.dart';

final hifzStoreRepositoryProvider = Provider<HifzStoreRepository>((ref) {
  return const HifzStoreRepository();
});

final hifzRefreshTriggerProvider = StateProvider<int>((ref) => 0);

final memorizationPlansStreamProvider =
    StreamProvider<List<MemorizationPlan>>((ref) {
  final db = ref.watch(databaseProvider);
  return (db.select(db.memorizationPlans)
        ..orderBy([
          (t) => OrderingTerm(
                expression: t.scheduledReviewDate,
                mode: OrderingMode.asc,
              ),
        ]))
      .watch();
});

final todayHafizlikLogProvider = StreamProvider<HafizlikDailyLog?>((ref) {
  final db = ref.watch(databaseProvider);
  final dateStr = HifzStoreRepository.formatDateStr(DateTime.now());

  return (db.select(db.hafizlikDailyLogs)
        ..where((t) => t.dateStr.equals(dateStr)))
      .watchSingleOrNull();
});

final hifzFsrsSnapshotProvider =
    FutureProvider<HifzPersistenceSnapshot>((ref) async {
  ref.watch(hifzRefreshTriggerProvider);
  final sessionId = ref.watch(activeSessionProvider.select((s) => s.id));
  final repo = ref.read(hifzStoreRepositoryProvider);
  return repo.loadSnapshot(sessionId);
});

final hifzDailyQueueProvider = Provider<AsyncValue<HifzDailyQueue>>((ref) {
  final plansAsync = ref.watch(memorizationPlansStreamProvider);
  final logAsync = ref.watch(todayHafizlikLogProvider);
  final snapAsync = ref.watch(hifzFsrsSnapshotProvider);

  if (plansAsync.hasError) {
    return AsyncValue.error(plansAsync.error!, plansAsync.stackTrace!);
  }
  if (snapAsync.hasError) {
    return AsyncValue.error(snapAsync.error!, snapAsync.stackTrace!);
  }
  if (!plansAsync.hasValue || !snapAsync.hasValue) {
    return const AsyncValue.loading();
  }

  final plans = plansAsync.value!;
  final snapshot = snapAsync.value!;
  final todayLog = logAsync.valueOrNull;

  return AsyncValue.data(
    HifzFsrsScheduler.buildDailyQueue(
      plans: plans,
      fsrsStates: snapshot.fsrsStates,
      todayLog: todayLog,
      config: snapshot.config,
      streakDays: snapshot.streakDays,
    ),
  );
});

/// Lightweight selector for home ribbon badges without rebuilding on unrelated changes.
final hifzDueCountProvider = Provider<int>((ref) {
  return ref.watch(
    hifzDailyQueueProvider.select((a) => a.valueOrNull?.totalDueCount ?? 0),
  );
});

class EzberNotifier extends StateNotifier<void> {
  final Ref ref;

  EzberNotifier(this.ref) : super(null);

  /// Records a 4-grade FSRS + 3-tier review and refreshes gamification/goals.
  Future<HifzScheduleOutcome> submitFsrsReview({
    required int pageId,
    required HifzReviewGrade grade,
    int? surahId,
    List<int>? mistakeAyahs,
  }) async {
    final db = ref.read(databaseProvider);
    final repo = ref.read(hifzStoreRepositoryProvider);
    final sessionId = ref.read(activeSessionProvider).id;

    final outcome = await repo.recordFsrsReview(
      db: db,
      sessionId: sessionId,
      pageId: pageId,
      surahId: surahId,
      grade: grade,
      mistakeAyahs: mistakeAyahs,
    );

    _notifyDownstream(
      subtitle: 'Sayfa $pageId (${outcome.nextStage.label}) tekrarı kaydedildi 🧠',
      count: outcome.nextFsrs.pismisConsecutivePasses,
    );
    return outcome;
  }

  /// Legacy SM-2 signature kept for backward compatibility; delegates to FSRS.
  Future<void> submitSm2Review({
    required int pageId,
    required int quality,
    required int currentReps,
    required int currentInterval,
    required double currentEf,
  }) async {
    final grade = switch (quality.clamp(0, 5)) {
      <= 2 => HifzReviewGrade.again,
      3 => HifzReviewGrade.hard,
      4 => HifzReviewGrade.good,
      _ => HifzReviewGrade.easy,
    };
    await submitFsrsReview(pageId: pageId, grade: grade);
  }

  Future<int> rebalanceOverdueReviews(List<HifzPageStatus> overdueHasPages) async {
    final db = ref.read(databaseProvider);
    final repo = ref.read(hifzStoreRepositoryProvider);
    final count = await repo.rebalanceOverdueReviews(
      db: db,
      overdueHasPages: overdueHasPages,
    );
    ref.read(hifzRefreshTriggerProvider.notifier).state++;
    return count;
  }

  Future<void> updateCurriculumConfig(HifzCurriculumConfig config) async {
    final repo = ref.read(hifzStoreRepositoryProvider);
    final sessionId = ref.read(activeSessionProvider).id;
    await repo.saveCurriculumConfig(sessionId, config);
    ref.read(hifzRefreshTriggerProvider.notifier).state++;
    unawaited(HifzWidgetSyncService.syncFromDb(ref.read(databaseProvider), sessionId: sessionId));
  }

  Future<void> clearPageMistakes(int pageId) async {
    final repo = ref.read(hifzStoreRepositoryProvider);
    final sessionId = ref.read(activeSessionProvider).id;
    await repo.clearPageMistakes(sessionId, pageId);
    ref.read(hifzRefreshTriggerProvider.notifier).state++;
  }

  Future<void> addPageToPlan(int pageId, int? surahId) async {
    final db = ref.read(databaseProvider);
    await db.into(db.memorizationPlans).insertOnConflictUpdate(
          MemorizationPlansCompanion(
            pageId: Value(pageId),
            surahId: Value(surahId),
            scheduledReviewDate: Value(DateTime.now()),
            state: Value(HifzStage.ham.dbValue),
          ),
        );
    ref.read(hifzRefreshTriggerProvider.notifier).state++;
  }

  Future<void> updateHafizlikTask({
    required String taskType, // ham, pismis, has, vird
    required bool isDone,
  }) async {
    final db = ref.read(databaseProvider);
    final now = DateTime.now();
    final dateStr = HifzStoreRepository.formatDateStr(now);

    final existing = await (db.select(db.hafizlikDailyLogs)
          ..where((t) => t.dateStr.equals(dateStr)))
        .getSingleOrNull();

    if (existing == null) {
      await db.into(db.hafizlikDailyLogs).insert(
            HafizlikDailyLogsCompanion(
              dateStr: Value(dateStr),
              isHamDone: Value(taskType == 'ham' ? isDone : false),
              isPismisDone: Value(taskType == 'pismis' ? isDone : false),
              isHasDone: Value(taskType == 'has' ? isDone : false),
              isAsgariVirdDone: Value(taskType == 'vird' ? isDone : false),
            ),
          );
    } else {
      await (db.update(db.hafizlikDailyLogs)
            ..where((t) => t.dateStr.equals(dateStr)))
          .write(
        HafizlikDailyLogsCompanion(
          isHamDone:
              taskType == 'ham' ? Value(isDone) : Value(existing.isHamDone),
          isPismisDone: taskType == 'pismis'
              ? Value(isDone)
              : Value(existing.isPismisDone),
          isHasDone:
              taskType == 'has' ? Value(isDone) : Value(existing.isHasDone),
          isAsgariVirdDone: taskType == 'vird'
              ? Value(isDone)
              : Value(existing.isAsgariVirdDone),
        ),
      );
    }

    if (isDone) {
      final repo = ref.read(hifzStoreRepositoryProvider);
      final sessionId = ref.read(activeSessionProvider).id;
      await repo.recordActivityDay(sessionId, now);
      await repo.incrementTodayGoldenDayEzberCount(sessionId, now);
    }

    _notifyDownstream(
      subtitle: 'Hafızlık virdi tamamlandı 🧠',
      count: 1,
      triggerShare: isDone,
    );
  }

  void _notifyDownstream({
    required String subtitle,
    required int count,
    bool triggerShare = true,
  }) {
    try {
      ref.read(hifzRefreshTriggerProvider.notifier).state++;
      ref.read(badgeRefreshTriggerProvider.notifier).state++;
      ref.invalidate(dailyGoalsStatusProvider);
      unawaited(
        HifzWidgetSyncService.syncFromDb(
          ref.read(databaseProvider),
          sessionId: ref.read(activeSessionProvider).id,
        ),
      );
      if (triggerShare &&
          ref.read(userSettingsProvider).isHafizlikRepeatGoalEnabled) {
        ref.read(shareReminderProvider.notifier).setReminder(
          title: 'Ezber & Hafızlık Gayreti',
          subtitle: subtitle,
          type: ShareReminderType.ezber,
          metadata: {
            'name': 'Ezber & Hafızlık Gayreti',
            'category': 'Ezber',
            'count': count,
            'target': 1,
          },
        );
      }
    } catch (e) {
      debugPrint('[ezber_providers.dart] suppressed error: $e');
    }
  }
}

final ezberNotifierProvider = Provider<EzberNotifier>((ref) {
  return EzberNotifier(ref);
});
