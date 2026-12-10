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
import 'package:zikirce/core/services/changelog_service.dart';
import 'package:zikirce/core/services/local_notification_service.dart';
import 'package:zikirce/core/services/prayer_times_service.dart';
import 'package:zikirce/core/services/prayer_tracking_service.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/core/theme/app_theme_colors.dart';
import 'package:zikirce/features/dashboard/domain/home_quick_card_id.dart';
import 'package:zikirce/features/dashboard/presentation/screens/bismillah_dashboard_screen.dart';
import 'package:zikirce/features/dashboard/presentation/widgets/bento/home_quick_access_ribbon.dart';
import 'package:zikirce/features/dashboard/presentation/widgets/bento/home_quick_cards_customize_sheet.dart';
import 'package:zikirce/features/namaz_vakitleri/providers/prayer_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUpAll(() {
    drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  });

  setUp(() {
    LocalNotificationService.consumeInitialPrayerNotificationTap();
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    SharedPreferences.setMockInitialValues(<String, Object>{
      'Changelog_LastSeenVersionCode': ChangelogService.effectiveVersionCode,
      'LastProcessedKazaDate': todayStr,
      'SabahNotificationEnabled': false,
      'OgleNotificationEnabled': false,
      'ÖğleNotificationEnabled': false,
      'IkindiNotificationEnabled': false,
      'İkindiNotificationEnabled': false,
      'AksamNotificationEnabled': false,
      'AkşamNotificationEnabled': false,
      'YatsiNotificationEnabled': false,
      'YatsıNotificationEnabled': false,
    });
    db = AppDatabase(NativeDatabase.memory());
  });

  tearDown(() async {
    LocalNotificationService.consumeInitialPrayerNotificationTap();
    await db.close();
  });

  Widget buildHarness({
    required Widget child,
    AppThemeColors themeColors = AppThemeColors.greenLight,
    Brightness brightness = Brightness.light,
  }) {
    return ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
        timeTickerStreamProvider.overrideWith(
          (ref) => Stream.value(DateTime.now()),
        ),
        prayerTimingsProvider.overrideWith(
          (ref) async => PrayerTimesService.calculateOfflinePrayerTimes(
            'İstanbul',
            DateTime.now(),
          ),
        ),
        pendingPastDaysProvider.overrideWith(
          (ref) async => const PastDaysCheckResult(
            recentDays: [],
            olderDates: [],
          ),
        ),
      ],
      child: MaterialApp(
        locale: const Locale('tr'),
        theme: ThemeData(
          brightness: brightness,
          extensions: [themeColors],
        ),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        home: child,
      ),
    );
  }

  Future<void> disposeTree(WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox.shrink());
    await tester.pump(const Duration(milliseconds: 50));
  }

  group('HomeQuickCardId Domain Unit Tests', () {
    test('sanitizeSelection returns defaults when null or empty and deduplicates valid keys', () {
      expect(
        HomeQuickCardId.sanitizeSelection(null),
        [HomeQuickCardId.kaza, HomeQuickCardId.qibla, HomeQuickCardId.goals],
      );
      expect(
        HomeQuickCardId.sanitizeSelection(const <String>[]),
        [HomeQuickCardId.kaza, HomeQuickCardId.qibla, HomeQuickCardId.goals],
      );
      expect(
        HomeQuickCardId.sanitizeSelection(
          const ['ezber', 'qibla', 'hafizlik', 'unknown_key', 'qibla'],
        ),
        [HomeQuickCardId.hafizlik, HomeQuickCardId.qibla],
      );
    });
  });

  group('Home Quick-Access 3-Up & Customizable Cards Widget Tests', () {
    testWidgets(
      'Default ribbon shows 3 cards horizontally (kaza, qibla, goals) and removes bottom BentoHafizlikCard',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildHarness(child: const BismillahDashboardScreen()),
        );
        await tester.pump(const Duration(milliseconds: 300));

        expect(tester.takeException(), isNull);
        expect(find.byType(HomeQuickAccessRibbon), findsOneWidget);
        expect(find.byKey(const Key('bento_hafizlik_card')), findsNothing);
        expect(find.byKey(const Key('home_quick_access_kaza')), findsOneWidget);
        expect(find.byKey(const Key('home_quick_access_qibla')), findsOneWidget);
        expect(find.byKey(const Key('home_quick_access_goals')), findsOneWidget);
        expect(find.byKey(const Key('home_quick_access_hafizlik')), findsNothing);
        expect(
          find.byKey(const Key('home_quick_access_customize_btn')),
          findsOneWidget,
        );

        final ribbonRect = tester.getRect(find.byType(HomeQuickAccessRibbon));
        final kazaRect =
            tester.getRect(find.byKey(const Key('home_quick_access_kaza')));
        final qiblaRect =
            tester.getRect(find.byKey(const Key('home_quick_access_qibla')));
        final goalsRect =
            tester.getRect(find.byKey(const Key('home_quick_access_goals')));

        expect(kazaRect.top, closeTo(qiblaRect.top, 2.0));
        expect(qiblaRect.top, closeTo(goalsRect.top, 2.0));
        expect(kazaRect.right, lessThan(qiblaRect.left));
        expect(qiblaRect.right, lessThan(goalsRect.left));
        expect(goalsRect.right, lessThanOrEqualTo(ribbonRect.right));

        await disposeTree(tester);
      },
    );

    testWidgets(
      'Customize sheet adds Hafizlik, removes Qibla, prevents removing last card, and resets to defaults',
      (tester) async {
        tester.view.physicalSize = const Size(393, 852);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(() {
          tester.view.resetPhysicalSize();
          tester.view.resetDevicePixelRatio();
        });

        await tester.pumpWidget(
          buildHarness(child: const BismillahDashboardScreen()),
        );
        await tester.pump(const Duration(milliseconds: 300));

        await tester.tap(find.byKey(const Key('home_quick_access_customize_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(HomeQuickCardsCustomizeSheet), findsOneWidget);

        // Add Hafizlik card
        final addHafizlikFinder =
            find.byKey(const Key('quick_card_toggle_hafizlik'));
        await tester.ensureVisible(addHafizlikFinder);
        await tester.pumpAndSettle();
        await tester.tap(addHafizlikFinder);
        await tester.pumpAndSettle();

        // Remove Qibla card (scroll back up inside the sheet first)
        final removeQiblaFinder =
            find.byKey(const Key('quick_card_toggle_qibla'));
        await tester.ensureVisible(removeQiblaFinder);
        await tester.pumpAndSettle();
        await tester.tap(removeQiblaFinder);
        await tester.pumpAndSettle();

        // Close sheet and verify ribbon reflects [kaza, goals, hafizlik]
        await tester.tap(find.text('Tamam'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('home_quick_access_kaza')), findsOneWidget);
        expect(find.byKey(const Key('home_quick_access_goals')), findsOneWidget);
        expect(
          find.byKey(const Key('home_quick_access_hafizlik')),
          findsOneWidget,
        );
        expect(find.byKey(const Key('home_quick_access_qibla')), findsNothing);

        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getStringList('home_quick_cards_v1'),
          ['kaza', 'goals', 'hafizlik'],
        );

        // Reopen and remove down to 1 card, verify minimum 1 card guard
        await tester.tap(find.byKey(const Key('home_quick_access_customize_btn')));
        await tester.pumpAndSettle();
        final removeGoalsFinder =
            find.byKey(const Key('quick_card_toggle_goals'));
        await tester.ensureVisible(removeGoalsFinder);
        await tester.tap(removeGoalsFinder);
        await tester.pumpAndSettle();
        final removeHafizlikFinder =
            find.byKey(const Key('quick_card_toggle_hafizlik'));
        await tester.ensureVisible(removeHafizlikFinder);
        await tester.tap(removeHafizlikFinder);
        await tester.pumpAndSettle();

        // Attempt to remove final remaining card (kaza) — button is disabled
        final removeKazaFinder =
            find.byKey(const Key('quick_card_toggle_kaza'));
        await tester.ensureVisible(removeKazaFinder);
        await tester.tap(removeKazaFinder);
        await tester.pumpAndSettle();
        expect(
          prefs.getStringList('home_quick_cards_v1'),
          ['kaza'],
        );

        // Reset to defaults
        await tester.tap(find.byKey(const Key('home_quick_cards_reset_btn')));
        await tester.pumpAndSettle();
        expect(
          prefs.getStringList('home_quick_cards_v1'),
          ['kaza', 'qibla', 'goals'],
        );

        await tester.tap(find.text('Tamam'));
        await tester.pumpAndSettle();

        expect(find.byKey(const Key('home_quick_access_kaza')), findsOneWidget);
        expect(find.byKey(const Key('home_quick_access_qibla')), findsOneWidget);
        expect(find.byKey(const Key('home_quick_access_goals')), findsOneWidget);
        expect(find.byKey(const Key('home_quick_access_hafizlik')), findsNothing);

        await disposeTree(tester);
      },
    );

    testWidgets(
      'Ribbon renders without overflow across 360x740 and 393x852 in light/dark themes with all 8 cards',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{
          'Changelog_LastSeenVersionCode': ChangelogService.effectiveVersionCode,
          'home_quick_cards_v1': HomeQuickCardId.values
              .map((c) => c.storageKey)
              .toList(growable: false),
        });

        for (final entry in const [
          (Size(360, 740), AppThemeColors.greenLight, Brightness.light),
          (Size(393, 852), AppThemeColors.dark, Brightness.dark),
        ]) {
          tester.view.physicalSize = entry.$1;
          tester.view.devicePixelRatio = 1.0;

          await tester.pumpWidget(
            buildHarness(
              child: const BismillahDashboardScreen(),
              themeColors: entry.$2,
              brightness: entry.$3,
            ),
          );
          await tester.pump(const Duration(milliseconds: 300));

          expect(tester.takeException(), isNull);
          expect(find.byType(HomeQuickAccessRibbon), findsOneWidget);
          expect(find.byKey(const Key('home_quick_access_kaza')), findsOneWidget);

          await disposeTree(tester);
        }

        tester.view.resetPhysicalSize();
        tester.view.resetDevicePixelRatio();
      },
    );
  });
}
