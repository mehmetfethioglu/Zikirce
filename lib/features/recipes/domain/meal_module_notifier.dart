import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/services/kilerce_notification_service.dart';
import '../../family_profiles/domain/family_profile_engine.dart';
import '../../kiler/domain/kiler_models.dart';
import '../../kiler/domain/kiler_service.dart';
import '../data/kilerce_cloud_recipe_client.dart';
import '../data/sqlite_meal_module_repository.dart';
import 'meal_cloud_sync_coordinator.dart';
import 'meal_lifecycle_coordinator.dart';
import 'meal_module_repository.dart';
import 'meal_plan_crud_coordinator.dart';
import 'meal_state_deriver.dart';
import 'recipe_recommendation_engine.dart';
import 'recipe_taste_notifier.dart';

typedef ActiveProfileLoader = Future<FamilyProfile?> Function();
typedef PantryIngredientConsumer = Future<void> Function(
  List<String> usedTags,
  String recipeTitle,
);
typedef BatchPantryDraftAdder = Future<int> Function(
  List<DraftPantryAddition> items,
);
typedef QuickPantryConsumer = Future<({int updatedCount, int finishedCount})>
    Function(
  Map<int, QuantityConsumptionAction> actionsByItemId,
  String reasonNote,
);
typedef MissingShoppingAdder = Future<int> Function(
  List<String> missingTags,
  String sourceLabel,
);
typedef NowProvider = DateTime Function();

/// DIP provider for the meal module persistence repository.
final mealModuleRepositoryProvider = Provider<MealModuleRepository>((ref) {
  return SqliteMealModuleRepository();
});

/// DIP provider for resolving the currently active family nutrition profile.
final activeProfileLoaderProvider = Provider<ActiveProfileLoader>((ref) {
  return FamilyProfileEngine.getActiveProfile;
});

/// Reactive Riverpod controller provider for Yemek & Haftalık Plan module.
final mealModuleNotifierProvider =
    StateNotifierProvider<MealModuleNotifier, MealModuleState>((ref) {
  final repository = ref.watch(mealModuleRepositoryProvider);
  final activeProfileLoader = ref.watch(activeProfileLoaderProvider);
  final initialTaste = ref.read(recipeTasteNotifierProvider);
  final notifier = MealModuleNotifier(
    repository: repository,
    loadActiveProfile: activeProfileLoader,
    initialTasteProfile: initialTaste,
    cloudGateway: KilerceCloudRecipeClient.instance,
    kilerListenable: KilerService.instance,
    onConsumeIngredients: (tags, title) =>
        KilerService.instance.consumeRecipeIngredients(tags, title),
    onBatchAddDrafts: KilerService.instance.addBatchDraftItems,
    onQuickConsume: (actions, note) =>
        KilerService.instance.recordQuickConsumption(actions, reasonNote: note),
    onAddMissingToShopping:
        KilerService.instance.addMissingRecipeIngredientsToShopping,
  );
  ref.listen<RecipeTasteProfile>(
    recipeTasteNotifierProvider,
    (_, next) => notifier.updateTasteProfile(next),
  );
  return notifier;
});

/// Coordinates pantry changes, active profile restrictions, taste preferences, and weekly planning.
class MealModuleNotifier extends StateNotifier<MealModuleState> {
  final ValueListenable<KilerState> _kilerListenable;
  final NowProvider _nowProvider;
  final KilerceCloudRecipeGateway? _cloudGateway;

  late final MealCloudSyncCoordinator _cloudSync;
  late final MealPlanCrudCoordinator _planCrud;
  late final MealLifecycleCoordinator _lifecycle;

  List<MealPlanEntry> _lifecycleEntries = const [];
  Timer? _notificationSyncDebounce;
  String _lastPantrySignature = '';
  RecipeDaypart? _lastEvaluatedDaypart;
  RecipeTasteProfile _tasteProfile;

  RecipeDaypart get currentDaypart => RecipeDaypart.fromDateTime(_nowProvider());

  MealModuleNotifier({
    required MealModuleRepository repository,
    required ActiveProfileLoader loadActiveProfile,
    ValueListenable<KilerState>? kilerListenable,
    PantryIngredientConsumer? onConsumeIngredients,
    BatchPantryDraftAdder? onBatchAddDrafts,
    QuickPantryConsumer? onQuickConsume,
    MissingShoppingAdder? onAddMissingToShopping,
    NowProvider? nowProvider,
    KilerceCloudRecipeGateway? cloudGateway,
    DateTime? initialNow,
    bool autoLoad = true,
    bool isRecipesTabActive = true,
    RecipeTasteProfile initialTasteProfile = RecipeTasteProfile.empty,
  })  : _kilerListenable = kilerListenable ?? KilerService.instance,
        _nowProvider = nowProvider ??
            (initialNow != null ? () => initialNow : DateTime.now),
        _cloudGateway = cloudGateway,
        _tasteProfile = initialTasteProfile,
        super(
          MealStateDeriver.createInitialState(
            kilerState: (kilerListenable ?? KilerService.instance).value,
            now: initialNow ?? nowProvider?.call(),
          ),
        ) {
    final effectiveBatchAdd =
        onBatchAddDrafts ?? KilerService.instance.addBatchDraftItems;
    final effectiveQuickConsume = onQuickConsume ??
        ((actions, note) => KilerService.instance.recordQuickConsumption(
              actions,
              reasonNote: note,
            ));
    final effectiveAddShopping = onAddMissingToShopping ??
        KilerService.instance.addMissingRecipeIngredientsToShopping;

    _cloudSync = MealCloudSyncCoordinator(
      cloudGateway: cloudGateway,
      readState: () => state,
      writeRawState: (s) => state = s,
      commitDerivedState: _commitDerivedState,
      isMounted: () => mounted,
      readPantryItems: () => _kilerListenable.value.pantryItems,
      nowProvider: _nowProvider,
      initialTabActive: isRecipesTabActive,
    );
    _planCrud = MealPlanCrudCoordinator(
      repository: repository,
      loadActiveProfile: loadActiveProfile,
      nowProvider: _nowProvider,
      readState: () => state,
      writeRawState: (s) => state = s,
      commitDerivedState: _commitDerivedState,
      readPantryItems: () => _kilerListenable.value.pantryItems,
      readTasteProfile: () => _tasteProfile,
      readLifecycleEntries: () => _lifecycleEntries,
      writeLifecycleEntries: (entries) => _lifecycleEntries = entries,
      onPostLoadAll: _cloudSync.onPostLoadAll,
      isMounted: () => mounted,
    );
    _lifecycle = MealLifecycleCoordinator(
      repository: repository,
      onConsumeIngredients: onConsumeIngredients,
      onBatchAddDrafts: effectiveBatchAdd,
      onQuickConsume: effectiveQuickConsume,
      onAddMissingToShopping: effectiveAddShopping,
      nowProvider: _nowProvider,
      readState: () => state,
      writeRawState: (s) => state = s,
      commitDerivedState: _commitDerivedState,
      reloadEntriesWindow: _planCrud.reloadEntriesWindow,
      readLifecycleEntries: () => _lifecycleEntries,
      writeLifecycleEntries: (entries) => _lifecycleEntries = entries,
      isMounted: () => mounted,
    );

    _lastPantrySignature = MealStateDeriver.computePantrySignature(
      _kilerListenable.value.pantryItems,
    );
    _kilerListenable.addListener(_onKilerChanged);
    if (autoLoad) {
      Future.microtask(loadAll);
    }
  }

  void updateTasteProfile(RecipeTasteProfile profile) {
    if (profile == _tasteProfile) return;
    _tasteProfile = profile;
    _commitDerivedState(state);
  }

  void setRecipesTabActive(bool active) {
    _cloudSync.onTabFocusChanged(
      active: active,
      daypartChanged: _lastEvaluatedDaypart != currentDaypart,
    );
  }

  void _onKilerChanged() {
    if (!mounted) return;
    _commitDerivedState(state);
    final String nextSignature = MealStateDeriver.computePantrySignature(
      _kilerListenable.value.pantryItems,
    );
    if (nextSignature == _lastPantrySignature) return;
    _lastPantrySignature = nextSignature;
    _cloudSync.onPantrySignatureChanged();
  }

  @override
  void dispose() {
    _cloudSync.dispose();
    _notificationSyncDebounce?.cancel();
    _notificationSyncDebounce = null;
    _kilerListenable.removeListener(_onKilerChanged);
    super.dispose();
  }

  Future<void> loadAll() => _planCrud.loadAll();
  Future<void> reloadProfile() => _planCrud.reloadProfile();

  void setMode(YemekModuleMode mode) {
    if (state.mode == mode) return;
    state = state.copyWith(mode: mode, clearErrorMessage: true);
  }

  void setFilter(RecipeFilterTab filter) {
    if (state.selectedFilter == filter) return;
    _commitDerivedState(state.copyWith(selectedFilter: filter));
    _cloudSync.scheduleRefresh(immediate: true);
  }

  void setCategory(String? category) {
    final bool shouldClear =
        category == null || category.isEmpty || category == state.selectedCategory;
    _commitDerivedState(
      state.copyWith(
        selectedCategory: shouldClear ? null : category,
        clearSelectedCategory: shouldClear,
      ),
    );
    _cloudSync.scheduleRefresh(immediate: true);
  }

  void setRegion(String? regionId) {
    final bool shouldClear =
        regionId == null || regionId.isEmpty || regionId == TurkishRegionRegistry.all;
    final String? targetRegion = shouldClear ? null : regionId;
    if (state.selectedRegion == targetRegion) return;
    _commitDerivedState(
      state.copyWith(selectedRegion: targetRegion, clearSelectedRegion: shouldClear),
    );
    _cloudSync.scheduleRefresh(immediate: true);
  }

  void setSearchQuery(String query) {
    if (state.searchQuery == query) return;
    _commitDerivedState(state.copyWith(searchQuery: query));
    _cloudSync.scheduleRefresh(immediate: query.trim().isEmpty);
  }

  Future<void> refreshCloudRecipes({bool resetPage = true}) => _cloudSync.refreshCloudRecipes(resetPage: resetPage);
  Future<void> loadMoreCloudRecipes() => _cloudSync.refreshCloudRecipes(resetPage: false);
  Future<CloudRecipeDetailResult> loadCloudRecipeDetail(String recipeId) => _cloudSync.loadCloudRecipeDetail(recipeId);

  void setPreset(MealPlanPreset preset) {
    if (state.selectedPreset == preset) return;
    state = state.copyWith(selectedPreset: preset);
  }

  void setPlanServings(int servings) {
    final clamped = servings.clamp(1, 12);
    if (state.planServings == clamped) return;
    state = state.copyWith(planServings: clamped);
  }

  void toggleFullWeekOverview() =>
      state = state.copyWith(showFullWeekOverview: !state.showFullWeekOverview);

  void setFullWeekOverview(bool value) {
    if (state.showFullWeekOverview == value) return;
    state = state.copyWith(showFullWeekOverview: value);
  }

  Future<void> selectDate(String dateIso) => _planCrud.selectDate(dateIso);
  Future<void> previousWeek() => _planCrud.previousWeek();
  Future<void> nextWeek() => _planCrud.nextWeek();
  Future<void> selectWeek(DateTime anyDateInWeek) => _planCrud.selectWeek(anyDateInWeek);
  Future<void> toggleFavorite(String recipeId) => _planCrud.toggleFavorite(recipeId);

  Future<void> addOrUpdatePlanEntry({
    required String dateIso,
    required MealSlot slot,
    required String recipeId,
    int? servings,
  }) =>
      _planCrud.addOrUpdatePlanEntry(
        dateIso: dateIso, slot: slot, recipeId: recipeId, servings: servings,
      );

  Future<void> removePlanEntry(int entryId) => _planCrud.removePlanEntry(entryId);

  Future<void> toggleEntryCooked(MealPlanEntry entry, {bool consumeFromPantry = false}) =>
      _lifecycle.toggleEntryCooked(entry, consumeFromPantry: consumeFromPantry);

  Future<void> logCookedRecipe(KilerRecipe recipe, {int? servings, bool consumeFromPantry = false}) =>
      _lifecycle.logCookedRecipe(recipe, servings: servings, consumeFromPantry: consumeFromPantry);

  Future<void> confirmPlannedMealCooked(MealPlanEntry entry, {Map<int, QuantityConsumptionAction>? customActions}) =>
      _lifecycle.confirmPlannedMealCooked(entry, customActions: customActions);

  Future<void> postponePlannedMealToTomorrow(MealPlanEntry entry) => _lifecycle.postponePlannedMealToTomorrow(entry);

  Future<void> resolveSlotCheckIn({
    required String dateIso,
    required MealSlot slot,
    required SlotResolutionType resolution,
    String? note,
  }) =>
      _lifecycle.resolveSlotCheckIn(dateIso: dateIso, slot: slot, resolution: resolution, note: note);

  Future<void> recordUnplannedSlotConsumption({
    required String dateIso,
    required MealSlot slot,
    required Map<int, QuantityConsumptionAction> actionsByItemId,
    String? note,
  }) =>
      _lifecycle.recordUnplannedSlotConsumption(
        dateIso: dateIso, slot: slot, actionsByItemId: actionsByItemId, note: note,
      );

  Future<void> markMissingIngredientsBoughtToPantry(List<String> tags, {String brand = 'Pazar / Kasap'}) =>
      _lifecycle.markMissingIngredientsBoughtToPantry(tags, brand: brand);

  Future<int> addMissingIngredientsToShopping(List<String> tags, {String sourceLabel = 'Günlük Öğün Planı'}) =>
      _lifecycle.addMissingIngredientsToShopping(tags, sourceLabel: sourceLabel);

  Future<void> saveRecipePhotoOverride(String recipeId, String localPath) =>
      _lifecycle.saveRecipePhotoOverride(recipeId, localPath);

  Future<void> removeRecipePhotoOverride(String recipeId) => _lifecycle.removeRecipePhotoOverride(recipeId);
  Future<void> generateWeeklyPlan({MealPlanPreset? preset, int? servings}) =>
      _planCrud.generateWeeklyPlan(preset: preset, servings: servings);
  Future<void> clearCurrentWeekPlan() => _planCrud.clearCurrentWeekPlan();
  Future<void> saveCustomRecipe(KilerRecipe recipe) => _planCrud.saveCustomRecipe(recipe);
  Future<void> deleteCustomRecipe(String recipeId) => _planCrud.deleteCustomRecipe(recipeId);
  String buildWeeklyShareText() => _planCrud.buildWeeklyShareText();

  void clearError() {
    if (state.errorMessage == null) return;
    state = state.copyWith(clearErrorMessage: true);
  }

  void _commitDerivedState(MealModuleState next) {
    final derived = MealStateDeriver.buildDerivedState(
      next: next,
      pantryItems: _kilerListenable.value.pantryItems,
      lifecycleEntries: _lifecycleEntries,
      now: _nowProvider(),
      tasteProfile: _tasteProfile,
    );
    _lastEvaluatedDaypart = derived.daypart;
    state = derived.state;
    _scheduleNotificationSync();
  }

  void _scheduleNotificationSync() {
    if (_cloudGateway == null || !mounted) return;
    _notificationSyncDebounce?.cancel();
    _notificationSyncDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      unawaited(
        KilerceNotificationService.instance.syncMorningMenuReminder(
          pantryItems: _kilerListenable.value.pantryItems,
        ),
      );
    });
  }
}
