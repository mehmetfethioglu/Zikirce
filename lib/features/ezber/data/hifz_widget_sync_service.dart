import 'dart:io';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:home_widget/home_widget.dart';
import '../../../core/database/app_database.dart';
import '../../../core/session/user_session.dart';
import '../domain/hifz_fsrs_models.dart';
import '../domain/hifz_fsrs_scheduler.dart';
import 'hifz_store_repository.dart';

/// Synchronizes hifz memorization queue data to Android and iOS home screen widgets.
abstract final class HifzWidgetSyncService {
  static const String appGroupId = 'group.com.akarworks.zikirce';
  static const String androidProviderName = 'HafizlikWidgetProvider';
  static const String iosWidgetKind = 'HafizlikWidget';
  static bool _isAppGroupInitialized = false;

  static Future<void> _ensureInitialized() async {
    if (!_isAppGroupInitialized && (Platform.isAndroid || Platform.isIOS)) {
      try {
        await HomeWidget.setAppGroupId(appGroupId);
        _isAppGroupInitialized = true;
      } catch (e) {
        if (kDebugMode) {
          debugPrint('[HifzWidgetSyncService] setAppGroupId error: $e');
        }
      }
    }
  }

  /// Builds key-value payload shared with Android `HomeWidgetPreferences` and iOS `UserDefaults`.
  static Map<String, Object> buildWidgetPayload(HifzDailyQueue queue) {
    final hasDue = queue.totalDueCount > 0;
    final nextPageId = hasDue
        ? (queue.hasDuePages.isNotEmpty
            ? queue.hasDuePages.first.plan.pageId
            : (queue.pismisPages.isNotEmpty
                ? queue.pismisPages.first.plan.pageId
                : queue.hamPageId))
        : queue.hamPageId;
    final nextSurah = hasDue && queue.hasDuePages.isNotEmpty
        ? 'Sayfa $nextPageId · Tekrar'
        : queue.hamSurahName;
    final actionLabel = hasDue
        ? '⚠️ ${queue.totalDueCount} Tekrar Vakti'
        : '📖 Yeni Ders: Sayfa $nextPageId';

    return {
      'HifzRankTitle': queue.rank.title,
      'HifzRankEmoji': queue.rank.emoji,
      'HifzHamCount': queue.hamCount,
      'HifzPismisCount': queue.pismisCount,
      'HifzHasCount': queue.hasCount,
      'HifzDueCount': queue.totalDueCount,
      'HifzHealthPercent': queue.memoryHealthPercent,
      'HifzStreakDays': queue.hafizlikStreakDays,
      'HifzNextPageId': nextPageId,
      'HifzNextSurahName': nextSurah,
      'HifzActionLabel': actionLabel,
    };
  }

  /// Persists [queue] payload and triggers native Android/iOS widget redraws.
  static Future<void> syncQueue(HifzDailyQueue queue) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      await _ensureInitialized();
      final payload = buildWidgetPayload(queue);
      for (final entry in payload.entries) {
        await HomeWidget.saveWidgetData(entry.key, entry.value);
      }
      if (Platform.isAndroid) {
        await HomeWidget.updateWidget(
          name: androidProviderName,
          androidName: androidProviderName,
        );
      } else if (Platform.isIOS) {
        await HomeWidget.updateWidget(
          name: iosWidgetKind,
          iOSName: iosWidgetKind,
        );
      }
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[HifzWidgetSyncService] syncQueue error: $e');
      }
    }
  }

  /// Queries Drift + session store directly and updates the native hifz widget.
  static Future<void> syncFromDb(
    AppDatabase db, {
    String? sessionId,
    DateTime? now,
  }) async {
    if (!Platform.isAndroid && !Platform.isIOS) return;
    try {
      final sid = (sessionId == null || sessionId.isEmpty)
          ? UserSession.defaultSessionId
          : sessionId;
      final clock = now ?? DateTime.now();
      const repo = HifzStoreRepository();
      final plans = await (db.select(db.memorizationPlans)
            ..orderBy([
              (t) => OrderingTerm(
                    expression: t.scheduledReviewDate,
                    mode: OrderingMode.asc,
                  ),
            ]))
          .get();
      final todayStr = HifzStoreRepository.formatDateStr(clock);
      final todayLog = await (db.select(db.hafizlikDailyLogs)
            ..where((t) => t.dateStr.equals(todayStr)))
          .getSingleOrNull();
      final snapshot = await repo.loadSnapshot(sid, now: clock);

      final queue = HifzFsrsScheduler.buildDailyQueue(
        plans: plans,
        fsrsStates: snapshot.fsrsStates,
        todayLog: todayLog,
        config: snapshot.config,
        streakDays: snapshot.streakDays,
        now: clock,
      );
      await syncQueue(queue);
    } catch (e) {
      if (kDebugMode) {
        debugPrint('[HifzWidgetSyncService] syncFromDb error: $e');
      }
    }
  }
}
