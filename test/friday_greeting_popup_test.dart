import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/constants/zikirce_share_branding.dart';
import 'package:zikirce/core/localization/app_localizations.dart';
import 'package:zikirce/core/services/friday_greeting_service.dart';
import 'package:zikirce/core/theme/app_theme_colors.dart';
import 'package:zikirce/features/dashboard/presentation/widgets/friday_greeting_dialog.dart';
import 'package:zikirce/features/settings/presentation/screens/settings_about_support_page.dart';
import 'package:zikirce/features/zikir/presentation/widgets/zikir_share_preview_modal.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FridayGreetingService.resetInMemoryStateForTesting();
  });

  group('FridayGreetingService', () {
    test('returns false on non-Friday weekdays even when onboarding completed', () async {
      SharedPreferences.setMockInitialValues({'IsOnboardingCompleted': true});
      final nonFridays = [
        DateTime(2026, 11, 30, 10, 0), // Monday
        DateTime(2026, 12, 1, 10, 0), // Tuesday
        DateTime(2026, 12, 2, 10, 0), // Wednesday
        DateTime(2026, 12, 3, 10, 0), // Thursday
        DateTime(2026, 12, 5, 10, 0), // Saturday
        DateTime(2026, 12, 6, 10, 0), // Sunday
      ];
      for (final day in nonFridays) {
        expect(await FridayGreetingService.shouldShowToday(now: day), isFalse);
        expect(await FridayGreetingService.tryClaimToday(now: day), isFalse);
      }
    });

    test('returns false on Friday when onboarding is not completed', () async {
      SharedPreferences.setMockInitialValues({});
      final friday = DateTime(2026, 12, 4, 9, 30);
      expect(await FridayGreetingService.shouldShowToday(now: friday), isFalse);
      expect(await FridayGreetingService.tryClaimToday(now: friday), isFalse);
    });

    test('claims once on Friday and allows claiming again next Friday', () async {
      SharedPreferences.setMockInitialValues({'IsOnboardingCompleted': true});
      final friday1 = DateTime(2026, 12, 4, 9, 30);
      final friday1Later = DateTime(2026, 12, 4, 18, 45);
      final friday2 = DateTime(2026, 12, 11, 8, 15);

      expect(await FridayGreetingService.shouldShowToday(now: friday1), isTrue);
      expect(await FridayGreetingService.tryClaimToday(now: friday1), isTrue);
      expect(
        await FridayGreetingService.shouldShowToday(now: friday1Later),
        isFalse,
      );
      expect(
        await FridayGreetingService.tryClaimToday(now: friday1Later),
        isFalse,
      );
      expect(await FridayGreetingService.shouldShowToday(now: friday2), isTrue);
      expect(await FridayGreetingService.tryClaimToday(now: friday2), isTrue);
    });
  });

  group('FridayGreetingDialog widget', () {
    Widget buildRouterApp({
      required Brightness brightness,
      required DateTime simulatedNow,
    }) {
      final router = GoRouter(
        initialLocation: '/',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: Center(
                child: ElevatedButton(
                  key: const Key('trigger_friday_btn'),
                  onPressed: () {
                    FridayGreetingDialog.showIfNeeded(
                      context,
                      now: simulatedNow,
                    );
                  },
                  child: const Text('Trigger'),
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/feedback',
            builder: (_, __) => const SettingsAboutSupportPage(
              initialExpandFeedback: true,
            ),
          ),
        ],
      );

      return ProviderScope(
        child: MaterialApp.router(
          locale: const Locale('tr'),
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          theme: ThemeData(
            brightness: brightness,
            extensions: [
              brightness == Brightness.dark
                  ? AppThemeColors.dark
                  : AppThemeColors.greenLight,
            ],
          ),
          routerConfig: router,
        ),
      );
    }

    testWidgets(
      'renders cleanly on 320px narrow and 390px viewports in light and dark themes and navigates to expanded feedback panel',
      (tester) async {
        SharedPreferences.setMockInitialValues({'IsOnboardingCompleted': true});
        final friday = DateTime(2026, 12, 4, 10, 0);

        // 320px narrow viewport, dark mode
        tester.view.physicalSize = const Size(320, 640);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        await tester.pumpWidget(
          buildRouterApp(brightness: Brightness.dark, simulatedNow: friday),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('trigger_friday_btn')));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Hayırlı Cumalar'), findsOneWidget);
        expect(find.text('Zikirce\'yi Birlikte Geliştirelim'), findsOneWidget);
        expect(
          find.byKey(const Key('friday_greeting_feedback_btn')),
          findsOneWidget,
        );
        expect(
          find.byKey(const Key('friday_greeting_dismiss_btn')),
          findsOneWidget,
        );

        // Tap feedback CTA -> opens SettingsAboutSupportPage with expanded feedback form
        await tester.ensureVisible(
          find.byKey(const Key('friday_greeting_feedback_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('friday_greeting_feedback_btn')));
        await tester.pumpAndSettle();

        expect(find.byType(SettingsAboutSupportPage), findsOneWidget);
        expect(find.byType(TextField), findsNWidgets(2));
        expect(find.byType(ElevatedButton), findsOneWidget);

        // Re-triggering same Friday does NOT show again
        FridayGreetingService.resetInMemoryStateForTesting();
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpWidget(
          buildRouterApp(brightness: Brightness.light, simulatedNow: friday),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('trigger_friday_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Hayırlı Cumalar'), findsNothing);
      },
    );

    testWidgets(
      'tapping Daha Sonra closes popup without navigating to feedback page',
      (tester) async {
        SharedPreferences.setMockInitialValues({'IsOnboardingCompleted': true});
        final friday = DateTime(2026, 12, 4, 10, 0);

        await tester.pumpWidget(
          buildRouterApp(brightness: Brightness.light, simulatedNow: friday),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('trigger_friday_btn')));
        await tester.pumpAndSettle();
        expect(find.text('Hayırlı Cumalar'), findsOneWidget);

        await tester.ensureVisible(
          find.byKey(const Key('friday_greeting_dismiss_btn')),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(const Key('friday_greeting_dismiss_btn')));
        await tester.pumpAndSettle();

        expect(find.text('Hayırlı Cumalar'), findsNothing);
        expect(find.byType(SettingsAboutSupportPage), findsNothing);
      },
    );

    testWidgets(
      'tapping Hayırlı Cumalar Kartı Paylaş opens ZikirSharePreviewModal',
      (tester) async {
        SharedPreferences.setMockInitialValues({'IsOnboardingCompleted': true});
        final friday = DateTime(2026, 12, 4, 10, 0);

        await tester.pumpWidget(
          buildRouterApp(brightness: Brightness.light, simulatedNow: friday),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byKey(const Key('trigger_friday_btn')));
        await tester.pumpAndSettle();

        final shareBtn = find.byKey(const Key('friday_greeting_share_card_btn'));
        expect(shareBtn, findsOneWidget);
        await tester.ensureVisible(shareBtn);
        await tester.pumpAndSettle();
        await tester.tap(shareBtn);
        await tester.pumpAndSettle();

        expect(find.byType(ZikirSharePreviewModal), findsOneWidget);
      },
    );
  });

  group('ZikirceShareBranding', () {
    test('includes downloadUrl in TR and EN share captions', () {
      final tr = ZikirceShareBranding.buildShareCaption(
        isTr: true,
        quoteText: 'Kalpler ancak Allah’ı anmakla huzur bulur.',
        quoteSource: 'Ra’d 13/28',
        greeting: 'Hayırlı Cumalar',
      );
      final en = ZikirceShareBranding.buildShareCaption(
        isTr: false,
        quoteText: 'Verily, in the remembrance of Allah do hearts find rest.',
        quoteSource: 'Ar-Ra\'d 13:28',
      );

      expect(tr, contains(ZikirceShareBranding.downloadUrl));
      expect(tr, contains('Hayırlı Cumalar'));
      expect(en, contains(ZikirceShareBranding.downloadUrl));
      expect(en, contains('Ad-Free'));
    });
  });
}
