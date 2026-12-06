import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';
import 'kitchen_checkin_sheets.dart';
import 'weekly_planner_config_card.dart';
import 'weekly_planner_slot_card.dart';
import 'weekly_planner_summary_and_overview.dart';
import 'weekly_planner_toolbar_strip.dart';

/// Weekly meal planner view with week navigation, smart preset generator,
/// 7-day selector, daily nutrition summary, overview/detail toggle, and 4 meal slots.
class WeeklyMealPlannerView extends StatefulWidget {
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
  final ValueChanged<bool> onToggleOverview;
  final void Function(String dateIso, MealSlot slot) onAddMealToSlot;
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
  final void Function(String dateIso, MealSlot slot)? onQuickConsumeSlot;

  const WeeklyMealPlannerView({
    super.key,
    required this.state,
    required this.pantryTags,
    required this.onPreviousWeek,
    required this.onNextWeek,
    required this.onPresetChanged,
    required this.onServingsChanged,
    required this.onGenerateSmartWeek,
    required this.onTransferMissingToShopping,
    required this.onShareWeek,
    required this.onClearWeek,
    required this.onSelectDate,
    required this.onToggleOverview,
    required this.onAddMealToSlot,
    required this.onMarkEntryCooked,
    required this.onRemoveEntry,
    required this.onOpenRecipe,
    this.onGoToCurrentWeek,
    this.onAddPromptMissingToShopping,
    this.onBoughtPromptMissingToPantry,
    this.onSnoozePromptMissing,
    this.onConfirmPromptCooked,
    this.onPostponePromptPlanned,
    this.onSkipPromptPlanned,
    this.onOpenUnplannedPrompt,
    this.onSkipUnplannedPrompt,
    this.onQuickConsumeSlot,
  });

  @override
  State<WeeklyMealPlannerView> createState() => _WeeklyMealPlannerViewState();
}

class _WeeklyMealPlannerViewState extends State<WeeklyMealPlannerView> {
  bool _showPlannerSetup = false;

  Future<void> _confirmClearWeek(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('Haftalık Listeyi Temizle'),
        content: const Text(
          'Bu haftaya planlanmış tüm öğünler silinecek. Devam etmek istiyor musunuz?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(false),
            child: const Text('Vazgeç'),
          ),
          TextButton(
            onPressed: () => Navigator.of(dialogContext).pop(true),
            style: TextButton.styleFrom(foregroundColor: AppColors.dangerRed),
            child: const Text('Temizle'),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      widget.onClearWeek();
    }
  }

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final pantryTags = widget.pantryTags;
    final monday = MealDateUtils.fromIsoDate(state.currentWeekMondayIso);
    final days = MealDateUtils.daysOfWeek(monday);
    final todayIso = MealDateUtils.toIsoDate(DateTime.now());
    final selectedDate = MealDateUtils.fromIsoDate(state.selectedDateIso);
    final summary = state.dailySummaryFor(state.selectedDateIso, pantryTags);
    final hasEntries = state.weekEntries.isNotEmpty;

    return Stack(
      children: [
        ListView(
          physics: const BouncingScrollPhysics(),
          padding: EdgeInsets.fromLTRB(
            16,
            8,
            16,
            state.activePrompts.isNotEmpty ? 92 : 28,
          ),
          children: [
            WeeklyPlannerWeekNavigatorBar(
              monday: monday,
              onPreviousWeek: widget.onPreviousWeek,
              onNextWeek: widget.onNextWeek,
              onGoToCurrentWeek: widget.onGoToCurrentWeek,
            ),
            const SizedBox(height: 10),
            if (!hasEntries || _showPlannerSetup) ...[
              WeeklySmartPlannerConfigCard(
                selectedPreset: state.selectedPreset,
                planServings: state.planServings,
                isLoading: state.isLoading,
                onPresetChanged: widget.onPresetChanged,
                onServingsChanged: widget.onServingsChanged,
                onGenerateSmartWeek: () {
                  if (_showPlannerSetup) {
                    setState(() => _showPlannerSetup = false);
                  }
                  widget.onGenerateSmartWeek();
                },
              ),
              const SizedBox(height: 10),
            ],
            if (hasEntries) ...[
              WeeklyCompactPlannerToolbar(
                showSetup: _showPlannerSetup,
                gapsCount: state.weeklyShoppingGaps.length,
                onToggleSetup: () =>
                    setState(() => _showPlannerSetup = !_showPlannerSetup),
                onTransferMissing: state.weeklyShoppingGaps.isNotEmpty
                    ? widget.onTransferMissingToShopping
                    : null,
                onShareWeek: widget.onShareWeek,
                onClearWeek: () => _confirmClearWeek(context),
              ),
              const SizedBox(height: 10),
            ],
            WeeklySevenDayStrip(
              days: days,
              selectedDateIso: state.selectedDateIso,
              todayIso: todayIso,
              countForDate: state.entriesCountForDate,
              onSelectDate: widget.onSelectDate,
            ),
            const SizedBox(height: 10),
            WeeklyDailySummaryAndModeCard(
              selectedDate: selectedDate,
              summary: summary,
              showFullWeekOverview: state.showFullWeekOverview,
              onToggleOverview: widget.onToggleOverview,
            ),
            const SizedBox(height: 10),
            if (state.showFullWeekOverview)
              WeeklyFullWeekOverviewSection(
                days: days,
                state: state,
                onSelectDayDetail: (iso) {
                  widget.onSelectDate(iso);
                  widget.onToggleOverview(false);
                },
              )
            else
              ...MealSlot.values.map(
                (slot) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: WeeklyMealSlotSectionCard(
                    slot: slot,
                    entries: state.entriesForDateAndSlot(
                      state.selectedDateIso,
                      slot,
                    ),
                    recipeById: state.recipeById,
                    pantryTags: pantryTags,
                    onAddMeal: () =>
                        widget.onAddMealToSlot(state.selectedDateIso, slot),
                    onQuickConsumeSlot: widget.onQuickConsumeSlot != null
                        ? () => widget.onQuickConsumeSlot!(
                              state.selectedDateIso,
                              slot,
                            )
                        : null,
                    onMarkCooked: widget.onMarkEntryCooked,
                    onRemoveEntry: widget.onRemoveEntry,
                    onOpenRecipe: widget.onOpenRecipe,
                  ),
                ),
              ),
          ],
        ),
        if (state.activePrompts.isNotEmpty)
          Positioned(
            right: 16,
            bottom: 16,
            child: KitchenDailyAssistantFab(
              prompts: state.activePrompts,
              onAddPromptMissingToShopping: widget.onAddPromptMissingToShopping,
              onBoughtPromptMissingToPantry:
                  widget.onBoughtPromptMissingToPantry,
              onSnoozePromptMissing: widget.onSnoozePromptMissing,
              onConfirmPromptCooked: widget.onConfirmPromptCooked,
              onPostponePromptPlanned: widget.onPostponePromptPlanned,
              onSkipPromptPlanned: widget.onSkipPromptPlanned,
              onOpenUnplannedPrompt: widget.onOpenUnplannedPrompt,
              onSkipUnplannedPrompt: widget.onSkipUnplannedPrompt,
            ),
          ),
      ],
    );
  }
}
