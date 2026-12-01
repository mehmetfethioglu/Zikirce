import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../app/router/app_startup_route_config.dart';
import '../../../../core/localization/locale_provider.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/backup_service.dart';
import '../../../../core/services/screen_awake_service.dart';
import '../../../../core/session/session_providers.dart';
import '../../gamification/providers/gamification_refresh_triggers.dart';
import 'settings_notifications_mixin.dart';
import 'settings_prefs_storage.dart';
import 'settings_quran_audio_mixin.dart';
import 'settings_state.dart';
import 'share_card_settings_flags.dart';

export 'settings_state.dart' show SettingsState;

class SettingsNotifier extends StateNotifier<SettingsState>
    with SettingsNotificationsMixin, SettingsQuranAudioMixin {
  @override
  final Ref ref;

  SettingsNotifier(this.ref) : super(const SettingsState()) {
    _loadSettings();
  }

  @override
  set state(SettingsState value) {
    super.state = value;
    ref.read(shareCardsEnabledFlagProvider.notifier).state =
        value.isShareCardsEnabled;
    ref.read(hafizlikRepeatGoalEnabledFlagProvider.notifier).state =
        value.isHafizlikRepeatGoalEnabled;
  }

  @override
  Future<void> setSessionPrefString(
    SharedPreferences prefs,
    String key,
    String value, [
    String? customSessionId,
  ]) =>
      SettingsPrefsStorage.setSessionString(
        prefs,
        ref,
        key,
        value,
        customSessionId,
      );

  @override
  Future<void> setSessionPrefInt(
    SharedPreferences prefs,
    String key,
    int value, [
    String? customSessionId,
  ]) =>
      SettingsPrefsStorage.setSessionInt(
        prefs,
        ref,
        key,
        value,
        customSessionId,
      );

  @override
  Future<void> setSessionPrefBool(
    SharedPreferences prefs,
    String key,
    bool value, [
    String? customSessionId,
  ]) =>
      SettingsPrefsStorage.setSessionBool(
        prefs,
        ref,
        key,
        value,
        customSessionId,
      );

  Future<void> _loadSettings([String? targetSessionId]) async {
    final loaded = await SettingsPrefsStorage.loadSettingsState(
      ref: ref,
      current: state,
      targetSessionId: targetSessionId,
    );
    if (!mounted) return;
    state = loaded.state;
    await ScreenAwakeService.setKeepAwake(loaded.keepScreenAwake);
    if (!mounted) return;
    await refreshAudioStorageInfo();
  }

  void syncFromSession(String name, String avatar) {
    state = state.copyWith(
      userDisplayName: name,
      userProfileImage: avatar,
    );
  }

  Future<void> reloadSettings() => _loadSettings();

  Future<void> reloadForSession(String sessionId) => _loadSettings(sessionId);

  Future<void> setUserDisplayName(String name) async {
    state = state.copyWith(userDisplayName: name);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'UserDisplayName', name);
    await setSessionPrefString(prefs, 'user_display_name', name);

    final activeSession = ref.read(activeSessionProvider);
    if (activeSession.displayName != name) {
      await ref.read(sessionProvider.notifier).updateSession(
            activeSession.copyWith(displayName: name),
          );
    }

    try {
      final db = ref.read(databaseProvider);
      final profile = await db.select(db.userProfiles).getSingleOrNull();
      if (profile != null) {
        await (db.update(db.userProfiles)..where((t) => t.id.equals(profile.id)))
            .write(profile.copyWith(userName: name));
      }
    } catch (e) {
      debugPrint('[SettingsNotifier] setUserDisplayName DB notice: $e');
    }
  }

  Future<void> setUserProfileImage(String path) async {
    state = state.copyWith(userProfileImage: path);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'UserProfileImage', path);
    await setSessionPrefString(prefs, 'avatar', path);

    final activeSession = ref.read(activeSessionProvider);
    if (activeSession.avatar != path) {
      await ref.read(sessionProvider.notifier).updateSession(
            activeSession.copyWith(avatar: path),
          );
    }

    try {
      final db = ref.read(databaseProvider);
      final profile = await db.select(db.userProfiles).getSingleOrNull();
      if (profile != null) {
        await (db.update(db.userProfiles)..where((t) => t.id.equals(profile.id)))
            .write(profile.copyWith(avatar: path));
      }
    } catch (e) {
      debugPrint('[SettingsNotifier] setUserProfileImage DB notice: $e');
    }
  }

  Future<void> setDailyZikirGoal(int count) async {
    state = state.copyWith(dailyZikirGoal: count);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefInt(prefs, 'DailyZikirGoal', count);
    await setSessionPrefInt(prefs, 'ZikirDailyGoal', count);
    await setSessionPrefInt(prefs, 'zikir_daily_goal', count);
    ref.read(dailyGoalsRefreshTriggerProvider.notifier).state++;
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<void> toggleDailyZikirGoal(bool enabled) async {
    state = state.copyWith(isDailyZikirGoalEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsDailyZikirGoalEnabled', enabled);
    await setSessionPrefBool(prefs, 'IsZikirGoalEnabled', enabled);
    ref.read(dailyGoalsRefreshTriggerProvider.notifier).state++;
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<void> setDailyQuranGoal(int count) async {
    state = state.copyWith(dailyQuranGoal: count);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefInt(prefs, 'DailyQuranGoal', count);
    await setSessionPrefInt(prefs, 'KuranDailyGoal', count);
    await setSessionPrefInt(prefs, 'kuran_daily_goal', count);
    ref.read(dailyGoalsRefreshTriggerProvider.notifier).state++;
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<void> toggleDailyQuranGoal(bool enabled) async {
    state = state.copyWith(isDailyQuranGoalEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsDailyQuranGoalEnabled', enabled);
    await setSessionPrefBool(prefs, 'IsKuranGoalEnabled', enabled);
    ref.read(dailyGoalsRefreshTriggerProvider.notifier).state++;
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<void> toggleHafizlikRepeatGoal(bool enabled) async {
    state = state.copyWith(isHafizlikRepeatGoalEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsHafizlikRepeatGoalEnabled', enabled);
    await setSessionPrefBool(prefs, 'IsEzberGoalEnabled', enabled);
    ref.read(dailyGoalsRefreshTriggerProvider.notifier).state++;
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<void> setDailyKazaGoal(int count) async {
    state = state.copyWith(dailyKazaGoal: count);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefInt(prefs, 'DailyKazaGoal', count);
    await setSessionPrefInt(prefs, 'KazaDailyGoal', count);
    await setSessionPrefInt(prefs, 'kaza_daily_goal', count);
    ref.read(dailyGoalsRefreshTriggerProvider.notifier).state++;
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<void> toggleDailyKazaGoal(bool enabled) async {
    state = state.copyWith(isDailyKazaGoalEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsDailyKazaGoalEnabled', enabled);
    await setSessionPrefBool(prefs, 'IsKazaGoalEnabled', enabled);
    ref.read(dailyGoalsRefreshTriggerProvider.notifier).state++;
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<void> toggleExcusedMode(bool enabled) async {
    state = state.copyWith(isExcusedModeEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsExcusedModeEnabled', enabled);
    await setSessionPrefBool(prefs, 'IsSpecialDaysModeEnabled', enabled);
    await setSessionPrefBool(prefs, 'IsZaruriHalEnabled', enabled);
    ref.read(dailyGoalsRefreshTriggerProvider.notifier).state++;
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<void> toggleAutoLocalBackup(bool enabled) async {
    state = state.copyWith(isAutoLocalBackupEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsAutoLocalBackupEnabled', enabled);
    await setSessionPrefBool(prefs, 'IsAutoBackupEnabled', enabled);
    if (enabled) {
      final db = ref.read(databaseProvider);
      final activeSession = ref.read(activeSessionProvider);
      BackupService.triggerAutoBackupBackground(
        db,
        force: true,
        sessionId: activeSession.id,
      );
    }
  }

  Future<void> toggleKeepScreenAwake(bool enabled) async {
    state = state.copyWith(isKeepScreenAwakeEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsKeepScreenAwakeEnabled', enabled);
    await ScreenAwakeService.setKeepAwake(enabled);
  }

  Future<void> toggleStartOnZikir(bool enabled) async {
    state = state.copyWith(isStartOnZikirEnabled: enabled);
    AppStartupRouteConfig.openDirectlyOnZikir = enabled;
    try {
      final prefs = await SharedPreferences.getInstance();
      await setSessionPrefBool(prefs, 'IsStartOnZikirEnabled', enabled);
    } catch (e) {
      debugPrint('[SettingsNotifier] toggleStartOnZikir error: $e');
    }
  }

  Future<void> toggleShareCards(bool enabled) async {
    state = state.copyWith(isShareCardsEnabled: enabled);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefBool(prefs, 'IsShareCardsEnabled', enabled);
  }

  Future<void> setSelectedLanguage(String lang) async {
    state = state.copyWith(selectedLanguage: lang);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'SelectedLanguage', lang);
    await setSessionPrefString(prefs, 'AppLanguage', lang);
    ref.read(localeProvider.notifier).setLanguageCode(lang);
  }

  Future<void> setSelectedBirdAvatar(String bird) async {
    state = state.copyWith(selectedBirdAvatar: bird);
    final prefs = await SharedPreferences.getInstance();
    await setSessionPrefString(prefs, 'SelectedBirdAvatar', bird);
  }
}

final userSettingsProvider =
    StateNotifierProvider<SettingsNotifier, SettingsState>((ref) {
  return SettingsNotifier(ref);
});

final settingsProvider = userSettingsProvider;

final isBoldArabicProvider = Provider<bool>((ref) {
  return ref.watch(userSettingsProvider.select((s) => s.isBoldArabic));
});
