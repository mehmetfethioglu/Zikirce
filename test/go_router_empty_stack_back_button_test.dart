import 'dart:async';
import 'dart:io';

import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/app/router/safe_navigation.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/localization/app_localizations.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/providers/tv_mode_provider.dart';
import 'package:zikirce/core/services/quran_page_repository.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/features/gamification/providers/gamification_providers.dart';
import 'package:zikirce/features/kuran/data/mushaf_session_repository.dart';
import 'package:zikirce/features/kuran/presentation/screens/mushaf_screen.dart';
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

class _DelayedMushafSessionRepository extends MushafSessionRepository {
  _DelayedMushafSessionRepository(this.gate);

  final Completer<void> gate;
  int recordCalls = 0;

  @override
  Future<MushafFreeReadingSyncResult> recordFreeReadingProgress({
    required int delta,
    required String sessionId,
    required AppDatabase db,
  }) async {
    recordCalls++;
    await gate.future;
    return const MushafFreeReadingSyncResult(
      newTodayPages: 1,
      kuranGoal: 5,
      goalNewlyClaimed: false,
    );
  }
}

class _NoOpGamificationNotifier extends GamificationNotifier {
  _NoOpGamificationNotifier(super.ref);

  @override
  Future<void> addGold(int amount) async {}
}

GoRouter _buildTestRouter({
  required GlobalKey<NavigatorState> rootKey,
  required GlobalKey<NavigatorState> shellKey,
  String initialLocation = '/kuran',
  Widget Function(BuildContext context)? kuranBuilder,
  Widget Function(BuildContext context)? mushafBuilder,
}) {
  return GoRouter(
    navigatorKey: rootKey,
    initialLocation: initialLocation,
    routes: [
      ShellRoute(
        navigatorKey: shellKey,
        builder: (context, state, child) => Scaffold(body: child),
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Text('HOME_ROUTE'),
          ),
          GoRoute(
            path: '/kuran',
            builder: (context, state) =>
                kuranBuilder?.call(context) ?? const Text('KURAN_ROUTE'),
          ),
        ],
      ),
      GoRoute(
        path: '/mushaf',
        parentNavigatorKey: rootKey,
        builder: (context, state) =>
            mushafBuilder?.call(context) ?? const Text('MUSHAF_ROUTE'),
      ),
    ],
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SafeRootBackButtonDispatcher (ZIKIRCE-16)', () {
    testWidgets(
      'didPopRoute on empty match list does not throw StateError before mount and recovers when mounted',
      (tester) async {
        final rootKey = GlobalKey<NavigatorState>();
        final shellKey = GlobalKey<NavigatorState>();
        final router = _buildTestRouter(rootKey: rootKey, shellKey: shellKey);
        final dispatcher = SafeRootBackButtonDispatcher(router: router);
        addTearDown(router.dispose);

        // Pre-mount: currentConfiguration is RouteMatchList.empty.
        expect(router.routerDelegate.currentConfiguration.matches, isEmpty);
        final preMountHandled = await dispatcher.didPopRoute();
        expect(preMountHandled, isFalse);

        await tester.pumpWidget(
          MaterialApp.router(
            routeInformationProvider: router.routeInformationProvider,
            routeInformationParser: router.routeInformationParser,
            routerDelegate: router.routerDelegate,
            backButtonDispatcher: dispatcher,
          ),
        );
        await tester.pumpAndSettle();

        // Force an empty configuration simulating a popped root stack in release mode.
        router.routerDelegate.currentConfiguration = RouteMatchList.empty;
        expect(router.routerDelegate.currentConfiguration.matches, isEmpty);

        final mountedHandled = await dispatcher.didPopRoute();
        await tester.pumpAndSettle();

        expect(mountedHandled, isTrue);
        expect(router.routerDelegate.currentConfiguration.matches, isNotEmpty);
        expect(find.text('HOME_ROUTE'), findsOneWidget);
      },
    );
  });

  group('safePopOrGo (ZIKIRCE-16)', () {
    testWidgets(
      'double-pop protection keeps underlying ShellRoute intact and subsequent back press does not throw',
      (tester) async {
        final rootKey = GlobalKey<NavigatorState>();
        final shellKey = GlobalKey<NavigatorState>();
        BuildContext? pushedCtx;
        late final GoRouter router;
        late final SafeRootBackButtonDispatcher dispatcher;

        router = _buildTestRouter(
          rootKey: rootKey,
          shellKey: shellKey,
          kuranBuilder: (ctx) => Center(
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(ctx, rootNavigator: true).push(
                  MaterialPageRoute<void>(
                    builder: (routeCtx) {
                      pushedCtx = routeCtx;
                      return const Scaffold(body: Text('TOP_PUSHED'));
                    },
                  ),
                );
              },
              child: const Text('OPEN_TOP'),
            ),
          ),
        );
        dispatcher = SafeRootBackButtonDispatcher(router: router);
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            routeInformationProvider: router.routeInformationProvider,
            routeInformationParser: router.routeInformationParser,
            routerDelegate: router.routerDelegate,
            backButtonDispatcher: dispatcher,
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OPEN_TOP'));
        await tester.pumpAndSettle();
        expect(find.text('TOP_PUSHED'), findsOneWidget);

        final topRoute = ModalRoute.of(pushedCtx!);
        safePopOrGo(pushedCtx!, fallbackLocation: '/kuran', expectedRoute: topRoute);
        // Immediate second call during pop animation while route is no longer current.
        safePopOrGo(pushedCtx!, fallbackLocation: '/kuran', expectedRoute: topRoute);
        await tester.pumpAndSettle();

        expect(find.text('OPEN_TOP'), findsOneWidget);
        expect(router.routerDelegate.currentConfiguration.matches, isNotEmpty);

        final backResult = await dispatcher.didPopRoute();
        expect(backResult, isFalse);
        expect(router.routerDelegate.currentConfiguration.matches, isNotEmpty);
      },
    );

    testWidgets(
      'single-route fallback navigates to fallbackLocation instead of emptying matches',
      (tester) async {
        final rootKey = GlobalKey<NavigatorState>();
        final shellKey = GlobalKey<NavigatorState>();
        final router = _buildTestRouter(
          rootKey: rootKey,
          shellKey: shellKey,
          initialLocation: '/mushaf',
          mushafBuilder: (ctx) => Center(
            child: ElevatedButton(
              onPressed: () => safePopOrGo(ctx, fallbackLocation: '/kuran'),
              child: const Text('EXIT_STANDALONE'),
            ),
          ),
        );
        final dispatcher = SafeRootBackButtonDispatcher(router: router);
        addTearDown(router.dispose);

        await tester.pumpWidget(
          MaterialApp.router(
            routeInformationProvider: router.routeInformationProvider,
            routeInformationParser: router.routeInformationParser,
            routerDelegate: router.routerDelegate,
            backButtonDispatcher: dispatcher,
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('EXIT_STANDALONE'), findsOneWidget);

        await tester.tap(find.text('EXIT_STANDALONE'));
        await tester.pumpAndSettle();

        expect(find.text('KURAN_ROUTE'), findsOneWidget);
        expect(router.routerDelegate.currentConfiguration.matches, isNotEmpty);
        expect(
          router.routerDelegate.currentConfiguration.uri.path,
          equals('/kuran'),
        );
      },
    );
  });

  group('MushafScreen double-back & dispose safety (ZIKIRCE-16)', () {
    late AppDatabase db;

    setUp(() {
      const channel = MethodChannel('plugins.flutter.io/path_provider');
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
        return Directory.systemTemp.path;
      });
      SharedPreferences.setMockInitialValues({});
      db = AppDatabase(NativeDatabase.memory(), 'test_mushaf_back_button.sqlite');
    });

    tearDown(() async {
      await db.close();
    });

    testWidgets(
      'rapid back presses pop only MushafScreen, keep ShellRoute mounted, and do not log disposed-ref error',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);

        final capturedLogs = <String>[];
        final originalDebugPrint = debugPrint;
        debugPrint = (String? message, {int? wrapWidth}) {
          if (message != null) capturedLogs.add(message);
        };
        try {

        final rootKey = GlobalKey<NavigatorState>();
        final shellKey = GlobalKey<NavigatorState>();
        final router = _buildTestRouter(
          rootKey: rootKey,
          shellKey: shellKey,
          kuranBuilder: (ctx) => Center(
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(ctx, rootNavigator: true).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const MushafScreen(initialPage: 1),
                  ),
                );
              },
              child: const Text('OPEN_MUSHAF'),
            ),
          ),
        );
        final dispatcher = SafeRootBackButtonDispatcher(router: router);
        addTearDown(router.dispose);

        final exitGate = Completer<void>();
        final fakeSessionRepo = _DelayedMushafSessionRepository(exitGate);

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
              mushafSessionRepositoryProvider.overrideWithValue(fakeSessionRepo),
              gamificationNotifierProvider.overrideWith(
                (ref) => _NoOpGamificationNotifier(ref),
              ),
            ],
            child: MaterialApp.router(
              locale: const Locale('tr'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              routeInformationProvider: router.routeInformationProvider,
              routeInformationParser: router.routeInformationParser,
              routerDelegate: router.routerDelegate,
              backButtonDispatcher: dispatcher,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('OPEN_MUSHAF'));
        await tester.pumpAndSettle();
        expect(find.byType(MushafScreen), findsOneWidget);

        // Advance one page so _handleExit executes async recordMushafFreeReadingProgress.
        final pageView = tester.widget<PageView>(find.byType(PageView));
        pageView.controller!.jumpToPage(1);
        await tester.pumpAndSettle();

        // Trigger two rapid system back presses while async exit is suspended.
        final firstPop = dispatcher.didPopRoute();
        final secondPop = dispatcher.didPopRoute();
        await Future.wait([firstPop, secondPop]);
        await tester.pump();
        await tester.pump();

        expect(fakeSessionRepo.recordCalls, equals(1));
        expect(find.byType(MushafScreen), findsOneWidget);

        exitGate.complete();
        await tester.pumpAndSettle();
        await tester.pump(const Duration(seconds: 2));

        expect(find.byType(MushafScreen), findsNothing);
        expect(find.text('OPEN_MUSHAF'), findsOneWidget);
        expect(router.routerDelegate.currentConfiguration.matches, isNotEmpty);

        // Subsequent back press must not throw StateError.
        final postExitPop = await dispatcher.didPopRoute();
        expect(postExitPop, isFalse);
        expect(tester.takeException(), isNull);

        expect(
          capturedLogs.where(
            (m) => m.contains('Cannot use "ref" after the widget was disposed'),
          ),
          isEmpty,
        );
        } finally {
          debugPrint = originalDebugPrint;
        }
      },
    );
  });
}
