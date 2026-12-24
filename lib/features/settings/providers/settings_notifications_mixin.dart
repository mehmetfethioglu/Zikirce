import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/services/local_notification_service.dart';
import '../../../../core/services/prayer_times_service.dart';
import '../../namaz_vakitleri/providers/prayer_providers.dart';
import 'settings_state.dart';

/// Zikir/Kur'an/Namaz/Salâ bildirimleri, vakit ofsetleri ve bildirim sesleri mixin'i.
mixin SettingsNotificationsMixin on StateNotifier<SettingsState> {
  Ref get ref;

  Future<void> setSessionPrefString(
    SharedPreferences prefs,
    String key,
    String value, [
    String? customSessionId,
  ]);
  Future<void> setSessionPrefInt(
    SharedPreferences prefs,
    String key,
    int value, [
    String? customSessionId,
  ]);
  Future<void> setSessionPrefBool(
    SharedPreferences prefs,
    String key,
    bool value, [
    String? customSessionId,
  ]);

  Future<void> toggleZikirReminder(bool enabled) async {
    state = state.copyWith(isZikirReminderEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsZikirReminderEnabled', enabled);
    await prefs.setBool('IsZikirReminderEnabled', enabled);
    await LocalNotificationService.scheduleZikirDailyReminder(
      timeHhmm: state.zikirReminderTime,
      isEnabled: enabled,
    );
  }

  Future<void> setZikirReminderTime(String time) async {
    state = state.copyWith(zikirReminderTime: time);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'ZikirReminderTime', time);
    await prefs.setString('ZikirReminderTime', time);
    if (state.isZikirReminderEnabled) {
      await LocalNotificationService.scheduleZikirDailyReminder(
        timeHhmm: time,
        isEnabled: true,
      );
    }
  }

  Future<void> toggleQuranReminder(bool enabled) async {
    state = state.copyWith(isQuranReminderEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsQuranReminderEnabled', enabled);
    await prefs.setBool('IsQuranReminderEnabled', enabled);
    await LocalNotificationService.scheduleQuranDailyReminder(
      timeHhmm: state.quranReminderTime,
      isEnabled: enabled,
    );
  }

  Future<void> setQuranReminderTime(String time) async {
    state = state.copyWith(quranReminderTime: time);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'QuranReminderTime', time);
    await prefs.setString('QuranReminderTime', time);
    if (state.isQuranReminderEnabled) {
      await LocalNotificationService.scheduleQuranDailyReminder(
        timeHhmm: time,
        isEnabled: true,
      );
    }
  }

  Future<void> toggleNamazReminder(bool enabled) async {
    state = state.copyWith(isNamazReminderEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsNamazReminderEnabled', enabled);
    await prefs.setBool('IsNamazReminderEnabled', enabled);
    if (enabled) {
      await _reschedulePrayersIfActive();
    } else {
      await LocalNotificationService.cancelAllPrayerNotifications();
    }
  }

  Future<void> togglePrayerNotification(String prayerKey, [bool? directVal]) async {
    final currentMap = Map<String, bool>.from(state.prayerNotifications);
    final newVal = directVal ?? !(currentMap[prayerKey] ?? true);
    currentMap[prayerKey] = newVal;
    state = state.copyWith(prayerNotifications: currentMap);

    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'PrayerNotif_$prayerKey', newVal);
    await setSessionPrefBool(prefs, '${prayerKey}NotificationEnabled', newVal);
    await prefs.setBool('${prayerKey}NotificationEnabled', newVal);

    const mapKeys = {
      'İmsak': 'ImsakNotificationEnabled',
      'Güneş': 'GunesNotificationEnabled',
      'Öğle': 'OgleNotificationEnabled',
      'İkindi': 'IkindiNotificationEnabled',
      'Akşam': 'AksamNotificationEnabled',
      'Yatsı': 'YatsiNotificationEnabled',
      'Sabah': 'SabahNotificationEnabled',
    };
    final mapped = mapKeys[prayerKey];
    if (mapped != null) {
      await setSessionPrefBool(prefs, mapped, newVal);
      await prefs.setBool(mapped, newVal);
    }
    await _reschedulePrayersIfActive();
  }

  Future<void> toggleKazaQuestion(bool enabled) async {
    state = state.copyWith(isKazaQuestionEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('KazaQuestionNotificationEnabled', enabled);
    await setSessionPrefBool(prefs, 'KazaQuestionNotificationEnabled', enabled);
    await _reschedulePrayersIfActive();
  }

  Future<void> setKazaQuestionTiming({int? minutesBefore, String? customTime}) async {
    final nextMins = minutesBefore ?? state.kazaQuestionMinutesBefore;
    final nextCustom = customTime ?? state.kazaQuestionCustomTime;
    state = state.copyWith(
      kazaQuestionMinutesBefore: nextMins,
      kazaQuestionCustomTime: nextCustom,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('KazaQuestionMinutesBeforeEnd', nextMins);
    await prefs.setString('KazaQuestionCustomTime', nextCustom);
    await _reschedulePrayersIfActive();
  }

  Future<void> setPrayerTiming(String prayerKey, {int? offsetMinutes, String? customTime}) async {
    final nextOffsets = Map<String, int>.from(state.prayerOffsets);
    final nextCustoms = Map<String, String>.from(state.prayerCustomTimes);
    if (offsetMinutes != null) nextOffsets[prayerKey] = offsetMinutes;
    if (customTime != null) nextCustoms[prayerKey] = customTime;
    state = state.copyWith(
      prayerOffsets: nextOffsets,
      prayerCustomTimes: nextCustoms,
    );
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('PrayerOffset_$prayerKey', nextOffsets[prayerKey] ?? 0);
    await prefs.setString('PrayerCustomTime_$prayerKey', nextCustoms[prayerKey] ?? '');
    await _reschedulePrayersIfActive();
  }

  Future<void> setSelectedDhikrSound(String sound) async {
    state = state.copyWith(selectedDhikrSound: sound);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'SelectedDhikrSound', sound);
  }

  Future<void> setSelectedPrayerSound(String sound) async {
    state = state.copyWith(selectedPrayerSound: sound);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'SelectedPrayerSound', sound);
    await prefs.setString('SelectedPrayerSound', sound);
    await _reschedulePrayersIfActive();
  }

  Future<void> setSelectedReminderSound(String sound) async {
    state = state.copyWith(selectedReminderSound: sound);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'SelectedReminderSound', sound);
    await prefs.setString('SelectedReminderSound', sound);
    final timings = ref.read(prayerTimingsProvider).valueOrNull;
    if (timings != null && state.isNamazReminderEnabled) {
      await LocalNotificationService.scheduleAllPrayerNotifications(timings);
    }
    if (state.isQuranReminderEnabled) {
      await LocalNotificationService.scheduleQuranDailyReminder(
        timeHhmm: state.quranReminderTime,
        isEnabled: true,
      );
    }
    if (state.isZikirReminderEnabled) {
      await LocalNotificationService.scheduleZikirDailyReminder(
        timeHhmm: state.zikirReminderTime,
        isEnabled: true,
      );
    }
  }

  Future<void> setSelectedCongratulationSound(String sound) async {
    state = state.copyWith(selectedCongratulationSound: sound);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'SelectedCongratulationSound', sound);
    await prefs.setString('SelectedCongratulationSound', sound);
  }

  Future<void> _reschedulePrayersIfActive() async {
    if (!state.isNamazReminderEnabled) return;
    final city = ref.read(selectedCityProvider);
    final cached = ref.read(prayerTimingsProvider).valueOrNull;
    final PrayerTimings timings;
    if (cached != null) {
      timings = cached;
    } else {
      PrayerTimings resolved;
      try {
        resolved = await ref.read(prayerTimingsProvider.future);
      } catch (_) {
        resolved = PrayerTimesService.calculateOfflinePrayerTimes(
          city,
          DateTime.now(),
        );
      }
      timings = resolved;
    }
    await LocalNotificationService.scheduleAllPrayerNotifications(
      timings,
      force: true,
      cityOverride: city,
    );
  }

  Future<void> _saveBoolFlagPair(String v2Key, String legacyKey, bool enabled) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(v2Key, enabled);
    await setSessionPrefBool(prefs, v2Key, enabled);
    await prefs.setBool(legacyKey, enabled);
    await setSessionPrefBool(prefs, legacyKey, enabled);
    await _reschedulePrayersIfActive();
  }

  Future<void> _saveOverlayTimingPrefs({
    required String minsKey,
    required int mins,
    required String customKey,
    required String customTime,
    required String soundKey,
    required String sound,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(minsKey, mins);
    await setSessionPrefInt(prefs, minsKey, mins);
    await prefs.setString(customKey, customTime);
    await setSessionPrefString(prefs, customKey, customTime);
    await prefs.setString(soundKey, sound);
    await setSessionPrefString(prefs, soundKey, sound);
    await _reschedulePrayersIfActive();
  }

  Future<void> toggleFeraciyeNotification(bool enabled) async {
    state = state.copyWith(isFeraciyeEnabled: enabled);
    await _saveBoolFlagPair('IsFeraciyeEnabled_v2', 'IsFeraciyeNotificationEnabled', enabled);
  }

  Future<void> setFeraciyeTiming({int? minutesBefore, String? customTime, String? sound}) async {
    final nextMins = minutesBefore ?? state.feraciyeMinutesBefore;
    final nextCustom = customTime ?? state.feraciyeCustomTime;
    final nextSound = sound ?? state.feraciyeSound;
    state = state.copyWith(
      feraciyeMinutesBefore: nextMins,
      feraciyeCustomTime: nextCustom,
      feraciyeSound: nextSound,
    );
    await _saveOverlayTimingPrefs(
      minsKey: 'FeraciyeMinutesBeforeMaghrib',
      mins: nextMins,
      customKey: 'FeraciyeCustomTime',
      customTime: nextCustom,
      soundKey: 'FeraciyeSound',
      sound: nextSound,
    );
  }

  Future<void> toggleThursdaySelaNotification(bool enabled) async {
    state = state.copyWith(isThursdaySelaEnabled: enabled);
    await _saveBoolFlagPair('IsThursdaySelaEnabled_v2', 'IsThursdaySelaNotificationEnabled', enabled);
  }

  Future<void> setThursdaySelaTiming({int? minutesBefore, String? customTime, String? sound}) async {
    final nextMins = minutesBefore ?? state.thursdaySelaMinutesBefore;
    final nextCustom = customTime ?? state.thursdaySelaCustomTime;
    final nextSound = sound ?? state.thursdaySelaSound;
    state = state.copyWith(
      thursdaySelaMinutesBefore: nextMins,
      thursdaySelaCustomTime: nextCustom,
      thursdaySelaSound: nextSound,
    );
    await _saveOverlayTimingPrefs(
      minsKey: 'ThursdaySelaMinutesBeforeIsha',
      mins: nextMins,
      customKey: 'ThursdaySelaCustomTime',
      customTime: nextCustom,
      soundKey: 'ThursdaySelaSound',
      sound: nextSound,
    );
  }

  Future<void> toggleFridaySelaNotification(bool enabled) async {
    state = state.copyWith(isFridaySelaEnabled: enabled);
    await _saveBoolFlagPair('IsFridaySelaEnabled_v2', 'IsFridaySelaNotificationEnabled', enabled);
  }

  Future<void> setFridaySelaTiming({int? minutesBefore, String? customTime, String? sound}) async {
    final nextMins = minutesBefore ?? state.fridaySelaMinutesBefore;
    final nextCustom = customTime ?? state.fridaySelaCustomTime;
    final nextSound = sound ?? state.fridaySelaSound;
    state = state.copyWith(
      fridaySelaMinutesBefore: nextMins,
      fridaySelaCustomTime: nextCustom,
      fridaySelaSound: nextSound,
    );
    await _saveOverlayTimingPrefs(
      minsKey: 'FridaySelaMinutesBeforeDhuhr',
      mins: nextMins,
      customKey: 'FridaySelaCustomTime',
      customTime: nextCustom,
      soundKey: 'FridaySelaSound',
      sound: nextSound,
    );
  }
}
