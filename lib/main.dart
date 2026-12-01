import 'dart:io';
import 'package:desktop_webview_window/desktop_webview_window.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_native_splash/flutter_native_splash.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'core/services/audio_sync_service.dart';
import 'core/services/tafseer_service.dart';
import 'core/services/notification_db_service.dart';
import 'core/services/sound_pool_service.dart';
import 'core/services/local_notification_service.dart';
import 'core/services/prayer_times_service.dart';
import 'core/session/session_manager_service.dart';
import 'core/session/session_providers.dart';
import 'core/session/user_session.dart';
import 'core/theme/theme_provider.dart';
import 'features/namaz_vakitleri/providers/prayer_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'core/config/sentry_config.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'core/services/backup_service.dart';
import 'core/services/cloud_sync_engine.dart';
import 'core/services/core_sync_hooks.dart';
import 'core/providers/tv_mode_provider.dart';
import 'app/app.dart';
import 'app/router/app_router.dart';

void main(List<String> args) async {
  final widgetsBinding = WidgetsFlutterBinding.ensureInitialized();
  FlutterNativeSplash.preserve(widgetsBinding: widgetsBinding);
  if (runWebViewTitleBarWidget(args)) {
    return;
  }

  // Detect Android TV / Leanback or user-enabled TV Mode
  final isTvMode = await TvModeService.detectTvModeAtStartup();
  final isHardwareTv = TvModeService.isHardwareTv;
  if (isTvMode) {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!(prefs.getBool('IsOnboardingCompleted') ?? false)) {
        await prefs.setBool('IsOnboardingCompleted', true);
      }
    } catch (e) {
      debugPrint('[Main] TV onboarding pref notice: $e');
    }
  }

  // Set preferred orientations & system overlay on mobile / Android TV / Foldables
  if (!Platform.isWindows && !Platform.isLinux && !Platform.isMacOS) {
    final isTablet = TvModeService.isCurrentDisplayFoldableOrLarge();

    await TvModeService.applyOrientationForMode(
      isTvMode: isTvMode,
      isTablet: isTablet,
    );

    await SystemChrome.setEnabledSystemUIMode(
      isTvMode ? SystemUiMode.immersiveSticky : SystemUiMode.edgeToEdge,
    );
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.dark,
        statusBarBrightness: Brightness.light,
        systemNavigationBarColor: Colors.transparent,
        systemNavigationBarIconBrightness: Brightness.dark,
        systemNavigationBarContrastEnforced: false,
        systemStatusBarContrastEnforced: false,
      ),
    );
  }

  // Get active session
  final activeSessionId = await SessionManagerService.getActiveSessionId();
  final sessions = await SessionManagerService.loadSessions();

  if (!isHardwareTv) {
    await Future.wait([
      NotificationDbService.initialize(),
      SoundPoolService.initialize(),
      LocalNotificationService.initialize(),
    ]);
  }

  // Pre-load theme settings and prayer city before runApp to prevent flickering / race conditions
  final savedThemeKey = await ThemeNotifier.loadSavedThemeKey(activeSessionId);
  final savedLightSubTheme = await ThemeNotifier.loadSavedLightSubTheme(activeSessionId);
  final savedCity = isHardwareTv ? 'İstanbul' : await CityNotifier.loadSavedCity(activeSessionId);

  try {
    final prefs = await SharedPreferences.getInstance();
    final isDefaultSession = activeSessionId == UserSession.defaultSessionId;
    AppStartupRouteConfig.openDirectlyOnZikir = isDefaultSession
        ? (prefs.getBool('IsStartOnZikirEnabled') ?? false)
        : (prefs.getBool('IsStartOnZikirEnabled_$activeSessionId') ??
            prefs.getBool('IsStartOnZikirEnabled') ??
            false);
  } catch (e) {
    debugPrint('[Main] Start route pref notice: $e');
  }

  // Initialize Sentry with Crash Monitoring & ANR Watchdog
  await SentryFlutter.init(
    (options) {
      options.dsn = SentryConfig.dsn;
      options.release = SentryConfig.release;
      options.tracesSampleRate = 0.2;
      options.anrEnabled = true;
      options.enableAutoPerformanceTracing = true;
      options.beforeSend = SentryConfig.beforeSend;
    },
    appRunner: () {
      // Remove native splash seamlessly right as the first frame of ZikirceSplashOverlay renders
      WidgetsBinding.instance.addPostFrameCallback((_) async {
        FlutterNativeSplash.remove();
        AudioSyncService.initialize();
        if (!isHardwareTv) {
          TafseerService.initialize();
          if (Platform.isAndroid || Platform.isIOS) {
            try {
              final prefs = await SharedPreferences.getInstance();
              final timings = await PrayerTimesService.getPrayerTimes(city: savedCity);
              await LocalNotificationService.scheduleAllPrayerNotifications(
                timings,
                cityOverride: savedCity,
              );

              final isDefaultSession =
                  activeSessionId == UserSession.defaultSessionId;
              final isQuranReminder = isDefaultSession
                  ? (prefs.getBool('IsQuranReminderEnabled') ?? true)
                  : (prefs.getBool('IsQuranReminderEnabled_$activeSessionId') ??
                      prefs.getBool('IsQuranReminderEnabled') ??
                      true);
              final quranTime = isDefaultSession
                  ? (prefs.getString('QuranReminderTime') ?? '21:00')
                  : (prefs.getString('QuranReminderTime_$activeSessionId') ??
                      prefs.getString('QuranReminderTime') ??
                      '21:00');
              await LocalNotificationService.scheduleQuranDailyReminder(
                timeHhmm: quranTime,
                isEnabled: isQuranReminder,
              );

              final isZikirReminder = isDefaultSession
                  ? (prefs.getBool('IsZikirReminderEnabled') ?? true)
                  : (prefs.getBool('IsZikirReminderEnabled_$activeSessionId') ??
                      prefs.getBool('IsZikirReminderEnabled') ??
                      true);
              final zikirTime = isDefaultSession
                  ? (prefs.getString('ZikirReminderTime') ?? '09:00')
                  : (prefs.getString('ZikirReminderTime_$activeSessionId') ??
                      prefs.getString('ZikirReminderTime') ??
                      '09:00');
              await LocalNotificationService.scheduleZikirDailyReminder(
                timeHhmm: zikirTime,
                isEnabled: isZikirReminder,
              );
            } catch (e) {
              debugPrint('[Main] Deferred background tasks notice: $e');
            }
          }
        }
      });

      final container = ProviderContainer(
        overrides: [
          initialSessionStateProvider.overrideWithValue(
            SessionState(
              sessions: sessions,
              activeSessionId: activeSessionId,
              isLoading: false,
            ),
          ),
          initialCityProvider.overrideWithValue(savedCity),
          initialThemeKeyProvider.overrideWithValue(savedThemeKey),
          initialLightSubThemeProvider.overrideWithValue(savedLightSubTheme),
          initialIsTvModeProvider.overrideWithValue(isTvMode),
        ],
      );
      _registerCoreSyncHooks(container);

      ErrorWidget.builder = (FlutterErrorDetails details) {
        debugPrint('[FlutterError] Caught by ErrorWidget.builder: ${details.exception}');
        final isTurkish = WidgetsBinding.instance.platformDispatcher.locale.languageCode == 'tr';
        final title = isTurkish
            ? 'Bileşen Yüklenirken Bir Sorun Oluştu'
            : 'Something Went Wrong Loading This View';
        final fallbackSubtitle = isTurkish
            ? 'Lütfen sayfayı yenileyin veya tekrar deneyin.'
            : 'Please refresh or try again.';
        return Material(
          color: const Color(0xFFECF3F0),
          child: SafeArea(
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.info_outline_rounded, color: Color(0xFF236B56), size: 48),
                    const SizedBox(height: 12),
                    Text(
                      title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Color(0xFF1E2B27)),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      kDebugMode ? details.exceptionAsString() : fallbackSubtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(fontSize: 12, color: Color(0xFF506861)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      };

      runApp(
        UncontrolledProviderScope(
          container: container,
          child: const ZikirceApp(),
        ),
      );
    },
  );
}

void _registerCoreSyncHooks(ProviderContainer container) {
  CloudSyncEngine.instance.setContainer(container);
  CoreSyncHooks.onTriggerDebouncedCloudSync =
      (r, {Duration delay = const Duration(seconds: 3)}) {
    CloudSyncEngine.instance.triggerDebouncedSync(r, delay: delay);
  };
  CoreSyncHooks.onTriggerAutoBackup = (db, {String? sessionId}) {
    BackupService.triggerAutoBackupBackground(db, sessionId: sessionId);
  };
}
