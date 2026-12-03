import 'dart:io';
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/localization/app_localizations.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/providers/tv_mode_provider.dart';
import 'package:zikirce/core/services/quran_page_repository.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/features/gamification/services/golden_day_service.dart';
import 'package:zikirce/features/hatim/providers/hatim_providers.dart';
import 'package:zikirce/features/kuran/presentation/screens/mushaf_screen.dart';
import 'package:zikirce/features/kuran/presentation/widgets/mushaf_hatim_auto_saver.dart';
import 'package:zikirce/features/kuran/providers/kuran_providers.dart';

QuranPageData _fakeQuranPage(int page) => QuranPageData(
      pageNo: page,
      cuzNo: ((page - 1) ~/ 20) + 1,
      arCuzNo: '١',
      arPageNo: '$page',
      mealSureLabel: 'Fâtiha',
      quranSureLabel: 'الفاتحة',
      quranAyats: const [],
      mealAyats: const [],
    );

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;
  late ProviderContainer container;

  setUp(() {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      return Directory.systemTemp.path;
    });
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory(), 'test_hatim_autosave.sqlite');
    container = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
      ],
    );
  });

  tearDown(() async {
    container.dispose();
    await db.close();
  });

  group('MushafHatimAutoSaver', () {
    test('computeAutoSaveCompletedPages maps pages safely and never auto-completes', () {
      expect(
        MushafHatimAutoSaver.computeAutoSaveCompletedPages(
          currentPage: 1,
          hatimTotalPages: 604,
        ),
        equals(0),
      );
      expect(
        MushafHatimAutoSaver.computeAutoSaveCompletedPages(
          currentPage: 2,
          hatimTotalPages: 604,
        ),
        equals(1),
      );
      expect(
        MushafHatimAutoSaver.computeAutoSaveCompletedPages(
          currentPage: 15,
          hatimTotalPages: 604,
        ),
        equals(14),
      );
      expect(
        MushafHatimAutoSaver.computeAutoSaveCompletedPages(
          currentPage: 604,
          hatimTotalPages: 604,
        ),
        equals(603),
      );
      expect(
        MushafHatimAutoSaver.computeAutoSaveCompletedPages(
          currentPage: 605,
          hatimTotalPages: 604,
        ),
        equals(603),
      );
    });

    test('rapid page turns + immediate flush persist without double-counting', () async {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = GoldenDayService.getTodayStr();
      final hatimNotifier = container.read(hatimNotifierProvider);
      await hatimNotifier.createHatim(title: 'iOS Test Hatmi', isGroup: false);
      final hatim = (await db.select(db.hatims).get()).first;

      var cloudSyncTriggers = 0;
      final autoSaver = MushafHatimAutoSaver(
        hatimId: hatim.id,
        hatimTotalPages: hatim.totalPages,
        initialCompletedPages: hatim.completedPages,
        debounceDuration: const Duration(milliseconds: 50),
        onPersistProgress: (id, target) =>
            hatimNotifier.updateHatimPageProgress(hatimId: id, targetPage: target),
        onProgressPersisted: () => cloudSyncTriggers++,
      );

      // Rapid forward turns ending at page 8 -> 7 completed pages
      autoSaver.scheduleForPage(2);
      autoSaver.scheduleForPage(5);
      autoSaver.scheduleForPage(8);

      // Simulate iOS backgrounding/close before debounce timer fires
      await autoSaver.flushImmediate(8);
      // Duplicate flush on same page must be a no-op
      await autoSaver.flushImmediate(8);
      await Future<void>.delayed(const Duration(milliseconds: 80));

      final updated = (await db.select(db.hatims).get()).first;
      expect(updated.completedPages, equals(7));
      expect(prefs.getInt('HatimTodayPages_${hatim.id}_$todayStr'), equals(7));
      expect(prefs.getInt('TodayReadPages_$todayStr'), equals(7));
      expect(prefs.getInt('TotalReadQuranPages'), equals(7));
      expect(cloudSyncTriggers, equals(1));
      expect(autoSaver.hasSavedProgressInSession, isTrue);

      autoSaver.dispose();
    });

    test('backward page turns never regress completedPages or stats', () async {
      final prefs = await SharedPreferences.getInstance();
      final todayStr = GoldenDayService.getTodayStr();
      final hatimNotifier = container.read(hatimNotifierProvider);
      await hatimNotifier.createHatim(title: 'Geri Dönüş Testi', isGroup: false);
      final hatim = (await db.select(db.hatims).get()).first;

      final autoSaver = MushafHatimAutoSaver(
        hatimId: hatim.id,
        hatimTotalPages: hatim.totalPages,
        initialCompletedPages: hatim.completedPages,
        debounceDuration: const Duration(milliseconds: 20),
        onPersistProgress: (id, target) =>
            hatimNotifier.updateHatimPageProgress(hatimId: id, targetPage: target),
      );

      autoSaver.scheduleForPage(10); // -> 9 completed
      await autoSaver.flushImmediate(10);
      autoSaver.scheduleForPage(4); // backward -> ignored
      await autoSaver.flushImmediate(4);

      final updated = (await db.select(db.hatims).get()).first;
      expect(updated.completedPages, equals(9));
      expect(prefs.getInt('HatimTodayPages_${hatim.id}_$todayStr'), equals(9));
      expect(prefs.getInt('TodayReadPages_$todayStr'), equals(9));

      autoSaver.dispose();
    });

    test('markCompleted prevents subsequent auto-saves from overwriting completion', () async {
      final hatimNotifier = container.read(hatimNotifierProvider);
      await hatimNotifier.createHatim(title: 'Tamamlanan Hatim', isGroup: false);
      final hatim = (await db.select(db.hatims).get()).first;

      var persistedCalls = 0;
      final autoSaver = MushafHatimAutoSaver(
        hatimId: hatim.id,
        hatimTotalPages: hatim.totalPages,
        initialCompletedPages: hatim.completedPages,
        onPersistProgress: (id, target) async {
          persistedCalls++;
          await hatimNotifier.updateHatimPageProgress(
            hatimId: id,
            targetPage: target,
          );
        },
      );

      await hatimNotifier.updateHatimPageProgress(
        hatimId: hatim.id,
        targetPage: hatim.totalPages,
      );
      autoSaver.markCompleted();
      autoSaver.scheduleForPage(605);
      await autoSaver.flushImmediate(605);

      expect(persistedCalls, equals(0));
      final updated = (await db.select(db.hatims).get()).first;
      expect(updated.isCompleted, isTrue);
      expect(updated.completedPages, equals(hatim.totalPages));
      autoSaver.dispose();
    });
  });

  group('MushafScreen iOS lifecycle persistence', () {
    testWidgets(
        'persists active Hatim progress on AppLifecycleState.inactive without tapping top back button',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);

      final hatimNotifier = container.read(hatimNotifierProvider);
      await hatimNotifier.createHatim(title: 'iOS Swipe Hatim', isGroup: false);
      final hatim = (await db.select(db.hatims).get()).first;

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            databaseProvider.overrideWithValue(db),
            initialIsTvModeProvider.overrideWithValue(false),
            initialSessionStateProvider.overrideWithValue(
              SessionState(
                sessions: [UserSession.defaultSession()],
                activeSessionId: UserSession.defaultSessionId,
                isLoading: false,
              ),
            ),
            quranPageDataProvider.overrideWith(
              (ref, page) async => _fakeQuranPage(page),
            ),
          ],
          child: MaterialApp(
            locale: const Locale('tr'),
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              GlobalMaterialLocalizations.delegate,
              GlobalWidgetsLocalizations.delegate,
              GlobalCupertinoLocalizations.delegate,
            ],
            home: MushafScreen(
              initialPage: 1,
              activeHatim: hatim,
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Advance to page 2 by dragging the PageView (RTL Mushaf: drag left-to-right or right-to-left? Let's verify PageView)
      final pageViewFinder = find.byType(PageView);
      expect(pageViewFinder, findsOneWidget);
      final pageView = tester.widget<PageView>(pageViewFinder);
      final controller = pageView.controller!;
      controller.jumpToPage(3); // Page 4 (0-indexed 3) -> 3 completed pages
      await tester.pumpAndSettle();

      // Simulate iOS leaving app via Home swipe / app switcher (no top back button tap)
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump();
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpAndSettle();
      await tester.pump(const Duration(seconds: 3));

      final updated = (await db.select(db.hatims).get()).first;
      expect(updated.completedPages, equals(3));
    });
  });
}
