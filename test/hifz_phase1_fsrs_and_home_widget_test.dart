import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/localization/app_localizations.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/core/theme/app_theme_colors.dart';
import 'package:zikirce/features/dashboard/presentation/widgets/bento/bento_hafizlik_card.dart';
import 'package:zikirce/features/ezber/data/hifz_store_repository.dart';
import 'package:zikirce/features/ezber/domain/hifz_fsrs_models.dart';
import 'package:zikirce/features/ezber/domain/hifz_fsrs_scheduler.dart';
import 'package:zikirce/features/ezber/presentation/widgets/hifz_ders_cetveli_dialog.dart';
import 'package:zikirce/features/ezber/presentation/widgets/talim_fsrs_rating_overlay.dart';
import 'package:zikirce/features/gamification/services/golden_day_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  group('HifzFsrsScheduler Unit Tests', () {
    test('computeRetrievability returns 1.0 at t=0, 0.90 at t=S, and decays over time', () {
      expect(
        HifzFsrsScheduler.computeRetrievability(elapsedDays: 0, stability: 10),
        equals(1.0),
      );
      expect(
        HifzFsrsScheduler.computeRetrievability(elapsedDays: 10, stability: 10),
        closeTo(0.90, 0.001),
      );
      expect(
        HifzFsrsScheduler.computeRetrievability(elapsedDays: 90, stability: 10),
        closeTo(0.50, 0.001),
      );
    });

    test('Ham -> Pismis -> Has progression requires consecutive passes and demotes on again', () {
      var stage = HifzStage.ham;
      var fsrs = const HifzFsrsState(pageId: 582);
      var clock = DateTime(2026, 12, 5, 9);

      // 1. First good review promotes Ham -> Pismis (not Has!)
      var out = HifzFsrsScheduler.scheduleReview(
        currentStage: stage,
        currentFsrs: fsrs,
        grade: HifzReviewGrade.good,
        now: clock,
      );
      expect(out.nextStage, HifzStage.pismis);
      expect(out.nextFsrs.pismisConsecutivePasses, 1);

      // 2. Complete remaining 4 Pismis passes -> promotes to Has
      stage = out.nextStage;
      fsrs = out.nextFsrs;
      for (int i = 0; i < 4; i++) {
        clock = clock.add(Duration(days: out.intervalDays));
        out = HifzFsrsScheduler.scheduleReview(
          currentStage: stage,
          currentFsrs: fsrs,
          grade: HifzReviewGrade.good,
          now: clock,
        );
        stage = out.nextStage;
        fsrs = out.nextFsrs;
      }
      expect(stage, HifzStage.has);
      expect(out.intervalDays, greaterThanOrEqualTo(7));

      // 3. Forgetting (`again`) on Has demotes to Pismis and increments lapses
      clock = clock.add(const Duration(days: 14));
      final lapseOut = HifzFsrsScheduler.scheduleReview(
        currentStage: stage,
        currentFsrs: fsrs,
        grade: HifzReviewGrade.again,
        now: clock,
      );
      expect(lapseOut.nextStage, HifzStage.pismis);
      expect(lapseOut.nextFsrs.lapses, 1);
      expect(lapseOut.nextFsrs.pismisConsecutivePasses, 0);
      expect(lapseOut.intervalDays, 1);
    });

    test('rebalanceOverdueDates spreads backlog across multiple days within dailyCap', () {
      final now = DateTime(2026, 12, 5, 10);
      final overdue = List.generate(
        10,
        (i) => HifzPageStatus(
          plan: MemorizationPlan(
            pageId: 582 + i,
            surahId: 78,
            scheduledReviewDate: now.subtract(const Duration(days: 3)),
            lastReviewedDate: now.subtract(const Duration(days: 15)),
            state: HifzStage.has.dbValue,
            timesReviewed: 6,
            easeFactor: 2.5,
            intervalDays: 10,
          ),
          fsrs: HifzFsrsState(pageId: 582 + i, stability: 8.0 - i * 0.3),
          stage: HifzStage.has,
          retrievability: 0.70 + i * 0.02,
          isDue: true,
        ),
      );

      final updates = HifzFsrsScheduler.rebalanceOverdueDates(
        overdueHasPages: overdue,
        dailyCap: 4,
        now: now,
      );

      expect(updates.length, 10);
      final distinctDays = updates.values.map((d) => '${d.year}-${d.month}-${d.day}').toSet();
      expect(distinctDays.length, 3);
    });

    test('curriculumPageSequence includes pages 601-604 for Amma and Ottoman cyclic methods', () {
      final amma = HifzFsrsScheduler.curriculumPageSequence(
        const HifzCurriculumConfig(method: HifzCurriculumMethod.ammaJuz),
      );
      final ottoman = HifzFsrsScheduler.curriculumPageSequence(
        const HifzCurriculumConfig(method: HifzCurriculumMethod.ottomanCyclic),
      );

      expect(amma.length, 23);
      expect(amma, containsAll([582, 601, 602, 603, 604]));
      expect(ottoman.length, 604);
      expect(ottoman, containsAll([1, 20, 600, 601, 602, 603, 604]));
    });
  });

  group('HifzStoreRepository & GoldenDay Integration Tests', () {
    late AppDatabase db;

    setUp(() {
      SharedPreferences.setMockInitialValues({
        'IsHafizlikRepeatGoalEnabled': true,
        'DailyEzberGoal': 1,
      });
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('recordFsrsReview persists Drift plan, HafizlikDailyLogs, streak, and Golden Day counter', () async {
      const repo = HifzStoreRepository();
      final clock = DateTime(2026, 12, 5, 11, 30);

      final outcome = await repo.recordFsrsReview(
        db: db,
        sessionId: UserSession.defaultSessionId,
        pageId: 604,
        surahId: 112,
        grade: HifzReviewGrade.good,
        now: clock,
      );

      expect(outcome.nextStage, HifzStage.pismis);

      final plan = await (db.select(db.memorizationPlans)
            ..where((t) => t.pageId.equals(604)))
          .getSingleOrNull();
      expect(plan, isNotNull);
      expect(plan!.state, HifzStage.pismis.dbValue);
      expect(plan.timesReviewed, 1);

      final log = await (db.select(db.hafizlikDailyLogs)
            ..where((t) => t.dateStr.equals('2026-12-05')))
          .getSingleOrNull();
      expect(log, isNotNull);
      expect(log!.isHamDone, isTrue);

      final goldenStatus = await GoldenDayService.checkGoldenDayStatus(
        db,
        clock,
        UserSession.defaultSessionId,
      );
      expect(goldenStatus.isEzberGoalEnabled, isTrue);
      expect(goldenStatus.todayEzberCount, greaterThanOrEqualTo(1));
      expect(goldenStatus.isEzberMet, isTrue);
    });
  });

  group('Hifz Phase 1 Widget Tests', () {
    late AppDatabase db;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets('HifzDersCetveliDialog renders 604 pages and tapping page 604 shows info strip', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: HifzDersCetveliDialog(
              statusesByPage: const {},
              onStartTalim: (_) {},
              onAddPageToPlan: (_) {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('604 Sayfa Ders Cetveli'), findsOneWidget);

      final gridScrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.byTooltip('Sayfa 604'),
        300,
        scrollable: gridScrollable,
      );
      await tester.tap(find.byTooltip('Sayfa 604'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Sayfa 604'), findsWidgets);
      expect(find.text('Talim Başlat'), findsOneWidget);
      expect(find.text('Plana Ekle'), findsOneWidget);
    });

    testWidgets('TalimFsrsRatingOverlay hides fake 100% in voice mode and offers 4 FSRS grades', (tester) async {
      HifzReviewGrade? chosen;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: TalimFsrsRatingOverlay(
              pageNumber: 582,
              hasObjectiveScore: false,
              objectiveScore: 0,
              currentStage: HifzStage.ham,
              currentFsrs: const HifzFsrsState(pageId: 582),
              cardBg: Colors.white,
              primaryTextColor: Colors.black87,
              secondaryTextColor: Colors.black54,
              onSelectGrade: (g) => chosen = g,
              onExitWithoutSaving: () {},
            ),
          ),
        ),
      );

      expect(find.textContaining('%100'), findsNothing);
      expect(find.text('Unuttum'), findsOneWidget);
      expect(find.text('Zorlandım'), findsOneWidget);
      expect(find.text('Akıcı'), findsOneWidget);
      expect(find.text('Hıfz-ı Kâmil'), findsOneWidget);

      await tester.tap(find.text('Akıcı'));
      expect(chosen, HifzReviewGrade.good);
    });

    testWidgets('BentoHafizlikCard renders cleanly in light and dark themes without overflow', (tester) async {
      for (final entry in [
        (AppThemeColors.greenLight, Brightness.light),
        (AppThemeColors.dark, Brightness.dark),
      ]) {
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
            ],
            child: MaterialApp(
              locale: const Locale('tr'),
              theme: ThemeData(brightness: entry.$2, extensions: [entry.$1]),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(
                body: Padding(
                  padding: EdgeInsets.all(16),
                  child: BentoHafizlikCard(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.byKey(const Key('bento_hafizlik_card')), findsOneWidget);
        expect(find.text('Hafızlık Rahlesi'), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 50));
      }
    });
  });
}
