import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/services/locale_controller.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/family_profiles/domain/family_profile_engine.dart';
import 'package:organicscore/features/profile/presentation/google_account_card.dart';
import 'package:organicscore/features/profile/presentation/home_profile_card.dart';
import 'package:organicscore/features/scoring/domain/organic_score_calculator.dart';
import 'package:organicscore/features/scoring/presentation/personal_sensitivity_modal.dart';
import 'package:organicscore/features/scoring/presentation/transparent_score_card.dart';
import 'package:organicscore/features/settings/presentation/kilerce_settings_screen.dart';
import 'package:organicscore/l10n/app_localizations.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    LocaleController.instance.resetForTesting();
  });

  group('LocaleController (Faz 4)', () {
    test('defaults to null system locale and persists TR/EN/DE overrides', () async {
      await LocaleController.instance.loadSavedLocale();
      expect(LocaleController.instance.value, isNull);
      expect(LocaleController.instance.currentCode, isEmpty);

      await LocaleController.instance.setLanguageCode('de');
      expect(LocaleController.instance.value, const Locale('de'));
      expect(LocaleController.instance.currentCode, 'de');

      // Reload from mocked SharedPreferences to verify persistence.
      LocaleController.instance.resetForTesting();
      await LocaleController.instance.loadSavedLocale();
      expect(LocaleController.instance.value, const Locale('de'));

      await LocaleController.instance.setLanguageCode('');
      expect(LocaleController.instance.value, isNull);
    });
  });

  group('Dalga 5 Widget Decomposition & Settings Language Switcher', () {
    testWidgets(
      'TransparentScoreCard renders score & expands itemized factors without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final scoreResult = OrganicScoreCalculator.calculate(
          riskLevels: const ['LOW'],
          sugarGramsPer100g: 3.0,
          satFatGramsPer100g: 1.2,
          sodiumGramsPer100g: 0.1,
          fiberGramsPer100g: 5.0,
          proteinGramsPer100g: 6.0,
          novaGroup: 1,
        );
        final profile = FamilyProfile(
          id: 1,
          profileName: 'Ela',
          isActive: true,
          restrictions: const ['HIGH_SUGAR'],
        );
        final personalMatch = OrganicScoreCalculator.evaluatePersonalMatch(
          scoreResult: scoreResult,
          sensitivity: profile.sensitivity,
          profileName: profile.profileName,
          rawIngredients: 'Yulaf ezmesi',
          riskLevels: const ['LOW'],
          activeProfileRestrictions: profile.restrictions,
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: TransparentScoreCard(
                  scoreResult: scoreResult,
                  personalMatch: personalMatch,
                  activeProfile: profile,
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(TransparentScoreCard), findsOneWidget);
        expect(find.text('Açık Puan Karnesi'), findsOneWidget);
        await tester.tap(find.text('Açık Puan Karnesi'));
        await tester.pumpAndSettle();
        expect(find.textContaining('Lif'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'HomeProfileCard & GoogleAccountCard render cleanly on 360x780',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final activeProfile = FamilyProfile(
          id: 1,
          profileName: 'Ahmet',
          isActive: true,
          restrictions: const ['GLUTEN'],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    HomeProfileCard(activeProfile: activeProfile),
                    const SizedBox(height: 16),
                    const GoogleAccountCard(),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(HomeProfileCard), findsOneWidget);
        expect(find.textContaining('Ahmet'), findsWidgets);
        expect(find.text('Google Hesabı & Bulut Eşitleme'), findsOneWidget);

        // Open and close offline restore dialog to verify controller lifecycle.
        await tester.scrollUntilVisible(
          find.text('Gelişmiş Çevrimdışı Yedekleme (JSON)'),
          150,
        );
        await tester.tap(find.text('Gelişmiş Çevrimdışı Yedekleme (JSON)'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Metinden Yükle'));
        await tester.pumpAndSettle();
        expect(find.text('JSON Yedeğinden Yükle'), findsOneWidget);
        await tester.tap(find.text('Vazgeç'));
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'PersonalSensitivityModal opens and renders presets & restrictions without overflow',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final profile = FamilyProfile(
          id: 7,
          profileName: 'Zeynep',
          isActive: true,
          restrictions: const ['HIGH_SUGAR'],
        );

        await tester.pumpWidget(
          MaterialApp(
            theme: AppTheme.lightTheme,
            home: Scaffold(
              body: Builder(
                builder: (ctx) => Center(
                  child: ElevatedButton(
                    onPressed: () => PersonalSensitivityModal.show(
                      ctx,
                      profile: profile,
                    ),
                    child: const Text('Aç'),
                  ),
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.text('Aç'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Zeynep'), findsWidgets);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'KilerceSettingsScreen switches live language override to Deutsch (de)',
      (tester) async {
        tester.view.physicalSize = const Size(360, 780);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        await tester.pumpWidget(
          ListenableBuilder(
            listenable: LocaleController.instance,
            builder: (context, _) {
              return MaterialApp(
                locale: LocaleController.instance.value,
                localizationsDelegates: AppLocalizations.localizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: AppTheme.lightTheme,
                home: const KilerceSettingsScreen(),
              );
            },
          ),
        );
        await tester.pumpAndSettle();

        final scrollable = find.byType(Scrollable).first;
        await tester.scrollUntilVisible(
          find.text('Deutsch'),
          200,
          scrollable: scrollable,
        );
        await tester.ensureVisible(find.text('Deutsch'));
        await tester.pumpAndSettle();
        expect(find.text('Uygulama Dili'), findsOneWidget);
        expect(find.text('Sistem'), findsWidgets);
        expect(find.text('Türkçe'), findsOneWidget);
        expect(find.text('English'), findsOneWidget);
        expect(find.text('Deutsch'), findsOneWidget);

        await tester.tap(find.text('Deutsch'));
        await tester.pumpAndSettle();

        expect(LocaleController.instance.value, const Locale('de'));
        expect(tester.takeException(), isNull);
      },
    );
  });
}
