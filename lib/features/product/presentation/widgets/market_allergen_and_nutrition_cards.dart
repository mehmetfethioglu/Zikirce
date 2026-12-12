import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import 'market_nutrition_normalizer.dart';

/// Displays TGK allergen warnings as overflow-safe responsive chips.
class AllergenWarningCard extends StatelessWidget {
  final List<String> allergens;

  const AllergenWarningCard({super.key, required this.allergens});

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;
    final Color textPrimary = context.textPrimaryColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.cautionGold.withValues(alpha: isDark ? 0.12 : 0.07),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: AppColors.cautionGold.withValues(alpha: 0.45),
        ),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.warning_amber_rounded,
                    size: 18,
                    color: AppColors.cautionGold,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Alerjen Uyarısı (TGK)',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: allergens
                    .map(
                      (String item) => AllergenChip(
                        label: item,
                        maxWidth: constraints.maxWidth,
                      ),
                    )
                    .toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Single overflow-safe allergen warning chip.
class AllergenChip extends StatelessWidget {
  final String label;
  final double maxWidth;

  const AllergenChip({
    super.key,
    required this.label,
    required this.maxWidth,
  });

  @override
  Widget build(BuildContext context) {
    final bool isDark = context.isDarkMode;
    final Color chipText =
        isDark ? AppColors.darkTextPrimary : const Color(0xFF92400E);

    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: AppColors.cautionGold.withValues(alpha: isDark ? 0.22 : 0.14),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: AppColors.cautionGold.withValues(alpha: 0.55),
          ),
        ),
        child: Text(
          label,
          softWrap: true,
          style: TextStyle(
            color: chipText,
            fontSize: 12,
            fontWeight: FontWeight.w700,
            height: 1.3,
          ),
        ),
      ),
    );
  }
}

/// Responsive, overflow-free 100g / 100ml nutrition facts grid card using `Wrap`.
class NutritionFactsCard extends StatelessWidget {
  final List<ResolvedNutrient> nutrients;

  const NutritionFactsCard({super.key, required this.nutrients});

  @override
  Widget build(BuildContext context) {
    final Color surfaceColor = context.surfaceColor;
    final Color borderColor = context.cardBorderColor;
    final Color textPrimary = context.textPrimaryColor;
    final Color textSecondary = context.textSecondaryColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          const double spacing = 8.0;
          final bool useTwoColumns = constraints.maxWidth >= 260;
          final double tileWidth = useTwoColumns
              ? (constraints.maxWidth - spacing) / 2
              : constraints.maxWidth;

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.analytics_outlined,
                    size: 18,
                    color: AppColors.primaryEmerald,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Besin Değerleri',
                      style: TextStyle(
                        color: textPrimary,
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.primaryEmerald.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '100g / 100ml',
                      style: TextStyle(
                        color: textSecondary,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: nutrients
                    .map(
                      (ResolvedNutrient item) => NutrientMetricTile(
                        nutrient: item,
                        width: tileWidth,
                      ),
                    )
                    .toList(),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// Atomic responsive tile for a single 100g/100ml nutrient metric.
class NutrientMetricTile extends StatelessWidget {
  final ResolvedNutrient nutrient;
  final double width;

  const NutrientMetricTile({
    super.key,
    required this.nutrient,
    required this.width,
  });

  @override
  Widget build(BuildContext context) {
    final Color subtleBg = context.subtleSurfaceColor;
    final Color borderColor = context.cardBorderColor;
    final Color textPrimary = context.textPrimaryColor;
    final Color textSecondary = context.textSecondaryColor;

    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
        decoration: BoxDecoration(
          color: subtleBg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: borderColor.withValues(alpha: 0.7),
          ),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                color: nutrient.accentColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(7),
              ),
              child: Icon(
                nutrient.icon,
                size: 14,
                color: nutrient.accentColor,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                nutrient.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: textSecondary,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
            const SizedBox(width: 4),
            Text(
              '${nutrient.formattedValue} ${nutrient.unit}',
              style: TextStyle(
                color: textPrimary,
                fontSize: 12.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
