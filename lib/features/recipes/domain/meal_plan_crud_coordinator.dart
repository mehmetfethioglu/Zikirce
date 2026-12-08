import 'package:flutter/foundation.dart';
import '../../family_profiles/domain/family_profile_engine.dart';
import '../../kiler/domain/kiler_models.dart';
import 'meal_module_repository.dart';
import 'meal_plan_generator.dart';
import 'meal_state_deriver.dart';
import 'recipe_models.dart';
import 'recipe_taste_profile.dart';

/// Coordinates initial loading, weekly navigation, favorites, plan CRUD, custom recipes, and sharing.
class MealPlanCrudCoordinator {
  final MealModuleRepository _repository;
  final Future<FamilyProfile?> Function() _loadActiveProfile;
  final DateTime Function() _nowProvider;
  final MealModuleState Function() _readState;
  final void Function(MealModuleState) _writeRawState;
  final void Function(MealModuleState) _commitDerivedState;
  final List<PantryItem> Function() _readPantryItems;
  final RecipeTasteProfile Function() _readTasteProfile;
  final List<MealPlanEntry> Function() _readLifecycleEntries;
  final void Function(List<MealPlanEntry>) _writeLifecycleEntries;
  final VoidCallback _onPostLoadAll;
  final bool Function() _isMounted;

  const MealPlanCrudCoordinator({
    required this._repository,
    required this._loadActiveProfile,
    required this._nowProvider,
    required this._readState,
    required this._writeRawState,
    required this._commitDerivedState,
    required this._readPantryItems,
    required this._readTasteProfile,
    required this._readLifecycleEntries,
    required this._writeLifecycleEntries,
    required this._onPostLoadAll,
    required this._isMounted,
  });

  Future<void> loadAll() async {
    if (!_isMounted()) return;
    final state = _readState();
    _writeRawState(state.copyWith(isLoading: true, clearErrorMessage: true));

    try {
      final (startIso, endIso) =
          MealStateDeriver.weekBounds(state.currentWeekMondayIso);
      final (lifecycleStartIso, lifecycleEndIso) =
          MealStateDeriver.lifecycleBounds(startIso, endIso, _nowProvider());

      final results = await Future.wait<dynamic>([
        _loadActiveProfile(),
        _repository.getFavoriteIds(),
        _repository.getCustomRecipes(),
        _repository.getCookCountsByRecipe(),
        _repository.getEntriesForDateRange(lifecycleStartIso, lifecycleEndIso),
        _repository.getSlotCheckInsForDateRange(
          lifecycleStartIso,
          lifecycleEndIso,
        ),
        _repository.getRecipePhotoOverrides(),
      ]);
      if (!_isMounted()) return;

      final FamilyProfile? profile = results[0] as FamilyProfile?;
      final List<MealPlanEntry> allEntries = results[4] as List<MealPlanEntry>;
      _writeLifecycleEntries(allEntries);

      final latest = _readState();
      _commitDerivedState(
        latest.copyWith(
          activeProfile: profile,
          clearActiveProfile: profile == null,
          favoriteIds: results[1] as Set<String>,
          customRecipes: results[2] as List<KilerRecipe>,
          cookCounts: results[3] as Map<String, int>,
          weekEntries:
              MealStateDeriver.filterWeekEntries(allEntries, startIso, endIso),
          slotCheckIns: results[5] as Map<String, SlotCheckInRecord>,
          recipePhotoOverrides: results[6] as Map<String, String>,
          isLoading: false,
          clearErrorMessage: true,
        ),
      );
      _onPostLoadAll();
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator.loadAll error: $e\n$st');
      _reportError('Yemek modülü verileri yüklenemedi: $e', isLoading: false);
    }
  }

  Future<void> reloadProfile() async {
    try {
      final profile = await _loadActiveProfile();
      if (!_isMounted()) return;
      _commitDerivedState(
        _readState().copyWith(
          activeProfile: profile,
          clearActiveProfile: profile == null,
          clearErrorMessage: true,
        ),
      );
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator.reloadProfile error: $e\n$st');
      _reportError('Aile profili güncellenemedi: $e');
    }
  }

  Future<void> selectDate(String dateIso) async {
    final DateTime parsed = MealDateUtils.fromIsoDate(dateIso);
    final String mondayIso =
        MealDateUtils.toIsoDate(MealDateUtils.startOfWeekMonday(parsed));
    final state = _readState();
    if (mondayIso == state.currentWeekMondayIso) {
      _writeRawState(state.copyWith(selectedDateIso: dateIso));
      return;
    }
    await _loadWeek(mondayIso: mondayIso, selectedDateIso: dateIso);
  }

  Future<void> previousWeek() async {
    final currentMonday = MealDateUtils.fromIsoDate(_readState().currentWeekMondayIso);
    final prevIso = MealDateUtils.toIsoDate(currentMonday.subtract(const Duration(days: 7)));
    await _loadWeek(mondayIso: prevIso, selectedDateIso: prevIso);
  }

  Future<void> nextWeek() async {
    final currentMonday = MealDateUtils.fromIsoDate(_readState().currentWeekMondayIso);
    final nextIso = MealDateUtils.toIsoDate(currentMonday.add(const Duration(days: 7)));
    await _loadWeek(mondayIso: nextIso, selectedDateIso: nextIso);
  }

  Future<void> selectWeek(DateTime anyDateInWeek) async {
    final monday = MealDateUtils.startOfWeekMonday(anyDateInWeek);
    await _loadWeek(mondayIso: MealDateUtils.toIsoDate(monday), selectedDateIso: MealDateUtils.toIsoDate(anyDateInWeek));
  }

  Future<void> _loadWeek({required String mondayIso, required String selectedDateIso}) async {
    _writeRawState(
      _readState().copyWith(
        currentWeekMondayIso: mondayIso,
        selectedDateIso: selectedDateIso,
        isLoading: true,
        clearErrorMessage: true,
      ),
    );
    try {
      final (startIso, endIso) = MealStateDeriver.weekBounds(mondayIso);
      final (lifecycleStartIso, lifecycleEndIso) = MealStateDeriver.lifecycleBounds(startIso, endIso, _nowProvider());
      final results = await Future.wait<dynamic>([
        _repository.getEntriesForDateRange(lifecycleStartIso, lifecycleEndIso),
        _repository.getSlotCheckInsForDateRange(lifecycleStartIso, lifecycleEndIso),
      ]);
      if (!_isMounted()) return;
      final List<MealPlanEntry> allEntries = results[0] as List<MealPlanEntry>;
      _writeLifecycleEntries(allEntries);
      _commitDerivedState(
        _readState().copyWith(
          weekEntries: MealStateDeriver.filterWeekEntries(allEntries, startIso, endIso),
          slotCheckIns: results[1] as Map<String, SlotCheckInRecord>,
          isLoading: false,
        ),
      );
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator._loadWeek error: $e\n$st');
      _reportError('Haftalık plan yüklenemedi: $e', isLoading: false);
    }
  }

  Future<void> toggleFavorite(String recipeId) async {
    try {
      final bool isNowFav = await _repository.toggleFavorite(recipeId);
      if (!_isMounted()) return;
      final latest = _readState();
      final updatedFavs = Set<String>.from(latest.favoriteIds);
      if (isNowFav) {
        updatedFavs.add(recipeId);
      } else {
        updatedFavs.remove(recipeId);
      }
      _commitDerivedState(
        latest.copyWith(favoriteIds: updatedFavs, clearErrorMessage: true),
      );
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator.toggleFavorite error: $e\n$st');
      _reportError('Favori durumu güncellenemedi: $e');
    }
  }

  Future<void> addOrUpdatePlanEntry({
    required String dateIso,
    required MealSlot slot,
    required String recipeId,
    int? servings,
  }) async {
    try {
      final state = _readState();
      final entry = MealPlanEntry(
        planDate: dateIso,
        mealSlot: slot,
        recipeId: recipeId,
        servings: (servings ?? state.planServings).clamp(1, 12),
        isCooked: false,
        addedAt: _nowProvider().millisecondsSinceEpoch,
      );
      await _repository.upsertMealPlanEntry(entry);
      if (!_isMounted()) return;
      await reloadEntriesWindow();
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator.addOrUpdatePlanEntry error: $e\n$st');
      _reportError('Öğün plana eklenemedi: $e');
    }
  }

  Future<void> removePlanEntry(int entryId) async {
    try {
      await _repository.deleteMealPlanEntry(entryId);
      if (!_isMounted()) return;
      _writeLifecycleEntries(
        _readLifecycleEntries().where((e) => e.id != entryId).toList(),
      );
      final latest = _readState();
      _commitDerivedState(
        latest.copyWith(
          weekEntries: latest.weekEntries.where((e) => e.id != entryId).toList(),
          clearErrorMessage: true,
        ),
      );
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator.removePlanEntry error: $e\n$st');
      _reportError('Planlı öğün silinemedi: $e');
    }
  }

  Future<void> generateWeeklyPlan({
    MealPlanPreset? preset,
    int? servings,
  }) async {
    final state = _readState();
    final effectivePreset = preset ?? state.selectedPreset;
    final int effectiveServings = (servings ?? state.planServings).clamp(1, 12);
    _writeRawState(
      state.copyWith(
        selectedPreset: effectivePreset,
        planServings: effectiveServings,
        isLoading: true,
        clearErrorMessage: true,
      ),
    );
    try {
      final (startIso, endIso) =
          MealStateDeriver.weekBounds(state.currentWeekMondayIso);
      final generated = MealPlanGenerator.generateWeeklyPlan(
        weekMondayIso: state.currentWeekMondayIso,
        preset: effectivePreset,
        pantryItems: _readPantryItems(),
        activeProfile: state.activeProfile,
        servings: effectiveServings,
        customRecipes: state.customRecipes,
        favoriteIds: state.favoriteIds,
        preferredRegionId: state.selectedRegion,
        tasteProfile: _readTasteProfile(),
      );
      await _repository.replaceWeekEntries(startIso, endIso, generated);
      if (!_isMounted()) return;
      await reloadEntriesWindow(isLoading: false);
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator.generateWeeklyPlan error: $e\n$st');
      _reportError('Haftalık plan oluşturulamadı: $e', isLoading: false);
    }
  }

  Future<void> clearCurrentWeekPlan() async {
    try {
      final state = _readState();
      final (startIso, endIso) = MealStateDeriver.weekBounds(state.currentWeekMondayIso);
      await _repository.clearDateRange(startIso, endIso);
      if (!_isMounted()) return;
      _writeLifecycleEntries(
        _readLifecycleEntries()
            .where((e) => e.planDate.compareTo(startIso) < 0 || e.planDate.compareTo(endIso) > 0)
            .toList(),
      );
      _commitDerivedState(_readState().copyWith(weekEntries: const [], clearErrorMessage: true));
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator.clearCurrentWeekPlan error: $e\n$st');
      _reportError('Haftalık plan temizlenemedi: $e');
    }
  }

  Future<void> saveCustomRecipe(KilerRecipe recipe) async {
    try {
      await _repository.saveCustomRecipe(recipe.copyWith(isCustom: true));
      final updatedCustoms = await _repository.getCustomRecipes();
      if (!_isMounted()) return;
      _commitDerivedState(
        _readState().copyWith(customRecipes: updatedCustoms, clearErrorMessage: true),
      );
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator.saveCustomRecipe error: $e\n$st');
      _reportError('Özel tarif kaydedilemedi: $e');
    }
  }

  Future<void> deleteCustomRecipe(String recipeId) async {
    try {
      await _repository.deleteCustomRecipe(recipeId);
      final state = _readState();
      final (startIso, endIso) =
          MealStateDeriver.weekBounds(state.currentWeekMondayIso);
      final (lifecycleStartIso, lifecycleEndIso) =
          MealStateDeriver.lifecycleBounds(startIso, endIso, _nowProvider());
      final results = await Future.wait<dynamic>([
        _repository.getCustomRecipes(),
        _repository.getFavoriteIds(),
        _repository.getEntriesForDateRange(lifecycleStartIso, lifecycleEndIso),
        _repository.getRecipePhotoOverrides(),
      ]);
      if (!_isMounted()) return;
      final List<MealPlanEntry> allEntries = results[2] as List<MealPlanEntry>;
      _writeLifecycleEntries(allEntries);
      _commitDerivedState(
        _readState().copyWith(
          customRecipes: results[0] as List<KilerRecipe>,
          favoriteIds: results[1] as Set<String>,
          weekEntries:
              MealStateDeriver.filterWeekEntries(allEntries, startIso, endIso),
          recipePhotoOverrides: results[3] as Map<String, String>,
          clearErrorMessage: true,
        ),
      );
    } catch (e, st) {
      debugPrint('MealPlanCrudCoordinator.deleteCustomRecipe error: $e\n$st');
      _reportError('Özel tarif silinemedi: $e');
    }
  }

  String buildWeeklyShareText() {
    final state = _readState();
    return MealPlanTextFormatter.formatWeeklyPlanForShare(
      weekMondayIso: state.currentWeekMondayIso,
      weekEntries: state.weekEntries,
      recipeById: state.recipeById,
      shoppingGaps: state.weeklyShoppingGaps,
      profileName: state.activeProfile?.profileName,
    );
  }

  Future<void> reloadEntriesWindow({
    Map<String, int>? cookCounts,
    Map<String, SlotCheckInRecord>? slotCheckIns,
    bool? isLoading,
  }) async {
    final state = _readState();
    final (startIso, endIso) =
        MealStateDeriver.weekBounds(state.currentWeekMondayIso);
    final (lifecycleStartIso, lifecycleEndIso) =
        MealStateDeriver.lifecycleBounds(startIso, endIso, _nowProvider());
    final allEntries = await _repository.getEntriesForDateRange(
      lifecycleStartIso,
      lifecycleEndIso,
    );
    if (!_isMounted()) return;
    _writeLifecycleEntries(allEntries);
    _commitDerivedState(
      _readState().copyWith(
        weekEntries:
            MealStateDeriver.filterWeekEntries(allEntries, startIso, endIso),
        cookCounts: cookCounts,
        slotCheckIns: slotCheckIns,
        isLoading: isLoading,
        clearErrorMessage: true,
      ),
    );
  }

  void _reportError(String message, {bool? isLoading}) {
    if (!_isMounted()) return;
    _writeRawState(
      _readState().copyWith(isLoading: isLoading, errorMessage: message),
    );
  }
}
