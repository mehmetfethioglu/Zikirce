import 'package:flutter/foundation.dart';
import '../../../../core/services/prayer_times_service.dart';
import '../domain/models/religious_calendar_models.dart';

@immutable
class RamadanCountdownInfo {
  final bool isIftarTarget;
  final Duration remaining;
  final String formattedRemaining;
  final String targetTime;
  final String imsakTime;
  final String iftarTime;
  final double progress;

  const RamadanCountdownInfo({
    required this.isIftarTarget,
    required this.remaining,
    required this.formattedRemaining,
    required this.targetTime,
    required this.imsakTime,
    required this.iftarTime,
    required this.progress,
  });
}

/// Ramazan 30 günlük çevrimdışı imsakiye, iftar/sahur geri sayımı ve fitre hesaplayıcı.
abstract final class RamadanImsakiyeService {
  static DateTime _parseDayTime(DateTime baseDay, String hhmm) {
    final clean = hhmm.trim().split(' ').first;
    final parts = clean.split(':');
    final h = parts.isNotEmpty ? (int.tryParse(parts[0].trim()) ?? 0) : 0;
    final m = parts.length > 1 ? (int.tryParse(parts[1].trim()) ?? 0) : 0;
    return DateTime(baseDay.year, baseDay.month, baseDay.day, h, m);
  }

  static String _formatDuration(Duration d) {
    final safe = d.isNegative ? Duration.zero : d;
    final totalSec = safe.inSeconds;
    final h = (totalSec ~/ 3600).toString().padLeft(2, '0');
    final m = ((totalSec % 3600) ~/ 60).toString().padLeft(2, '0');
    final s = (totalSec % 60).toString().padLeft(2, '0');
    return '$h:$m:$s';
  }

  static RamadanCountdownInfo computeCountdown(
    PrayerTimings timings,
    DateTime now,
  ) {
    final fajrDt = _parseDayTime(now, timings.fajr);
    final maghribDt = _parseDayTime(now, timings.maghrib);

    if (now.isBefore(fajrDt)) {
      final prevMaghrib = maghribDt.subtract(const Duration(days: 1));
      final rem = fajrDt.difference(now);
      final totalMs = fajrDt.difference(prevMaghrib).inMilliseconds;
      final elapsedMs = now.difference(prevMaghrib).inMilliseconds;
      final progress =
          totalMs > 0 ? (elapsedMs / totalMs).clamp(0.0, 1.0) : 0.0;
      return RamadanCountdownInfo(
        isIftarTarget: false,
        remaining: rem,
        formattedRemaining: _formatDuration(rem),
        targetTime: timings.fajr,
        imsakTime: timings.fajr,
        iftarTime: timings.maghrib,
        progress: progress,
      );
    }

    if (now.isBefore(maghribDt)) {
      final rem = maghribDt.difference(now);
      final totalMs = maghribDt.difference(fajrDt).inMilliseconds;
      final elapsedMs = now.difference(fajrDt).inMilliseconds;
      final progress =
          totalMs > 0 ? (elapsedMs / totalMs).clamp(0.0, 1.0) : 0.0;
      return RamadanCountdownInfo(
        isIftarTarget: true,
        remaining: rem,
        formattedRemaining: _formatDuration(rem),
        targetTime: timings.maghrib,
        imsakTime: timings.fajr,
        iftarTime: timings.maghrib,
        progress: progress,
      );
    }

    final nextFajr = fajrDt.add(const Duration(days: 1));
    final rem = nextFajr.difference(now);
    final totalMs = nextFajr.difference(maghribDt).inMilliseconds;
    final elapsedMs = now.difference(maghribDt).inMilliseconds;
    final progress = totalMs > 0 ? (elapsedMs / totalMs).clamp(0.0, 1.0) : 0.0;
    return RamadanCountdownInfo(
      isIftarTarget: false,
      remaining: rem,
      formattedRemaining: _formatDuration(rem),
      targetTime: timings.fajr,
      imsakTime: timings.fajr,
      iftarTime: timings.maghrib,
      progress: progress,
    );
  }

  static Future<List<ImsakiyeDayRow>> buildImsakiye({
    required String city,
    required DateTime ramadanStart,
    required int totalDays,
    required DateTime today,
    DateTime? kadirDate,
  }) async {
    final safeDays = totalDays.clamp(29, 30);
    final startDay =
        DateTime(ramadanStart.year, ramadanStart.month, ramadanStart.day);
    final todayDay = DateTime(today.year, today.month, today.day);
    final kadirDay = kadirDate == null
        ? startDay.add(const Duration(days: 26))
        : DateTime(kadirDate.year, kadirDate.month, kadirDate.day);

    List<PrayerTimings> range;
    try {
      range = await PrayerTimesService.getPrayerTimesRange(
        city: city,
        startDate: startDay,
        days: safeDays,
      );
    } catch (e) {
      debugPrint('[RamadanImsakiyeService] fallback to offline range: $e');
      range = List.generate(
        safeDays,
        (i) => PrayerTimesService.calculateOfflinePrayerTimes(
          city,
          startDay.add(Duration(days: i)),
        ),
      );
    }

    final rows = <ImsakiyeDayRow>[];
    for (int i = 0; i < safeDays; i++) {
      final d = startDay.add(Duration(days: i));
      final pt = i < range.length
          ? range[i]
          : PrayerTimesService.calculateOfflinePrayerTimes(city, d);
      final dStr =
          '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
      rows.add(
        ImsakiyeDayRow(
          ramadanDay: i + 1,
          date: d,
          dateStr: dStr,
          imsak: pt.fajr,
          gunes: pt.sunrise,
          ogle: pt.dhuhr,
          ikindi: pt.asr,
          aksam: pt.maghrib,
          yatsi: pt.isha,
          isKadirNight: d == kadirDay || (i + 1) == 27,
          isToday: d == todayDay,
        ),
      );
    }
    return rows;
  }

  static double calculateFitreTotal({
    required int personCount,
    required double dailyAmount,
  }) {
    return personCount.clamp(1, 50) * dailyAmount.clamp(0.0, 100000.0);
  }
}
