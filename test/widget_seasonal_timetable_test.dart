import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/services/prayer_times_service.dart';
import 'package:zikirce/core/services/widget_seasonal_sync_helper.dart';
import 'package:zikirce/core/services/widget_seasonal_timetable_builder.dart';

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
  });
}
