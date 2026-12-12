import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/kiler/domain/kiler_models.dart';
import 'package:organicscore/features/kiler/domain/kiler_service.dart';
import 'package:organicscore/features/recipes/data/in_memory_meal_module_repository.dart';
import 'package:organicscore/features/recipes/data/kilerce_recipe_catalog.dart';
import 'package:organicscore/features/recipes/data/shared_prefs_recipe_taste_repository.dart';
import 'package:organicscore/features/recipes/domain/meal_plan_generator.dart';
import 'package:organicscore/features/recipes/domain/recipe_recommendation_engine.dart';
import 'package:organicscore/features/recipes/presentation/meal_plan_home_screen.dart';
import 'package:organicscore/features/recipes/presentation/recipe_explorer_screen.dart';
import 'package:organicscore/features/recipes/presentation/widgets/recipe_taste_card_content.dart';
import 'package:organicscore/features/recipes/presentation/widgets/recipe_taste_swipe_deck.dart';
import 'package:organicscore/features/recipes/presentation/widgets/smart_weekly_swipe_sheet.dart';
import 'package:organicscore/features/recipes/providers/recipe_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

KilerRecipe _buildTestRecipe({
  required String id,
  required String title,
  String category = RecipeCategoryRegistry.meatFish,
  String regionId = TurkishRegionRegistry.ege,
  List<String> requiredTags = const ['tavuk'],
  List<MealSlot> slots = const [MealSlot.mainCourse],
  int baseHealthScore = 88,
}) {
  return KilerRecipe(
    id: id,
    title: title,
    subtitle: 'Test tarifi',
    emoji: '🍽️',
    category: category,
    regionId: regionId,
    prepMinutes: 10,
    cookMinutes: 15,
    calories: 320,
    proteinGrams: 22,
    baseHealthScore: baseHealthScore,
    requiredTags: requiredTags,
    steps: const ['Hazırla ve pişir.'],
    mealSlots: slots,
    chefTip: 'Sıcak servis edin.',
    isCustom: true,
  );
}

PantryItem _buildTestPantryItem(String tag, {int daysToExpire = 10}) {
  final now = DateTime.now().millisecondsSinceEpoch;
  return PantryItem(
    id: tag.hashCode,
    name: tag,
    normalizedTag: tag,
    brand: 'Ev',
    category: 'Genel',
    storageZone: StorageZone.fridge,
    quantityLevel: QuantityLevel.full,
    unitLabel: '1 Adet',
    healthScore: 95,
    addedAt: now,
    expiresAt: now + (daysToExpire * 86400000),
  );
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() {
    RecipeRecommendationEngine.registerCatalog(kilerceMasterRecipes);
  });

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('RecipeTasteProfile & Repository Unit Tests', () {
    test('recordVote, flip vote, undoLastVote, clearVote, cap & JSON round-trip', () {
      var profile = RecipeTasteProfile.empty;
      expect(profile.isEmpty, isTrue);

      profile = profile.recordVote('r1', RecipeTasteVote.liked, votedAtMs: 100);
      expect(profile.isLiked('r1'), isTrue);
      expect(profile.isDisliked('r1'), isFalse);
      expect(profile.totalRatedCount, 1);

      // Flip r1 from liked to disliked, then undo should restore liked
      profile = profile.recordVote('r1', RecipeTasteVote.disliked, votedAtMs: 200);
      expect(profile.isDisliked('r1'), isTrue);
      expect(profile.isLiked('r1'), isFalse);

      profile = profile.undoLastVote();
      expect(profile.isLiked('r1'), isTrue);
      expect(profile.isDisliked('r1'), isFalse);

      // Undo again removes r1 completely
      profile = profile.undoLastVote();
      expect(profile.isEmpty, isTrue);
      expect(profile.canUndo, isFalse);

      // History cap <= 100
      for (int i = 0; i < 120; i++) {
        profile = profile.recordVote('recipe_$i', RecipeTasteVote.liked, votedAtMs: i);
      }
      expect(profile.history.length, RecipeTasteProfile.maxHistoryEntries);
      expect(profile.likedIds.length, 120);

      // JSON round-trip & clearVote
      final restored = RecipeTasteProfile.fromJsonMap(profile.toJsonMap());
      expect(restored, equals(profile));

      final afterClear = restored.clearVote('recipe_0');
      expect(afterClear.voteFor('recipe_0'), isNull);
      expect(afterClear.cleared().isEmpty, isTrue);
    });

    test('InMemory and SharedPrefs RecipeTasteRepository persist round-trip', () async {
      final inMem = InMemoryRecipeTasteRepository();
      final notifier = RecipeTasteNotifier(repository: inMem, autoLoad: false);
      await notifier.swipeRight('menemen');
      await notifier.swipeLeft('iskembe');

      final loadedMem = await inMem.loadProfile();
      expect(loadedMem.isLiked('menemen'), isTrue);
      expect(loadedMem.isDisliked('iskembe'), isTrue);

      final prefsRepo = SharedPrefsRecipeTasteRepository();
      await prefsRepo.saveProfile(loadedMem);
      final loadedPrefs = await prefsRepo.loadProfile();
      expect(loadedPrefs.isLiked('menemen'), isTrue);
      expect(loadedPrefs.isDisliked('iskembe'), isTrue);

      await prefsRepo.clearProfile();
      expect((await prefsRepo.loadProfile()).isEmpty, isTrue);
      notifier.dispose();
    });
  });

  group('RecipeTasteAffinityIndex, Recommendation & Plan Generator Tests', () {
    test('affinity scores liked/disliked & ignores ubiquitous pantry staples', () {
      final likedSoup = _buildTestRecipe(
        id: 'soup_a',
        title: 'Domatesli Mercimek',
        category: RecipeCategoryRegistry.soup,
        regionId: TurkishRegionRegistry.icAnadolu,
        requiredTags: const ['kirmizi_mercimek', 'tuz', 'su'],
        slots: const [MealSlot.soupStarter],
      );
      final similarSoup = _buildTestRecipe(
        id: 'soup_b',
        title: 'Sebzeli Mercimek',
        category: RecipeCategoryRegistry.soup,
        regionId: TurkishRegionRegistry.icAnadolu,
        requiredTags: const ['kirmizi_mercimek', 'zeytinyagi'],
        slots: const [MealSlot.soupStarter],
      );
      final stapleOnlyDish = _buildTestRecipe(
        id: 'staple_dish',
        title: 'Tuzlu Pilav',
        category: RecipeCategoryRegistry.legumesGrains,
        regionId: TurkishRegionRegistry.karadeniz,
        requiredTags: const ['tuz', 'su', 'pirinc'],
      );

      final profile = RecipeTasteProfile.empty
          .recordVote('soup_a', RecipeTasteVote.liked)
          .recordVote('staple_dish', RecipeTasteVote.disliked);

      final index = RecipeTasteAffinityIndex.build(
        profile,
        [likedSoup, similarSoup, stapleOnlyDish],
      );

      expect(index.tagBalance.containsKey('tuz'), isFalse);
      expect(index.tagBalance.containsKey('su'), isFalse);
      expect(index.tagBalance['kirmizi_mercimek'], 1);
      expect(index.recommendationScoreFor(likedSoup), greaterThan(80));
      expect(index.inferredAffinityFor(similarSoup), greaterThan(0));
      expect(index.recommendationScoreFor(stapleOnlyDish), lessThan(0));
    });

    test('RecipeRecommendationEngine demotes disliked, boosts liked & keeps search working', () {
      final likedMain = _buildTestRecipe(
        id: 'liked_main',
        title: 'Ege Tavuk Sote',
        category: RecipeCategoryRegistry.meatFish,
        regionId: TurkishRegionRegistry.ege,
        requiredTags: const ['tavuk'],
        baseHealthScore: 78,
      );
      final neutralMain = _buildTestRecipe(
        id: 'neutral_main',
        title: 'Klasik Tavuk Haşlama',
        category: RecipeCategoryRegistry.legumesGrains,
        regionId: TurkishRegionRegistry.marmara,
        requiredTags: const ['bulgur'],
        baseHealthScore: 95,
      );
      final dislikedMain = _buildTestRecipe(
        id: 'disliked_main',
        title: 'Acılı Tavuk Kavurma',
        category: RecipeCategoryRegistry.meatFish,
        regionId: TurkishRegionRegistry.guneydogu,
        requiredTags: const ['tavuk'],
        baseHealthScore: 99,
      );

      final taste = RecipeTasteProfile.empty
          .recordVote('liked_main', RecipeTasteVote.liked)
          .recordVote('disliked_main', RecipeTasteVote.disliked);

      final pantry = [
        _buildTestPantryItem('tavuk', daysToExpire: 1),
        _buildTestPantryItem('bulgur', daysToExpire: 1),
      ];

      final browse = RecipeRecommendationEngine.evaluateAll(
        pantryItems: pantry,
        customRecipes: [dislikedMain, neutralMain, likedMain],
        tasteProfile: taste,
        now: DateTime(2026, 12, 8, 19, 0),
      );
      final browseIds = browse.map((m) => m.recipe.id).toList();
      expect(browseIds.indexOf('liked_main'), lessThan(browseIds.indexOf('neutral_main')));
      expect(browseIds.indexOf('neutral_main'), lessThan(browseIds.indexOf('disliked_main')));

      // Explicit search still finds disliked recipe when user asks by name
      final searched = RecipeRecommendationEngine.evaluateAll(
        pantryItems: pantry,
        searchQuery: 'Acılı Tavuk Kavurma',
        customRecipes: [dislikedMain, likedMain],
        tasteProfile: taste,
      );
      expect(searched.any((m) => m.recipe.id == 'disliked_main'), isTrue);

      // Waste rescue excludes disliked recipe when safe alternatives exist
      final rescue = RecipeRecommendationEngine.topWasteRescueRecipes(
        pantryItems: pantry,
        customRecipes: [dislikedMain, likedMain],
        tasteProfile: taste,
      );
      expect(rescue.any((m) => m.recipe.id == 'disliked_main'), isFalse);
    });

    test('MealPlanGenerator excludes disliked recipes across 28 weekly slots and falls back safely', () {
      const dislikedId = 'tavuk_sote_sebzeli';
      const dislikedBreakfastId = 'klasik_menemen';
      final taste = RecipeTasteProfile.empty
          .recordVote(dislikedId, RecipeTasteVote.disliked)
          .recordVote(dislikedBreakfastId, RecipeTasteVote.disliked);

      final plan = MealPlanGenerator.generateWeeklyPlan(
        weekMondayIso: '2026-12-07',
        preset: MealPlanPreset.cleanFamilyBalanced,
        pantryItems: [_buildTestPantryItem('tavuk'), _buildTestPantryItem('yumurta')],
        tasteProfile: taste,
      );
      expect(plan.length, 28);
      expect(plan.any((e) => e.recipeId == dislikedId), isFalse);
      expect(plan.any((e) => e.recipeId == dislikedBreakfastId), isFalse);

      // Balanced weekly deck interleaves slots
      final allEvaluated = RecipeRecommendationEngine.evaluateAll(
        pantryItems: const [],
        prioritizeByTimeOfDay: false,
      );
      final deck = RecipeTasteAffinityIndex.buildBalancedWeeklySwipeDeck(
        matches: allEvaluated,
        profile: taste,
        maxCards: 12,
      );
      expect(deck.length, 12);
      expect(deck.any((m) => m.recipe.id == dislikedId), isFalse);
      expect(deck.map((m) => m.recipe.primarySlot).toSet().length, greaterThanOrEqualTo(3));

      // Edge fallback: if every single recipe is disliked, plan generation still returns 28 entries
      final allDisliked = RecipeTasteProfile(
        dislikedIds: RecipeRecommendationEngine.catalog.map((r) => r.id).toSet(),
      );
      final fallbackPlan = MealPlanGenerator.generateWeeklyPlan(
        weekMondayIso: '2026-12-07',
        preset: MealPlanPreset.zeroWasteSmart,
        pantryItems: const [],
        tasteProfile: allDisliked,
      );
      expect(fallbackPlan.length, 28);
    });
  });

  group('Mealbird Swipe UI & Screen Integration Widget Tests', () {
    for (final entry in <String, ThemeData>{
      'light': AppTheme.lightTheme,
      'dark': AppTheme.amoledDarkTheme,
    }.entries) {
      testWidgets(
        'RecipeTasteSwipeDeck handles drag right/left, button tap & undo cleanly (${entry.key})',
        (tester) async {
          tester.view.physicalSize = const Size(360, 780);
          tester.view.devicePixelRatio = 1.0;
          addTearDown(tester.view.reset);

          final cards = [
            EvaluatedRecipeMatch(
              recipe: _buildTestRecipe(id: 'c1', title: 'Birinci Tarif'),
              matchedRequiredTags: const ['tavuk'],
              missingRequiredTags: const [],
              matchedOptionalTags: const [],
              expiringIngredientsUsed: const [],
              combinedHealthScore: 92,
              profileWarnings: const [],
            ),
            EvaluatedRecipeMatch(
              recipe: _buildTestRecipe(id: 'c2', title: 'İkinci Tarif'),
              matchedRequiredTags: const ['tavuk'],
              missingRequiredTags: const [],
              matchedOptionalTags: const [],
              expiringIngredientsUsed: const [],
              combinedHealthScore: 88,
              profileWarnings: const [],
            ),
          ];

          final List<String> liked = [];
          final List<String> disliked = [];
          int undoCalls = 0;

          await tester.pumpWidget(
            MaterialApp(
              theme: entry.value,
              home: Scaffold(
                body: SafeArea(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: RecipeTasteSwipeDeck(
                      cards: cards,
                      likedCount: 1,
                      dislikedCount: 0,
                      canUndo: true,
                      onSwipeRight: (m) => liked.add(m.recipe.id),
                      onSwipeLeft: (m) => disliked.add(m.recipe.id),
                      onUndo: () => undoCalls += 1,
                      onTapCard: (_) {},
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Birinci Tarif'), findsOneWidget);
          expect(tester.takeException(), isNull);

          // Drag top card right
          await tester.drag(
            find.byKey(const ValueKey('top_c1')),
            const Offset(180, 0),
          );
          await tester.pumpAndSettle();
          expect(liked, ['c1']);

          // Tap dislike button
          await tester.tap(find.byTooltip('Sevmedim'));
          await tester.pumpAndSettle();
          expect(disliked, ['c1']);

          // Tap undo button
          await tester.tap(find.byTooltip('Geri Al'));
          await tester.pumpAndSettle();
          expect(undoCalls, 1);
          expect(tester.takeException(), isNull);
        },
      );
    }

    testWidgets(
      'RecipeExplorerScreen switches to swipe deck, records votes & re-ranks list',
      (tester) async {
        final mealRepo = InMemoryMealModuleRepository();
        final tasteRepo = InMemoryRecipeTasteRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mealModuleRepositoryProvider.overrideWithValue(mealRepo),
              recipeTasteRepositoryProvider.overrideWithValue(tasteRepo),
              activeProfileLoaderProvider.overrideWithValue(() async => null),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: SafeArea(child: RecipeExplorerScreen()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Damak tadını öğret'), findsOneWidget);
        await tester.tap(find.text('Kaydır'));
        await tester.pumpAndSettle();

        expect(find.byType(RecipeTasteSwipeDeck), findsOneWidget);

        final topFace = tester.widget<RecipeTasteCardFace>(
          find.byType(RecipeTasteCardFace).last,
        );
        final firstId = topFace.match.recipe.id;

        // Swipe right via Like button
        await tester.tap(find.byTooltip('Sevdim'));
        await tester.pumpAndSettle();

        final savedAfterLike = await tasteRepo.loadProfile();
        expect(savedAfterLike.isLiked(firstId), isTrue);

        // Return to list view and verify active taste banner
        await tester.tap(find.text('Listeye Dön'));
        await tester.pumpAndSettle();
        expect(find.text('Damak tadı tercihin aktif'), findsOneWidget);
        expect(find.textContaining('1 sevilen'), findsOneWidget);
      },
    );

    testWidgets(
      'MealPlanHomeScreen opens SmartWeeklySwipeSheet and generates plan excluding disliked recipe',
      (tester) async {
        final originalKiler = KilerService.instance.value;
        addTearDown(() => KilerService.instance.value = originalKiler);
        KilerService.instance.value = const KilerState(pantryItems: []);

        final mealRepo = InMemoryMealModuleRepository();
        final tasteRepo = InMemoryRecipeTasteRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              mealModuleRepositoryProvider.overrideWithValue(mealRepo),
              recipeTasteRepositoryProvider.overrideWithValue(tasteRepo),
              activeProfileLoaderProvider.overrideWithValue(() async => null),
            ],
            child: MaterialApp(
              theme: AppTheme.lightTheme,
              home: const Scaffold(
                body: SafeArea(child: MealPlanHomeScreen()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final swipePlanBtn = find.text('Kaydırarak Seç & Planla');
        expect(swipePlanBtn, findsOneWidget);
        await tester.ensureVisible(swipePlanBtn);
        await tester.tap(swipePlanBtn);
        await tester.pumpAndSettle();

        expect(find.byType(SmartWeeklySwipeSheet), findsOneWidget);

        final topFace = tester.widget<RecipeTasteCardFace>(
          find.byType(RecipeTasteCardFace).last,
        );
        final dislikedId = topFace.match.recipe.id;

        await tester.tap(find.byTooltip('Sevmedim'));
        await tester.pumpAndSettle();
        await tester.tap(find.byTooltip('Sevdim'));
        await tester.pumpAndSettle();

        await tester.tap(find.textContaining('Bu Tercihlerle Haftalık Liste Oluştur'));
        await tester.pumpAndSettle();

        final entries = await mealRepo.getEntriesForDateRange('2020-01-01', '2099-12-31');
        expect(entries.length, 28);
        expect(entries.any((e) => e.recipeId == dislikedId), isFalse);
      },
    );
  });
}
