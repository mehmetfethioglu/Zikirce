import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/recipes/data/kilerce_recipe_catalog.dart';
import 'package:organicscore/features/recipes/domain/cooking_timer_parser.dart';
import 'package:organicscore/features/recipes/domain/recipe_models.dart';
import 'package:organicscore/features/recipes/presentation/cooking_mode_screen.dart';
import 'package:organicscore/features/recipes/presentation/recipe_detail_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  });

  group('CookingTimerParser Unit Tests', () {
    test('parses minutes, seconds, hours, combined durations, and lower-bound ranges', () {
      expect(
        CookingTimerParser.extractPrimaryDuration('Soğanları 15 dk kavurun.'),
        const Duration(minutes: 15),
      );
      expect(
        CookingTimerParser.extractPrimaryDuration('10-15 dakika kısık ateşte pişirin.'),
        const Duration(minutes: 10),
      );
      expect(
        CookingTimerParser.extractPrimaryDuration('1,5 saat fırında bekletin.'),
        const Duration(minutes: 90),
      );
      expect(
        CookingTimerParser.extractPrimaryDuration('2 saat 30 dk mayalandırın.'),
        const Duration(hours: 2, minutes: 30),
      );
      expect(
        CookingTimerParser.extractPrimaryDuration('Blender ile 45 saniye çırpın.'),
        const Duration(seconds: 45),
      );
      expect(
        CookingTimerParser.extractPrimaryDuration('Tuz ve karabiber ekleyin.'),
        isNull,
      );
    });

    test('formats durations cleanly for UI timer display & chips', () {
      expect(
        CookingTimerParser.formatDuration(const Duration(minutes: 5, seconds: 9)),
        '05:09',
      );
      expect(
        CookingTimerParser.formatDuration(const Duration(hours: 1, minutes: 2, seconds: 3)),
        '01:02:03',
      );
      expect(
        CookingTimerParser.formatChipLabel(const Duration(minutes: 15)),
        '15 dk',
      );
      expect(
        CookingTimerParser.formatChipLabel(const Duration(hours: 1, minutes: 30)),
        '1 sa 30 dk',
      );
    });
  });

  group('CookingModeScreen & RecipeDetail Integration Widget Tests', () {
    testWidgets('CookingModeScreen navigates steps, ticks timer, opens ingredients without overflow on 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final customRecipe = KilerRecipe(
        id: 'test_cooking_mode',
        title: 'Zeytinyağlı Kabak',
        subtitle: '25 dk • 2 kişilik',
        emoji: '🥒',
        category: 'Sebze Yemekleri',
        prepMinutes: 10,
        cookMinutes: 15,
        defaultServings: 2,
        calories: 180,
        proteinGrams: 4,
        difficulty: RecipeDifficulty.easy,
        cookingMethod: CookingMethod.pot,
        requiredTags: const ['kabak', 'sogan'],
        ingredients: const [
          RecipeIngredient(
            name: 'kabak',
            tag: 'kabak',
            amount: 3,
            unit: 'adet',
          ),
        ],
        steps: const [
          'Soğanları 2 dk soteleyin.',
          'Kabakları ekleyip 15 dk pişirin.',
        ],
        chefTip: 'Kısık ateşte kendi suyunda pişirin.',
        baseHealthScore: 94,
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: CookingModeScreen(recipe: customRecipe, servings: 4),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Adım 1 / 2'), findsOneWidget);
      expect(find.text('Soğanları 2 dk soteleyin.'), findsOneWidget);
      expect(find.text('02:00'), findsOneWidget);

      // Start preset timer and verify 1 second ticks down cleanly
      await tester.tap(find.text('2 dk').last);
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      expect(find.text('01:58'), findsOneWidget);

      // Pause & add +1 min
      await tester.tap(find.text('Duraklat'));
      await tester.pump();
      await tester.tap(find.text('+1 dk'));
      await tester.pump();
      expect(find.text('02:58'), findsOneWidget);

      // Open ingredients sheet
      await tester.tap(find.text('Malzemeler'));
      await tester.pumpAndSettle();
      expect(find.text('Malzemeler (4 Porsiyon)'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.close_rounded));
      await tester.pumpAndSettle();

      // Advance to step 2
      await tester.tap(find.text('Sonraki Adım'));
      await tester.pumpAndSettle();
      expect(find.text('Adım 2 / 2'), findsOneWidget);
      expect(find.text('Pişirmeyi Bitir'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('RecipeDetailScreen opens CookingModeScreen from Pişirme Modu chip', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final recipe = findMasterRecipeById('menemen')!;
      final match = EvaluatedRecipeMatch(
        recipe: recipe,
        matchedRequiredTags: const ['yumurta', 'domates'],
        missingRequiredTags: const ['biber'],
        matchedOptionalTags: const [],
        expiringIngredientsUsed: const [],
        longWaitingIngredientsUsed: const [],
        combinedHealthScore: 95,
        profileWarnings: const [],
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: RecipeDetailScreen(match: match),
        ),
      );
      await tester.pumpAndSettle();

      final scrollable = find.byType(Scrollable).first;
      await tester.scrollUntilVisible(
        find.text('Pişirme Modu'),
        200,
        scrollable: scrollable,
      );
      await tester.tap(find.text('Pişirme Modu'));
      await tester.pumpAndSettle();

      expect(find.byType(CookingModeScreen), findsOneWidget);
      expect(find.textContaining('Adım 1 /'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
