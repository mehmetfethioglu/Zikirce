import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../core/widgets/kilerce_logo_mark.dart';
import '../../domain/recipe_models.dart';
import 'recipe_visual_header.dart';

enum _MealCardAction { toggleCooked, remove }

/// Mealbird-inspired 2-column borderless meal card for the Home meal list.
class MealPlanEntryCard extends StatelessWidget {
  final MealSlot slot;
  final MealPlanEntry entry;
  final KilerRecipe? recipe;
  final bool isReadyInPantry;
  final int missingCount;
  final VoidCallback onOpen;
  final VoidCallback onMarkCooked;
  final VoidCallback onRemove;

  const MealPlanEntryCard({
    super.key,
    required this.slot,
    required this.entry,
    required this.recipe,
    required this.isReadyInPantry,
    required this.missingCount,
    required this.onOpen,
    required this.onMarkCooked,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final KilerRecipe? resolvedRecipe = recipe;
    final String title = resolvedRecipe?.title ?? entry.recipeId;
    final int minutes = resolvedRecipe == null
        ? 0
        : (resolvedRecipe.totalMinutes > 0
            ? resolvedRecipe.totalMinutes
            : resolvedRecipe.prepMinutes);
    final String metaText = resolvedRecipe != null
        ? '${entry.servings} kişilik · $minutes dk · ${resolvedRecipe.scaledCalories(entry.servings)} kcal'
        : '${entry.servings} kişilik';

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BioMinimalUi.cardDecoration(
        context,
        accentBorder: entry.isCooked
            ? context.accentPrimary.withValues(alpha: 0.45)
            : null,
        radius: 18,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MealCardThumbnail(
            recipe: resolvedRecipe,
            isCooked: entry.isCooked,
            onTap: onOpen,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: context.subtleSurfaceColor,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        slot.label,
                        style: TextStyle(
                          color: context.textSecondaryColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(width: 6),
                    Text(
                      isReadyInPantry ? 'Hazır' : '$missingCount eksik',
                      style: TextStyle(
                        color: isReadyInPantry
                            ? context.accentPrimary
                            : context.accentWarm,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const Spacer(),
                    SizedBox(
                      width: 28,
                      height: 24,
                      child: PopupMenuButton<_MealCardAction>(
                        padding: EdgeInsets.zero,
                        tooltip: 'Öğün İşlemleri',
                        icon: Icon(
                          Icons.more_horiz_rounded,
                          size: 18,
                          color: context.textSecondaryColor,
                        ),
                        onSelected: (action) {
                          if (action == _MealCardAction.toggleCooked) {
                            onMarkCooked();
                          } else {
                            onRemove();
                          }
                        },
                        itemBuilder: (_) => [
                          PopupMenuItem(
                            value: _MealCardAction.toggleCooked,
                            child: Text(
                              entry.isCooked
                                  ? 'Pişirilmedi İşaretle'
                                  : 'Pişirildi İşaretle',
                            ),
                          ),
                          const PopupMenuItem(
                            value: _MealCardAction.remove,
                            child: Text('Listeden Kaldır'),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 5),
                Text(
                  metaText,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondaryColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 3),
                GestureDetector(
                  onTap: onOpen,
                  behavior: HitTestBehavior.opaque,
                  child: Text(
                    title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                SizedBox(
                  width: double.infinity,
                  height: 34,
                  child: TextButton(
                    onPressed: onOpen,
                    style: TextButton.styleFrom(
                      backgroundColor: context.subtleSurfaceColor,
                      foregroundColor: context.textPrimaryColor,
                      padding: EdgeInsets.zero,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                    child: const Text(
                      'Tarifi gör',
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _MealCardThumbnail extends StatelessWidget {
  final KilerRecipe? recipe;
  final bool isCooked;
  final VoidCallback onTap;

  const _MealCardThumbnail({
    required this.recipe,
    required this.isCooked,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: SizedBox(
              width: 92,
              height: 92,
              child: recipe != null
                  ? RecipeVisualHeader(
                      recipe: recipe!,
                      height: 92,
                      showOverlays: false,
                      borderRadius: BorderRadius.zero,
                    )
                  : ColoredBox(
                      color: context.pastelSageTint,
                      child: const Center(
                        child: KilerceLogoMark(
                          size: 38,
                          borderRadius: 10,
                          showShadow: false,
                        ),
                      ),
                    ),
            ),
          ),
          if (isCooked)
            Positioned(
              top: 6,
              left: 6,
              child: Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: context.accentPrimary,
                  shape: BoxShape.circle,
                ),
                child: Icon(
                  Icons.check_rounded,
                  size: 13,
                  color: context.onAccentPrimary,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Slim single-row card for an empty meal slot without outer frame clutter.
class EmptyMealSlotRow extends StatelessWidget {
  final MealSlot slot;
  final VoidCallback onAddMeal;
  final VoidCallback? onQuickConsumeSlot;

  const EmptyMealSlotRow({
    super.key,
    required this.slot,
    required this.onAddMeal,
    this.onQuickConsumeSlot,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BioMinimalUi.cardDecoration(context, radius: 14),
      child: Row(
        children: [
          Text(slot.emoji, style: const TextStyle(fontSize: 17)),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              slot.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 13.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (onQuickConsumeSlot != null) ...[
            TextButton(
              onPressed: onQuickConsumeSlot,
              style: TextButton.styleFrom(
                foregroundColor: context.textSecondaryColor,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              ),
              child: const Text(
                'Kilerden',
                style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
              ),
            ),
            const SizedBox(width: 4),
          ],
          TextButton(
            onPressed: onAddMeal,
            style: TextButton.styleFrom(
              foregroundColor: context.accentPrimary,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              minimumSize: Size.zero,
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            child: const Text(
              '+ Ekle',
              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w800),
            ),
          ),
        ],
      ),
    );
  }
}
