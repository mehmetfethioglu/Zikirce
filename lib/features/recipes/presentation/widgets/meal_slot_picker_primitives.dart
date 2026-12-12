import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';

/// Result returned when picking a meal plan slot or recipe.
class MealSlotSelectionResult {
  final String planDateIso;
  final MealSlot mealSlot;
  final String recipeId;
  final int servings;

  const MealSlotSelectionResult({
    required this.planDateIso,
    required this.mealSlot,
    required this.recipeId,
    required this.servings,
  });
}

/// Top drag indicator bar for meal slot bottom sheets.
class MealSlotDragHandle extends StatelessWidget {
  const MealSlotDragHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 4,
        decoration: BoxDecoration(
          color: context.textSecondaryColor.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

/// Day selector card pill for picking a date within a week.
class MealSlotDayPickerPill extends StatelessWidget {
  final DateTime date;
  final bool selected;
  final VoidCallback onTap;

  const MealSlotDayPickerPill({
    super.key,
    required this.date,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 56,
        padding: const EdgeInsets.symmetric(vertical: 8),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryEmerald : context.subtleSurfaceColor,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: selected ? AppColors.primaryEmerald : context.cardBorderColor,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              MealDateUtils.weekdayShortLabel(date),
              style: TextStyle(
                color: selected ? Colors.white : context.textSecondaryColor,
                fontSize: 11,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              '${date.day}',
              style: TextStyle(
                color: selected ? Colors.white : context.textPrimaryColor,
                fontSize: 16,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Selectable chip used for meal slots and catalog filter toggles.
class MealSlotOptionChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const MealSlotOptionChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(11),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
        decoration: BoxDecoration(
          color: selected
              ? AppColors.primaryEmerald.withValues(alpha: 0.16)
              : context.subtleSurfaceColor,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? AppColors.primaryEmerald : context.cardBorderColor,
          ),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.primaryEmerald : context.textPrimaryColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Horizontal wrap row of selectable serving count pills.
class MealSlotPortionChipRow extends StatelessWidget {
  final List<int> options;
  final int selected;
  final ValueChanged<int> onSelect;

  const MealSlotPortionChipRow({
    super.key,
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      children: options.map((val) {
        final isSelected = val == selected;
        return InkWell(
          onTap: () => onSelect(val),
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primaryEmerald
                  : context.subtleSurfaceColor,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected
                    ? AppColors.primaryEmerald
                    : context.cardBorderColor,
              ),
            ),
            child: Text(
              '$val Kişi',
              style: TextStyle(
                color: isSelected ? Colors.white : context.textPrimaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

/// Catalog recipe row showing match readiness, nutrition, and profile alerts.
class MealSlotCatalogPickerRow extends StatelessWidget {
  final EvaluatedRecipeMatch match;
  final VoidCallback onTap;

  const MealSlotCatalogPickerRow({super.key, required this.match, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final recipe = match.recipe;
    final totalMin =
        recipe.totalMinutes > 0 ? recipe.totalMinutes : recipe.prepMinutes;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: context.subtleSurfaceColor,
          borderRadius: BorderRadius.circular(15),
          border: Border.all(
            color: !match.isProfileSafe
                ? AppColors.dangerRed.withValues(alpha: 0.45)
                : context.cardBorderColor,
          ),
        ),
        child: Row(
          children: [
            Text(recipe.emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    recipe.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    '⏱️ $totalMin dk • 🔥 ${recipe.calories} kcal • 💪 ${recipe.proteinGrams}g',
                    style: TextStyle(color: context.textSecondaryColor, fontSize: 11),
                  ),
                  if (!match.isProfileSafe) ...[
                    const SizedBox(height: 3),
                    Text(
                      '⚠️ ${match.profileWarnings.first}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.dangerRed,
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            _CatalogReadinessBadge(
              isReadyToCook: match.isReadyToCook,
              missingCount: match.missingRequiredTags.length,
            ),
          ],
        ),
      ),
    );
  }
}

class _CatalogReadinessBadge extends StatelessWidget {
  final bool isReadyToCook;
  final int missingCount;

  const _CatalogReadinessBadge({required this.isReadyToCook, required this.missingCount});

  @override
  Widget build(BuildContext context) {
    final statusColor =
        isReadyToCook ? AppColors.primaryEmerald : AppColors.cautionGold;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          decoration: BoxDecoration(
            color: statusColor.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            isReadyToCook ? '%100 Hazır' : '$missingCount Eksik',
            style: TextStyle(
              color: statusColor,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(height: 4),
        const Icon(Icons.add_circle_rounded, color: AppColors.primaryEmerald, size: 20),
      ],
    );
  }
}

/// Empty state notice shown when no catalog recipes match current filters.
class MealSlotEmptyPickerNotice extends StatelessWidget {
  final bool onlySlotAppropriate;
  final VoidCallback onShowAll;

  const MealSlotEmptyPickerNotice({super.key, required this.onlySlotAppropriate, required this.onShowAll});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text('🍽️', style: TextStyle(fontSize: 34)),
            const SizedBox(height: 8),
            Text(
              'Eşleşen tarif bulunamadı.',
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 14,
                fontWeight: FontWeight.w700,
              ),
            ),
            if (onlySlotAppropriate) ...[
              const SizedBox(height: 8),
              OutlinedButton(onPressed: onShowAll, child: const Text('Tüm Katalog Tariflerini Göster')),
            ],
          ],
        ),
      ),
    );
  }
}
