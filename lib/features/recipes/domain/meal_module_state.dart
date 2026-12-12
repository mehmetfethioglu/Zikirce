import '../../family_profiles/domain/family_profile_engine.dart';
import '../../kiler/domain/kiler_models.dart';
import 'kiler_recipe.dart';
import 'meal_plan_models.dart';
import 'recipe_enums.dart';

enum SlotResolutionType {
  cookedPlanned('COOKED_PLANNED', 'Planlı Yemek Pişirildi'),
  ateFromPantry('ATE_FROM_PANTRY', 'Kilerden Tüketildi'),
  skippedOutside('SKIPPED_OUTSIDE', 'Dışarıda / Tüketilmedi'),
  snoozedMissingAlert('SNOOZED_MISSING_ALERT', 'Sonraya Bırakıldı');

  final String dbCode;
  final String label;
  const SlotResolutionType(this.dbCode, this.label);

  static SlotResolutionType fromDb(String? code) {
    for (final val in SlotResolutionType.values) {
      if (val.dbCode == code || val.name == code) return val;
    }
    return SlotResolutionType.skippedOutside;
  }
}

/// Persistence record of user responses to planned or empty meal slot prompts.
class SlotCheckInRecord {
  final int? id;
  final String planDate;
  final MealSlot mealSlot;
  final SlotResolutionType resolutionType;
  final String? note;
  final int resolvedAt;

  const SlotCheckInRecord({
    this.id,
    required this.planDate,
    required this.mealSlot,
    required this.resolutionType,
    this.note,
    required this.resolvedAt,
  });

  String get slotKey => '$planDate|${mealSlot.dbCode}';

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'plan_date': planDate,
        'meal_slot': mealSlot.dbCode,
        'resolution_type': resolutionType.dbCode,
        'note': note,
        'resolved_at': resolvedAt,
      };

  factory SlotCheckInRecord.fromMap(Map<String, dynamic> map) {
    return SlotCheckInRecord(
      id: map['id'] as int?,
      planDate: (map['plan_date'] as String?) ?? '',
      mealSlot: MealSlot.fromDb(map['meal_slot'] as String?),
      resolutionType:
          SlotResolutionType.fromDb(map['resolution_type'] as String?),
      note: map['note'] as String?,
      resolvedAt: (map['resolved_at'] as int?) ?? 0,
    );
  }
}

/// Custom user-captured real food photo linked to a catalog/custom recipe.
class RecipePhotoOverride {
  final String recipeId;
  final String localPath;
  final int updatedAt;

  const RecipePhotoOverride({
    required this.recipeId,
    required this.localPath,
    required this.updatedAt,
  });

  Map<String, dynamic> toMap() => {
        'recipe_id': recipeId,
        'local_path': localPath,
        'updated_at': updatedAt,
      };

  factory RecipePhotoOverride.fromMap(Map<String, dynamic> map) {
    return RecipePhotoOverride(
      recipeId: (map['recipe_id'] as String?) ?? '',
      localPath: (map['local_path'] as String?) ?? '',
      updatedAt: (map['updated_at'] as int?) ?? 0,
    );
  }
}

enum KitchenPromptType {
  todayMissingIngredients,
  plannedMealCookCheck,
  unplannedSlotPantryCheck,
}

/// Actionable daily assistant prompt keeping meal calendar and pantry synchronized.
class KitchenDailyPrompt {
  final String id;
  final KitchenPromptType type;
  final String planDate;
  final MealSlot mealSlot;
  final String title;
  final String subtitle;
  final MealPlanEntry? plannedEntry;
  final KilerRecipe? recipe;
  final List<String> missingTags;
  final List<String> lowStockTags;
  final List<PantryItem> suggestedPantryItems;
  final bool isTomorrowPreview;

  const KitchenDailyPrompt({
    required this.id,
    required this.type,
    required this.planDate,
    required this.mealSlot,
    required this.title,
    required this.subtitle,
    this.plannedEntry,
    this.recipe,
    this.missingTags = const [],
    this.lowStockTags = const [],
    this.suggestedPantryItems = const [],
    this.isTomorrowPreview = false,
  });
}

class MealModuleState {
  final YemekModuleMode mode;
  final RecipeFilterTab selectedFilter;
  final String? selectedCategory;
  final String? selectedRegion;
  final String searchQuery;
  final FamilyProfile? activeProfile;
  final Set<String> favoriteIds;
  final List<KilerRecipe> customRecipes;
  final Map<String, int> cookCounts;
  final String currentWeekMondayIso;
  final String selectedDateIso;
  final List<MealPlanEntry> weekEntries;
  final MealPlanPreset selectedPreset;
  final int planServings;
  final bool showFullWeekOverview;
  final List<EvaluatedRecipeMatch> evaluatedMatches;
  final Map<String, KilerRecipe> recipeById;
  final List<KilerRecipe> cloudRecipes;
  final Map<String, KilerRecipe> hydratedCloudRecipes;
  final Map<String, String> builtinSignedImageUrls;
  final bool isCloudLoading;
  final bool cloudHasMore;
  final int cloudPage;
  final List<PlannedShoppingGap> weeklyShoppingGaps;
  final Map<String, SlotCheckInRecord> slotCheckIns;
  final Map<String, String> recipePhotoOverrides;
  final List<KitchenDailyPrompt> activePrompts;
  final List<EvaluatedRecipeMatch> wasteRescueMatches;
  final bool isLoading;
  final String? errorMessage;

  const MealModuleState({
    this.mode = YemekModuleMode.explore,
    this.selectedFilter = RecipeFilterTab.all,
    this.selectedCategory,
    this.selectedRegion,
    this.searchQuery = '',
    this.activeProfile,
    this.favoriteIds = const {},
    this.customRecipes = const [],
    this.cookCounts = const {},
    required this.currentWeekMondayIso,
    required this.selectedDateIso,
    this.weekEntries = const [],
    this.selectedPreset = MealPlanPreset.zeroWasteSmart,
    this.planServings = 2,
    this.showFullWeekOverview = false,
    this.evaluatedMatches = const [],
    this.recipeById = const {},
    this.cloudRecipes = const [],
    this.hydratedCloudRecipes = const {},
    this.builtinSignedImageUrls = const {},
    this.isCloudLoading = false,
    this.cloudHasMore = false,
    this.cloudPage = 1,
    this.weeklyShoppingGaps = const [],
    this.slotCheckIns = const {},
    this.recipePhotoOverrides = const {},
    this.activePrompts = const [],
    this.wasteRescueMatches = const [],
    this.isLoading = false,
    this.errorMessage,
  });

  factory MealModuleState.initial({DateTime? now}) {
    final current = now ?? DateTime.now();
    final monday = MealDateUtils.startOfWeekMonday(current);
    return MealModuleState(
      currentWeekMondayIso: MealDateUtils.toIsoDate(monday),
      selectedDateIso: MealDateUtils.toIsoDate(current),
    );
  }

  MealModuleState copyWith({
    YemekModuleMode? mode,
    RecipeFilterTab? selectedFilter,
    String? selectedCategory, bool clearSelectedCategory = false,
    String? selectedRegion, bool clearSelectedRegion = false,
    String? searchQuery,
    FamilyProfile? activeProfile, bool clearActiveProfile = false,
    Set<String>? favoriteIds,
    List<KilerRecipe>? customRecipes,
    Map<String, int>? cookCounts,
    String? currentWeekMondayIso,
    String? selectedDateIso,
    List<MealPlanEntry>? weekEntries,
    MealPlanPreset? selectedPreset,
    int? planServings,
    bool? showFullWeekOverview,
    List<EvaluatedRecipeMatch>? evaluatedMatches,
    Map<String, KilerRecipe>? recipeById,
    List<KilerRecipe>? cloudRecipes,
    Map<String, KilerRecipe>? hydratedCloudRecipes,
    Map<String, String>? builtinSignedImageUrls,
    bool? isCloudLoading,
    bool? cloudHasMore,
    int? cloudPage,
    List<PlannedShoppingGap>? weeklyShoppingGaps,
    Map<String, SlotCheckInRecord>? slotCheckIns,
    Map<String, String>? recipePhotoOverrides,
    List<KitchenDailyPrompt>? activePrompts,
    List<EvaluatedRecipeMatch>? wasteRescueMatches,
    bool? isLoading,
    String? errorMessage, bool clearErrorMessage = false,
  }) {
    return MealModuleState(
      mode: mode ?? this.mode,
      selectedFilter: selectedFilter ?? this.selectedFilter,
      selectedCategory: clearSelectedCategory
          ? null
          : (selectedCategory ?? this.selectedCategory),
      selectedRegion: clearSelectedRegion
          ? null
          : (selectedRegion ?? this.selectedRegion),
      searchQuery: searchQuery ?? this.searchQuery,
      activeProfile:
          clearActiveProfile ? null : (activeProfile ?? this.activeProfile),
      favoriteIds: favoriteIds ?? this.favoriteIds,
      customRecipes: customRecipes ?? this.customRecipes,
      cookCounts: cookCounts ?? this.cookCounts,
      currentWeekMondayIso: currentWeekMondayIso ?? this.currentWeekMondayIso,
      selectedDateIso: selectedDateIso ?? this.selectedDateIso,
      weekEntries: weekEntries ?? this.weekEntries,
      selectedPreset: selectedPreset ?? this.selectedPreset,
      planServings: planServings ?? this.planServings,
      showFullWeekOverview: showFullWeekOverview ?? this.showFullWeekOverview,
      evaluatedMatches: evaluatedMatches ?? this.evaluatedMatches,
      recipeById: recipeById ?? this.recipeById,
      cloudRecipes: cloudRecipes ?? this.cloudRecipes,
      hydratedCloudRecipes: hydratedCloudRecipes ?? this.hydratedCloudRecipes,
      builtinSignedImageUrls:
          builtinSignedImageUrls ?? this.builtinSignedImageUrls,
      isCloudLoading: isCloudLoading ?? this.isCloudLoading,
      cloudHasMore: cloudHasMore ?? this.cloudHasMore,
      cloudPage: cloudPage ?? this.cloudPage,
      weeklyShoppingGaps: weeklyShoppingGaps ?? this.weeklyShoppingGaps,
      slotCheckIns: slotCheckIns ?? this.slotCheckIns,
      recipePhotoOverrides: recipePhotoOverrides ?? this.recipePhotoOverrides,
      activePrompts: activePrompts ?? this.activePrompts,
      wasteRescueMatches: wasteRescueMatches ?? this.wasteRescueMatches,
      isLoading: isLoading ?? this.isLoading,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }

  List<MealPlanEntry> entriesForDateAndSlot(String dateIso, MealSlot slot) {
    return weekEntries
        .where((e) => e.planDate == dateIso && e.mealSlot == slot)
        .toList();
  }

  int entriesCountForDate(String dateIso) =>
      weekEntries.where((e) => e.planDate == dateIso).length;

  DailyNutritionSummary dailySummaryFor(
    String dateIso,
    Set<String> pantryTags,
  ) {
    final dayEntries =
        weekEntries.where((e) => e.planDate == dateIso).toList();
    if (dayEntries.isEmpty) return DailyNutritionSummary.empty;

    int cal = 0;
    int prot = 0;
    int fiber = 0;
    int scoreSum = 0;
    int scoreCount = 0;
    int cooked = 0;
    int readyCount = 0;

    for (final entry in dayEntries) {
      if (entry.isCooked) cooked++;
      final recipe = recipeById[entry.recipeId];
      if (recipe == null) continue;
      cal += recipe.calories;
      prot += recipe.proteinGrams;
      fiber += recipe.fiberGrams;
      scoreSum += recipe.baseHealthScore;
      scoreCount++;
      final allReqInPantry =
          recipe.requiredTags.every((t) => pantryTags.contains(t));
      if (allReqInPantry) readyCount++;
    }

    return DailyNutritionSummary(
      totalCalories: cal,
      totalProtein: prot,
      totalFiber: fiber,
      averageCleanScore: scoreCount == 0 ? 0 : (scoreSum / scoreCount).round(),
      plannedCount: dayEntries.length,
      cookedCount: cooked,
      readyInPantryRatio: readyCount / dayEntries.length,
    );
  }

  int get readyNowCount =>
      evaluatedMatches.where((m) => m.isReadyToCook).length;

  int get wasteSaverCount =>
      evaluatedMatches.where((m) => m.preventsFoodWaste).length;
}
