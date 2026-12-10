import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/app/router/app_deep_link_router.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/features/ezber/data/hifz_notification_service.dart';
import 'package:zikirce/features/ezber/data/hifz_store_repository.dart';
import 'package:zikirce/features/ezber/data/hifz_widget_sync_service.dart';
import 'package:zikirce/features/ezber/domain/hifz_fsrs_models.dart';
import 'package:zikirce/features/ezber/domain/hifz_fsrs_scheduler.dart';
import 'package:zikirce/features/ezber/domain/hifz_mistake_entry.dart';
import 'package:zikirce/features/ezber/presentation/screens/hifz_mistake_notebook_screen.dart';
import 'package:zikirce/features/ezber/presentation/widgets/hifz_progress_share_sheet.dart';
import 'package:zikirce/features/ezber/presentation/widgets/hifz_reminder_settings_sheet.dart';
import 'package:zikirce/features/gamification/services/badge_catalog.dart';
import 'package:zikirce/features/gamification/services/badge_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('Hifz Phase 3 Badges, Mistakes, Notifications & Native Widget Sync', () {
    late AppDatabase db;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('BadgeCatalog creates 10 unique Hafizlik badges and BadgeService unlocks milestones', () async {
      final hifzBadges = BadgeCatalog.createHafizlikBadges();
      expect(hifzBadges.length, 10);
      expect(hifzBadges.map((b) => b.id).toSet().length, 10);
      expect(hifzBadges.every((b) => b.category == 'Hafizlik'), isTrue);

      // Seed Mulk pages (562, 563, 564) as Has and a 7-day hifz streak
      for (final p in [562, 563, 564]) {
        await db.into(db.memorizationPlans).insert(
              MemorizationPlansCompanion(
                pageId: drift.Value(p),
                surahId: const drift.Value(67),
                scheduledReviewDate: drift.Value(DateTime.now().add(const Duration(days: 7))),
                state: drift.Value(HifzStage.has.dbValue),
                timesReviewed: const drift.Value(5),
              ),
            );
      }
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('Hifz_BestStreak', 7);

      final all = await BadgeService(db).getBadges(UserSession.defaultSessionId);
      final byId = {for (final b in all) b.id: b};

      expect(byId['hifz_first_page']!.isUnlocked, isTrue);
      expect(byId['hifz_first_has']!.isUnlocked, isTrue);
      expect(byId['hifz_mulk_surah']!.isUnlocked, isTrue);
      expect(byId['hifz_streak_7']!.isUnlocked, isTrue);
      expect(byId['hifz_amma_juz']!.isUnlocked, isFalse);
    });

    test('HifzMistakeAnalyzer extracts mistake/fading pages and clearPageMistakes cleans them', () async {
      const repo = HifzStoreRepository();
      final now = DateTime(2026, 12, 5, 10);
      await repo.recordFsrsReview(
        db: db,
        sessionId: UserSession.defaultSessionId,
        pageId: 582,
        surahId: 78,
        grade: HifzReviewGrade.hard,
        mistakeAyahs: const [3, 7],
        now: now,
      );

      final plans = await db.select(db.memorizationPlans).get();
      final snap = await repo.loadSnapshot(UserSession.defaultSessionId, now: now);
      final queue = HifzFsrsScheduler.buildDailyQueue(
        plans: plans,
        fsrsStates: snap.fsrsStates,
        todayLog: null,
        config: snap.config,
        streakDays: snap.streakDays,
        now: now,
      );

      final entries = HifzMistakeAnalyzer.extractEntries(queue);
      expect(entries.length, 1);
      expect(entries.first.pageId, 582);
      expect(entries.first.mistakeAyahs, [3, 7]);

      await repo.clearPageMistakes(UserSession.defaultSessionId, 582);
      final afterStates = await repo.loadFsrsStates(UserSession.defaultSessionId);
      expect(afterStates[582]!.mistakeAyahs, isEmpty);
    });

    test('HifzNotificationService persists settings and AppDeepLinkRouter routes hifz_reminder', () async {
      const settings = HifzReminderSettings(
        isMorningEnabled: true,
        morningTime: '05:45',
        isEveningEnabled: true,
        eveningTime: '21:15',
        isFadingAlertEnabled: true,
      );
      await HifzNotificationService.saveSettings(UserSession.defaultSessionId, settings);
      final loaded = await HifzNotificationService.loadSettings(UserSession.defaultSessionId);

      expect(loaded.isMorningEnabled, isTrue);
      expect(loaded.morningTime, '05:45');
      expect(loaded.isEveningEnabled, isTrue);
      expect(loaded.eveningTime, '21:15');
      expect(loaded.isFadingAlertEnabled, isTrue);

      final intent = AppDeepLinkRouter.resolveNotificationPayload('hifz_reminder');
      expect(intent, isNotNull);
      expect(intent!.pushRoute, '/ezber');
    });

    test('HifzWidgetSyncService builds full native widget key payload', () {
      final queue = HifzFsrsScheduler.buildDailyQueue(
        plans: [
          MemorizationPlan(
            pageId: 582,
            surahId: 78,
            scheduledReviewDate: DateTime(2026, 12, 4),
            lastReviewedDate: DateTime(2026, 12, 1),
            state: HifzStage.has.dbValue,
            timesReviewed: 5,
            easeFactor: 2.5,
            intervalDays: 7,
          ),
        ],
        fsrsStates: const {},
        todayLog: null,
        config: const HifzCurriculumConfig(),
        streakDays: 4,
        now: DateTime(2026, 12, 5, 12),
      );

      final payload = HifzWidgetSyncService.buildWidgetPayload(queue);
      expect(payload['HifzHasCount'], 1);
      expect(payload['HifzDueCount'], 1);
      expect(payload['HifzStreakDays'], 4);
      expect(payload['HifzNextPageId'], 582);
      expect(payload['HifzActionLabel'].toString(), contains('1 Tekrar Vakti'));
    });

    testWidgets('HifzMistakeNotebookScreen displays mistakes and clears them on tap', (tester) async {
      await const HifzStoreRepository().recordFsrsReview(
        db: db,
        sessionId: UserSession.defaultSessionId,
        pageId: 604,
        surahId: 112,
        grade: HifzReviewGrade.hard,
        mistakeAyahs: const [2],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
          ],
          child: const MaterialApp(home: HifzMistakeNotebookScreen()),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Sayfa 604'), findsOneWidget);
      expect(find.text('Ayet 2'), findsOneWidget);

      await tester.tap(find.text('Temizle'));
      await tester.pumpAndSettle();

      expect(find.text('Hata defteriniz tertemiz ✨'), findsOneWidget);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('HifzReminderSettingsSheet toggles switches and persists settings', (tester) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: HifzReminderSettingsSheet(
                initialSettingsOverride: HifzReminderSettings(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.descendant(
          of: find.byKey(const Key('hifz_morning_switch')),
          matching: find.byType(Switch),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const Key('hifz_reminder_save_btn')));
      await tester.pumpAndSettle();

      final loaded = await HifzNotificationService.loadSettings(UserSession.defaultSessionId);
      expect(loaded.isMorningEnabled, isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump(const Duration(milliseconds: 50));
    });

    testWidgets('HifzProgressShareSheet renders rank, health, and stage stats cleanly', (tester) async {
      final queue = HifzFsrsScheduler.buildDailyQueue(
        plans: const [],
        fsrsStates: const {},
        todayLog: null,
        config: const HifzCurriculumConfig(),
        streakDays: 3,
      );

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HifzProgressShareSheet(queue: queue),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const Key('hifz_certificate_preview_card')), findsOneWidget);
      expect(find.text('HAFIZLIK İLERLEME BERATI'), findsOneWidget);
      expect(find.text('3g'), findsOneWidget);
      expect(find.byKey(const Key('hifz_share_text_btn')), findsOneWidget);
    });
  });
}
