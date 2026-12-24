import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:timezone/data/latest_all.dart' as tz;
import 'package:timezone/timezone.dart' as tz;
import 'package:zikirce/core/services/local_notification_channels.dart';
import 'package:zikirce/core/services/local_notification_special_weekly.dart';
import 'package:zikirce/core/services/prayer_times_models.dart';
import 'package:zikirce/core/session/session_providers.dart';
import 'package:zikirce/core/session/user_session.dart';
import 'package:zikirce/features/settings/providers/settings_prefs_storage.dart';
import 'package:zikirce/features/settings/providers/settings_state.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    tz.initializeTimeZones();
    tz.setLocalLocation(tz.getLocation('Europe/Istanbul'));
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Default Kumru notification sound', () {
    test('SettingsState defaults prayer, reminder, and congratulation sounds to Kumru Sesi', () {
      const state = SettingsState();
      expect(state.selectedPrayerSound, equals('Kumru Sesi'));
      expect(state.selectedReminderSound, equals('Kumru Sesi'));
      expect(state.selectedCongratulationSound, equals('Kumru Sesi'));
      expect(state.selectedDhikrSound, equals('Bülbül Sesi'));
    });

    test('SettingsPrefsStorage.loadSettingsState loads Kumru Sesi defaults when prefs are empty', () async {
      final container = ProviderContainer(
        overrides: [
          initialSessionStateProvider.overrideWithValue(
            SessionState(
              sessions: [UserSession.defaultSession()],
              activeSessionId: UserSession.defaultSessionId,
              isLoading: false,
            ),
          ),
        ],
      );
      addTearDown(container.dispose);

      final loaderProvider = FutureProvider<SettingsState>((ref) async {
        final loaded = await SettingsPrefsStorage.loadSettingsState(
          ref: ref,
          current: const SettingsState(),
        );
        return loaded.state;
      });

      final loaded = await container.read(loaderProvider.future);
      expect(loaded.selectedPrayerSound, equals('Kumru Sesi'));
      expect(loaded.selectedReminderSound, equals('Kumru Sesi'));
      expect(loaded.selectedCongratulationSound, equals('Kumru Sesi'));
      expect(loaded.selectedDhikrSound, equals('Bülbül Sesi'));
    });

    test('resolveNotificationChannelConfig defaults fallback to Kumru while preserving Bulbul', () {
      final emptyCfg = resolveNotificationChannelConfig('');
      expect(emptyCfg.channelId, equals(NotificationIds.channelKumru));
      expect(emptyCfg.darwinSound, equals('kumru.wav'));

      final kumruCfg = resolveNotificationChannelConfig('Kumru Sesi');
      expect(kumruCfg.channelId, equals(NotificationIds.channelKumru));
      expect(kumruCfg.darwinSound, equals('kumru.wav'));

      final doveCfg = resolveNotificationChannelConfig('Dove Sound');
      expect(doveCfg.channelId, equals(NotificationIds.channelKumru));
      expect(doveCfg.darwinSound, equals('kumru.wav'));

      final bulbulCfg = resolveNotificationChannelConfig('Bülbül Sesi');
      expect(bulbulCfg.channelId, equals(NotificationIds.channelBulbul));
      expect(bulbulCfg.darwinSound, equals('bulbul.wav'));

      final nightingaleCfg = resolveNotificationChannelConfig('Nightingale Sound');
      expect(nightingaleCfg.channelId, equals(NotificationIds.channelBulbul));
      expect(nightingaleCfg.darwinSound, equals('bulbul.wav'));
    });

    test('buildSpecialWeeklyAlarmKitRequests falls back to kumru.wav when darwinSound is null', () {
      final now = tz.TZDateTime(tz.local, 2026, 12, 11, 10, 0);
      const cfg = SpecialWeeklyPrefs(
        isFeraciyeEnabled: true,
        feraciyeMinutesBefore: 15,
        feraciyeCustomTime: '',
        feraciyeSound: 'Varsayılan',
        isThursdaySelaEnabled: false,
        thursdaySelaMinutesBefore: 30,
        thursdaySelaCustomTime: '',
        thursdaySelaSound: 'Salâ Sesi',
        isFridaySelaEnabled: false,
        fridaySelaMinutesBefore: 45,
        fridaySelaCustomTime: '',
        fridaySelaSound: 'Salâ Sesi',
      );

      final requests = buildSpecialWeeklyAlarmKitRequests(
        cfg: cfg,
        currentTZNow: now,
        resolveTimingsForDate: (_) => PrayerTimings(
          fajr: '06:00',
          sunrise: '07:30',
          dhuhr: '13:00',
          asr: '15:30',
          maghrib: '18:00',
          isha: '19:30',
          date: '2026-12-11',
        ),
      );

      expect(requests, hasLength(1));
      expect(requests.single.soundFileName, equals('kumru.wav'));
    });
  });
}
