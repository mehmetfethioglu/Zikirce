import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import '../../../core/theme/app_theme.dart';
import '../../kiler/domain/kiler_models.dart';
import '../../kiler/domain/kiler_service.dart';
import '../domain/meal_module_notifier.dart';
import '../domain/recipe_recommendation_engine.dart';
import '../domain/recipe_taste_notifier.dart';
import 'kitchen_prompt_actions.dart';
import 'widgets/meal_plan_home_view.dart';
import 'widgets/meal_slot_picker_sheet.dart';
import 'widgets/smart_weekly_swipe_sheet.dart';

/// Home tab screen displaying the Mealbird-inspired Yemek Listem.
class MealPlanHomeScreen extends ConsumerWidget {
  const MealPlanHomeScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(mealModuleNotifierProvider);
    final notifier = ref.read(mealModuleNotifierProvider.notifier);
    final tasteProfile = ref.watch(recipeTasteNotifierProvider);
    final tasteNotifier = ref.read(recipeTasteNotifierProvider.notifier);

    return ValueListenableBuilder<KilerState>(
      valueListenable: KilerService.instance,
      builder: (context, kilerState, _) {
        final pantryTags = kilerState.availableTags;
        final currentMondayIso = MealDateUtils.toIsoDate(
          MealDateUtils.startOfWeekMonday(DateTime.now()),
        );
        final bool isDifferentWeek =
            state.currentWeekMondayIso != currentMondayIso;

        return Column(
          children: [
            if (state.errorMessage != null && state.errorMessage!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 6, 16, 2),
                child: _HomeErrorStrip(
                  message: state.errorMessage!,
                  onDismiss: notifier.clearError,
                ),
              ),
            Expanded(
              child: MealPlanHomeView(
                state: state,
                pantryTags: pantryTags,
                onPreviousWeek: notifier.previousWeek,
                onNextWeek: notifier.nextWeek,
                onGoToCurrentWeek: isDifferentWeek
                    ? () => notifier.selectWeek(DateTime.now())
                    : null,
                onPresetChanged: notifier.setPreset,
                onServingsChanged: notifier.setPlanServings,
                onGenerateSmartWeek: () async {
                  await notifier.generateWeeklyPlan();
                  if (!context.mounted) return;
                  final msg = tasteProfile.hasPreferences
                      ? '⚡ Haftalık listeniz damak tadınız, kiler ve aile profiline göre oluşturuldu!'
                      : '⚡ Haftalık yemek listeniz kiler ve aile profiline göre oluşturuldu!';
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(msg), backgroundColor: AppColors.primaryEmerald),
                  );
                },
                tasteProfile: tasteProfile,
                onOpenTasteSwipe: () => _openWeeklyTasteSwipe(context, notifier),
                onResetTaste: tasteNotifier.resetAllPreferences,
                onTransferMissingToShopping: () => _transferGapsToShopping(
                  context: context,
                  gaps: state.weeklyShoppingGaps,
                ),
                onShareWeek: () => _shareWeeklyPlan(context, notifier),
                onClearWeek: () async {
                  await notifier.clearCurrentWeekPlan();
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('Haftalık yemek listesi temizlendi.'),
                    ),
                  );
                },
                onSelectDate: notifier.selectDate,
                onAddMealToSlot: (dateIso, slot) => _openSlotRecipePicker(
                  context: context,
                  notifier: notifier,
                  state: state,
                  kilerState: kilerState,
                  dateIso: dateIso,
                  slot: slot,
                ),
                onAddPromptMissingToShopping: (p) =>
                    KitchenPromptActions.addMissingToShopping(
                      context,
                      notifier,
                      p,
                    ),
                onBoughtPromptMissingToPantry: (p) =>
                    KitchenPromptActions.boughtMissingToPantry(
                      context,
                      notifier,
                      p,
                    ),
                onSnoozePromptMissing: (p) =>
                    KitchenPromptActions.snoozeMissing(context, notifier, p),
                onConfirmPromptCooked: (p) =>
                    KitchenPromptActions.confirmPlannedCooked(
                      context,
                      notifier,
                      p,
                    ),
                onPostponePromptPlanned: (p) =>
                    KitchenPromptActions.postponePlanned(
                      context,
                      notifier,
                      p,
                    ),
                onSkipPromptPlanned: (p) =>
                    KitchenPromptActions.skipPlanned(context, notifier, p),
                onOpenUnplannedPrompt: (p) =>
                    KitchenPromptActions.openUnplannedCheckIn(
                  context,
                  notifier,
                  dateIso: p.planDate,
                  slot: p.mealSlot,
                  pantryItems: kilerState.pantryItems,
                  suggestedItems: p.suggestedPantryItems,
                ),
                onSkipUnplannedPrompt: (p) =>
                    KitchenPromptActions.skipUnplanned(context, notifier, p),
                onQuickConsumeSlot: (dateIso, slot) =>
                    KitchenPromptActions.openUnplannedCheckIn(
                  context,
                  notifier,
                  dateIso: dateIso,
                  slot: slot,
                  pantryItems: kilerState.pantryItems,
                ),
                onMarkEntryCooked: (entry) async {
                  final willCook = !entry.isCooked;
                  await notifier.toggleEntryCooked(
                    entry,
                    consumeFromPantry: willCook,
                  );
                  if (!context.mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        willCook
                            ? '👨‍🍳 Öğün pişirildi ve kiler stokları güncellendi!'
                            : 'Öğün pişirilmedi olarak işaretlendi.',
                      ),
                      backgroundColor:
                          willCook ? AppColors.primaryEmerald : null,
                    ),
                  );
                },
                onRemoveEntry: (entry) async {
                  final id = entry.id;
                  if (id == null) return;
                  await notifier.removePlanEntry(id);
                },
                onOpenRecipe: (recipeId) {
                  final recipe = state.recipeById[recipeId];
                  if (recipe == null) return;
                  final Map<String, List<PantryItem>> itemsByTag = {};
                  for (final item in kilerState.pantryItems) {
                    itemsByTag
                        .putIfAbsent(item.normalizedTag, () => [])
                        .add(item);
                  }
                  final match = RecipeRecommendationEngine.evaluateSingle(
                    recipe: recipe,
                    availableTags: pantryTags,
                    itemsByTag: itemsByTag,
                    activeProfile: state.activeProfile,
                    isFavorite: state.favoriteIds.contains(recipe.id),
                    cookCount: state.cookCounts[recipe.id] ?? 0,
                  );
                  KitchenPromptActions.openRecipeDetail(
                    context: context,
                    notifier: notifier,
                    match: match,
                    weekMondayIso: state.currentWeekMondayIso,
                    selectedDateIso: state.selectedDateIso,
                    planServings: state.planServings,
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  static Future<void> _openWeeklyTasteSwipe(
    BuildContext context,
    MealModuleNotifier notifier,
  ) async {
    final bool? shouldGenerate = await SmartWeeklySwipeSheet.show(context);
    if (shouldGenerate != true || !context.mounted) return;
    await notifier.generateWeeklyPlan();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✨ Haftalık listeniz damak tadınıza göre güncellendi!'),
        backgroundColor: AppColors.primaryEmerald,
      ),
    );
  }

  static Future<void> _openSlotRecipePicker({
    required BuildContext context,
    required MealModuleNotifier notifier,
    required MealModuleState state,
    required KilerState kilerState,
    required String dateIso,
    required MealSlot slot,
  }) async {
    final allMatches = RecipeRecommendationEngine.evaluateAll(
      pantryItems: kilerState.pantryItems,
      activeProfile: state.activeProfile,
      favoriteIds: state.favoriteIds,
      customRecipes: state.customRecipes,
      cookCounts: state.cookCounts,
    ).map((m) {
      final resolved = state.recipeById[m.recipe.id];
      if (resolved == null || identical(resolved, m.recipe)) return m;
      return EvaluatedRecipeMatch(
        recipe: resolved,
        matchedRequiredTags: m.matchedRequiredTags,
        missingRequiredTags: m.missingRequiredTags,
        matchedOptionalTags: m.matchedOptionalTags,
        expiringIngredientsUsed: m.expiringIngredientsUsed,
        longWaitingIngredientsUsed: m.longWaitingIngredientsUsed,
        combinedHealthScore: m.combinedHealthScore,
        profileWarnings: m.profileWarnings,
        isFavorite: m.isFavorite,
        cookCount: m.cookCount,
      );
    }).toList();

    await MealSlotPickerSheet.showForSlot(
      context,
      planDateIso: dateIso,
      slot: slot,
      matches: allMatches,
      initialServings: state.planServings,
      onSelectRecipe: (recipeId, servings) async {
        await notifier.addOrUpdatePlanEntry(
          dateIso: dateIso,
          slot: slot,
          recipeId: recipeId,
          servings: servings,
        );
        if (!context.mounted) return;
        final title = state.recipeById[recipeId]?.title ?? 'Tarif';
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('📅 "$title" ${slot.label} listesine eklendi.'),
            backgroundColor: AppColors.primaryEmerald,
          ),
        );
      },
    );
  }

  static Future<void> _transferGapsToShopping({
    required BuildContext context,
    required List<PlannedShoppingGap> gaps,
  }) async {
    if (gaps.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('✅ Haftalık plan için eksik malzemeniz bulunmuyor!'),
          backgroundColor: AppColors.primaryEmerald,
        ),
      );
      return;
    }

    final tags = gaps.map((g) => g.tag).toList();
    final added =
        await KilerService.instance.addMissingRecipeIngredientsToShopping(
      tags,
      'Haftalık Yemek Listesi',
    );
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          '🛒 Haftalık eksik $added malzeme Akıllı Alışveriş Listenize aktarıldı!',
        ),
        backgroundColor: AppColors.primaryEmerald,
      ),
    );
  }

  static Future<void> _shareWeeklyPlan(
    BuildContext context,
    MealModuleNotifier notifier,
  ) async {
    try {
      final shareText = notifier.buildWeeklyShareText();
      await Share.share(shareText, subject: 'Kilerce Haftalık Yemek Planım');
    } catch (e) {
      debugPrint('MealPlanHomeScreen._shareWeeklyPlan error: $e');
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Plan paylaşılamadı: $e'),
          backgroundColor: AppColors.dangerRed,
        ),
      );
    }
  }
}

class _HomeErrorStrip extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _HomeErrorStrip({
    required this.message,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: context.pastelBlushTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.error_outline_rounded,
            size: 18,
            color: context.accentDanger,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(color: context.textPrimaryColor, fontSize: 12),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            icon: Icon(
              Icons.close_rounded,
              size: 16,
              color: context.textSecondaryColor,
            ),
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(),
          ),
        ],
      ),
    );
  }
}
