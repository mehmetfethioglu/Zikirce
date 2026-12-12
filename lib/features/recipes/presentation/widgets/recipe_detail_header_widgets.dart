import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';

/// Translucent circular icon button used inside [RecipeDetailScreen]'s hero SliverAppBar.
class RecipeDetailCircleButton extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String tooltip;
  final VoidCallback onTap;

  const RecipeDetailCircleButton({
    super.key,
    required this.icon,
    this.iconColor = Colors.white,
    required this.tooltip,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: const Color(0x99091410),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white.withValues(alpha: 0.18)),
            ),
            child: Icon(icon, color: iconColor, size: 20),
          ),
        ),
      ),
    );
  }
}

/// Three-column pantry match, health score, and single-portion calorie summary strip.
class RecipeDetailMetricStrip extends StatelessWidget {
  final EvaluatedRecipeMatch match;

  const RecipeDetailMetricStrip({super.key, required this.match});

  @override
  Widget build(BuildContext context) {
    final pantryColor =
        match.isReadyToCook ? AppColors.primaryEmerald : AppColors.cautionGold;
    final healthColor =
        match.isProfileSafe ? AppColors.primaryEmerald : AppColors.dangerRed;

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 8),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: IntrinsicHeight(
        child: Row(
          children: [
            Expanded(
              child: _StatColumn(
                label: 'Dolap Uyumu',
                value: '%${match.matchPercent}',
                valueColor: pantryColor,
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: context.cardBorderColor),
            Expanded(
              child: _StatColumn(
                label: 'Sağlık Skoru',
                value: '${match.combinedHealthScore}/100',
                valueColor: healthColor,
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: context.cardBorderColor),
            Expanded(
              child: _StatColumn(
                label: '1 Porsiyon',
                value: '${match.recipe.calories} kcal',
                valueColor: context.textPrimaryColor,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label;
  final String value;
  final Color valueColor;

  const _StatColumn({
    required this.label,
    required this.value,
    required this.valueColor,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            color: context.textSecondaryColor,
            fontSize: 11,
            fontWeight: FontWeight.w500,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          style: TextStyle(
            color: valueColor,
            fontSize: 16,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }
}

/// Compact profile warning or food-waste rescue callout banner.
class RecipeDetailAlertBanner extends StatelessWidget {
  final IconData icon;
  final Color color;
  final String text;

  const RecipeDetailAlertBanner({
    super.key,
    required this.icon,
    required this.color,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 12,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive portion scaler and live scaled macro nutrition breakdown card.
class RecipeDetailPortionNutritionCard extends StatelessWidget {
  final KilerRecipe recipe;
  final List<int> presets;
  final int selectedServings;
  final ValueChanged<int> onSelectServings;

  const RecipeDetailPortionNutritionCard({
    super.key,
    required this.recipe,
    required this.presets,
    required this.selectedServings,
    required this.onSelectServings,
  });

  @override
  Widget build(BuildContext context) {
    final totalGrams = recipe.scaledPortionGrams(selectedServings);
    final totalCalories = recipe.scaledCalories(selectedServings);
    final totalProtein = recipe.scaledMacro(recipe.proteinGrams, selectedServings);
    final totalCarbs = recipe.scaledMacro(recipe.carbsGrams, selectedServings);
    final totalFat = recipe.scaledMacro(recipe.fatGrams, selectedServings);
    final totalFiber = recipe.scaledMacro(recipe.fiberGrams, selectedServings);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                'Porsiyon',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 13.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Wrap(
                      spacing: 6,
                      children: presets.map((count) {
                        final selected = selectedServings == count;
                        return InkWell(
                          onTap: () => onSelectServings(count),
                          borderRadius: BorderRadius.circular(9),
                          child: Container(
                            width: 32,
                            height: 30,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? AppColors.primaryEmerald
                                  : context.subtleSurfaceColor,
                              borderRadius: BorderRadius.circular(9),
                              border: Border.all(
                                color: selected
                                    ? AppColors.primaryEmerald
                                    : context.cardBorderColor,
                              ),
                            ),
                            child: Text(
                              '$count',
                              style: TextStyle(
                                color: selected
                                    ? Colors.white
                                    : context.textPrimaryColor,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ),
                ),
              ),
            ],
          ),
          Divider(height: 22, color: context.cardBorderColor),
          Row(
            children: [
              Expanded(child: _MacroCell(label: 'Kalori', value: '$totalCalories kcal')),
              Expanded(child: _MacroCell(label: 'Protein', value: '$totalProtein g')),
              Expanded(child: _MacroCell(label: 'Karb', value: '$totalCarbs g')),
              Expanded(child: _MacroCell(label: 'Yağ', value: '$totalFat g')),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            'Toplam $totalGrams g • Lif $totalFiber g',
            style: TextStyle(
              color: context.textSecondaryColor,
              fontSize: 11.5,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

class _MacroCell extends StatelessWidget {
  final String label;
  final String value;

  const _MacroCell({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: TextStyle(
            color: context.textPrimaryColor,
            fontSize: 13.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(color: context.textSecondaryColor, fontSize: 11),
        ),
      ],
    );
  }
}
