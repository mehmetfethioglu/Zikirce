import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/services/local_notification_service.dart';
import '../../../../core/services/widget_sync_service.dart';
import '../../../../core/session/session_providers.dart';
import '../data/spiritual_season_tracker_storage.dart';
import '../domain/models/religious_calendar_models.dart';
import '../services/religious_calendar_service.dart';
import 'prayer_providers.dart';

class SpiritualSeasonNotifier extends StateNotifier<SpiritualSeasonPreferences> {
  final Ref _ref;
  String _sessionId;
  Future<void>? _pendingLoad;

  SpiritualSeasonNotifier(this._ref, this._sessionId)
      : super(const SpiritualSeasonPreferences()) {
    _pendingLoad = _load();
  }

  Future<void> _load() async {
    final loaded = await SpiritualSeasonTrackerStorage.load(_sessionId);
    if (mounted) {
      state = loaded;
    }
  }

  Future<void> _ensureLoaded() async {
    await _pendingLoad;
  }

  Future<void> reloadForSession(String sessionId) async {
    _sessionId = sessionId;
    _pendingLoad = _load();
    await _pendingLoad;
  }

  Future<void> _persist(SpiritualSeasonPreferences next) async {
    state = next;
    await SpiritualSeasonTrackerStorage.save(_sessionId, next);
  }

  Future<void> toggleVoluntaryFast(String dateStr) async {
    await _ensureLoaded();
    final updated = Set<String>.from(state.voluntaryFastDates);
    if (!updated.remove(dateStr)) {
      updated.add(dateStr);
    }
    await _persist(state.copyWith(voluntaryFastDates: updated));
  }

  Future<void> toggleThreeMonthsChecklist(String id) async {
    await _ensureLoaded();
    final updated = Set<String>.from(state.threeMonthsChecklistIds);
    if (!updated.remove(id)) {
      updated.add(id);
    }
    await _persist(state.copyWith(threeMonthsChecklistIds: updated));
  }

  /// Marks Ramadan fasting status for [dateStr] and syncs excused days to Kaza ('Oruç').
  Future<void> setRamadanFastStatus(
    String dateStr,
    RamadanFastStatus status,
  ) async {
    await _ensureLoaded();
    final logs = Map<String, RamadanDayLog>.from(state.ramadanLogs);
    final prev = logs[dateStr] ?? RamadanDayLog(dateStr: dateStr);
    final prevStatus = prev.fastStatus;
    if (prevStatus == status) return;

    logs[dateStr] = prev.copyWith(fastStatus: status);
    await _persist(state.copyWith(ramadanLogs: logs));

    if (prevStatus != RamadanFastStatus.excused &&
        status == RamadanFastStatus.excused) {
      await _ref.read(kazaNotifierProvider).adjustKaza('Oruç', 1);
    } else if (prevStatus == RamadanFastStatus.excused &&
        status != RamadanFastStatus.excused) {
      await _ref.read(kazaNotifierProvider).adjustKaza('Oruç', -1);
    }
  }

  Future<void> toggleRamadanTeravih(String dateStr) async {
    await _ensureLoaded();
    final logs = Map<String, RamadanDayLog>.from(state.ramadanLogs);
    final prev = logs[dateStr] ?? RamadanDayLog(dateStr: dateStr);
    logs[dateStr] = prev.copyWith(teravihDone: !prev.teravihDone);
    await _persist(state.copyWith(ramadanLogs: logs));
  }

  Future<void> toggleRamadanMukabele(String dateStr) async {
    await _ensureLoaded();
    final logs = Map<String, RamadanDayLog>.from(state.ramadanLogs);
    final prev = logs[dateStr] ?? RamadanDayLog(dateStr: dateStr);
    logs[dateStr] = prev.copyWith(mukabeleDone: !prev.mukabeleDone);
    await _persist(state.copyWith(ramadanLogs: logs));
  }

  Future<void> toggleRamadanSadaqa(String dateStr) async {
    await _ensureLoaded();
    final logs = Map<String, RamadanDayLog>.from(state.ramadanLogs);
    final prev = logs[dateStr] ?? RamadanDayLog(dateStr: dateStr);
    logs[dateStr] = prev.copyWith(sadaqaDone: !prev.sadaqaDone);
    await _persist(state.copyWith(ramadanLogs: logs));
  }

  Future<void> updateFitre({
    int? personCount,
    double? dailyAmount,
  }) async {
    await _ensureLoaded();
    await _persist(
      state.copyWith(
        fitrePersonCount: (personCount ?? state.fitrePersonCount).clamp(1, 50),
        fitreDailyAmount:
            (dailyAmount ?? state.fitreDailyAmount).clamp(1.0, 100000.0),
      ),
    );
  }

  Future<void> setHijriOffset(int offset) async {
    await _ensureLoaded();
    final clamped = offset.clamp(-1, 1);
    await _persist(state.copyWith(hijriOffsetDays: clamped));
    await _resyncWidgets();
  }

  Future<void> updateSeasonalNotifications({
    bool? religiousDaysEnabled,
    bool? sahurEnabled,
    int? sahurMinutesBefore,
    bool? iftarEnabled,
    int? iftarMinutesBefore,
    bool isTurkish = true,
  }) async {
    await _ensureLoaded();
    await _persist(
      state.copyWith(
        isReligiousDayRemindersEnabled: religiousDaysEnabled,
        isSahurReminderEnabled: sahurEnabled,
        sahurMinutesBefore: sahurMinutesBefore,
        isIftarReminderEnabled: iftarEnabled,
        iftarMinutesBefore: iftarMinutesBefore,
      ),
    );
    await _resyncWidgets(isTurkish: isTurkish);
  }

  Future<void> _resyncWidgets({bool isTurkish = true}) async {
    try {
      final overview = ReligiousCalendarService.getOverview(
        DateTime.now(),
        hijriOffsetDays: state.hijriOffsetDays,
      );
      final timings = _ref.read(prayerTimingsProvider).valueOrNull;
      final city = _ref.read(selectedCityProvider);
      await LocalNotificationService.scheduleSeasonalReligiousReminders(
        upcomingDays: overview.annualEntries,
        isEnabled: state.isReligiousDayRemindersEnabled,
        isTurkish: isTurkish,
        timings: timings,
      );
      if (timings != null) {
        await LocalNotificationService.scheduleRamadanReminders(
          timings: timings,
          isSahurEnabled: state.isSahurReminderEnabled,
          sahurMinutesBefore: state.sahurMinutesBefore,
          isIftarEnabled: state.isIftarReminderEnabled,
          iftarMinutesBefore: state.iftarMinutesBefore,
          isTurkish: isTurkish,
          city: city,
        );
        await WidgetSyncService.syncPrayerTimes(
          city: city,
          timings: timings,
          language: isTurkish ? 'tr' : 'en',
          sessionId: _sessionId,
        );
      }
    } catch (e) {
      debugPrint('[SpiritualSeasonNotifier] _resyncWidgets error: $e');
    }
  }
}

final spiritualSeasonProvider = StateNotifierProvider<SpiritualSeasonNotifier,
    SpiritualSeasonPreferences>((ref) {
  final sessionId = ref.watch(activeSessionProvider.select((s) => s.id));
  return SpiritualSeasonNotifier(ref, sessionId);
});

final spiritualCalendarOverviewProvider =
    Provider<SpiritualCalendarOverview>((ref) {
  ref.watch(currentDateProvider);
  final offset = ref.watch(
    spiritualSeasonProvider.select((s) => s.hijriOffsetDays),
  );
  return ReligiousCalendarService.getOverview(
    DateTime.now(),
    hijriOffsetDays: offset,
  );
});

/// `null` means automatic seasonal selection (2 in Ramadan, 1 in Three Months, 0 otherwise).
final selectedSpiritualTabProvider = StateProvider<int?>((ref) => null);
