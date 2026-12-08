import 'package:flutter/foundation.dart';
import '../../kiler/domain/kiler_models.dart';
import 'meal_module_repository.dart';
import 'recipe_models.dart';

typedef ReloadEntriesWindowFn = Future<void> Function({
  Map<String, int>? cookCounts,
  Map<String, SlotCheckInRecord>? slotCheckIns,
  bool? isLoading,
});

/// Coordinates daily kitchen check-ins, pantry/shopping transfers, cook logs, and photo overrides.
class MealLifecycleCoordinator {
  final MealModuleRepository _repository;
  final Future<void> Function(List<String> usedTags, String recipeTitle)?
      _onConsumeIngredients;
  final Future<int> Function(List<DraftPantryAddition> items) _onBatchAddDrafts;
  final Future<({int updatedCount, int finishedCount})> Function(
    Map<int, QuantityConsumptionAction> actionsByItemId,
    String reasonNote,
  ) _onQuickConsume;
  final Future<int> Function(List<String> missingTags, String sourceLabel)
      _onAddMissingToShopping;
  final DateTime Function() _nowProvider;
  final MealModuleState Function() _readState;
  final void Function(MealModuleState) _writeRawState;
  final void Function(MealModuleState) _commitDerivedState;
  final ReloadEntriesWindowFn _reloadEntriesWindow;
  final List<MealPlanEntry> Function() _readLifecycleEntries;
  final void Function(List<MealPlanEntry>) _writeLifecycleEntries;
  final bool Function() _isMounted;

  const MealLifecycleCoordinator({
    required this._repository,
    required this._onConsumeIngredients,
    required this._onBatchAddDrafts,
    required this._onQuickConsume,
    required this._onAddMissingToShopping,
    required this._nowProvider,
    required this._readState,
    required this._writeRawState,
    required this._commitDerivedState,
    required this._reloadEntriesWindow,
    required this._readLifecycleEntries,
    required this._writeLifecycleEntries,
    required this._isMounted,
  });

  Future<void> toggleEntryCooked(
    MealPlanEntry entry, {
    bool consumeFromPantry = false,
  }) async {
    final int? entryId = entry.id;
    if (entryId == null) return;
    final bool targetCooked = !entry.isCooked;
    final state = _readState();

    try {
      await _repository.markEntryCooked(entryId, isCooked: targetCooked);
      Map<String, int> nextCookCounts = state.cookCounts;
      final KilerRecipe? recipe = state.recipeById[entry.recipeId];

      if (targetCooked && recipe != null) {
        await _repository.logRecipeCooked(
          recipeId: recipe.id,
          recipeTitle: recipe.title,
          servings: entry.servings,
        );
        nextCookCounts = await _repository.getCookCountsByRecipe();
        if (consumeFromPantry && _onConsumeIngredients != null) {
          final usedTags = {...recipe.requiredTags, ...recipe.optionalTags}.toList();
          await _onConsumeIngredients(usedTags, recipe.title);
        }
      }

      if (!_isMounted()) return;
      _writeLifecycleEntries(
        _readLifecycleEntries()
            .map((e) => e.id == entryId ? e.copyWith(isCooked: targetCooked) : e)
            .toList(),
      );
      final latest = _readState();
      final updatedEntries = latest.weekEntries
          .map((e) => e.id == entryId ? e.copyWith(isCooked: targetCooked) : e)
          .toList();
      _commitDerivedState(
        latest.copyWith(
          weekEntries: updatedEntries,
          cookCounts: nextCookCounts,
          clearErrorMessage: true,
        ),
      );
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.toggleEntryCooked error: $e\n$st');
      _reportError('Pişirme durumu güncellenemedi: $e');
    }
  }

  Future<void> logCookedRecipe(
    KilerRecipe recipe, {
    int? servings,
    bool consumeFromPantry = false,
  }) async {
    try {
      await _repository.logRecipeCooked(
        recipeId: recipe.id,
        recipeTitle: recipe.title,
        servings: (servings ?? recipe.defaultServings).clamp(1, 12),
      );
      if (consumeFromPantry && _onConsumeIngredients != null) {
        final usedTags = {...recipe.requiredTags, ...recipe.optionalTags}.toList();
        await _onConsumeIngredients(usedTags, recipe.title);
      }
      final updatedCounts = await _repository.getCookCountsByRecipe();
      if (!_isMounted()) return;
      _commitDerivedState(
        _readState().copyWith(cookCounts: updatedCounts, clearErrorMessage: true),
      );
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.logCookedRecipe error: $e\n$st');
      _reportError('Pişirme kaydı tutulamadı: $e');
    }
  }

  Future<void> confirmPlannedMealCooked(
    MealPlanEntry entry, {
    Map<int, QuantityConsumptionAction>? customActions,
  }) async {
    try {
      final state = _readState();
      final KilerRecipe? recipe = state.recipeById[entry.recipeId];
      final String recipeTitle = recipe?.title ?? entry.recipeId;

      if (entry.id != null) {
        await _repository.markEntryCooked(entry.id!, isCooked: true);
      } else {
        await _repository.upsertMealPlanEntry(entry.copyWith(isCooked: true));
      }
      await _repository.logRecipeCooked(
        recipeId: entry.recipeId,
        recipeTitle: recipeTitle,
        servings: entry.servings,
      );

      if (customActions != null) {
        if (customActions.isNotEmpty) {
          await _onQuickConsume(customActions, '$recipeTitle pişirildi');
        }
      } else if (recipe != null && _onConsumeIngredients != null) {
        final usedTags = {...recipe.requiredTags, ...recipe.optionalTags}.toList();
        await _onConsumeIngredients(usedTags, recipeTitle);
      }

      final checkIn = SlotCheckInRecord(
        planDate: entry.planDate,
        mealSlot: entry.mealSlot,
        resolutionType: SlotResolutionType.cookedPlanned,
        note: recipeTitle,
        resolvedAt: _nowProvider().millisecondsSinceEpoch,
      );
      await _repository.upsertSlotCheckIn(checkIn);
      if (!_isMounted()) return;
      final cookCounts = await _repository.getCookCountsByRecipe();
      if (!_isMounted()) return;
      final updatedCheckIns =
          Map<String, SlotCheckInRecord>.from(_readState().slotCheckIns)
            ..[checkIn.slotKey] = checkIn;
      await _reloadEntriesWindow(
        cookCounts: cookCounts,
        slotCheckIns: updatedCheckIns,
      );
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.confirmPlannedMealCooked error: $e\n$st');
      _reportError('Planlı öğün onayı kaydedilemedi: $e');
    }
  }

  Future<void> postponePlannedMealToTomorrow(MealPlanEntry entry) async {
    try {
      final DateTime now = _nowProvider();
      final DateTime todayDate = DateTime(now.year, now.month, now.day);
      final DateTime parsed = MealDateUtils.fromIsoDate(entry.planDate);
      final DateTime entryDate = DateTime(parsed.year, parsed.month, parsed.day);
      final DateTime baseDate = entryDate.isBefore(todayDate) ? todayDate : entryDate;
      final String targetDateIso =
          MealDateUtils.toIsoDate(baseDate.add(const Duration(days: 1)));

      if (entry.id != null) {
        await _repository.deleteMealPlanEntry(entry.id!);
      }
      await _repository.upsertMealPlanEntry(
        MealPlanEntry(
          planDate: targetDateIso,
          mealSlot: entry.mealSlot,
          recipeId: entry.recipeId,
          servings: entry.servings,
          isCooked: false,
          addedAt: now.millisecondsSinceEpoch,
        ),
      );
      if (!_isMounted()) return;
      await _reloadEntriesWindow();
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.postponePlannedMealToTomorrow error: $e\n$st');
      _reportError('Öğün yarına ertelenemedi: $e');
    }
  }

  Future<void> resolveSlotCheckIn({
    required String dateIso,
    required MealSlot slot,
    required SlotResolutionType resolution,
    String? note,
  }) async {
    try {
      final String? cleanNote =
          (note == null || note.trim().isEmpty) ? null : note.trim();
      final record = SlotCheckInRecord(
        planDate: dateIso,
        mealSlot: slot,
        resolutionType: resolution,
        note: cleanNote,
        resolvedAt: _nowProvider().millisecondsSinceEpoch,
      );
      await _repository.upsertSlotCheckIn(record);
      if (!_isMounted()) return;
      final latest = _readState();
      final updatedCheckIns =
          Map<String, SlotCheckInRecord>.from(latest.slotCheckIns)
            ..[record.slotKey] = record;
      _commitDerivedState(
        latest.copyWith(slotCheckIns: updatedCheckIns, clearErrorMessage: true),
      );
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.resolveSlotCheckIn error: $e\n$st');
      _reportError('Öğün durumu kaydedilemedi: $e');
    }
  }

  Future<void> recordUnplannedSlotConsumption({
    required String dateIso,
    required MealSlot slot,
    required Map<int, QuantityConsumptionAction> actionsByItemId,
    String? note,
  }) async {
    try {
      final String? cleanNote =
          (note == null || note.trim().isEmpty) ? null : note.trim();
      final String reasonNote = cleanNote ?? '${slot.label} öğününde tüketildi';
      if (actionsByItemId.isNotEmpty) {
        await _onQuickConsume(actionsByItemId, reasonNote);
      }
      final record = SlotCheckInRecord(
        planDate: dateIso,
        mealSlot: slot,
        resolutionType: SlotResolutionType.ateFromPantry,
        note: cleanNote,
        resolvedAt: _nowProvider().millisecondsSinceEpoch,
      );
      await _repository.upsertSlotCheckIn(record);
      if (!_isMounted()) return;
      final latest = _readState();
      final updatedCheckIns =
          Map<String, SlotCheckInRecord>.from(latest.slotCheckIns)
            ..[record.slotKey] = record;
      _commitDerivedState(
        latest.copyWith(slotCheckIns: updatedCheckIns, clearErrorMessage: true),
      );
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.recordUnplannedSlotConsumption error: $e\n$st');
      _reportError('Kiler tüketimi kaydedilemedi: $e');
    }
  }

  Future<void> markMissingIngredientsBoughtToPantry(
    List<String> tags, {
    String brand = 'Pazar / Kasap',
  }) async {
    final uniqueTags = tags.map((t) => t.trim()).where((t) => t.isNotEmpty).toSet().toList();
    if (uniqueTags.isEmpty) return;

    try {
      final String cleanBrand = brand.trim().isEmpty ? 'Pazar / Kasap' : brand.trim();
      final drafts = uniqueTags.map((tag) {
        final tpl = QuickIngredientCatalog.findByTag(tag) ??
            IngredientNormalizer.resolveMetadata(tag);
        return DraftPantryAddition.fromTemplate(tpl).copyWith(brand: cleanBrand);
      }).toList();
      await _onBatchAddDrafts(drafts);
      if (!_isMounted()) return;
      _commitDerivedState(_readState().copyWith(clearErrorMessage: true));
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.markMissingIngredientsBoughtToPantry error: $e\n$st');
      _reportError('Alınan malzemeler kilere eklenemedi: $e');
    }
  }

  Future<int> addMissingIngredientsToShopping(
    List<String> tags, {
    String sourceLabel = 'Günlük Öğün Planı',
  }) async {
    final uniqueTags = tags.map((t) => t.trim()).where((t) => t.isNotEmpty).toSet().toList();
    if (uniqueTags.isEmpty) return 0;

    try {
      final int added = await _onAddMissingToShopping(uniqueTags, sourceLabel);
      if (!_isMounted()) return added;
      _commitDerivedState(_readState().copyWith(clearErrorMessage: true));
      return added;
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.addMissingIngredientsToShopping error: $e\n$st');
      _reportError('Eksikler alışveriş listesine eklenemedi: $e');
      return 0;
    }
  }

  Future<void> saveRecipePhotoOverride(String recipeId, String localPath) async {
    final String cleanId = recipeId.trim();
    final String cleanPath = localPath.trim();
    if (cleanId.isEmpty || cleanPath.isEmpty) return;

    try {
      final override = RecipePhotoOverride(
        recipeId: cleanId,
        localPath: cleanPath,
        updatedAt: _nowProvider().millisecondsSinceEpoch,
      );
      await _repository.setRecipePhotoOverride(override);
      if (!_isMounted()) return;
      final latest = _readState();
      final updatedOverrides = Map<String, String>.from(latest.recipePhotoOverrides)
        ..[cleanId] = cleanPath;
      _commitDerivedState(
        latest.copyWith(recipePhotoOverrides: updatedOverrides, clearErrorMessage: true),
      );
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.saveRecipePhotoOverride error: $e\n$st');
      _reportError('Tarif fotoğrafı kaydedilemedi: $e');
    }
  }

  Future<void> removeRecipePhotoOverride(String recipeId) async {
    final String cleanId = recipeId.trim();
    if (cleanId.isEmpty) return;

    try {
      await _repository.removeRecipePhotoOverride(cleanId);
      if (!_isMounted()) return;
      final latest = _readState();
      final updatedOverrides = Map<String, String>.from(latest.recipePhotoOverrides)
        ..remove(cleanId);
      _commitDerivedState(
        latest.copyWith(recipePhotoOverrides: updatedOverrides, clearErrorMessage: true),
      );
    } catch (e, st) {
      debugPrint('MealLifecycleCoordinator.removeRecipePhotoOverride error: $e\n$st');
      _reportError('Tarif fotoğrafı kaldırılamadı: $e');
    }
  }

  void _reportError(String message) {
    if (!_isMounted()) return;
    _writeRawState(_readState().copyWith(errorMessage: message));
  }
}
