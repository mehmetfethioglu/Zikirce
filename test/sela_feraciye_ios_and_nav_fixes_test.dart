import 'dart:io';

import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:zikirce/app/router/main_scaffold_nav_shell.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/localization/app_localizations.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/services/local_notification_channels.dart';
import 'package:zikirce/core/services/local_notification_special_weekly.dart';
import 'package:zikirce/core/services/prayer_times_service.dart';
import 'package:zikirce/core/services/prayer_tracking_service.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/core/theme/app_theme_colors.dart';
import 'package:zikirce/features/namaz_vakitleri/presentation/screens/prayer_times_screen.dart';
import 'package:zikirce/features/namaz_vakitleri/presentation/screens/spiritual_virtue_screen.dart';
import 'package:zikirce/features/namaz_vakitleri/presentation/widgets/prayer_notification_settings_sheet.dart';
import 'package:zikirce/features/namaz_vakitleri/providers/prayer_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    PrayerTimesService.skipNetworkForTesting = true;
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
  });

  group('SpiritualVirtueScreen full-page behavior', () {
    testWidgets(
      'PrayerNotificationSettingsSheet.showVirtueSheet opens full-screen Scaffold with AppBar, switches tabs, and pops',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              locale: const Locale('tr'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: ThemeData(
                brightness: Brightness.light,
                extensions: const [AppThemeColors.greenLight],
              ),
              home: Builder(
                builder: (context) => Scaffold(
                  body: Center(
                    child: ElevatedButton(
                      key: const Key('open_virtue_btn'),
                      onPressed: () =>
                          PrayerNotificationSettingsSheet.showVirtueSheet(
                        context,
                      ),
                      child: const Text('Open Virtue'),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('open_virtue_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(SpiritualVirtueScreen), findsOneWidget);
        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text('Feraciye Duası & Salâ Fazileti'), findsOneWidget);
        expect(find.text('Feraciye Duasını Sesli Dinle'), findsOneWidget);

        await tester.tap(find.text('🕌 Perşembe & Cuma Salâsı'));
        await tester.pumpAndSettle();

        expect(find.text('Cuma & Perşembe Salâsını Dinle'), findsOneWidget);

        await tester.tap(find.byType(BackButton));
        await tester.pumpAndSettle();

        expect(find.byType(SpiritualVirtueScreen), findsNothing);
        expect(find.byKey(const Key('open_virtue_btn')), findsOneWidget);
      },
    );
  });

  group('PrayerTimesScreen removes Sela & Feraciye card', () {
    late AppDatabase db;

    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    Widget buildHarness(Widget child) {
      return ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(db),
          activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
          timeTickerStreamProvider.overrideWith(
            (ref) => Stream.value(DateTime(2026, 12, 1, 10, 0)),
          ),
          prayerTimingsProvider.overrideWith(
            (ref) async => PrayerTimesService.calculateOfflinePrayerTimes(
              'İstanbul',
              DateTime(2026, 12, 1),
            ),
          ),
          todayPrayersProvider.overrideWith((ref) async => const []),
          pendingPastDaysProvider.overrideWith(
            (ref) async => const PastDaysCheckResult(
              recentDays: [],
              olderDates: [],
            ),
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
          theme: ThemeData(
            brightness: Brightness.light,
            extensions: const [AppThemeColors.greenLight],
          ),
          home: child,
        ),
      );
    }

    testWidgets(
      'does not render Feraciye & Cuma Salası banner on narrow or wide layouts',
      (tester) async {
        tester.view.physicalSize = const Size(390, 844);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildHarness(const PrayerTimesScreen()));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Feraciye Duası & Cuma Salâsı'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 500));

        tester.view.physicalSize = const Size(820, 900);
        await tester.pumpWidget(buildHarness(const PrayerTimesScreen()));
        await tester.pump(const Duration(milliseconds: 200));

        expect(find.text('Feraciye Duası & Cuma Salâsı'), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 500));
      },
    );
  });

  group('iOS Sela & Feraciye notifications & sound bundling', () {
    test(
      'computeNextSpecialWeeklyDateTime always schedules next Thursday/Friday from any weekday',
      () {
        // Test from Saturday (weekday 6), Sunday (7), Monday (1), Thursday before & after, Friday before & after.
        final testDays = [
          tz.TZDateTime(tz.local, 2026, 12, 5, 10, 0), // Saturday
          tz.TZDateTime(tz.local, 2026, 12, 6, 10, 0), // Sunday
          tz.TZDateTime(tz.local, 2026, 12, 7, 10, 0), // Monday
          tz.TZDateTime(tz.local, 2026, 12, 3, 17, 0), // Thursday before 17:15
          tz.TZDateTime(tz.local, 2026, 12, 3, 18, 0), // Thursday after 17:15
          tz.TZDateTime(tz.local, 2026, 12, 4, 11, 30), // Friday before 12:15
          tz.TZDateTime(tz.local, 2026, 12, 4, 13, 0), // Friday after 12:15
        ];

        for (final now in testDays) {
          final nextThu = computeNextSpecialWeeklyDateTime(
            now: now,
            targetWeekday: DateTime.thursday,
            resolveTargetForDate: (d) =>
                tz.TZDateTime(tz.local, d.year, d.month, d.day, 17, 15),
          );
          expect(nextThu.weekday, DateTime.thursday);
          expect(nextThu.isAfter(now), isTrue);
          expect(nextThu.difference(now).inDays, lessThanOrEqualTo(7));

          final nextFri = computeNextSpecialWeeklyDateTime(
            now: now,
            targetWeekday: DateTime.friday,
            resolveTargetForDate: (d) =>
                tz.TZDateTime(tz.local, d.year, d.month, d.day, 12, 15),
          );
          expect(nextFri.weekday, DateTime.friday);
          expect(nextFri.isAfter(now), isTrue);
          expect(nextFri.difference(now).inDays, lessThanOrEqualTo(7));
        }
      },
    );

    test(
      'resolveNotificationChannelConfig & createNotificationDetails set iOS sound and presentation flags',
      () {
        final selaCfg = resolveNotificationChannelConfig('Salâ Sesi');
        final feraciyeCfg = resolveNotificationChannelConfig('Feraciye Duası');
        final ezanCfg = resolveNotificationChannelConfig('Ezan Sesi');

        expect(selaCfg.darwinSound, 'sela.wav');
        expect(feraciyeCfg.darwinSound, 'feraciye.wav');
        expect(ezanCfg.darwinSound, 'ezan.wav');

        final selaDetails = createNotificationDetails(
          config: selaCfg,
          title: 'Cuma Salâsı',
        );
        expect(selaDetails.iOS?.presentAlert, isTrue);
        expect(selaDetails.iOS?.presentBanner, isTrue);
        expect(selaDetails.iOS?.presentList, isTrue);
        expect(selaDetails.iOS?.presentBadge, isTrue);
        expect(selaDetails.iOS?.presentSound, isTrue);
        expect(selaDetails.iOS?.sound, 'sela.wav');
      },
    );

    test('Xcode project bundles ezan.wav, sela.wav, and feraciye.wav', () {
      final pbxproj =
          File('ios/Runner.xcodeproj/project.pbxproj').readAsStringSync();
      for (final fileName in ['ezan.wav', 'sela.wav', 'feraciye.wav']) {
        expect(pbxproj.contains('/* $fileName */'), isTrue);
        expect(pbxproj.contains('/* $fileName in Resources */'), isTrue);
      }

      final appDelegate = File('ios/Runner/AppDelegate.swift').readAsStringSync();
      expect(
        appDelegate.contains('UNUserNotificationCenter.current().delegate'),
        isTrue,
      );
    });
  });

  group('MainScaffoldWithNavBar Home button pops nested routes', () {
    testWidgets(
      'tapping Home button on an imperatively pushed page inside ShellRoute pops back to Home',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final rootKey = GlobalKey<NavigatorState>();
        final shellKey = GlobalKey<NavigatorState>();

        final router = GoRouter(
          navigatorKey: rootKey,
          initialLocation: '/',
          routes: [
            ShellRoute(
              navigatorKey: shellKey,
              builder: (context, state, child) {
                return MainScaffoldWithNavBar(
                  state: state,
                  shellNavigatorKey: shellKey,
                  child: child,
                );
              },
              routes: [
                GoRoute(
                  path: '/',
                  builder: (context, _) => Scaffold(
                    body: Center(
                      child: ElevatedButton(
                        key: const Key('push_shield_btn'),
                        onPressed: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => const Scaffold(
                                body: Center(child: Text('Seri Detayları')),
                              ),
                            ),
                          );
                        },
                        child: const Text('Ana Ekran Marker'),
                      ),
                    ),
                  ),
                ),
                GoRoute(
                  path: '/zikir',
                  builder: (_, __) => const Scaffold(body: Text('Zikir')),
                ),
                GoRoute(
                  path: '/irfan',
                  builder: (_, __) => const Scaffold(body: Text('Irfan')),
                ),
                GoRoute(
                  path: '/namaz',
                  builder: (_, __) => const Scaffold(body: Text('Namaz')),
                ),
                GoRoute(
                  path: '/kuran',
                  builder: (_, __) => const Scaffold(body: Text('Kuran')),
                ),
              ],
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp.router(
              locale: const Locale('tr'),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              theme: ThemeData(
                brightness: Brightness.light,
                extensions: const [AppThemeColors.greenLight],
              ),
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('push_shield_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Seri Detayları'), findsOneWidget);
        expect(find.text('Ana Ekran Marker'), findsNothing);

        await tester.tap(find.byTooltip('Ana Sayfa'));
        await tester.pumpAndSettle();

        expect(find.text('Seri Detayları'), findsNothing);
        expect(find.text('Ana Ekran Marker'), findsOneWidget);
      },
    );
  });
}
