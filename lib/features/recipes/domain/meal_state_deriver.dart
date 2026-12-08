import '../../kiler/domain/kiler_models.dart';
import '../../kiler/domain/kiler_service.dart';
import 'meal_lifecycle_assistant.dart';
import 'meal_plan_generator.dart';
import 'recipe_recommendation_engine.dart';
import 'recipe_taste_profile.dart';

/// Pure stateless helpers deriving [MealModuleState] snapshots, signatures, and date bounds.
class MealStateDeriver {
  const MealStateDeriver._();

  static MealModuleState createInitialState({
    required KilerState kilerState,
    DateTime? now,
  }) {
    final base = MealModuleState.initial(now: now);
    final recipeById = RecipeRecommendationEngine.buildRecipeIndex();
    final matches = RecipeRecommendationEngine.evaluateAll(
      pantryItems: kilerState.pantryItems,
      filter: base.selectedFilter,
      searchQuery: base.searchQuery,
      category: base.selectedCategory,
      region: base.selectedRegion,
      now: now,
    );
    final wasteRescue = RecipeRecommendationEngine.topWasteRescueRecipes(
      pantryItems: kilerState.pantryItems,
    );
    return base.copyWith(
      recipeById: recipeById,
      evaluatedMatches: matches,
      wasteRescueMatches: wasteRescue,
    );
  }

  static String computePantrySignature(List<PantryItem> items) {
    final List<String> tags = items
        .map((e) => e.normalizedTag.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    final List<String> expiring = items
        .where((e) => e.isExpiringSoon || e.isExpired)
        .map((e) => e.normalizedTag.trim())
        .where((t) => t.isNotEmpty)
        .toSet()
        .toList()
      ..sort();
    return '${tags.join(',')}|${expiring.join(',')}';
  }

  static ({MealModuleState state, RecipeDaypart daypart}) buildDerivedState({
    required MealModuleState next,
    required List<PantryItem> pantryItems,
    required List<MealPlanEntry> lifecycleEntries,
    required DateTime now,
    required RecipeTasteProfile tasteProfile,
  }) {
    final Map<String, String> overrides = next.recipePhotoOverrides;
    final List<KilerRecipe> effectiveCloud = next.cloudRecipes
        .map((c) => next.hydratedCloudRecipes[c.id] ?? c)
        .toList();

    final Map<String, KilerRecipe> rawRecipeById =
        RecipeRecommendationEngine.buildRecipeIndex(
      customRecipes: next.customRecipes,
      additionalRecipes: [
        ...effectiveCloud,
        ...next.hydratedCloudRecipes.values,
      ],
      builtinImageUrls: next.builtinSignedImageUrls,
    );
    final Map<String, KilerRecipe> recipeById = overrides.isEmpty
        ? rawRecipeById
        : {
            for (final entry in rawRecipeById.entries)
              entry.key: applyPhotoOverride(entry.value, overrides),
          };

    final RecipeDaypart daypart = RecipeDaypart.fromDateTime(now);
    final List<EvaluatedRecipeMatch> rawMatches =
        RecipeRecommendationEngine.evaluateAll(
      pantryItems: pantryItems,
      activeProfile: next.activeProfile,
      filter: next.selectedFilter,
      searchQuery: next.searchQuery,
      category: next.selectedCategory,
      region: next.selectedRegion,
      favoriteIds: next.favoriteIds,
      customRecipes: next.customRecipes,
      additionalRecipes: effectiveCloud,
      builtinImageUrls: next.builtinSignedImageUrls,
      cookCounts: next.cookCounts,
      now: now,
      tasteProfile: tasteProfile,
    );
    final List<EvaluatedRecipeMatch> matches = overrides.isEmpty
        ? rawMatches
        : rawMatches
            .map((m) => applyPhotoOverrideToMatch(m, overrides))
            .toList();

    final List<EvaluatedRecipeMatch> rawWasteRescue =
        RecipeRecommendationEngine.topWasteRescueRecipes(
      pantryItems: pantryItems,
      activeProfile: next.activeProfile,
      favoriteIds: next.favoriteIds,
      customRecipes: next.customRecipes,
      builtinImageUrls: next.builtinSignedImageUrls,
      tasteProfile: tasteProfile,
    );
    final List<EvaluatedRecipeMatch> wasteRescueMatches = overrides.isEmpty
        ? rawWasteRescue
        : rawWasteRescue
            .map((m) => applyPhotoOverrideToMatch(m, overrides))
            .toList();

    final List<PlannedShoppingGap> gaps =
        MealPlanShoppingAggregator.computeNetMissingIngredients(
      weekEntries: next.weekEntries,
      recipeById: recipeById,
      pantryItems: pantryItems,
    );

    final List<MealPlanEntry> promptEntries =
        lifecycleEntries.isNotEmpty ? lifecycleEntries : next.weekEntries;
    final List<KitchenDailyPrompt> activePrompts =
        MealLifecycleAssistant.buildDailyPrompts(
      now: now,
      entries: promptEntries,
      recipeById: recipeById,
      pantryItems: pantryItems,
      checkIns: next.slotCheckIns,
    );

    return (
      state: next.copyWith(
        recipeById: recipeById,
        evaluatedMatches: matches,
        weeklyShoppingGaps: gaps,
        wasteRescueMatches: wasteRescueMatches,
        activePrompts: activePrompts,
      ),
      daypart: daypart,
    );
  }

  static KilerRecipe applyPhotoOverride(
    KilerRecipe recipe,
    Map<String, String> overrides,
  ) {
    final String? overridePath = overrides[recipe.id];
    if (overridePath == null || overridePath.isEmpty) return recipe;
    if (recipe.localImagePath == overridePath) return recipe;
    return recipe.copyWith(localImagePath: overridePath);
  }

  static EvaluatedRecipeMatch applyPhotoOverrideToMatch(
    EvaluatedRecipeMatch match,
    Map<String, String> overrides,
  ) {
    final KilerRecipe updatedRecipe =
        applyPhotoOverride(match.recipe, overrides);
    if (identical(updatedRecipe, match.recipe)) return match;
    return EvaluatedRecipeMatch(
      recipe: updatedRecipe,
      matchedRequiredTags: match.matchedRequiredTags,
      missingRequiredTags: match.missingRequiredTags,
      matchedOptionalTags: match.matchedOptionalTags,
      expiringIngredientsUsed: match.expiringIngredientsUsed,
      longWaitingIngredientsUsed: match.longWaitingIngredientsUsed,
      combinedHealthScore: match.combinedHealthScore,
      profileWarnings: match.profileWarnings,
      isFavorite: match.isFavorite,
      cookCount: match.cookCount,
    );
  }

  static (String startIso, String endIso) lifecycleBounds(
    String weekStartIso,
    String weekEndIso,
    DateTime now,
  ) {
    final DateTime today = DateTime(now.year, now.month, now.day);
    final String yesterdayIso =
        MealDateUtils.toIsoDate(today.subtract(const Duration(days: 1)));
    final String tomorrowIso =
        MealDateUtils.toIsoDate(today.add(const Duration(days: 1)));
    final String minIso =
        weekStartIso.compareTo(yesterdayIso) <= 0 ? weekStartIso : yesterdayIso;
    final String maxIso =
        weekEndIso.compareTo(tomorrowIso) >= 0 ? weekEndIso : tomorrowIso;
    return (minIso, maxIso);
  }

  static List<MealPlanEntry> filterWeekEntries(
    List<MealPlanEntry> entries,
    String startIso,
    String endIso,
  ) {
    return entries
        .where(
          (e) =>
              e.planDate.compareTo(startIso) >= 0 &&
              e.planDate.compareTo(endIso) <= 0,
        )
        .toList();
  }

  static (String startIso, String endIso) weekBounds(String mondayIso) {
    final DateTime monday = MealDateUtils.startOfWeekMonday(
      MealDateUtils.fromIsoDate(mondayIso),
    );
    final DateTime sunday = monday.add(const Duration(days: 6));
    return (MealDateUtils.toIsoDate(monday), MealDateUtils.toIsoDate(sunday));
  }
}
