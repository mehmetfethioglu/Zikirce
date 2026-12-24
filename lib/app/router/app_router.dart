import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/providers/tv_mode_provider.dart';
import '../../features/dashboard/presentation/screens/bismillah_dashboard_screen.dart';
import '../../features/dashboard/presentation/screens/detailed_stats_screen.dart';
import '../../features/ezber/presentation/screens/memorization_screen.dart';
import '../../features/hatim/presentation/screens/mukabele_hatim_screen.dart';
import '../../features/irfan/presentation/screens/irfan_meydani_screen.dart';
import '../../features/irfan/presentation/screens/irfan_quiz_session_screen.dart';
import '../../features/kuran/presentation/screens/islamic_book_reader_screen.dart';
import '../../features/kuran/presentation/screens/kuran_page_screen.dart';
import '../../features/kuran/presentation/screens/mushaf_screen.dart';
import '../../features/namaz_vakitleri/presentation/screens/fiqh_library_screen.dart';
import '../../features/namaz_vakitleri/presentation/screens/prayer_times_screen.dart';
import '../../features/namaz_vakitleri/presentation/screens/qibla_compass_screen.dart';
import '../../features/onboarding/presentation/screens/onboarding_screen.dart';
import '../../features/settings/presentation/screens/privacy_policy_screen.dart';
import '../../features/settings/presentation/screens/session_management_screen.dart';
import '../../features/settings/presentation/screens/settings_about_support_page.dart';
import '../../features/settings/presentation/screens/settings_screen.dart';
import '../../features/settings/presentation/screens/user_guide_screen.dart';
import '../../features/zikir/presentation/screens/zikir_counter_screen.dart';
import 'app_deep_link_router.dart';
import 'app_startup_route_config.dart';
import 'main_scaffold_nav_shell.dart';
import 'safe_navigation.dart';

export 'app_startup_route_config.dart';
export 'safe_navigation.dart';

final GlobalKey<NavigatorState> appRootNavigatorKey = GlobalKey<NavigatorState>();
final GlobalKey<NavigatorState> _shellNavigatorKey = GlobalKey<NavigatorState>();

final appRouter = GoRouter(
  navigatorKey: appRootNavigatorKey,
  observers: [
    SentryNavigatorObserver(),
  ],
  initialLocation: AppStartupRouteConfig.resolveInitialLocation(
    isHardwareTv: TvModeService.isHardwareTv,
  ),
  redirect: (context, state) async {
    if (TvModeService.isHardwareTv && state.uri.path == '/onboarding') {
      return '/';
    }
    if (state.uri.path == '/onboarding' || state.uri.path == '/privacy') {
      return null;
    }
    final prefs = await SharedPreferences.getInstance();
    final isCompleted = prefs.getBool('IsOnboardingCompleted') ?? false;
    if (!isCompleted) {
      return '/onboarding';
    }
    if (state.uri.scheme == 'zikirce') {
      final intent = AppDeepLinkRouter.resolveWidgetUri(state.uri);
      return intent?.pushRoute ?? intent?.baseRoute ?? '/';
    }
    return null;
  },
  routes: [
    GoRoute(
      path: '/onboarding',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) {
        final fromSettings = state.uri.queryParameters['fromSettings'] == 'true';
        return OnboardingScreen(isFromSettings: fromSettings);
      },
    ),
    ShellRoute(
      navigatorKey: _shellNavigatorKey,
      builder: (context, state, child) {
        return MainScaffoldWithNavBar(
          state: state,
          shellNavigatorKey: _shellNavigatorKey,
          child: child,
        );
      },
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) => const BismillahDashboardScreen(),
        ),
        GoRoute(
          path: '/zikir',
          builder: (context, state) {
            final openSheet = state.uri.queryParameters['openSheet'] == '1';
            return ZikirCounterScreen(openSelectionSheetOnMount: openSheet);
          },
        ),
        GoRoute(
          path: '/irfan',
          builder: (context, state) {
            final tab = state.uri.queryParameters['tab'];
            final farzId = int.tryParse(state.uri.queryParameters['farzId'] ?? '');
            return IrfanMeydaniScreen(
              initialTab: tab,
              initialFarzId: farzId,
            );
          },
        ),
        GoRoute(
          path: '/zikirlist',
          redirect: (context, state) => '/zikir?openSheet=1',
        ),
        GoRoute(
          path: '/namaz',
          builder: (context, state) {
            final tab = int.tryParse(state.uri.queryParameters['tab'] ?? '');
            return PrayerTimesScreen(initialTab: tab);
          },
        ),
        GoRoute(
          path: '/kuran',
          builder: (context, state) => const KuranPageScreen(),
        ),
      ],
    ),
    GoRoute(
      path: '/mushaf',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) {
        final page = int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 1;
        return MushafScreen(initialPage: page);
      },
    ),
    GoRoute(
      path: '/mukabele',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) {
        final page = int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 1;
        final juz = int.tryParse(state.uri.queryParameters['juz'] ?? '');
        return MukabeleHatimScreen(initialPage: page, initialJuz: juz);
      },
    ),
    GoRoute(
      path: '/ezber',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) => const MemorizationScreen(),
    ),
    GoRoute(
      path: '/settings',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) => const SettingsScreen(),
    ),
    GoRoute(
      path: '/feedback',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) => const SettingsAboutSupportPage(
        initialExpandFeedback: true,
      ),
    ),
    GoRoute(
      path: '/sessions',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) => const SessionManagementScreen(),
    ),
    GoRoute(
      path: '/privacy',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) => const PrivacyPolicyScreen(),
    ),
    GoRoute(
      path: '/guide',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) => const UserGuideScreen(),
    ),
    GoRoute(
      path: '/kulliyat',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) {
        final bookId =
            state.uri.queryParameters['bookId'] ?? 'book_tafseer_kuran_yolu';
        if (bookId == 'book_mushaf') {
          final page = int.tryParse(state.uri.queryParameters['page'] ?? '') ?? 1;
          return MushafScreen(initialPage: page);
        }
        return IslamicBookReaderScreen(bookId: bookId);
      },
    ),
    GoRoute(
      path: '/irfan/quiz',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) => const IrfanQuizSessionScreen(),
    ),
    GoRoute(
      path: '/fiqh',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) {
        final farzId = int.tryParse(state.uri.queryParameters['farzId'] ?? '');
        return FiqhLibraryScreen(initialFarzId: farzId);
      },
    ),
    GoRoute(
      path: '/stats',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) => const DetailedStatsScreen(),
    ),
    GoRoute(
      path: '/qibla',
      parentNavigatorKey: appRootNavigatorKey,
      builder: (context, state) {
        final lat = double.tryParse(state.uri.queryParameters['lat'] ?? '');
        final lng = double.tryParse(state.uri.queryParameters['lng'] ?? '');
        return QiblaCompassScreen(userLat: lat, userLng: lng);
      },
    ),
  ],
);

final SafeRootBackButtonDispatcher appBackButtonDispatcher =
    SafeRootBackButtonDispatcher(router: appRouter);
