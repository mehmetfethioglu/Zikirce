import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';
import 'weekly_planner_entry_tile.dart';

class WeeklyMealSlotSectionCard extends StatelessWidget {
  final MealSlot slot;
  final List<MealPlanEntry> entries;
  final Map<String, KilerRecipe> recipeById;
  final Set<String> pantryTags;
  final VoidCallback onAddMeal;
  final VoidCallback? onQuickConsumeSlot;
  final ValueChanged<MealPlanEntry> onMarkCooked;
  final ValueChanged<MealPlanEntry> onRemoveEntry;
  final ValueChanged<String> onOpenRecipe;

  const WeeklyMealSlotSectionCard({
    super.key,
    required this.slot,
    required this.entries,
    required this.recipeById,
    required this.pantryTags,
    required this.onAddMeal,
    required this.onQuickConsumeSlot,
    required this.onMarkCooked,
    required this.onRemoveEntry,
    required this.onOpenRecipe,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BioMinimalUi.cardDecoration(context, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(slot.emoji, style: const TextStyle(fontSize: 20)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  slot.label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (entries.isEmpty && onQuickConsumeSlot != null) ...[
                OutlinedButton(
                  onPressed: onQuickConsumeSlot,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryMint,
                    side: BorderSide(
                      color: AppColors.primaryMint.withValues(alpha: 0.45),
                    ),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 5,
                    ),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(9),
                    ),
                  ),
                  child: const Text(
                    '🧺 Kilerden',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
                  ),
                ),
                const SizedBox(width: 4),
              ],
              TextButton.icon(
                onPressed: onAddMeal,
                style: TextButton.styleFrom(
                  foregroundColor: AppColors.primaryEmerald,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 4,
                  ),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
                icon: const Icon(Icons.add_circle_outline_rounded, size: 17),
                label: const Text(
                  'Tarif Ekle',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800),
                ),
              ),
            ],
          ),
          if (entries.isEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                'Bu öğün için henüz tarif eklenmedi.',
                style: TextStyle(
                  color: context.textSecondaryColor,
                  fontSize: 12,
                ),
              ),
            )
          else ...[
            const SizedBox(height: 10),
            ...entries.asMap().entries.map((indexed) {
              final entry = indexed.value;
              final isLast = indexed.key == entries.length - 1;
              final recipe = recipeById[entry.recipeId];
              final missingCount = recipe == null
                  ? 0
                  : recipe.requiredTags
                      .where((tag) => !pantryTags.contains(tag))
                      .length;
              final isReady = recipe != null && missingCount == 0;

              return Padding(
                padding: EdgeInsets.only(bottom: isLast ? 0 : 10),
                child: WeeklyMealEntryTile(
                  entry: entry,
                  recipe: recipe,
                  isReadyInPantry: isReady,
                  missingCount: missingCount,
                  onOpen: () => onOpenRecipe(entry.recipeId),
                  onMarkCooked: () => onMarkCooked(entry),
                  onRemove: () => onRemoveEntry(entry),
                ),
              );
            }),
          ],
        ],
      ),
    );
  }
}
