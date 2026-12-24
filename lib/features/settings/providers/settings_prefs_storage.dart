import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../app/router/app_startup_route_config.dart';
import '../../../../core/session/session_manager_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/utils/pref_utils.dart';
import 'settings_state.dart';

/// SharedPreferences anahtar çözümleme ve başlangıç SettingsState yükleme yardımcısı.
abstract final class SettingsPrefsStorage {
  static String sessionKey(
    String baseKey,
    Ref ref, [
    String? customSessionId,
  ]) {
    final sid = customSessionId ?? ref.read(activeSessionProvider).id;
    if (sid != UserSession.defaultSessionId && sid.isNotEmpty) {
      return '${baseKey}_$sid';
    }
    return baseKey;
  }

  static Future<void> setSessionString(
    SharedPreferences prefs,
    Ref ref,
    String key,
    String value, [
    String? customSessionId,
  ]) async {
    final sid = customSessionId ?? ref.read(activeSessionProvider).id;
    await prefs.setString(sessionKey(key, ref, sid), value);
    if (sid == UserSession.defaultSessionId) {
      await prefs.setString(key, value);
    }
  }

  static Future<void> setSessionInt(
    SharedPreferences prefs,
    Ref ref,
    String key,
    int value, [
    String? customSessionId,
  ]) async {
    final sid = customSessionId ?? ref.read(activeSessionProvider).id;
    await prefs.setInt(sessionKey(key, ref, sid), value);
    if (sid == UserSession.defaultSessionId) {
      await prefs.setInt(key, value);
    }
  }

  static Future<void> setSessionBool(
    SharedPreferences prefs,
    Ref ref,
    String key,
    bool value, [
    String? customSessionId,
  ]) async {
    final sid = customSessionId ?? ref.read(activeSessionProvider).id;
    await prefs.setBool(sessionKey(key, ref, sid), value);
    if (sid == UserSession.defaultSessionId) {
      await prefs.setBool(key, value);
    }
  }

  static Future<({SettingsState state, bool keepScreenAwake})> loadSettingsState({
    required Ref ref,
    required SettingsState current,
    String? targetSessionId,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final sid = targetSessionId ?? ref.read(activeSessionProvider).id;
    final sessions = await SessionManagerService.loadSessions();
    final matching = sessions.firstWhere(
      (s) => s.id == sid,
      orElse: () => UserSession.defaultSession(),
    );

    final withCore = _loadCoreAndGoals(
      prefs: prefs,
      ref: ref,
      sid: sid,
      matchingSession: matching,
      state: current,
    );
    final withPrayer = _loadPrayerAndSela(
      prefs: prefs,
      ref: ref,
      sid: sid,
      state: withCore,
    );
    final nextState = _loadReadingAndDesktop(
      prefs: prefs,
      ref: ref,
      sid: sid,
      state: withPrayer,
    );
    return (
      state: nextState,
      keepScreenAwake: nextState.isKeepScreenAwakeEnabled,
    );
  }

  static SettingsState _loadCoreAndGoals({
    required SharedPreferences prefs,
    required Ref ref,
    required String sid,
    required UserSession matchingSession,
    required SettingsState state,
  }) {
    final isDefault = sid == UserSession.defaultSessionId;
    final sfx = isDefault ? '' : '_$sid';
    final name = isDefault
        ? PrefUtils.getStringFromKeys(prefs, ['UserDisplayName', 'user_display_name'], matchingSession.displayName)
        : (prefs.getString('UserDisplayName_$sid') ??
            prefs.getString('user_display_name_$sid') ??
            matchingSession.displayName);
    final avatar = isDefault
        ? PrefUtils.getStringFromKeys(prefs, ['UserProfileImage', 'avatar', 'ProfileImagePath'], matchingSession.avatar)
        : (prefs.getString('UserProfileImage_$sid') ??
            prefs.getString('avatar_$sid') ??
            matchingSession.avatar);
    final isStartOnZikir = PrefUtils.getBoolFromKeys(prefs, ['IsStartOnZikirEnabled$sfx', 'IsStartOnZikirEnabled'], false);
    AppStartupRouteConfig.openDirectlyOnZikir = isStartOnZikir;

    return state.copyWith(
      userDisplayName: name,
      userProfileImage: avatar,
      dailyZikirGoal: PrefUtils.getIntFromKeys(prefs, ['DailyZikirGoal$sfx', 'zikir_daily_goal$sfx', 'ZikirDailyGoal$sfx', 'DailyZikirGoal'], 100),
      isDailyZikirGoalEnabled: PrefUtils.getBoolFromKeys(prefs, ['IsDailyZikirGoalEnabled$sfx', 'IsZikirGoalEnabled$sfx', 'IsDailyZikirGoalEnabled'], true),
      dailyQuranGoal: PrefUtils.getIntFromKeys(prefs, ['DailyQuranGoal$sfx', 'kuran_daily_goal$sfx', 'KuranDailyGoal$sfx', 'DailyQuranGoal'], 5),
      isDailyQuranGoalEnabled: PrefUtils.getBoolFromKeys(prefs, ['IsDailyQuranGoalEnabled$sfx', 'IsKuranGoalEnabled$sfx', 'IsDailyQuranGoalEnabled'], true),
      isHafizlikRepeatGoalEnabled: PrefUtils.getBoolFromKeys(prefs, ['IsHafizlikRepeatGoalEnabled$sfx', 'IsEzberGoalEnabled$sfx', 'IsHafizlikRepeatGoalEnabled'], false),
      dailyKazaGoal: PrefUtils.getIntFromKeys(prefs, ['DailyKazaGoal$sfx', 'kaza_daily_goal$sfx', 'KazaDailyGoal$sfx', 'DailyKazaGoal'], 1),
      isDailyKazaGoalEnabled: PrefUtils.getBoolFromKeys(prefs, ['IsDailyKazaGoalEnabled$sfx', 'IsKazaGoalEnabled$sfx', 'IsDailyKazaGoalEnabled'], true),
      isExcusedModeEnabled: PrefUtils.getBoolFromKeys(prefs, ['IsExcusedModeEnabled$sfx', 'IsSpecialDaysModeEnabled$sfx', 'IsZaruriHalEnabled$sfx', 'IsExcusedModeEnabled'], false),
      isAutoLocalBackupEnabled: PrefUtils.getBoolFromKeys(prefs, ['IsAutoLocalBackupEnabled$sfx', 'IsAutoBackupEnabled$sfx', 'IsAutoLocalBackupEnabled'], true),
      isKeepScreenAwakeEnabled: PrefUtils.getBool(prefs, sessionKey('IsKeepScreenAwakeEnabled', ref, sid), false),
      isStartOnZikirEnabled: isStartOnZikir,
      isShareCardsEnabled: PrefUtils.getBoolFromKeys(prefs, ['IsShareCardsEnabled$sfx', 'IsShareCardsEnabled'], true),
      selectedLanguage: PrefUtils.getStringFromKeys(prefs, ['SelectedLanguage$sfx', 'AppLanguage$sfx', 'app_language$sfx', 'SelectedLanguage', 'AppLanguage', 'app_language'], 'tr'),
      selectedBirdAvatar: PrefUtils.getString(prefs, sessionKey('SelectedBirdAvatar', ref, sid), 'Kuş 1 (Varsayılan)'),
    );
  }

  static SettingsState _loadPrayerAndSela({
    required SharedPreferences prefs,
    required Ref ref,
    required String sid,
    required SettingsState state,
  }) {
    String k(String base) => sessionKey(base, ref, sid);
    const prayers = ['İmsak', 'Güneş', 'Öğle', 'İkindi', 'Akşam', 'Yatsı'];
    final prayerMap = <String, bool>{
      'İmsak': PrefUtils.getBool(prefs, k('PrayerNotif_İmsak'), prefs.getBool('ImsakNotificationEnabled') ?? true),
      'Güneş': PrefUtils.getBool(prefs, k('PrayerNotif_Güneş'), prefs.getBool('GunesNotificationEnabled') ?? true),
      'Öğle': PrefUtils.getBool(prefs, k('PrayerNotif_Öğle'), prefs.getBool('OgleNotificationEnabled') ?? true),
      'İkindi': PrefUtils.getBool(prefs, k('PrayerNotif_İkindi'), prefs.getBool('IkindiNotificationEnabled') ?? true),
      'Akşam': PrefUtils.getBool(prefs, k('PrayerNotif_Akşam'), prefs.getBool('AksamNotificationEnabled') ?? true),
      'Yatsı': PrefUtils.getBool(prefs, k('PrayerNotif_Yatsı'), prefs.getBool('YatsiNotificationEnabled') ?? true),
    };

    return state.copyWith(
      isZikirReminderEnabled: PrefUtils.getBool(prefs, k('IsZikirReminderEnabled'), true),
      zikirReminderTime: PrefUtils.getString(prefs, k('ZikirReminderTime'), '09:00'),
      isQuranReminderEnabled: PrefUtils.getBool(prefs, k('IsQuranReminderEnabled'), true),
      quranReminderTime: PrefUtils.getString(prefs, k('QuranReminderTime'), '21:00'),
      isNamazReminderEnabled: PrefUtils.getBool(prefs, k('IsNamazReminderEnabled'), prefs.getBool('IsNamazReminderEnabled') ?? true),
      isKazaQuestionEnabled: PrefUtils.getBool(prefs, k('KazaQuestionNotificationEnabled'), prefs.getBool('KazaQuestionNotificationEnabled') ?? true),
      kazaQuestionMinutesBefore: prefs.getInt('KazaQuestionMinutesBeforeEnd') ?? 45,
      kazaQuestionCustomTime: prefs.getString('KazaQuestionCustomTime') ?? '',
      prayerNotifications: prayerMap,
      prayerOffsets: {for (final p in prayers) p: prefs.getInt('PrayerOffset_$p') ?? 0},
      prayerCustomTimes: {for (final p in prayers) p: prefs.getString('PrayerCustomTime_$p') ?? ''},
      selectedDhikrSound: PrefUtils.getString(prefs, k('SelectedDhikrSound'), 'Bülbül Sesi'),
      selectedPrayerSound: PrefUtils.getString(prefs, k('SelectedPrayerSound'), prefs.getString('SelectedPrayerSound') ?? 'Kumru Sesi'),
      selectedReminderSound: PrefUtils.getString(prefs, k('SelectedReminderSound'), prefs.getString('SelectedReminderSound') ?? 'Kumru Sesi'),
      selectedCongratulationSound: PrefUtils.getString(prefs, k('SelectedCongratulationSound'), prefs.getString('SelectedCongratulationSound') ?? 'Kumru Sesi'),
      isFeraciyeEnabled: PrefUtils.getBool(prefs, k('IsFeraciyeEnabled_v2'), prefs.getBool('IsFeraciyeEnabled_v2') ?? false),
      feraciyeMinutesBefore: PrefUtils.getInt(prefs, k('FeraciyeMinutesBeforeMaghrib'), prefs.getInt('FeraciyeMinutesBeforeMaghrib') ?? 15),
      feraciyeCustomTime: PrefUtils.getString(prefs, k('FeraciyeCustomTime'), prefs.getString('FeraciyeCustomTime') ?? ''),
      feraciyeSound: PrefUtils.getString(prefs, k('FeraciyeSound'), prefs.getString('FeraciyeSound') ?? 'Feraciye Duası'),
      isThursdaySelaEnabled: PrefUtils.getBool(prefs, k('IsThursdaySelaEnabled_v2'), prefs.getBool('IsThursdaySelaEnabled_v2') ?? false),
      thursdaySelaMinutesBefore: PrefUtils.getInt(prefs, k('ThursdaySelaMinutesBeforeIsha'), prefs.getInt('ThursdaySelaMinutesBeforeIsha') ?? 30),
      thursdaySelaCustomTime: PrefUtils.getString(prefs, k('ThursdaySelaCustomTime'), prefs.getString('ThursdaySelaCustomTime') ?? ''),
      thursdaySelaSound: PrefUtils.getString(prefs, k('ThursdaySelaSound'), prefs.getString('ThursdaySelaSound') ?? 'Salâ Sesi'),
      isFridaySelaEnabled: PrefUtils.getBool(prefs, k('IsFridaySelaEnabled_v2'), prefs.getBool('IsFridaySelaEnabled_v2') ?? false),
      fridaySelaMinutesBefore: PrefUtils.getInt(prefs, k('FridaySelaMinutesBeforeDhuhr'), prefs.getInt('FridaySelaMinutesBeforeDhuhr') ?? 45),
      fridaySelaCustomTime: PrefUtils.getString(prefs, k('FridaySelaCustomTime'), prefs.getString('FridaySelaCustomTime') ?? ''),
      fridaySelaSound: PrefUtils.getString(prefs, k('FridaySelaSound'), prefs.getString('FridaySelaSound') ?? 'Salâ Sesi'),
    );
  }

  static SettingsState _loadReadingAndDesktop({
    required SharedPreferences prefs,
    required Ref ref,
    required String sid,
    required SettingsState state,
  }) {
    String k(String base) => sessionKey(base, ref, sid);
    return state.copyWith(
      selectedQuranTheme: PrefUtils.getString(prefs, k('SelectedQuranTheme'), 'Klasik Sarı / Amasya'),
      selectedEzberTheme: PrefUtils.getString(prefs, k('SelectedEzberTheme'), 'Açık / Beyaz'),
      isBoldArabic: PrefUtils.getBool(prefs, k('IsBoldArabic'), false),
      isMaskingMode: PrefUtils.getBool(prefs, k('IsMaskingMode'), false),
      isBlurMode: PrefUtils.getBool(prefs, k('IsBlurMode'), false),
      isPlayBesmeleOnStartEnabled: PrefUtils.getBool(prefs, k('IsPlayBesmeleOnStartEnabled'), true),
      wordTrackingMode: PrefUtils.getString(prefs, k('WordTrackingMode'), 'highlight'),
      desktopMouseWheelEnabled: prefs.getBool('DesktopMouseWheelEnabled') ?? true,
      desktopFullScreenClickEnabled: prefs.getBool('DesktopFullScreenClickEnabled') ?? true,
      desktopSpaceKeyEnabled: prefs.getBool('DesktopSpaceKeyEnabled') ?? true,
      desktopEnterKeyEnabled: prefs.getBool('DesktopEnterKeyEnabled') ?? true,
      desktopArrowKeysEnabled: prefs.getBool('DesktopArrowKeysEnabled') ?? true,
    );
  }
}
