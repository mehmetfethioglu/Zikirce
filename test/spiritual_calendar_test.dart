import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/app/router/app_deep_link_router.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/localization/app_localizations.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/services/google_drive_auth_helper.dart';
import 'package:zikirce/core/services/google_drive_restore_settings.dart';
import 'package:zikirce/core/services/google_drive_settings_exporter.dart';
import 'package:zikirce/core/services/prayer_times_service.dart';
import 'package:zikirce/core/services/prayer_tracking_service.dart';
import 'package:zikirce/core/services/widget_seasonal_sync_helper.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/core/theme/app_theme_colors.dart';
import 'package:zikirce/core/utils/hijri_calendar.dart';
import 'package:zikirce/features/namaz_vakitleri/data/spiritual_season_tracker_storage.dart';
import 'package:zikirce/features/namaz_vakitleri/domain/models/religious_calendar_models.dart';
import 'package:zikirce/features/namaz_vakitleri/presentation/screens/prayer_times_screen.dart';
import 'package:zikirce/features/namaz_vakitleri/presentation/widgets/seasonal_hero_card.dart';
import 'package:zikirce/features/namaz_vakitleri/presentation/widgets/today_prayers_card.dart';
import 'package:zikirce/features/namaz_vakitleri/providers/prayer_providers.dart';
import 'package:zikirce/features/namaz_vakitleri/providers/spiritual_calendar_providers.dart';
import 'package:zikirce/features/namaz_vakitleri/services/religious_calendar_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    PrayerTimesService.skipNetworkForTesting = true;
  });

  group('ReligiousCalendarService & Hijri Offset', () {
    test('Detects 10 Dec 2026 Üç Aylar & Regaip with 9 days remaining on 1 Dec 2026', () {
      final overview = ReligiousCalendarService.getOverview(
        DateTime(2026, 12, 1, 10, 0),
      );
      expect(overview.seasonKind, SpiritualSeasonKind.regular);
      expect(overview.daysUntilNextReligiousDay, 9);
      expect(overview.nextReligiousDay.date, DateTime(2026, 12, 10));
      expect(overview.threeMonthsStatus.isActive, isFalse);
      expect(overview.threeMonthsStatus.daysUntilStart, 9);
    });

    test('Detects Three Months active phases (Recep, Şaban) and Ramadan last 10 odd nights', () {
      final recepOverview = ReligiousCalendarService.getOverview(
        DateTime(2026, 12, 15, 12, 0),
      );
      expect(recepOverview.seasonKind, SpiritualSeasonKind.threeMonths);
      expect(recepOverview.threeMonthsStatus.isActive, isTrue);
      expect(recepOverview.threeMonthsStatus.currentMonthIndex, 1);

      final sabanOverview = ReligiousCalendarService.getOverview(
        DateTime(2027, 1, 15, 12, 0),
      );
      expect(sabanOverview.seasonKind, SpiritualSeasonKind.threeMonths);
      expect(sabanOverview.threeMonthsStatus.currentMonthIndex, 2);

      // 8 Feb 2027 = Day 1 of Ramadan; +26 days = 6 Mar 2027 = Day 27 (last 10 & odd)
      final ramadanOverview = ReligiousCalendarService.getOverview(
        DateTime(2027, 3, 6, 12, 0),
      );
      expect(ramadanOverview.seasonKind, SpiritualSeasonKind.ramadan);
      expect(ramadanOverview.ramadanStatus.isActive, isTrue);
      expect(ramadanOverview.ramadanStatus.currentDay, 27);
      expect(ramadanOverview.ramadanStatus.isLastTenNights, isTrue);
      expect(ramadanOverview.ramadanStatus.isOddNight, isTrue);
    });

    test('HijriDate.fromGregorian respects ±1 offsetDays and English formatting', () {
      final base = HijriDate.fromGregorian(DateTime(2026, 12, 10));
      final plusOne = HijriDate.fromGregorian(DateTime(2026, 12, 10), offsetDays: 1);
      final minusOne = HijriDate.fromGregorian(DateTime(2026, 12, 10), offsetDays: -1);

      expect(plusOne.day != base.day || plusOne.month != base.month, isTrue);
      expect(minusOne.day != base.day || minusOne.month != base.month, isTrue);
      expect(base.format(isTurkish: false), isNotEmpty);

      final shiftedOverview = ReligiousCalendarService.getOverview(
        DateTime(2026, 12, 11),
        hijriOffsetDays: 1,
      );
      expect(shiftedOverview.nextReligiousDay.date, DateTime(2026, 12, 11));
    });

    test('WidgetSeasonalSyncHelper & AppDeepLinkRouter persist seasonal widget keys and ?tab=2 route', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{
        'HijriDateOffsetDays': 0,
      });
      final timings = PrayerTimesService.calculateOfflinePrayerTimes(
        'İstanbul',
        DateTime(2026, 12, 1),
      );
      await WidgetSeasonalSyncHelper.syncSeasonalData(
        city: 'İstanbul',
        timings: timings,
        nowOverride: DateTime(2026, 12, 1, 10, 0),
      );
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('SeasonalMode'), 'regular');
      expect(prefs.getString('NextSpecialDayTitle'), isNotEmpty);
      expect(prefs.getInt('NextSpecialDayDaysLeft'), 9);
      expect(prefs.getString('RamadanImsak'), timings.fajr);
      expect(prefs.getString('RamadanIftar'), timings.maghrib);
      expect(prefs.getInt('HijriOffsetDays'), 0);

      final intent = AppDeepLinkRouter.resolveWidgetUri(
        Uri.parse('zikirce://namaz?tab=2'),
      );
      expect(intent, isNotNull);
      expect(intent!.baseRoute, '/namaz?tab=2');
    });

    test('2026-12-10 collision preserves both Üç Aylar & Regaip and eve Maghrib check', () {
      final dec10 = ReligiousCalendarService.getOverview(
        DateTime(2026, 12, 10, 10, 0),
      );
      expect(dec10.hijriDate.format(), equals('1 Recep 1448'));
      expect(dec10.nextReligiousDay.hijriLabelTr, equals('1 Recep 1448'));
      expect(dec10.coincidingNextDays.length, 2);
      final combined = dec10.combinedNextTitle(true);
      expect(combined, contains('Üç Ayların Başlangıcı'));
      expect(combined, contains('Regaip Kandili'));
      expect(dec10.isSpecialDayTonight, isTrue);

      final eveNight = ReligiousCalendarService.getOverview(
        DateTime(2026, 12, 9, 19, 0),
      );
      expect(eveNight.coincidingNextDays.length, 2);
      expect(eveNight.isSpecialDayTonight, isTrue);
    });
  });

  group('PrayerTimesScreen Redesign Widget Tests', () {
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
          spiritualCalendarOverviewProvider.overrideWithValue(
            ReligiousCalendarService.getOverview(DateTime(2026, 12, 1, 10, 0)),
          ),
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
          theme: ThemeData(
            brightness: Brightness.light,
            extensions: const [AppThemeColors.greenLight],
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

    testWidgets(
      'Renders SeasonalHeroCard & SpiritualCalendarHubCard without TodayPrayersCard at 320x740 and 768x900',
      (tester) async {
        tester.view.physicalSize = const Size(320, 740);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(buildHarness(const PrayerTimesScreen()));
        await tester.pump(const Duration(milliseconds: 200));

        expect(tester.takeException(), isNull);
        expect(find.byType(TodayPrayersCard), findsNothing);
        expect(find.byKey(const Key('seasonal_hero_card')), findsOneWidget);
        expect(find.byKey(const Key('spiritual_calendar_hub')), findsOneWidget);
        await tester.scrollUntilVisible(
          find.byKey(const Key('qibla_finder_card')),
          300,
          scrollable: find.byType(Scrollable).first,
        );
        expect(find.byKey(const Key('qibla_finder_card')), findsOneWidget);
        expect(find.byKey(const Key('prayer_times_two_pane')), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1000));

        tester.view.physicalSize = const Size(768, 900);
        await tester.pumpWidget(buildHarness(const PrayerTimesScreen()));
        await tester.pump(const Duration(milliseconds: 200));

        expect(tester.takeException(), isNull);
        expect(find.byType(TodayPrayersCard), findsNothing);
        expect(find.byKey(const Key('prayer_times_two_pane')), findsOneWidget);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1000));
      },
    );

    testWidgets(
      'SeasonalHeroCard renders without broken Turkish suffix and includes coinciding occasions',
      (tester) async {
        final fakeThreeMonthsNow = DateTime(2026, 12, 11, 12, 0);
        final overview = ReligiousCalendarService.getOverview(fakeThreeMonthsNow);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              databaseProvider.overrideWithValue(db),
              activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
              spiritualCalendarOverviewProvider.overrideWithValue(overview),
              timeTickerStreamProvider.overrideWith(
                (ref) => Stream.value(fakeThreeMonthsNow),
              ),
              prayerTimingsProvider.overrideWith(
                (ref) async => PrayerTimesService.calculateOfflinePrayerTimes(
                  'İstanbul',
                  fakeThreeMonthsNow,
                ),
              ),
            ],
            child: MaterialApp(
              locale: const Locale('tr'),
              theme: ThemeData(
                brightness: Brightness.light,
                extensions: const [AppThemeColors.greenLight],
              ),
              localizationsDelegates: const [
                AppLocalizations.delegate,
                GlobalMaterialLocalizations.delegate,
                GlobalWidgetsLocalizations.delegate,
                GlobalCupertinoLocalizations.delegate,
              ],
              supportedLocales: AppLocalizations.supportedLocales,
              home: const Scaffold(body: SeasonalHeroCard()),
            ),
          ),
        );
        await tester.pump();
        expect(find.textContaining("'ne"), findsNothing);
        expect(find.textContaining('Miraç Kandili —'), findsOneWidget);
        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pump(const Duration(milliseconds: 1000));
      },
    );

    test('Google Drive export/restore merges SpiritualSeasonSettings without data loss', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final prefs = await SharedPreferences.getInstance();
      const sp = GoogleDriveBackupPrefsHelper('default_user');

      await SpiritualSeasonTrackerStorage.save(
        'default_user',
        const SpiritualSeasonPreferences(
          hijriOffsetDays: 1,
          isReligiousDayRemindersEnabled: true,
          isSahurReminderEnabled: true,
          sahurMinutesBefore: 45,
          voluntaryFastDates: {'2026-12-10'},
          threeMonthsChecklistIds: {'2026-12-10_tm_dua'},
          ramadanLogs: {
            '2027-02-08': RamadanDayLog(
              dateStr: '2027-02-08',
              fastStatus: RamadanFastStatus.fasted,
              teravihDone: true,
            ),
          },
          fitrePersonCount: 3,
          fitreDailyAmount: 350.0,
        ),
      );

      final exported = await exportGoogleDriveAppSettings(
        db: db,
        sp: sp,
        prefs: prefs,
        sfx: '',
        todayStr: '2026-12-10',
        userDisplayName: 'Test',
        hatims: const [],
        badges: const [],
        curDiamonds: 0,
        curGold: 0,
      );
      expect(exported['SpiritualSeasonSettings'], isA<Map<String, dynamic>>());

      await SpiritualSeasonTrackerStorage.save(
        'default_user',
        const SpiritualSeasonPreferences(
          voluntaryFastDates: {'2026-12-14'},
          ramadanLogs: {
            '2027-02-08': RamadanDayLog(
              dateStr: '2027-02-08',
              mukabeleDone: true,
            ),
          },
        ),
      );

      const restorer = GoogleDriveSettingsRestorer(sp: sp);
      await restorer.restorePostTableSettings(
        data: {'AppSettings': exported},
        prefs: prefs,
      );

      final merged = await SpiritualSeasonTrackerStorage.load('default_user');
      expect(merged.hijriOffsetDays, 1);
      expect(merged.isReligiousDayRemindersEnabled, isTrue);
      expect(merged.isSahurReminderEnabled, isTrue);
      expect(merged.voluntaryFastDates, containsAll(['2026-12-10', '2026-12-14']));
      expect(merged.threeMonthsChecklistIds, contains('2026-12-10_tm_dua'));
      expect(merged.ramadanLogs['2027-02-08']?.fastStatus, RamadanFastStatus.fasted);
      expect(merged.ramadanLogs['2027-02-08']?.teravihDone, isTrue);
      expect(merged.ramadanLogs['2027-02-08']?.mukabeleDone, isTrue);
      expect(merged.fitrePersonCount, 3);
      expect(merged.fitreDailyAmount, 350.0);
    });
  });
}
