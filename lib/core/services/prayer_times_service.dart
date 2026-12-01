import 'dart:async';
import 'dart:convert';
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'prayer_city_catalog.dart';
import 'prayer_offline_astronomy.dart';
import 'prayer_times_models.dart';

export 'prayer_times_models.dart';

class PrayerTimesService {
  @visibleForTesting
  static bool skipNetworkForTesting = false;

  static final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 8),
      receiveTimeout: const Duration(seconds: 8),
    ),
  );

  static const List<String> turkishCities = PrayerCityCatalog.turkishCities;
  static const Map<String, String> cityMappings = PrayerCityCatalog.cityMappings;
  static const Map<String, (double, double)> cityCoordinates =
      PrayerCityCatalog.cityCoordinates;

  /// Fetches and caches the entire month's Diyanet (Method 13) prayer calendar for [city]
  static Future<Map<String, PrayerTimings>> getMonthlyCalendar({
    required String city,
    required int year,
    required int month,
    SharedPreferences? prefsOverride,
  }) async {
    final prefs = prefsOverride ?? await SharedPreferences.getInstance();
    final monthStr = month.toString().padLeft(2, '0');
    final calCacheKey = 'prayer_monthly_cal_v1_${city}_${year}_$monthStr';

    final cachedCalStr = prefs.getString(calCacheKey);
    if (cachedCalStr != null && cachedCalStr.isNotEmpty) {
      try {
        final rawMap = jsonDecode(cachedCalStr) as Map<String, dynamic>;
        final parsedMap = <String, PrayerTimings>{};
        for (final entry in rawMap.entries) {
          if (entry.value is Map<String, dynamic>) {
            final pt = PrayerTimings.fromJson(
              entry.value as Map<String, dynamic>,
              entry.key,
            );
            if (PrayerOfflineAstronomy.areTimingsChronologicallyValid(pt)) {
              parsedMap[entry.key] = pt;
            }
          }
        }
        if (parsedMap.length >= 28) {
          return parsedMap;
        }
      } catch (e) {
        debugPrint('[prayer_times_service.dart] suppressed error: $e');
      }
    }

    if (skipNetworkForTesting) {
      return {};
    }

    try {
      final apiCity = cityMappings[city] ?? city;
      final url =
          'https://api.aladhan.com/v1/calendarByCity/$year/$month?city=${Uri.encodeComponent(apiCity)}&country=Turkey&method=13';
      final response = await _dio.get(url);

      if (response.statusCode == 200 && response.data['data'] is List) {
        final dayList = response.data['data'] as List<dynamic>;
        final parsedMap = <String, PrayerTimings>{};
        final toCacheJson = <String, Map<String, dynamic>>{};

        for (int i = 0; i < dayList.length; i++) {
          final item = dayList[i];
          if (item is! Map<String, dynamic>) continue;
          final timingsMap = item['timings'] as Map<String, dynamic>?;
          if (timingsMap == null) continue;

          final dateObj = item['date'] as Map<String, dynamic>?;
          final gregObj = dateObj?['gregorian'] as Map<String, dynamic>?;
          final hijriMap = dateObj?['hijri'] as Map<String, dynamic>?;

          int dayNum = i + 1;
          final rawDayStr = gregObj?['day']?.toString();
          if (rawDayStr != null) {
            dayNum = int.tryParse(rawDayStr) ?? (i + 1);
          }
          final dateStr =
              '$year-$monthStr-${dayNum.toString().padLeft(2, '0')}';

          final pt = PrayerTimings.fromJson(timingsMap, dateStr, hijriMap);
          if (PrayerOfflineAstronomy.areTimingsChronologicallyValid(pt)) {
            parsedMap[dateStr] = pt;
            toCacheJson[dateStr] = pt.toJson();
          }
        }

        if (parsedMap.isNotEmpty) {
          await prefs.setString(calCacheKey, jsonEncode(toCacheJson));
          return parsedMap;
        }
      }
    } catch (_) {
      // Monthly API fetch failed, caller will use single-day cache or calibrated fallback
    }

    return const {};
  }

  /// Returns exact Diyanet API timings for a [days]-day window starting at [startDate].
  static Future<List<PrayerTimings>> getPrayerTimesRange({
    required String city,
    required DateTime startDate,
    int days = 5,
    PrayerTimings? referenceTodayTimings,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final startDay = DateTime(startDate.year, startDate.month, startDate.day);
    final endDay = startDay.add(Duration(days: days - 1));

    final currentMonthCal = await getMonthlyCalendar(
      city: city,
      year: startDay.year,
      month: startDay.month,
      prefsOverride: prefs,
    );

    Map<String, PrayerTimings> nextMonthCal = const {};
    if (endDay.month != startDay.month || startDay.day >= 24) {
      final nextMonthDate = DateTime(startDay.year, startDay.month + 1, 1);
      nextMonthCal = await getMonthlyCalendar(
        city: city,
        year: nextMonthDate.year,
        month: nextMonthDate.month,
        prefsOverride: prefs,
      );
    }

    final results = <PrayerTimings>[];
    for (int offset = 0; offset < days; offset++) {
      final target = startDay.add(Duration(days: offset));
      final dateStr =
          '${target.year}-${target.month.toString().padLeft(2, '0')}-${target.day.toString().padLeft(2, '0')}';

      final fromMonthly = currentMonthCal[dateStr] ?? nextMonthCal[dateStr];
      if (fromMonthly != null &&
          PrayerOfflineAstronomy.areTimingsChronologicallyValid(fromMonthly)) {
        results.add(fromMonthly);
        continue;
      }

      if (offset == 0 &&
          referenceTodayTimings != null &&
          PrayerOfflineAstronomy.areTimingsChronologicallyValid(
              referenceTodayTimings)) {
        results.add(referenceTodayTimings);
        continue;
      }

      final refTimings =
          results.isNotEmpty ? results.first : referenceTodayTimings;
      results.add(
        calculateCalibratedPrayerTimesForDate(
          city: city,
          targetDate: target,
          referenceTodayTimings: refTimings,
          referenceDate: startDay,
        ),
      );
    }

    return results;
  }

  /// Fetches prayer times from Monthly Diyanet Calendar cache/API (Method 13) with single-day and offline fallback
  static Future<PrayerTimings> getPrayerTimes({
    String city = 'İstanbul',
  }) async {
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final cacheKey = 'prayer_times_${city}_$todayStr';

    final prefs = await SharedPreferences.getInstance();

    final monthlyCal = await getMonthlyCalendar(
      city: city,
      year: now.year,
      month: now.month,
      prefsOverride: prefs,
    );
    final fromMonthly = monthlyCal[todayStr];
    if (fromMonthly != null &&
        PrayerOfflineAstronomy.areTimingsChronologicallyValid(fromMonthly)) {
      await prefs.setString(cacheKey, jsonEncode(fromMonthly.toJson()));
      if (now.day >= 24) {
        final nextMonth = DateTime(now.year, now.month + 1, 1);
        unawaited(
          getMonthlyCalendar(
            city: city,
            year: nextMonth.year,
            month: nextMonth.month,
            prefsOverride: prefs,
          ),
        );
      }
      return fromMonthly;
    }

    final cached = prefs.getString(cacheKey);
    PrayerTimings result;
    if (cached != null) {
      try {
        final map = jsonDecode(cached) as Map<String, dynamic>;
        result = PrayerTimings.fromJson(map, todayStr);
        if (PrayerOfflineAstronomy.areTimingsChronologicallyValid(result)) {
          return result;
        }
      } catch (e) {
        debugPrint('[prayer_times_service.dart] suppressed error: $e');
      }
    }

    if (!skipNetworkForTesting) {
      try {
        final apiCity = cityMappings[city] ?? city;
        final url =
            'https://api.aladhan.com/v1/timingsByCity?city=${Uri.encodeComponent(apiCity)}&country=Turkey&method=13';
        final response = await _dio.get(url);

        if (response.statusCode == 200 && response.data['data'] != null) {
          final timingsMap =
              response.data['data']['timings'] as Map<String, dynamic>;
          final hijriMap =
              response.data['data']['date']?['hijri'] as Map<String, dynamic>?;
          result = PrayerTimings.fromJson(timingsMap, todayStr, hijriMap);
          if (PrayerOfflineAstronomy.areTimingsChronologicallyValid(result)) {
            await prefs.setString(cacheKey, jsonEncode(result.toJson()));
            return result;
          }
        }
      } catch (e) {
        debugPrint(
          '[prayer_times_service.dart] single-day API fallback error: $e',
        );
      }
    }

    return calculateOfflinePrayerTimes(city, now);
  }

  static PrayerTimings calculateOfflinePrayerTimes(
    String city,
    DateTime date,
  ) =>
      PrayerOfflineAstronomy.calculateOfflinePrayerTimes(city, date);

  static PrayerTimings calculateCalibratedPrayerTimesForDate({
    required String city,
    required DateTime targetDate,
    PrayerTimings? referenceTodayTimings,
    DateTime? referenceDate,
  }) =>
      PrayerOfflineAstronomy.calculateCalibratedPrayerTimesForDate(
        city: city,
        targetDate: targetDate,
        referenceTodayTimings: referenceTodayTimings,
        referenceDate: referenceDate,
      );

  static NextPrayerInfo getNextPrayerInfo(PrayerTimings timings) =>
      PrayerOfflineAstronomy.getNextPrayerInfo(timings);

  static double calculateQiblaDirection(double lat, double lng) =>
      PrayerOfflineAstronomy.calculateQiblaDirection(lat, lng);
}
