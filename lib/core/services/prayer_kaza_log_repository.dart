import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../database/app_database.dart';
import 'local_notification_service.dart';
import 'prayer_times_service.dart';
import 'prayer_tracking_models.dart';
import 'widget_sync_service.dart';

/// Namaz günlük kayıtları, kaza sayacı ve vakit giriş kontrolü deposu.
abstract final class PrayerKazaLogRepository {
  static Future<String> getSavedCity() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final activeSessionId = prefs.getString('ActiveSessionId');
      if (activeSessionId != null &&
          activeSessionId.isNotEmpty &&
          activeSessionId != 'default_user') {
        final sessionCity = prefs.getString('SelectedCity_$activeSessionId') ??
            prefs.getString('AppCity_$activeSessionId') ??
            prefs.getString('selected_city_$activeSessionId');
        if (sessionCity != null && sessionCity.isNotEmpty) {
          return sessionCity;
        }
      }
      return prefs.getString('SelectedCity') ??
          prefs.getString('AppCity') ??
          prefs.getString('selected_city') ??
          'İstanbul';
    } catch (_) {
      return 'İstanbul';
    }
  }

  /// Checks whether the prescribed time for [prayerName] has entered today as of [date/now].
  static bool isPrayerTimeEntered(
    String prayerName,
    PrayerTimings? timings, [
    DateTime? date,
  ]) {
    final now = date ?? DateTime.now();
    final effectiveTimings =
        timings ?? PrayerTimesService.calculateOfflinePrayerTimes('İstanbul', now);

    final String hhmm;
    switch (prayerName) {
      case 'Sabah':
        hhmm = effectiveTimings.fajr;
      case 'Öğle':
        hhmm = effectiveTimings.dhuhr;
      case 'İkindi':
        hhmm = effectiveTimings.asr;
      case 'Akşam':
        hhmm = effectiveTimings.maghrib;
      case 'Yatsı':
        hhmm = effectiveTimings.isha;
      default:
        return true;
    }

    final clean = hhmm.trim().split(' ').first;
    final parts = clean.split(':');
    if (parts.length >= 2) {
      final h = int.tryParse(parts[0]);
      final m = int.tryParse(parts[1]);
      if (h != null && m != null) {
        final prayerDateTime = DateTime(now.year, now.month, now.day, h, m);
        return !now.isBefore(prayerDateTime);
      }
    }

    switch (prayerName) {
      case 'Sabah':
        return now.hour >= 5;
      case 'Öğle':
        return now.hour >= 13;
      case 'İkindi':
        return now.hour >= 16;
      case 'Akşam':
        return now.hour >= 19;
      case 'Yatsı':
        return now.hour >= 21;
      default:
        return true;
    }
  }

  static Future<List<String>> getDuePrayersForToday([DateTime? date]) async {
    final now = date ?? DateTime.now();
    try {
      final city = await getSavedCity();
      final timings = await PrayerTimesService.getPrayerTimes(city: city);
      return kFardPrayers
          .where((p) => isPrayerTimeEntered(p, timings, now))
          .toList();
    } catch (_) {
      return kFardPrayers
          .where((p) => isPrayerTimeEntered(p, null, now))
          .toList();
    }
  }

  static Future<bool?> getPrayerAnswer(
    AppDatabase db,
    String dateStr,
    String prayerName,
  ) async {
    try {
      final row = await (db.select(db.prayerAnswerLogs)
            ..where((t) =>
                t.dateStr.equals(dateStr) & t.prayerType.equals(prayerName)))
          .getSingleOrNull();
      return row?.isPerformed;
    } catch (e) {
      debugPrint('[PrayerTrackingService] getPrayerAnswer error: $e');
      return null;
    }
  }

  static Future<void> logPrayerAnswer(
    AppDatabase db,
    String dateStr,
    String prayerName,
    bool isPerformed,
  ) async {
    try {
      final existing = await (db.select(db.prayerAnswerLogs)
            ..where((t) =>
                t.dateStr.equals(dateStr) & t.prayerType.equals(prayerName)))
          .getSingleOrNull();

      if (existing != null) {
        await (db.update(db.prayerAnswerLogs)
              ..where((t) => t.id.equals(existing.id)))
            .write(PrayerAnswerLogsCompanion(isPerformed: Value(isPerformed)));
      } else {
        await db.into(db.prayerAnswerLogs).insert(
              PrayerAnswerLogsCompanion.insert(
                prayerType: prayerName,
                dateStr: dateStr,
                isPerformed: isPerformed,
              ),
            );
      }
    } catch (e) {
      debugPrint('[PrayerTrackingService] logPrayerAnswer error: $e');
    }
  }

  static Future<void> adjustKazaCount(
    AppDatabase db,
    String prayerName,
    int delta,
  ) async {
    try {
      final row = await (db.select(db.kazaPrayers)
            ..where((t) => t.prayerType.equals(prayerName)))
          .getSingleOrNull();

      if (row != null) {
        final newTotal = (row.totalCount + delta).clamp(0, 999999);
        await (db.update(db.kazaPrayers)
              ..where((t) => t.prayerType.equals(prayerName)))
            .write(KazaPrayersCompanion(totalCount: Value(newTotal)));
      } else {
        await db.into(db.kazaPrayers).insert(
              KazaPrayersCompanion.insert(
                prayerType: prayerName,
                totalCount: Value(delta.clamp(0, 999999)),
              ),
            );
      }
    } catch (e) {
      debugPrint('[PrayerTrackingService] adjustKazaCount error: $e');
    }
  }

  static Future<void> answerPrayerQuestion(
    AppDatabase db,
    String dateStr,
    String prayerName,
    bool answeredYes,
  ) async {
    try {
      final now = DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      if (dateStr == todayStr) {
        final city = await getSavedCity();
        final timings = await PrayerTimesService.getPrayerTimes(city: city);
        if (!isPrayerTimeEntered(prayerName, timings, now)) {
          return;
        }
      }

      final previousAnswer = await getPrayerAnswer(db, dateStr, prayerName);

      if (answeredYes) {
        await logPrayerAnswer(db, dateStr, prayerName, true);
        if (previousAnswer == false) {
          await adjustKazaCount(db, prayerName, -1);
        }
        try {
          await LocalNotificationService.cancelTodayQuestionNotification(
            prayerName,
          );
        } catch (e) {
          debugPrint('[prayer_tracking_service.dart] suppressed error: $e');
        }
      } else {
        if (previousAnswer != false) {
          await logPrayerAnswer(db, dateStr, prayerName, false);
          await adjustKazaCount(db, prayerName, 1);
        }
        try {
          await LocalNotificationService.cancelTodayQuestionNotification(
            prayerName,
          );
        } catch (e) {
          debugPrint('[prayer_tracking_service.dart] suppressed error: $e');
        }
      }

      if (dateStr == todayStr) {
        try {
          final prefs = await SharedPreferences.getInstance();
          await prefs.setBool(
            'TodayPrayerAnswered_${todayStr}_$prayerName',
            true,
          );
        } catch (e) {
          debugPrint('[prayer_tracking_service.dart] suppressed error: $e');
        }
      }

      await syncHomeWidgets(db);
    } catch (e) {
      debugPrint('[PrayerTrackingService] answerPrayerQuestion error: $e');
    }
  }

  static Future<bool> toggleTodayPrayer(
    AppDatabase db,
    String prayerName, [
    DateTime? date,
  ]) async {
    try {
      final now = date ?? DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final city = await getSavedCity();
      final timings = await PrayerTimesService.getPrayerTimes(city: city);
      final timeEntered = isPrayerTimeEntered(prayerName, timings, now);
      final previousAnswer = await getPrayerAnswer(db, todayStr, prayerName);

      if (!timeEntered) {
        if (previousAnswer == true) {
          await (db.delete(db.prayerAnswerLogs)
                ..where((t) =>
                    t.dateStr.equals(todayStr) &
                    t.prayerType.equals(prayerName)))
              .go();
          await syncHomeWidgets(db);
        }
        return false;
      }

      final prefs = await SharedPreferences.getInstance();
      if (previousAnswer == true) {
        await logPrayerAnswer(db, todayStr, prayerName, false);
        await adjustKazaCount(db, prayerName, 1);
        await prefs.setBool(
          'TodayPrayerAnswered_${todayStr}_$prayerName',
          false,
        );
      } else {
        await logPrayerAnswer(db, todayStr, prayerName, true);
        if (previousAnswer == false) {
          await adjustKazaCount(db, prayerName, -1);
        }
        await prefs.setBool(
          'TodayPrayerAnswered_${todayStr}_$prayerName',
          true,
        );
        try {
          await LocalNotificationService.cancelTodayQuestionNotification(
            prayerName,
          );
        } catch (e) {
          debugPrint('[prayer_tracking_service.dart] suppressed error: $e');
        }
      }

      await syncHomeWidgets(db, now);

      final statuses = await getTodayPrayerStatuses(db, todayStr, now);
      final completedCount = statuses.where((s) => s.isCompleted).length;

      if (completedCount == 5) {
        final bonusKey = 'FardStreakBonusClaimed_$todayStr';
        if (!(prefs.getBool(bonusKey) ?? false)) {
          await prefs.setBool(bonusKey, true);
          final currentDiamonds = prefs.getInt('DiamondCount') ?? 0;
          await prefs.setInt('DiamondCount', currentDiamonds + 1);
          return true;
        }
      }

      return false;
    } catch (e) {
      debugPrint('[PrayerTrackingService] toggleTodayPrayer error: $e');
      return false;
    }
  }

  static Future<List<TodayPrayerStatusItem>> getTodayPrayerStatuses(
    AppDatabase db, [
    String? dateStr,
    DateTime? nowOverride,
  ]) async {
    try {
      final now = nowOverride ?? DateTime.now();
      final actualTodayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final today = dateStr ?? actualTodayStr;
      final isCheckingToday = today == actualTodayStr;

      PrayerTimings? timings;
      if (isCheckingToday) {
        try {
          final city = await getSavedCity();
          timings = await PrayerTimesService.getPrayerTimes(city: city);
        } catch (e) {
          debugPrint('[prayer_tracking_service.dart] suppressed error: $e');
        }
      }

      final logs = await (db.select(db.prayerAnswerLogs)
            ..where((t) => t.dateStr.equals(today)))
          .get();
      final answerMap = {for (final l in logs) l.prayerType: l.isPerformed};

      final kazaList = await db.select(db.kazaPrayers).get();
      final kazaMap = {for (final k in kazaList) k.prayerType: k.totalCount};

      final result = <TodayPrayerStatusItem>[];
      for (final prayer in kFardPrayers) {
        final meta = kPrayerMeta[prayer] ?? ('🕌', '#D4A574');
        final timeEntered =
            !isCheckingToday || isPrayerTimeEntered(prayer, timings, now);

        if (!timeEntered && answerMap[prayer] == true) {
          try {
            await (db.delete(db.prayerAnswerLogs)
                  ..where((t) =>
                      t.dateStr.equals(today) & t.prayerType.equals(prayer)))
                .go();
          } catch (e) {
            debugPrint('[prayer_tracking_service.dart] suppressed error: $e');
          }
        }

        result.add(
          TodayPrayerStatusItem(
            prayerName: prayer,
            isCompleted: timeEntered && (answerMap[prayer] == true),
            kazaCount: kazaMap[prayer] ?? 0,
            icon: meta.$1,
            badgeColorHex: meta.$2,
          ),
        );
      }
      return result;
    } catch (e) {
      debugPrint('[PrayerTrackingService] getTodayPrayerStatuses error: $e');
      return [];
    }
  }

  static Future<void> syncHomeWidgets(
    AppDatabase db, [
    DateTime? nowOverride,
  ]) async {
    try {
      final now = nowOverride ?? DateTime.now();
      final todayStr =
          '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
      final statuses = await getTodayPrayerStatuses(db, todayStr, now);
      final fardTicks = {for (final s in statuses) s.prayerName: s.isCompleted};
      final kazaCounts = {for (final s in statuses) s.prayerName: s.kazaCount};

      await WidgetSyncService.syncKazaCounts(kazaCounts);
      await WidgetSyncService.syncFardTicks(fardTicks);
    } catch (e) {
      debugPrint('[PrayerTrackingService] _syncHomeWidgets error: $e');
    }
  }
}
