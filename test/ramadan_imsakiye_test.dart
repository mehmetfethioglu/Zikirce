import 'package:drift/drift.dart' as drift;
import 'package:drift/native.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/providers/database_provider.dart';
import 'package:zikirce/core/services/prayer_times_service.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/core/theme/app_theme_colors.dart';
import 'package:zikirce/features/namaz_vakitleri/domain/models/religious_calendar_models.dart';
import 'package:zikirce/features/namaz_vakitleri/presentation/widgets/ramadan_companion_cards.dart';
import 'package:zikirce/features/namaz_vakitleri/providers/spiritual_calendar_providers.dart';
import 'package:zikirce/features/namaz_vakitleri/services/ramadan_imsakiye_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    drift.driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    PrayerTimesService.skipNetworkForTesting = true;
  });

  group('RamadanImsakiyeService', () {
    final sampleTimings = PrayerTimings(
      fajr: '05:30',
      sunrise: '07:00',
      dhuhr: '13:00',
      asr: '16:00',
      maghrib: '18:30',
      isha: '20:00',
      date: '2027-02-10',
    );

    test('computeCountdown handles before Imsak, midday Iftar, and post-Maghrib Suhoor', () {
      final preImsak = RamadanImsakiyeService.computeCountdown(
        sampleTimings,
        DateTime(2027, 2, 10, 4, 30),
      );
      expect(preImsak.isIftarTarget, isFalse);
      expect(preImsak.targetTime, '05:30');
      expect(preImsak.formattedRemaining, '01:00:00');

      final midday = RamadanImsakiyeService.computeCountdown(
        sampleTimings,
        DateTime(2027, 2, 10, 12, 0),
      );
      expect(midday.isIftarTarget, isTrue);
      expect(midday.targetTime, '18:30');
      expect(midday.formattedRemaining, '06:30:00');
      expect(midday.progress, closeTo(0.5, 0.02));

      final postIftar = RamadanImsakiyeService.computeCountdown(
        sampleTimings,
        DateTime(2027, 2, 10, 21, 30),
      );
      expect(postIftar.isIftarTarget, isFalse);
      expect(postImsakiyeTarget(postIftar), '05:30');
      expect(postIftar.formattedRemaining, '08:00:00');
    });

    test('buildImsakiye returns 30 offline rows with Kadir night flagged', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final start = DateTime(2027, 2, 8);
      final kadir = DateTime(2027, 3, 5);
      final rows = await RamadanImsakiyeService.buildImsakiye(
        city: 'İstanbul',
        ramadanStart: start,
        totalDays: 30,
        today: DateTime(2027, 2, 10),
        kadirDate: kadir,
      );

      expect(rows.length, 30);
      expect(rows.first.ramadanDay, 1);
      expect(rows[2].isToday, isTrue);
      expect(rows.where((r) => r.isKadirNight).isNotEmpty, isTrue);
      expect(rows.every((r) => r.imsak.contains(':') && r.aksam.contains(':')), isTrue);
    });

    test('calculateFitreTotal computes personCount * dailyAmount cleanly', () {
      expect(
        RamadanImsakiyeService.calculateFitreTotal(
          personCount: 4,
          dailyAmount: 180,
        ),
        720,
      );
    });
  });

  group('Excused fast -> Kaza Oruç bridge', () {
    late AppDatabase db;

    setUp(() {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      db = AppDatabase(NativeDatabase.memory());
    });

    tearDown(() async {
      await db.close();
    });

    test('Marking excused fast increments Kaza(Oruç) by +1 and reverting decrements by -1', () async {
      final container = ProviderContainer(
        overrides: [
          databaseProvider.overrideWithValue(db),
          activeSessionProvider.overrideWithValue(UserSession.defaultSession()),
        ],
      );
      addTearDown(container.dispose);

      final notifier = container.read(spiritualSeasonProvider.notifier);
      await notifier.setRamadanFastStatus('2027-02-10', RamadanFastStatus.excused);

      var kaza = await (db.select(db.kazaPrayers)
            ..where((t) => t.prayerType.equals('Oruç')))
          .getSingleOrNull();
      expect(kaza, isNotNull);
      expect(kaza!.totalCount, 1);

      await notifier.setRamadanFastStatus('2027-02-10', RamadanFastStatus.fasted);
      kaza = await (db.select(db.kazaPrayers)
            ..where((t) => t.prayerType.equals('Oruç')))
          .getSingleOrNull();
      expect(kaza!.totalCount, 0);
    });

    testWidgets('FitreCalculatorCard supports custom amount input dialog', (tester) async {
      double? updatedAmount;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: FitreCalculatorCard(
              personCount: 2,
              dailyAmount: 240.0,
              isTr: true,
              colors: AppThemeColors.greenLight,
              onChangedPersons: (_) {},
              onChangedAmount: (v) => updatedAmount = v,
            ),
          ),
        ),
      );

      expect(find.text('480 ₺'), findsOneWidget);
      await tester.tap(find.text('Özel'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), '375');
      await tester.tap(find.text('Uygula'));
      await tester.pumpAndSettle();

      expect(updatedAmount, 375.0);
    });
  });
}

String postImsakiyeTarget(RamadanCountdownInfo info) => info.targetTime;
