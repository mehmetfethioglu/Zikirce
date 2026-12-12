import 'package:flutter/material.dart';
import '../../domain/recipe_models.dart';
import 'meal_slot_picker_primitives.dart';
import 'meal_slot_recipe_to_slot_sheet.dart';
import 'meal_slot_to_recipe_sheet.dart';

export 'meal_slot_picker_primitives.dart' show MealSlotSelectionResult;

/// Bottom sheet entry points for adding a recipe to a weekly slot
/// or picking a catalog recipe for a given date and meal slot.
class MealSlotPickerSheet {
  const MealSlotPickerSheet._();

  static Future<MealSlotSelectionResult?> showForRecipe(
    BuildContext context, {
    required KilerRecipe recipe,
    String? weekMondayIso,
    String? initialDateIso,
    MealSlot? initialSlot,
    int? initialServings,
    void Function(String dateIso, MealSlot slot, int servings)? onConfirm,
  }) {
    return showModalBottomSheet<MealSlotSelectionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RecipeToSlotSheet(
        recipe: recipe,
        weekMondayIso: weekMondayIso,
        initialDateIso: initialDateIso,
        initialSlot: initialSlot,
        initialServings: initialServings,
        onConfirm: onConfirm,
      ),
    );
  }

  static Future<MealSlotSelectionResult?> showForSlot(
    BuildContext context, {
    required String planDateIso,
    required MealSlot slot,
    required List<EvaluatedRecipeMatch> matches,
    int initialServings = 2,
    void Function(String recipeId, int servings)? onSelectRecipe,
  }) {
    return showModalBottomSheet<MealSlotSelectionResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => SlotToRecipeSheet(
        planDateIso: planDateIso,
        slot: slot,
        matches: matches,
        initialServings: initialServings,
        onSelectRecipe: onSelectRecipe,
      ),
    );
  }
}
