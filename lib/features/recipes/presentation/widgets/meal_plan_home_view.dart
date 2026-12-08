import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';
import '../../domain/recipe_taste_profile.dart';
import 'kitchen_checkin_sheets.dart';
import 'meal_plan_entry_card.dart';
import 'meal_plan_home_header.dart';
import 'meal_plan_setup_sheet.dart';

/// Mealbird-inspired calm home feed for Yemek Listem.
class MealPlanHomeView extends StatelessWidget {
  final MealModuleState state;
  final Set<String> pantryTags;
  final VoidCallback onPreviousWeek;
  final VoidCallback onNextWeek;
  final VoidCallback? onGoToCurrentWeek;
  final ValueChanged<MealPlanPreset> onPresetChanged;
  final ValueChanged<int> onServingsChanged;
  final VoidCallback onGenerateSmartWeek;
  final VoidCallback onTransferMissingToShopping;
  final VoidCallback onShareWeek;
  final VoidCallback onClearWeek;
  final ValueChanged<String> onSelectDate;
  final void Function(String dateIso, MealSlot slot) onAddMealToSlot;
  final void Function(String dateIso, MealSlot slot)? onQuickConsumeSlot;
  final ValueChanged<MealPlanEntry> onMarkEntryCooked;
  final ValueChanged<MealPlanEntry> onRemoveEntry;
  final ValueChanged<String> onOpenRecipe;
  final ValueChanged<KitchenDailyPrompt>? onAddPromptMissingToShopping;
  final ValueChanged<KitchenDailyPrompt>? onBoughtPromptMissingToPantry;
  final ValueChanged<KitchenDailyPrompt>? onSnoozePromptMissing;
  final ValueChanged<KitchenDailyPrompt>? onConfirmPromptCooked;
  final ValueChanged<KitchenDailyPrompt>? onPostponePromptPlanned;
  final ValueChanged<KitchenDailyPrompt>? onSkipPromptPlanned;
  final ValueChanged<KitchenDailyPrompt>? onOpenUnplannedPrompt;
  final ValueChanged<KitchenDailyPrompt>? onSkipUnplannedPrompt;
  final RecipeTasteProfile tasteProfile;
  final VoidCallback? onOpenTasteSwipe;
  final VoidCallback? onResetTaste;

  const MealPlanHomeView({
    super.key,
    required this.state,
    required this.pantryTags,
    required this.onPreviousWeek,
    required this.onNextWeek,
    this.onGoToCurrentWeek,
    required this.onPresetChanged,
    required this.onServingsChanged,
    required this.onGenerateSmartWeek,
    required this.onTransferMissingToShopping,
    required this.onShareWeek,
    required this.onClearWeek,
    required this.onSelectDate,
    required this.onAddMealToSlot,
    this.onQuickConsumeSlot,
    required this.onMarkEntryCooked,
    required this.onRemoveEntry,
    required this.onOpenRecipe,
    this.onAddPromptMissingToShopping,
    this.onBoughtPromptMissingToPantry,
    this.onSnoozePromptMissing,
    this.onConfirmPromptCooked,
    this.onPostponePromptPlanned,
    this.onSkipPromptPlanned,
    this.onOpenUnplannedPrompt,
    this.onSkipUnplannedPrompt,
    this.tasteProfile = RecipeTasteProfile.empty,
    this.onOpenTasteSwipe,
    this.onResetTaste,
  });

  void _openSetupSheet(BuildContext context) {
    MealPlanSetupSheet.show(
      context,
      selectedPreset: state.selectedPreset,
      planServings: state.planServings,
      hasEntries: state.weekEntries.isNotEmpty,
      gapsCount: state.weeklyShoppingGaps.length,
      isLoading: state.isLoading,
      onPresetChanged: onPresetChanged,
      onServingsChanged: onServingsChanged,
      onGenerateSmartWeek: onGenerateSmartWeek,
      onTransferMissing: onTransferMissingToShopping,
      onShareWeek: onShareWeek,
      onClearWeek: onClearWeek,
      likedCount: tasteProfile.likedIds.length,
      dislikedCount: tasteProfile.dislikedIds.length,
      onOpenTasteSwipe: onOpenTasteSwipe,
      onResetTaste: onResetTaste,
    );
  }

  @override
  Widget build(BuildContext context) {
    final monday = MealDateUtils.fromIsoDate(state.currentWeekMondayIso);
    final days = MealDateUtils.daysOfWeek(monday);
    final todayIso = MealDateUtils.toIsoDate(DateTime.now());
    final selectedDate = MealDateUtils.fromIsoDate(state.selectedDateIso);
    final summary = state.dailySummaryFor(state.selectedDateIso, pantryTags);
    final hasEntries = state.weekEntries.isNotEmpty;
    final dayTitle = state.selectedDateIso == todayIso
        ? 'Bugünün öğünleri'
        : '${MealDateUtils.weekdayFullLabel(selectedDate)} öğünleri';

    return Stack(
      children: [
        ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            10,
            16,
            state.activePrompts.isNotEmpty ? 92 : 28,
          ),
          children: [
            MealPlanWeekHeaderRow(
              weekLabel: MealDateUtils.weekRangeLabel(monday),
              onPreviousWeek: onPreviousWeek,
              onNextWeek: onNextWeek,
              onGoToCurrentWeek: onGoToCurrentWeek,
              onOpenSetup: () => _openSetupSheet(context),
            ),
            const SizedBox(height: 10),
            MealPlanSevenDayStrip(
              days: days,
              selectedDateIso: state.selectedDateIso,
              todayIso: todayIso,
              countForDate: state.entriesCountForDate,
              onSelectDate: onSelectDate,
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: Text(
                    dayTitle,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -0.2,
                    ),
                  ),
                ),
                if (summary.plannedCount > 0)
                  Text(
                    '${summary.plannedCount} öğün · ${summary.totalCalories} kcal',
                    style: TextStyle(
                      color: context.textSecondaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 10),
            if (!hasEntries) ...[
              MealPlanEmptyWeekCard(
                isLoading: state.isLoading,
                likedCount: tasteProfile.likedIds.length,
                dislikedCount: tasteProfile.dislikedIds.length,
                onGenerateSmartWeek: onGenerateSmartWeek,
                onOpenSetup: () => _openSetupSheet(context),
                onOpenTasteSwipe: onOpenTasteSwipe,
              ),
              const SizedBox(height: 12),
            ],
            _MealSlotFeedColumn(
              state: state,
              pantryTags: pantryTags,
              onAddMealToSlot: onAddMealToSlot,
              onQuickConsumeSlot: onQuickConsumeSlot,
              onMarkEntryCooked: onMarkEntryCooked,
              onRemoveEntry: onRemoveEntry,
              onOpenRecipe: onOpenRecipe,
            ),
          ],
        ),
        if (state.activePrompts.isNotEmpty)
          Positioned(
            right: 16,
            bottom: 16,
            child: KitchenDailyAssistantFab(
              prompts: state.activePrompts,
              onAddPromptMissingToShopping: onAddPromptMissingToShopping,
              onBoughtPromptMissingToPantry: onBoughtPromptMissingToPantry,
              onSnoozePromptMissing: onSnoozePromptMissing,
              onConfirmPromptCooked: onConfirmPromptCooked,
              onPostponePromptPlanned: onPostponePromptPlanned,
              onSkipPromptPlanned: onSkipPromptPlanned,
              onOpenUnplannedPrompt: onOpenUnplannedPrompt,
              onSkipUnplannedPrompt: onSkipUnplannedPrompt,
            ),
          ),
      ],
    );
  }
}

class _MealSlotFeedColumn extends StatelessWidget {
  final MealModuleState state;
  final Set<String> pantryTags;
  final void Function(String dateIso, MealSlot slot) onAddMealToSlot;
  final void Function(String dateIso, MealSlot slot)? onQuickConsumeSlot;
  final ValueChanged<MealPlanEntry> onMarkEntryCooked;
  final ValueChanged<MealPlanEntry> onRemoveEntry;
  final ValueChanged<String> onOpenRecipe;

  const _MealSlotFeedColumn({
    required this.state,
    required this.pantryTags,
    required this.onAddMealToSlot,
    this.onQuickConsumeSlot,
    required this.onMarkEntryCooked,
    required this.onRemoveEntry,
    required this.onOpenRecipe,
  });

  @override
  Widget build(BuildContext context) {
    final List<Widget> children = [];
    for (final slot in MealSlot.values) {
      final entries = state.entriesForDateAndSlot(state.selectedDateIso, slot);
      if (entries.isEmpty) {
        children.add(
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: EmptyMealSlotRow(
              slot: slot,
              onAddMeal: () => onAddMealToSlot(state.selectedDateIso, slot),
              onQuickConsumeSlot: onQuickConsumeSlot != null
                  ? () => onQuickConsumeSlot!(state.selectedDateIso, slot)
                  : null,
            ),
          ),
        );
      } else {
        for (final entry in entries) {
          final recipe = state.recipeById[entry.recipeId];
          final missingCount = recipe == null
              ? 0
              : recipe.requiredTags
                  .where((tag) => !pantryTags.contains(tag))
                  .length;
          children.add(
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: MealPlanEntryCard(
                slot: slot,
                entry: entry,
                recipe: recipe,
                isReadyInPantry: recipe != null && missingCount == 0,
                missingCount: missingCount,
                onOpen: () => onOpenRecipe(entry.recipeId),
                onMarkCooked: () => onMarkEntryCooked(entry),
                onRemove: () => onRemoveEntry(entry),
              ),
            ),
          );
        }
      }
    }
    return Column(children: children);
  }
}
