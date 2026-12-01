import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import 'prayer_kaza_log_repository.dart';
import 'prayer_times_models.dart';
import 'prayer_tracking_models.dart';

/// Geçmiş cevapsız namaz günleri, toplu kaza çözümlemesi ve namaz serisi hesaplayıcı.
abstract final class PrayerPastDaysAndStreakService {
  static String _turkishMonth(int month) {
    const months = [
      '', 'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran',
      'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık',
    ];
    return (month >= 1 && month <= 12) ? months[month] : '';
  }

  static String _formatDateStr(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String _formatRecentDayLabel(int diffDays, DateTime checkDate) {
    final mName = _turkishMonth(checkDate.month);
    if (diffDays == 1) return 'Dün (${checkDate.day} $mName)';
    if (diffDays == 2) return '2 Gün Önce (${checkDate.day} $mName)';
    if (diffDays == 3) return '3 Gün Önce (${checkDate.day} $mName)';
    return '${checkDate.day} $mName ${checkDate.year}';
  }

  static Future<PastDaysCheckResult> getPastUnansweredDays(
    AppDatabase db,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final lastProcessedStr = prefs.getString('LastProcessedKazaDate');

      DateTime startDate = today.subtract(const Duration(days: 7));
      if (lastProcessedStr != null && lastProcessedStr.isNotEmpty) {
        final parsed = DateTime.tryParse(lastProcessedStr);
        if (parsed != null) {
          startDate = DateTime(parsed.year, parsed.month, parsed.day)
              .add(const Duration(days: 1));
        }
      }
      if (!startDate.isBefore(today)) {
        return const PastDaysCheckResult(recentDays: [], olderDates: []);
      }

      final threeDaysAgo = today.subtract(const Duration(days: 3));
      final recentDays = <PastUnansweredDay>[];
      final olderDates = <String>[];

      for (var checkDate = startDate;
          checkDate.isBefore(today);
          checkDate = checkDate.add(const Duration(days: 1))) {
        final dateStr = _formatDateStr(checkDate);
        final unansweredList = <String>[];
        for (final prayer in kFardPrayers) {
          if (await PrayerKazaLogRepository.getPrayerAnswer(
                db,
                dateStr,
                prayer,
              ) ==
              null) {
            unansweredList.add(prayer);
          }
        }
        if (unansweredList.isEmpty) continue;

        if (checkDate.isBefore(threeDaysAgo)) {
          olderDates.add(dateStr);
        } else {
          final diffDays = today.difference(checkDate).inDays;
          recentDays.add(
            PastUnansweredDay(
              dateStr: dateStr,
              date: checkDate,
              formattedDate: _formatRecentDayLabel(diffDays, checkDate),
              unansweredPrayers: unansweredList,
            ),
          );
        }
      }
      return PastDaysCheckResult(
        recentDays: recentDays,
        olderDates: olderDates,
      );
    } catch (e) {
      debugPrint('[PrayerTrackingService] getPastUnansweredDays error: $e');
      return const PastDaysCheckResult(recentDays: [], olderDates: []);
    }
  }

  static Future<void> savePastDayPrayerAnswers(
    AppDatabase db,
    String dateStr,
    Map<String, bool> answers,
  ) async {
    try {
      for (final entry in answers.entries) {
        await PrayerKazaLogRepository.logPrayerAnswer(
          db,
          dateStr,
          entry.key,
          entry.value,
        );
        if (!entry.value) {
          await PrayerKazaLogRepository.adjustKazaCount(db, entry.key, 1);
        }
      }
      await updateLastProcessedDateIfApplicable(db);
      await PrayerKazaLogRepository.syncHomeWidgets(db);
    } catch (e) {
      debugPrint('[PrayerTrackingService] savePastDayPrayerAnswers error: $e');
    }
  }

  static Future<void> _markUnansweredDatesCompleted(
    AppDatabase db,
    List<String> olderDates,
  ) async {
    for (final dateStr in olderDates) {
      for (final prayer in kFardPrayers) {
        final ans = await PrayerKazaLogRepository.getPrayerAnswer(
          db,
          dateStr,
          prayer,
        );
        if (ans == null) {
          await PrayerKazaLogRepository.logPrayerAnswer(
            db,
            dateStr,
            prayer,
            true,
          );
        }
      }
    }
  }

  static Future<void> resolveOlderDaysAsCompleted(
    AppDatabase db,
    List<String> olderDates,
  ) async {
    try {
      await _markUnansweredDatesCompleted(db, olderDates);
      await updateLastProcessedDateIfApplicable(db);
      await PrayerKazaLogRepository.syncHomeWidgets(db);
    } catch (e) {
      debugPrint(
        '[PrayerTrackingService] resolveOlderDaysAsCompleted error: $e',
      );
    }
  }

  static Future<void> applyBulkKazaForOlderDays(
    AppDatabase db,
    List<String> olderDates,
    Map<String, int> kazaDeltas,
  ) async {
    try {
      for (final entry in kazaDeltas.entries) {
        if (entry.value > 0) {
          await PrayerKazaLogRepository.adjustKazaCount(
            db,
            entry.key,
            entry.value,
          );
        }
      }
      await _markUnansweredDatesCompleted(db, olderDates);
      await updateLastProcessedDateIfApplicable(db);
      await PrayerKazaLogRepository.syncHomeWidgets(db);
    } catch (e) {
      debugPrint('[PrayerTrackingService] applyBulkKazaForOlderDays error: $e');
    }
  }

  static Future<void> updateLastProcessedDateIfApplicable(
    AppDatabase db,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      final checkResult = await getPastUnansweredDays(db);

      if (!checkResult.hasAny) {
        final yesterday = today.subtract(const Duration(days: 1));
        await prefs.setString(
          'LastProcessedKazaDate',
          _formatDateStr(yesterday),
        );
        return;
      }

      DateTime earliestDate = today;
      if (checkResult.olderDates.isNotEmpty) {
        final parsed = DateTime.tryParse(checkResult.olderDates.first);
        if (parsed != null && parsed.isBefore(earliestDate)) {
          earliestDate = parsed;
        }
      }
      if (checkResult.recentDays.isNotEmpty) {
        final parsed = checkResult.recentDays.first.date;
        if (parsed.isBefore(earliestDate)) {
          earliestDate = parsed;
        }
      }
      await prefs.setString(
        'LastProcessedKazaDate',
        _formatDateStr(earliestDate.subtract(const Duration(days: 1))),
      );
    } catch (e) {
      debugPrint(
        '[PrayerTrackingService] _updateLastProcessedDateIfApplicable error: $e',
      );
    }
  }

  static DateTime _parseTodayHhmm(DateTime now, String hhmm) {
    final parts = hhmm.split(':');
    if (parts.length < 2) return DateTime.fromMillisecondsSinceEpoch(0);
    final h = int.tryParse(parts[0]) ?? 0;
    final m = int.tryParse(parts[1]) ?? 0;
    return DateTime(now.year, now.month, now.day, h, m);
  }

  static Future<({String prayerName, String dateStr})?>
      checkUnansweredPrayerForToday(
    AppDatabase db,
    PrayerTimings timings,
  ) async {
    try {
      final now = DateTime.now();
      final todayStr = _formatDateStr(now);
      final tFajr = _parseTodayHhmm(now, timings.fajr);
      final tSunrise = _parseTodayHhmm(now, timings.sunrise);
      final tDhuhr = _parseTodayHhmm(now, timings.dhuhr);
      final tAsr = _parseTodayHhmm(now, timings.asr);
      final tMaghrib = _parseTodayHhmm(now, timings.maghrib);
      final tIsha = _parseTodayHhmm(now, timings.isha);

      final checks = [
        (name: 'Sabah', entry: tFajr, check: tSunrise.subtract(const Duration(minutes: 45)), minMin: 20),
        (name: 'Öğle', entry: tDhuhr, check: tAsr.subtract(const Duration(minutes: 45)), minMin: 30),
        (name: 'İkindi', entry: tAsr, check: tMaghrib.subtract(const Duration(minutes: 45)), minMin: 30),
        (name: 'Akşam', entry: tMaghrib, check: tIsha.subtract(const Duration(minutes: 45)), minMin: 20),
        (name: 'Yatsı', entry: tIsha, check: tIsha.add(const Duration(hours: 1)), minMin: 30),
      ];

      final prefs = await SharedPreferences.getInstance();
      for (final pc in checks) {
        final minCheck = pc.entry.add(Duration(minutes: pc.minMin));
        final effective = pc.check.isBefore(minCheck) ? minCheck : pc.check;
        if (now.isBefore(effective)) continue;
        if (!PrayerKazaLogRepository.isPrayerTimeEntered(pc.name, timings, now)) {
          continue;
        }
        if (!(prefs.getBool('${pc.name}NotificationEnabled') ?? true)) {
          continue;
        }
        final answer = await PrayerKazaLogRepository.getPrayerAnswer(
          db,
          todayStr,
          pc.name,
        );
        if (answer == null) {
          return (prayerName: pc.name, dateStr: todayStr);
        }
      }
      return null;
    } catch (e) {
      debugPrint(
        '[PrayerTrackingService] checkUnansweredPrayerForToday error: $e',
      );
      return null;
    }
  }

  static Future<({int currentStreak, int longestStreak})> calculateNamazStreak(
    AppDatabase db,
  ) async {
    try {
      final logs = await db.select(db.prayerAnswerLogs).get();
      final dateGrouped = <String, int>{};
      for (final l in logs) {
        if (l.isPerformed && kFardPrayers.contains(l.prayerType)) {
          dateGrouped[l.dateStr] = (dateGrouped[l.dateStr] ?? 0) + 1;
        }
      }

      final completedDates = <DateTime>{};
      for (final entry in dateGrouped.entries) {
        if (entry.value >= 5) {
          final parsed = DateTime.tryParse(entry.key);
          if (parsed != null) {
            completedDates.add(DateTime(parsed.year, parsed.month, parsed.day));
          }
        }
      }
      if (completedDates.isEmpty) {
        return (currentStreak: 0, longestStreak: 0);
      }

      final now = DateTime.now();
      final today = DateTime(now.year, now.month, now.day);
      var checkDate = completedDates.contains(today)
          ? today
          : (completedDates.contains(today.subtract(const Duration(days: 1)))
              ? today.subtract(const Duration(days: 1))
              : null);

      var currentStreak = 0;
      if (checkDate != null) {
        while (completedDates.contains(checkDate)) {
          currentStreak++;
          checkDate = checkDate!.subtract(const Duration(days: 1));
        }
      }

      final sortedDates = completedDates.toList()..sort();
      var longestStreak = 1;
      var tempStreak = 1;
      for (int i = 1; i < sortedDates.length; i++) {
        if (sortedDates[i].difference(sortedDates[i - 1]).inDays == 1) {
          tempStreak++;
          if (tempStreak > longestStreak) longestStreak = tempStreak;
        } else {
          tempStreak = 1;
        }
      }

      return (currentStreak: currentStreak, longestStreak: longestStreak);
    } catch (e) {
      debugPrint('[PrayerTrackingService] calculateNamazStreak error: $e');
      return (currentStreak: 0, longestStreak: 0);
    }
  }
}
