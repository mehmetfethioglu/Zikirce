import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/services/prayer_times_service.dart';
import 'package:zikirce/core/services/widget_prayer_reflection_catalog.dart';
import 'package:zikirce/core/services/widget_seasonal_sync_helper.dart';
import 'package:zikirce/core/services/widget_seasonal_timetable_builder.dart';
import 'package:zikirce/core/theme/app_theme_colors.dart';
import 'package:zikirce/features/settings/presentation/widgets/widget_preview_seasonal_mocks.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  final sampleTimings = PrayerTimings(
    fajr: '05:38',
    sunrise: '07:03',
    dhuhr: '13:15',
    asr: '16:28',
    maghrib: '18:54',
    isha: '20:14',
    date: '2026-03-16',
  );

  group('WidgetSeasonalTimetableBuilder & SyncHelper', () {
    test('buildThreeDayRows marks Kadir night on Ramadan day 27', () {
      final rows = WidgetSeasonalTimetableBuilder.buildThreeDayRows(
        city: 'İstanbul',
        now: DateTime(2026, 3, 15, 14, 0),
        todayTimings: sampleTimings,
        hijriOffsetDays: 0,
        isRamadan: true,
        ramadanCurrentDay: 26,
        kadirDate: DateTime(2026, 3, 16),
        isTurkish: true,
      );

      expect(rows.length, 3);
      expect(rows[0]['isToday'], isTrue);
      expect(rows[0]['dayTag'], 'Bugün');
      expect(rows[0]['imsak'], '05:38');
      expect(rows[0]['aksam'], '18:54');
      expect(rows[1]['isKadir'], isTrue);
      expect(rows[1]['label'], '27. Gün');
    });

    test('buildHijriMonthSchedule produces 29 or 30 days plus 3 milestones and rolling rows', () {
      final sched = WidgetSeasonalTimetableBuilder.buildHijriMonthSchedule(
        city: 'İstanbul',
        now: DateTime(2026, 12, 1, 10, 0),
        hijriOffsetDays: 0,
        todayTimings: sampleTimings,
        isTurkish: true,
      );

      final days = sched['days'] as List<dynamic>;
      final milestones = sched['milestones'] as List<dynamic>;
      final rolling = sched['rollingDays'] as List<dynamic>;

      expect(days.length, inInclusiveRange(29, 30));
      expect(milestones.length, 3);
      expect(rolling.length, 3);
      expect(sched['monthName'], isNotEmpty);
      expect((sched['progressPct'] as int), inInclusiveRange(1, 100));
    });

    test('buildUpcomingReligiousDays returns 3 ordered Diyanet sacred occasions', () {
      final upcoming = WidgetSeasonalTimetableBuilder.buildUpcomingReligiousDays(
        now: DateTime(2026, 12, 1, 10, 0),
        hijriOffsetDays: 0,
        isTurkish: true,
        count: 3,
      );

      expect(upcoming.length, 3);
      for (final item in upcoming) {
        expect((item['title'] as String).isNotEmpty, isTrue);
        expect((item['shortDate'] as String).isNotEmpty, isTrue);
        expect((item['daysLeft'] as int) >= 0, isTrue);
      }
    });

    test('syncSeasonalData persists rich JSON schedules and voluntary fast count', () async {
      SharedPreferences.setMockInitialValues({
        'active_session_id': 'user_1',
        'VoluntaryFastDates_user_1': ['2026-12-01', '2026-12-03'],
      });

      await WidgetSeasonalSyncHelper.syncSeasonalData(
        city: 'İstanbul',
        timings: sampleTimings,
        isTurkish: true,
        nowOverride: DateTime(2026, 12, 1, 10, 0),
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getInt('VoluntaryFastCount'), 2);
      expect(prefs.getString('GregorianDisplayDate'), '1 Ara 2026');

      final threeDay = jsonDecode(prefs.getString('SeasonalImsakiye3DayJson')!) as List<dynamic>;
      final hijriSched = jsonDecode(prefs.getString('HijriMonthScheduleJson')!) as Map<String, dynamic>;
      final upcoming3 = jsonDecode(prefs.getString('UpcomingReligiousDaysJson')!) as List<dynamic>;

      expect(threeDay.length, 3);
      expect((hijriSched['days'] as List<dynamic>).length, inInclusiveRange(29, 30));
      expect(upcoming3.length, 3);

      final fullMonth = jsonDecode(prefs.getString('FullMonthImsakiyeJson')!) as Map<String, dynamic>;
      final fullDays = fullMonth['days'] as List<dynamic>;
      expect(fullDays.length, inInclusiveRange(29, 30));
      expect(fullDays.first['im'], isNotEmpty);
      expect(fullDays.first['ya'], isNotEmpty);

      final reflJson = jsonDecode(prefs.getString('PrayerSlotReflectionsJson')!) as Map<String, dynamic>;
      final slots = reflJson['slots'] as List<dynamic>;
      expect(reflJson['date'], '2026-12-01');
      expect(slots.length, 6);
      expect(prefs.getString('CurrentPrayerReflectionText'), isNotEmpty);
      expect(prefs.getString('CurrentPrayerReflectionSource'), isNotEmpty);
    });

    test('WidgetPrayerReflectionCatalog rotates across all 6 prayer windows and days', () {
      expect(WidgetPrayerReflectionCatalog.resolvePrayerSlotIndex(sampleTimings, DateTime(2026, 3, 16, 4, 30)), 5);
      expect(WidgetPrayerReflectionCatalog.resolvePrayerSlotIndex(sampleTimings, DateTime(2026, 3, 16, 5, 45)), 0);
      expect(WidgetPrayerReflectionCatalog.resolvePrayerSlotIndex(sampleTimings, DateTime(2026, 3, 16, 8, 15)), 1);
      expect(WidgetPrayerReflectionCatalog.resolvePrayerSlotIndex(sampleTimings, DateTime(2026, 3, 16, 13, 30)), 2);
      expect(WidgetPrayerReflectionCatalog.resolvePrayerSlotIndex(sampleTimings, DateTime(2026, 3, 16, 17, 00)), 3);
      expect(WidgetPrayerReflectionCatalog.resolvePrayerSlotIndex(sampleTimings, DateTime(2026, 3, 16, 19, 10)), 4);
      expect(WidgetPrayerReflectionCatalog.resolvePrayerSlotIndex(sampleTimings, DateTime(2026, 3, 16, 21, 00)), 5);

      final day1 = WidgetPrayerReflectionCatalog.buildDailySlotReflections(
        now: DateTime(2026, 12, 3, 12, 0),
        isTurkish: true,
        isSeasonal: true,
      );
      final day2 = WidgetPrayerReflectionCatalog.buildDailySlotReflections(
        now: DateTime(2026, 12, 4, 12, 0),
        isTurkish: true,
        isSeasonal: true,
      );
      final slots1 = (day1['slots'] as List<dynamic>).map((e) => e['text'] as String).toSet();
      expect(slots1.length, 6);
      expect((day1['slots'] as List<dynamic>)[0]['text'], isNot((day2['slots'] as List<dynamic>)[0]['text']));
    });

    testWidgets('RamadanCountdownWidgetMock uses Mint/OLED themes without bottom buttons or top summary pills', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RamadanCountdownWidgetMock(
                colors: AppThemeColors.greenLight,
                isDark: false,
                isTr: true,
              ),
            ),
          ),
        ),
      );
      expect(find.byType(Image), findsOneWidget);
      expect(find.text('15 Ramazan 1448 · İstanbul'), findsOneWidget);
      expect(find.text('Vakitler'), findsNothing);
      expect(find.text('Üç Aylar'), findsNothing);
      expect(find.text('Tam Takvim'), findsNothing);
      expect(find.text('İFTARA KALAN'), findsNothing);
      expect(find.text('15 / 30'), findsNothing);

      final mintBg = tester.widgetList<Container>(find.byType(Container)).where(
        (c) => c.decoration is BoxDecoration && (c.decoration as BoxDecoration).color == AppThemeColors.greenLight.pageBackground,
      );
      expect(mintBg, isNotEmpty);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: SingleChildScrollView(
              child: RamadanCountdownWidgetMock(
                colors: AppThemeColors.oledBlack,
                isDark: true,
                isTr: true,
              ),
            ),
          ),
        ),
      );
      final oledBg = tester.widgetList<Container>(find.byType(Container)).where(
        (c) => c.decoration is BoxDecoration && (c.decoration as BoxDecoration).color == AppThemeColors.oledBlack.pageBackground,
      );
      expect(oledBg, isNotEmpty);
    });

    test('buildFullMonthImsakiye covers full 29-30 day Ramadan and non-Ramadan tables', () {
      final ram = WidgetSeasonalTimetableBuilder.buildFullMonthImsakiye(
        city: 'İstanbul',
        now: DateTime(2026, 3, 5, 11, 0),
        todayTimings: sampleTimings,
        hijriOffsetDays: 0,
        isRamadan: true,
        ramadanStart: DateTime(2026, 2, 19),
        ramadanTotalDays: 29,
        kadirDate: DateTime(2026, 3, 16),
        isTurkish: true,
      );
      final ramDays = ram['days'] as List<dynamic>;
      expect(ram['title'], 'Ramazan İmsakiyesi');
      expect(ramDays.length, 29);
      expect(ramDays.any((d) => d['today'] == true), isTrue);
      expect(ramDays.any((d) => d['kadir'] == true), isTrue);
      expect(ramDays.any((d) => d['fri'] == true), isTrue);

      final hijri = WidgetSeasonalTimetableBuilder.buildFullMonthImsakiye(
        city: 'İstanbul',
        now: DateTime(2026, 12, 1, 11, 0),
        todayTimings: sampleTimings,
        hijriOffsetDays: 0,
        isRamadan: false,
        ramadanStart: DateTime(2027, 2, 8),
        ramadanTotalDays: 30,
        kadirDate: DateTime(2027, 3, 6),
        isTurkish: true,
      );
      final hijriDays = hijri['days'] as List<dynamic>;
      expect(hijri['isRamadan'], isFalse);
      expect(hijriDays.length, inInclusiveRange(29, 30));
      expect(hijriDays.where((d) => d['eyyam'] == true).length, 3);
    });

    test('syncSeasonalData on 2026-12-10 exports 1 Recep 1448 for HijriDisplayDate and FullMonthImsakiye', () async {
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final dec10Timings = PrayerTimesService.calculateOfflinePrayerTimes(
        'Şanlıurfa',
        DateTime(2026, 12, 10),
      );
      await WidgetSeasonalSyncHelper.syncSeasonalData(
        city: 'Şanlıurfa',
        timings: dec10Timings,
        isTurkish: true,
        nowOverride: DateTime(2026, 12, 10, 13, 52),
      );

      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('HijriDisplayDate'), equals('1 Recep 1448'));

      final fullMonth = jsonDecode(prefs.getString('FullMonthImsakiyeJson')!) as Map<String, dynamic>;
      expect(fullMonth['monthName'], equals('Recep'));
      expect(fullMonth['hijriYear'], equals(1448));
      expect(fullMonth['currentDay'], equals(1));
      expect(fullMonth['totalDays'], equals(30));
      expect(fullMonth['startDate'], equals('10 Ara'));
    });
  });
}
