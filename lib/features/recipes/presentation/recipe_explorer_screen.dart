import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/theme/app_theme.dart';
import '../../kiler/domain/kiler_service.dart';
import '../domain/meal_module_notifier.dart';
import '../domain/recipe_recommendation_engine.dart';
import '../domain/recipe_taste_notifier.dart';
import 'kitchen_prompt_actions.dart';
import 'widgets/custom_recipe_form_sheet.dart';
import 'widgets/recipe_catalog_explore_view.dart';

/// Tabless recipe discovery screen for Kilerce's Tarifler tab.
class RecipeExplorerScreen extends ConsumerWidget {
  const RecipeExplorerScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final errorMessage = ref.watch(
      mealModuleNotifierProvider.select((s) => s.errorMessage),
    );
    final notifier = ref.read(mealModuleNotifierProvider.notifier);

    return Column(
      children: [
        if (errorMessage != null && errorMessage.isNotEmpty)
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 6, 16, 4),
            child: _ModuleErrorStrip(
              message: errorMessage,
              onDismiss: notifier.clearError,
            ),
          ),
        Expanded(
          child: _ExploreTabBody(
            onOpenCustomForm: () => _openCustomRecipeForm(context, notifier),
          ),
        ),
      ],
    );
  }

  static Future<void> _openCustomRecipeForm(
    BuildContext context,
    MealModuleNotifier notifier,
  ) async {
    await CustomRecipeFormSheet.show(
      context,
      onSave: (recipe) async {
        await notifier.saveCustomRecipe(recipe);
        if (!context.mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('📝 "${recipe.title}" özel tariflerinize eklendi.'),
            backgroundColor: AppColors.primaryEmerald,
          ),
        );
      },
    );
  }
}

class _ModuleErrorStrip extends StatelessWidget {
  final String message;
  final VoidCallback onDismiss;

  const _ModuleErrorStrip({
    required this.message,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: AppColors.dangerRed.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          const Icon(
            Icons.error_outline_rounded,
            size: 16,
            color: AppColors.dangerRed,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: onDismiss,
            visualDensity: VisualDensity.compact,
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 28, minHeight: 28),
            icon: const Icon(Icons.close_rounded, size: 16),
          ),
        ],
      ),
    );
  }
}

class _ExploreTabBody extends ConsumerWidget {
  final VoidCallback onOpenCustomForm;

  const _ExploreTabBody({required this.onOpenCustomForm});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final matches = ref.watch(
      mealModuleNotifierProvider.select((s) => s.evaluatedMatches),
    );
    final selectedFilter = ref.watch(
      mealModuleNotifierProvider.select((s) => s.selectedFilter),
    );
    final selectedCategory = ref.watch(
      mealModuleNotifierProvider.select((s) => s.selectedCategory),
    );
    final selectedRegion = ref.watch(
      mealModuleNotifierProvider.select((s) => s.selectedRegion),
    );
    final searchQuery = ref.watch(
      mealModuleNotifierProvider.select((s) => s.searchQuery),
    );
    final activeProfile = ref.watch(
      mealModuleNotifierProvider.select((s) => s.activeProfile),
    );
    final customRecipes = ref.watch(
      mealModuleNotifierProvider.select((s) => s.customRecipes),
    );
    final isLoading = ref.watch(
      mealModuleNotifierProvider.select((s) => s.isLoading),
    );
    final isCloudLoading = ref.watch(
      mealModuleNotifierProvider.select((s) => s.isCloudLoading),
    );
    final cloudHasMore = ref.watch(
      mealModuleNotifierProvider.select((s) => s.cloudHasMore),
    );
    final currentWeekMondayIso = ref.watch(
      mealModuleNotifierProvider.select((s) => s.currentWeekMondayIso),
    );
    final selectedDateIso = ref.watch(
      mealModuleNotifierProvider.select((s) => s.selectedDateIso),
    );
    final planServings = ref.watch(
      mealModuleNotifierProvider.select((s) => s.planServings),
    );
    final wasteRescueMatches = ref.watch(
      mealModuleNotifierProvider.select((s) => s.wasteRescueMatches),
    );
    final tasteProfile = ref.watch(recipeTasteNotifierProvider);
    final notifier = ref.read(mealModuleNotifierProvider.notifier);
    final tasteNotifier = ref.read(recipeTasteNotifierProvider.notifier);

    return ValueListenableBuilder<KilerState>(
      valueListenable: KilerService.instance,
      builder: (context, kilerState, _) {
        final bool isUnfiltered = selectedFilter == RecipeFilterTab.all &&
            selectedCategory == null &&
            selectedRegion == null &&
            searchQuery.trim().isEmpty;

        final List<EvaluatedRecipeMatch> baseline = isUnfiltered
            ? matches
            : RecipeRecommendationEngine.evaluateAll(
                pantryItems: kilerState.pantryItems,
                activeProfile: activeProfile,
                customRecipes: customRecipes,
              );

        final int readyNowCount =
            baseline.where((m) => m.isReadyToCook).length;
        final int wasteSaverCount =
            baseline.where((m) => m.preventsFoodWaste).length;

        return RecipeCatalogExploreView(
          matches: matches,
          selectedFilter: selectedFilter,
          selectedCategory: selectedCategory,
          selectedRegion: selectedRegion,
          searchQuery: searchQuery,
          activeProfile: activeProfile,
          activeDaypart: notifier.currentDaypart,
          tasteProfile: tasteProfile,
          onSwipeRight: (m) => tasteNotifier.swipeRight(m.recipe.id),
          onSwipeLeft: (m) => tasteNotifier.swipeLeft(m.recipe.id),
          onUndoSwipe: tasteNotifier.undoLastSwipe,
          onResetTaste: tasteNotifier.resetAllPreferences,
          pantryItemCount: kilerState.pantryItems.length,
          readyNowCount: readyNowCount,
          wasteSaverCount: wasteSaverCount,
          isLoading: isLoading,
          isCloudLoading: isCloudLoading,
          cloudHasMore: cloudHasMore,
          onLoadMoreCloud: notifier.loadMoreCloudRecipes,
          rescueItems: kilerState.rescueCandidateItems,
          wasteRescueMatches: wasteRescueMatches,
          onBatchAddPantryItems: KilerService.instance.addBatchDraftItems,
          onAddRescueRecipeToPlan: (match) =>
              KitchenPromptActions.openAddRecipeToPlanSheet(
            context: context,
            notifier: notifier,
            recipe: match.recipe,
            weekMondayIso: currentWeekMondayIso,
            selectedDateIso: selectedDateIso,
            planServings: planServings,
          ),
          onSearchChanged: notifier.setSearchQuery,
          onFilterChanged: notifier.setFilter,
          onCategoryChanged: notifier.setCategory,
          onRegionChanged: notifier.setRegion,
          onOpenCustomRecipeForm: onOpenCustomForm,
          onPantryUpdated: notifier.loadAll,
          onToggleFavorite: (match) => notifier.toggleFavorite(match.recipe.id),
          onQuickAddToPlan: (match) =>
              KitchenPromptActions.openAddRecipeToPlanSheet(
            context: context,
            notifier: notifier,
            recipe: match.recipe,
            weekMondayIso: currentWeekMondayIso,
            selectedDateIso: selectedDateIso,
            planServings: planServings,
          ),
          onRecipeTap: (match) => KitchenPromptActions.openRecipeDetail(
            context: context,
            notifier: notifier,
            match: match,
            weekMondayIso: currentWeekMondayIso,
            selectedDateIso: selectedDateIso,
            planServings: planServings,
          ),
        );
      },
    );
  }
}
