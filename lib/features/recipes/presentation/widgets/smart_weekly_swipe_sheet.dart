import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_service.dart';
import '../../domain/meal_module_notifier.dart';
import '../../domain/recipe_recommendation_engine.dart';
import '../../domain/recipe_taste_notifier.dart';
import '../kitchen_prompt_actions.dart';
import 'recipe_taste_swipe_deck.dart';

/// Modal Mealbird-style swipe sheet allowing users to rate dishes right before
/// generating a personalized 7-day weekly meal plan.
class SmartWeeklySwipeSheet extends ConsumerWidget {
  const SmartWeeklySwipeSheet({super.key});

  static Future<bool?> show(BuildContext context) {
    return showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      enableDrag: false,
      backgroundColor: Colors.transparent,
      builder: (_) => const SmartWeeklySwipeSheet(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tasteProfile = ref.watch(recipeTasteNotifierProvider);
    final tasteNotifier = ref.read(recipeTasteNotifierProvider.notifier);
    final mealState = ref.watch(mealModuleNotifierProvider);
    final mealNotifier = ref.read(mealModuleNotifierProvider.notifier);
    final double sheetHeight = MediaQuery.of(context).size.height * 0.88;

    return ValueListenableBuilder(
      valueListenable: KilerService.instance,
      builder: (context, kilerState, _) {
        final List<EvaluatedRecipeMatch> allMatches =
            RecipeRecommendationEngine.evaluateAll(
          pantryItems: kilerState.pantryItems,
          activeProfile: mealState.activeProfile,
          favoriteIds: mealState.favoriteIds,
          customRecipes: mealState.customRecipes,
          builtinImageUrls: mealState.builtinSignedImageUrls,
          cookCounts: mealState.cookCounts,
          tasteProfile: tasteProfile,
          prioritizeByTimeOfDay: false,
        );
        final List<EvaluatedRecipeMatch> deck =
            RecipeTasteAffinityIndex.buildBalancedWeeklySwipeDeck(
          matches: allMatches,
          profile: tasteProfile,
          maxCards: 24,
        );

        return Container(
          height: sheetHeight,
          decoration: BoxDecoration(
            color: context.surfaceColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _SheetHeader(
                    hasVotes: tasteProfile.hasPreferences,
                    onReset: tasteNotifier.resetAllPreferences,
                    onClose: () => Navigator.of(context).pop(false),
                  ),
                  const SizedBox(height: 10),
                  Expanded(
                    child: RecipeTasteSwipeDeck(
                      cards: deck,
                      likedCount: tasteProfile.likedIds.length,
                      dislikedCount: tasteProfile.dislikedIds.length,
                      canUndo: tasteProfile.canUndo,
                      onSwipeRight: (m) => tasteNotifier.swipeRight(m.recipe.id),
                      onSwipeLeft: (m) => tasteNotifier.swipeLeft(m.recipe.id),
                      onUndo: tasteNotifier.undoLastSwipe,
                      onResetPreferences: tasteNotifier.resetAllPreferences,
                      onTapCard: (m) => KitchenPromptActions.openRecipeDetail(
                        context: context,
                        notifier: mealNotifier,
                        match: m,
                        weekMondayIso: mealState.currentWeekMondayIso,
                        selectedDateIso: mealState.selectedDateIso,
                        planServings: mealState.planServings,
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(true),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: context.accentPrimary,
                        foregroundColor: context.onAccentPrimary,
                        elevation: 0,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        tasteProfile.totalRatedCount > 0
                            ? 'Bu Tercihlerle Haftalık Liste Oluştur (${tasteProfile.totalRatedCount})'
                            : 'Bu Tercihlerle Haftalık Liste Oluştur',
                        style: const TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SheetHeader extends StatelessWidget {
  final bool hasVotes;
  final VoidCallback onReset;
  final VoidCallback onClose;

  const _SheetHeader({
    required this.hasVotes,
    required this.onReset,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: context.textSecondaryColor.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Damak Tadına Göre Planla',
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 17.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    'Sağa kaydır beğen, sola kaydır ele',
                    style: TextStyle(
                      color: context.textSecondaryColor,
                      fontSize: 12,
                    ),
                  ),
                ],
              ),
            ),
            if (hasVotes)
              IconButton(
                onPressed: onReset,
                tooltip: 'Tercihleri Sıfırla',
                icon: Icon(
                  Icons.restart_alt_rounded,
                  color: context.textSecondaryColor,
                ),
              ),
            IconButton(
              onPressed: onClose,
              tooltip: 'Kapat',
              icon: Icon(
                Icons.close_rounded,
                color: context.textSecondaryColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
