import 'dart:math' as math;
import '../utils/hijri_calendar.dart';
import 'prayer_city_catalog.dart';
import 'prayer_times_models.dart';

/// Çevrimdışı astronomik vakit hesaplama, kalibrasyon, geri sayım ve kıble yönü motoru.
abstract final class PrayerOfflineAstronomy {
  static int? _toMinutes(String hhmm) {
    final clean = hhmm.trim().split(' ').first;
    final parts = clean.split(':');
    if (parts.length < 2) return null;
    final h = int.tryParse(parts[0].trim());
    final m = int.tryParse(parts[1].trim());
    if (h == null || m == null) return null;
    return h * 60 + m;
  }

  /// Validates that all 6 prayer times are strictly ordered and Asr is at least 90 minutes after Dhuhr
  static bool areTimingsChronologicallyValid(PrayerTimings t) {
    final fajr = _toMinutes(t.fajr);
    final sunrise = _toMinutes(t.sunrise);
    final dhuhr = _toMinutes(t.dhuhr);
    final asr = _toMinutes(t.asr);
    final maghrib = _toMinutes(t.maghrib);
    final isha = _toMinutes(t.isha);
    if (fajr == null ||
        sunrise == null ||
        dhuhr == null ||
        asr == null ||
        maghrib == null ||
        isha == null) {
      return false;
    }
    return sunrise > fajr + 30 &&
        dhuhr > sunrise + 120 &&
        asr >= dhuhr + 90 &&
        maghrib >= asr + 60 &&
        isha >= maghrib + 30;
  }

  /// Calculates astronomical prayer times using solar declination, equation of time & Diyanet (Method 13) temkin offsets
  static PrayerTimings calculateOfflinePrayerTimes(String city, DateTime date) {
    final coords = PrayerCityCatalog.cityCoordinates[city] ??
        const (39.9334, 32.8597); // Ankara fallback
    final lat = coords.$1;
    final lng = coords.$2;

    final dayOfYear = DateTime(date.year, date.month, date.day)
            .difference(DateTime(date.year, 1, 1))
            .inDays +
        1;

    // Deterministic solar noon reference (hour = 12) so offline times never drift by call time
    final fractionalYear = (2 * math.pi / 365.0) * (dayOfYear - 1);

    final eqt = 229.18 *
        (0.000075 +
            0.001868 * math.cos(fractionalYear) -
            0.032077 * math.sin(fractionalYear) -
            0.014615 * math.cos(2 * fractionalYear) -
            0.040849 * math.sin(2 * fractionalYear));

    final declination = 0.006918 -
        0.399912 * math.cos(fractionalYear) +
        0.070257 * math.sin(fractionalYear) -
        0.006758 * math.cos(2 * fractionalYear) +
        0.000907 * math.sin(2 * fractionalYear) -
        0.002697 * math.cos(3 * fractionalYear) +
        0.00148 * math.sin(3 * fractionalYear);

    final latRad = lat * math.pi / 180.0;
    const zoneOffset = 3.0; // Turkey UTC+3
    final solarNoon = 12.0 + zoneOffset - (lng / 15.0) - (eqt / 60.0);

    const zenithSunrise = 90.833 * math.pi / 180.0;
    var cosH = (math.cos(zenithSunrise) -
            math.sin(latRad) * math.sin(declination)) /
        (math.cos(latRad) * math.cos(declination));
    cosH = cosH.clamp(-1.0, 1.0);
    final hSunrise = math.acos(cosH) * 180.0 / math.pi;

    // Diyanet İşleri Başkanlığı (Method 13) temkin adjustments:
    // Sunrise: -7 min, Dhuhr: +5 min, Asr: +4 min, Maghrib: +7 min, Isha: +2 min
    final sunrise = solarNoon - (hSunrise / 15.0) - (7.0 / 60.0);
    final dhuhr = solarNoon + (5.0 / 60.0);
    final sunset = solarNoon + (hSunrise / 15.0) + (7.0 / 60.0);

    const zenithFajr = 108.0 * math.pi / 180.0;
    var cosHFajr = (math.cos(zenithFajr) -
            math.sin(latRad) * math.sin(declination)) /
        (math.cos(latRad) * math.cos(declination));
    cosHFajr = cosHFajr.clamp(-1.0, 1.0);
    final hFajr = math.acos(cosHFajr) * 180.0 / math.pi;
    final fajr = solarNoon - (hFajr / 15.0);

    const zenithIsha = 107.0 * math.pi / 180.0;
    var cosHIsha = (math.cos(zenithIsha) -
            math.sin(latRad) * math.sin(declination)) /
        (math.cos(latRad) * math.cos(declination));
    cosHIsha = cosHIsha.clamp(-1.0, 1.0);
    final hIsha = math.acos(cosHIsha) * 180.0 / math.pi;
    final isha = solarNoon + (hIsha / 15.0) + (2.0 / 60.0);

    final asrAngle =
        math.atan(1.0 / (1.0 + math.tan((latRad - declination).abs())));
    var cosHAsr = (math.sin(asrAngle) -
            math.sin(latRad) * math.sin(declination)) /
        (math.cos(latRad) * math.cos(declination));
    cosHAsr = cosHAsr.clamp(-1.0, 1.0);
    final hAsr = math.acos(cosHAsr) * 180.0 / math.pi;
    final asr = solarNoon + (hAsr / 15.0) + (4.0 / 60.0);

    String formatHour(double decimalHour) {
      var h = decimalHour.floor();
      var m = ((decimalHour - h) * 60).round();
      if (m >= 60) {
        h += 1;
        m -= 60;
      }
      h = ((h % 24) + 24) % 24;
      return '${h.toString().padLeft(2, '0')}:${m.toString().padLeft(2, '0')}';
    }

    final todayStr =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    final hijri = HijriDate.fromGregorian(date);

    return PrayerTimings(
      fajr: formatHour(fajr),
      sunrise: formatHour(sunrise),
      dhuhr: formatHour(dhuhr),
      asr: formatHour(asr),
      maghrib: formatHour(sunset),
      isha: formatHour(isha),
      date: todayStr,
      hijriDay: hijri.day.toString(),
      hijriMonth: hijri.monthName,
      hijriYear: hijri.year.toString(),
    );
  }

  /// Calculates calibrated prayer times for a future [targetDate] by applying Day-0's API-to-offline
  /// delta onto the astronomical calculation for [targetDate], eliminating multi-day notification drift.
  static PrayerTimings calculateCalibratedPrayerTimesForDate({
    required String city,
    required DateTime targetDate,
    PrayerTimings? referenceTodayTimings,
    DateTime? referenceDate,
  }) {
    final baseTarget = calculateOfflinePrayerTimes(city, targetDate);
    if (referenceTodayTimings == null) {
      return baseTarget;
    }

    final refDate = referenceDate ?? DateTime.now();
    final baseRef = calculateOfflinePrayerTimes(city, refDate);

    String applyDelta(
      String targetHhmm,
      String apiRefHhmm,
      String offlineRefHhmm,
    ) {
      final tMin = _toMinutes(targetHhmm);
      final apiMin = _toMinutes(apiRefHhmm);
      final offMin = _toMinutes(offlineRefHhmm);
      if (tMin == null || apiMin == null || offMin == null) return targetHhmm;
      final delta = apiMin - offMin;
      if (delta.abs() > 20) return targetHhmm;
      final adjusted = ((tMin + delta) % 1440 + 1440) % 1440;
      final h = (adjusted ~/ 60).toString().padLeft(2, '0');
      final m = (adjusted % 60).toString().padLeft(2, '0');
      return '$h:$m';
    }

    return PrayerTimings(
      fajr: applyDelta(
        baseTarget.fajr,
        referenceTodayTimings.fajr,
        baseRef.fajr,
      ),
      sunrise: applyDelta(
        baseTarget.sunrise,
        referenceTodayTimings.sunrise,
        baseRef.sunrise,
      ),
      dhuhr: applyDelta(
        baseTarget.dhuhr,
        referenceTodayTimings.dhuhr,
        baseRef.dhuhr,
      ),
      asr: applyDelta(
        baseTarget.asr,
        referenceTodayTimings.asr,
        baseRef.asr,
      ),
      maghrib: applyDelta(
        baseTarget.maghrib,
        referenceTodayTimings.maghrib,
        baseRef.maghrib,
      ),
      isha: applyDelta(
        baseTarget.isha,
        referenceTodayTimings.isha,
        baseRef.isha,
      ),
      date: baseTarget.date,
      hijriDay: baseTarget.hijriDay,
      hijriMonth: baseTarget.hijriMonth,
      hijriYear: baseTarget.hijriYear,
    );
  }

  /// Calculates the next prayer, remaining duration, formatted timer (00:26:47), and progress fraction
  static NextPrayerInfo getNextPrayerInfo(PrayerTimings timings) {
    final now = DateTime.now();

    DateTime parseTime(String hhmm, [bool nextDay = false]) {
      final parts = hhmm.split(':');
      final h = int.tryParse(parts[0].trim()) ?? 0;
      final m = int.tryParse(parts[1].trim()) ?? 0;
      var d = DateTime(now.year, now.month, now.day, h, m, 0, 0);
      if (nextDay) d = d.add(const Duration(days: 1));
      return d;
    }

    final tFajr = parseTime(timings.fajr);
    final tSunrise = parseTime(timings.sunrise);
    final tDhuhr = parseTime(timings.dhuhr);
    final tAsr = parseTime(timings.asr);
    final tMaghrib = parseTime(timings.maghrib);
    final tIsha = parseTime(timings.isha);
    final tNextFajr = parseTime(timings.fajr, true);

    final windows = <({
      DateTime end,
      DateTime start,
      String name,
      String time,
      int activeIdx,
    })>[
      (
        end: tFajr,
        start: parseTime(timings.isha).subtract(const Duration(days: 1)),
        name: 'İmsak',
        time: timings.fajr,
        activeIdx: 5,
      ),
      (
        end: tSunrise,
        start: tFajr,
        name: 'Güneş',
        time: timings.sunrise,
        activeIdx: 0,
      ),
      (
        end: tDhuhr,
        start: tSunrise,
        name: 'Öğle',
        time: timings.dhuhr,
        activeIdx: 1,
      ),
      (
        end: tAsr,
        start: tDhuhr,
        name: 'İkindi',
        time: timings.asr,
        activeIdx: 2,
      ),
      (
        end: tMaghrib,
        start: tAsr,
        name: 'Akşam',
        time: timings.maghrib,
        activeIdx: 3,
      ),
      (
        end: tIsha,
        start: tMaghrib,
        name: 'Yatsı',
        time: timings.isha,
        activeIdx: 4,
      ),
    ];

    final match = windows.cast<({
      DateTime end,
      DateTime start,
      String name,
      String time,
      int activeIdx,
    })?>().firstWhere(
          (w) => now.isBefore(w!.end),
          orElse: () => null,
        );

    final target = match ??
        (
          end: tNextFajr,
          start: tIsha,
          name: 'İmsak',
          time: timings.fajr,
          activeIdx: 5,
        );

    final rawRemaining = target.end.difference(now);
    final safeRemaining = rawRemaining.isNegative ? Duration.zero : rawRemaining;
    final totalIntervalMs =
        target.end.difference(target.start).inMilliseconds;
    final elapsedMs = now.difference(target.start).inMilliseconds;
    final progress =
        totalIntervalMs > 0 ? (elapsedMs / totalIntervalMs).clamp(0.0, 1.0) : 0.0;

    final totalSec = safeRemaining.inSeconds;
    final hours = (totalSec ~/ 3600).toString().padLeft(2, '0');
    final minutes = ((totalSec % 3600) ~/ 60).toString().padLeft(2, '0');
    final seconds = (totalSec % 60).toString().padLeft(2, '0');

    return NextPrayerInfo(
      name: target.name,
      nextPrayerNameWithSuffix: '${target.name} vaktine kalan süre',
      time: target.time,
      remaining: safeRemaining,
      formattedRemaining: '$hours:$minutes:$seconds',
      progress: progress,
      activePrayerIndex: target.activeIdx,
    );
  }

  /// Calculates Qibla direction in degrees (0 - 360) from user latitude & longitude to Mecca
  static double calculateQiblaDirection(double lat, double lng) {
    const kaabaLat = 21.4225 * math.pi / 180.0;
    const kaabaLng = 39.8262 * math.pi / 180.0;
    final userLat = lat * math.pi / 180.0;
    final userLng = lng * math.pi / 180.0;

    final y = math.sin(kaabaLng - userLng);
    final x = math.cos(userLat) * math.tan(kaabaLat) -
        math.sin(userLat) * math.cos(kaabaLng - userLng);
    final qibla = math.atan2(y, x) * 180.0 / math.pi;
    return (qibla + 360) % 360;
  }
}
