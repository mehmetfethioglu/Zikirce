import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../domain/models/religious_calendar_models.dart';

@immutable
class SpiritualSeasonPreferences {
  final int hijriOffsetDays;
  final bool isReligiousDayRemindersEnabled;
  final bool isSahurReminderEnabled;
  final int sahurMinutesBefore;
  final bool isIftarReminderEnabled;
  final int iftarMinutesBefore;
  final Set<String> voluntaryFastDates;
  final Set<String> threeMonthsChecklistIds;
  final Map<String, RamadanDayLog> ramadanLogs;
  final int fitrePersonCount;
  final double fitreDailyAmount;

  const SpiritualSeasonPreferences({
    this.hijriOffsetDays = 0,
    this.isReligiousDayRemindersEnabled = false,
    this.isSahurReminderEnabled = false,
    this.sahurMinutesBefore = 45,
    this.isIftarReminderEnabled = false,
    this.iftarMinutesBefore = 15,
    this.voluntaryFastDates = const {},
    this.threeMonthsChecklistIds = const {},
    this.ramadanLogs = const {},
    this.fitrePersonCount = 1,
    this.fitreDailyAmount = 240.0,
  });

  SpiritualSeasonPreferences copyWith({
    int? hijriOffsetDays,
    bool? isReligiousDayRemindersEnabled,
    bool? isSahurReminderEnabled,
    int? sahurMinutesBefore,
    bool? isIftarReminderEnabled,
    int? iftarMinutesBefore,
    Set<String>? voluntaryFastDates,
    Set<String>? threeMonthsChecklistIds,
    Map<String, RamadanDayLog>? ramadanLogs,
    int? fitrePersonCount,
    double? fitreDailyAmount,
  }) {
    return SpiritualSeasonPreferences(
      hijriOffsetDays: hijriOffsetDays ?? this.hijriOffsetDays,
      isReligiousDayRemindersEnabled:
          isReligiousDayRemindersEnabled ?? this.isReligiousDayRemindersEnabled,
      isSahurReminderEnabled:
          isSahurReminderEnabled ?? this.isSahurReminderEnabled,
      sahurMinutesBefore: sahurMinutesBefore ?? this.sahurMinutesBefore,
      isIftarReminderEnabled:
          isIftarReminderEnabled ?? this.isIftarReminderEnabled,
      iftarMinutesBefore: iftarMinutesBefore ?? this.iftarMinutesBefore,
      voluntaryFastDates: voluntaryFastDates ?? this.voluntaryFastDates,
      threeMonthsChecklistIds:
          threeMonthsChecklistIds ?? this.threeMonthsChecklistIds,
      ramadanLogs: ramadanLogs ?? this.ramadanLogs,
      fitrePersonCount: fitrePersonCount ?? this.fitrePersonCount,
      fitreDailyAmount: fitreDailyAmount ?? this.fitreDailyAmount,
    );
  }
}

/// Dini günler, Üç Aylar, Ramazan çetelesi ve Hicri ofset tercihlerini saklar.
abstract final class SpiritualSeasonTrackerStorage {
  static String _key(String base, String sessionId) {
    final safe = sessionId.isEmpty ? 'default_user' : sessionId;
    return '${base}_$safe';
  }

  static Future<SpiritualSeasonPreferences> load(String sessionId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final offset = (prefs.getInt(_key('HijriDateOffsetDays', sessionId)) ??
              prefs.getInt('HijriDateOffsetDays') ??
              0)
          .clamp(-1, 1);

      final relReminder =
          prefs.getBool(_key('ReligiousDayRemindersEnabled', sessionId)) ??
              prefs.getBool('ReligiousDayRemindersEnabled') ??
              false;
      final sahurOn =
          prefs.getBool(_key('RamadanSahurReminderEnabled', sessionId)) ??
              prefs.getBool('RamadanSahurReminderEnabled') ??
              false;
      final sahurMin =
          prefs.getInt(_key('RamadanSahurMinutesBefore', sessionId)) ??
              prefs.getInt('RamadanSahurMinutesBefore') ??
              45;
      final iftarOn =
          prefs.getBool(_key('RamadanIftarReminderEnabled', sessionId)) ??
              prefs.getBool('RamadanIftarReminderEnabled') ??
              false;
      final iftarMin =
          prefs.getInt(_key('RamadanIftarMinutesBefore', sessionId)) ??
              prefs.getInt('RamadanIftarMinutesBefore') ??
              15;

      final fastList =
          prefs.getStringList(_key('VoluntaryFastDates', sessionId)) ??
              const [];
      final checkList =
          prefs.getStringList(_key('ThreeMonthsChecklist', sessionId)) ??
              const [];
      final rawLogs = prefs.getString(_key('RamadanDayLogs', sessionId));
      final logs = <String, RamadanDayLog>{};
      if (rawLogs != null && rawLogs.isNotEmpty) {
        final decoded = jsonDecode(rawLogs) as Map<String, dynamic>;
        for (final entry in decoded.entries) {
          if (entry.value is Map<String, dynamic>) {
            logs[entry.key] =
                RamadanDayLog.fromJson(entry.value as Map<String, dynamic>);
          }
        }
      }

      final personCount =
          (prefs.getInt(_key('FitrePersonCount', sessionId)) ?? 1).clamp(1, 50);
      final dailyAmount =
          (prefs.getDouble(_key('FitreDailyAmount', sessionId)) ?? 240.0)
              .clamp(1.0, 100000.0);

      return SpiritualSeasonPreferences(
        hijriOffsetDays: offset,
        isReligiousDayRemindersEnabled: relReminder,
        isSahurReminderEnabled: sahurOn,
        sahurMinutesBefore: sahurMin,
        isIftarReminderEnabled: iftarOn,
        iftarMinutesBefore: iftarMin,
        voluntaryFastDates: fastList.toSet(),
        threeMonthsChecklistIds: checkList.toSet(),
        ramadanLogs: logs,
        fitrePersonCount: personCount,
        fitreDailyAmount: dailyAmount,
      );
    } catch (e) {
      debugPrint('[SpiritualSeasonTrackerStorage] load error: $e');
      return const SpiritualSeasonPreferences();
    }
  }

  static Future<void> save(
    String sessionId,
    SpiritualSeasonPreferences state,
  ) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(
        _key('HijriDateOffsetDays', sessionId),
        state.hijriOffsetDays,
      );
      await prefs.setInt('HijriDateOffsetDays', state.hijriOffsetDays);

      await prefs.setBool(
        _key('ReligiousDayRemindersEnabled', sessionId),
        state.isReligiousDayRemindersEnabled,
      );
      await prefs.setBool(
        'ReligiousDayRemindersEnabled',
        state.isReligiousDayRemindersEnabled,
      );

      await prefs.setBool(
        _key('RamadanSahurReminderEnabled', sessionId),
        state.isSahurReminderEnabled,
      );
      await prefs.setBool(
        'RamadanSahurReminderEnabled',
        state.isSahurReminderEnabled,
      );
      await prefs.setInt(
        _key('RamadanSahurMinutesBefore', sessionId),
        state.sahurMinutesBefore,
      );
      await prefs.setInt(
        'RamadanSahurMinutesBefore',
        state.sahurMinutesBefore,
      );

      await prefs.setBool(
        _key('RamadanIftarReminderEnabled', sessionId),
        state.isIftarReminderEnabled,
      );
      await prefs.setBool(
        'RamadanIftarReminderEnabled',
        state.isIftarReminderEnabled,
      );
      await prefs.setInt(
        _key('RamadanIftarMinutesBefore', sessionId),
        state.iftarMinutesBefore,
      );
      await prefs.setInt(
        'RamadanIftarMinutesBefore',
        state.iftarMinutesBefore,
      );

      await prefs.setStringList(
        _key('VoluntaryFastDates', sessionId),
        state.voluntaryFastDates.toList(),
      );
      await prefs.setStringList(
        _key('ThreeMonthsChecklist', sessionId),
        state.threeMonthsChecklistIds.toList(),
      );

      final logsJson = {
        for (final entry in state.ramadanLogs.entries)
          entry.key: entry.value.toJson(),
      };
      await prefs.setString(
        _key('RamadanDayLogs', sessionId),
        jsonEncode(logsJson),
      );
      await prefs.setInt(
        _key('FitrePersonCount', sessionId),
        state.fitrePersonCount,
      );
      await prefs.setDouble(
        _key('FitreDailyAmount', sessionId),
        state.fitreDailyAmount,
      );
    } catch (e) {
      debugPrint('[SpiritualSeasonTrackerStorage] save error: $e');
    }
  }
}
