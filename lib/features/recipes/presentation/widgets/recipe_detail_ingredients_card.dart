import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_catalog.dart';
import '../../domain/recipe_models.dart';

/// Displays portion-scaled ingredients with pantry availability and expiry badges.
class RecipeDetailIngredientsCard extends StatelessWidget {
  final List<RecipeIngredient> ingredients;
  final int targetServings;
  final int baseServings;
  final Set<String> availableTags;
  final List<String> missingRequiredTags;
  final Set<String> expiringTags;

  const RecipeDetailIngredientsCard({
    super.key,
    required this.ingredients,
    required this.targetServings,
    required this.baseServings,
    required this.availableTags,
    required this.missingRequiredTags,
    required this.expiringTags,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Column(
        children: [
          for (int i = 0; i < ingredients.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 40,
                endIndent: 14,
                color: context.cardBorderColor,
              ),
            _IngredientLineRow(
              ingredient: ingredients[i],
              label: ingredients[i].scaledLabel(targetServings, baseServings),
              isMissing: !ingredients[i].isOptional &&
                  missingRequiredTags.contains(ingredients[i].tag),
              isAvailable: availableTags.contains(ingredients[i].tag) ||
                  (ingredients[i].isPantryStaple &&
                      !(!ingredients[i].isOptional &&
                          missingRequiredTags.contains(ingredients[i].tag))),
              isExpiring: expiringTags.contains(ingredients[i].tag),
            ),
          ],
        ],
      ),
    );
  }
}

class _IngredientLineRow extends StatelessWidget {
  final RecipeIngredient ingredient;
  final String label;
  final bool isMissing;
  final bool isAvailable;
  final bool isExpiring;

  const _IngredientLineRow({
    required this.ingredient,
    required this.label,
    required this.isMissing,
    required this.isAvailable,
    required this.isExpiring,
  });

  @override
  Widget build(BuildContext context) {
    final Color iconColor = isMissing
        ? AppColors.cautionGold
        : isAvailable
            ? AppColors.primaryEmerald
            : context.textSecondaryColor;

    String? badgeLabel;
    Color badgeColor = iconColor;
    if (isMissing) {
      badgeLabel = 'Eksik';
      badgeColor = AppColors.cautionGold;
    } else if (isExpiring) {
      badgeLabel = 'Tazeyken Kullan';
      badgeColor = AppColors.cautionGold;
    } else if (ingredient.isOptional && !isAvailable) {
      badgeLabel = 'İsteğe Bağlı';
      badgeColor = context.textSecondaryColor;
    }

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      child: Row(
        children: [
          Icon(
            isMissing
                ? Icons.shopping_basket_outlined
                : isAvailable
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
            size: 17,
            color: iconColor,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 13.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (badgeLabel != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                badgeLabel,
                style: TextStyle(
                  color: badgeColor,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Tag-based ingredient list fallback for recipes without structured ingredient lines.
class RecipeDetailTagFallbackCard extends StatelessWidget {
  final EvaluatedRecipeMatch match;

  const RecipeDetailTagFallbackCard({super.key, required this.match});

  @override
  Widget build(BuildContext context) {
    final entries = <({String label, bool available})>[
      for (final t in match.matchedRequiredTags)
        (label: QuickIngredientCatalog.displayNameForTag(t), available: true),
      for (final t in match.missingRequiredTags)
        (label: QuickIngredientCatalog.displayNameForTag(t), available: false),
      for (final t in match.matchedOptionalTags)
        (label: QuickIngredientCatalog.displayNameForTag(t), available: true),
    ];

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Column(
        children: [
          for (int i = 0; i < entries.length; i++) ...[
            if (i > 0)
              Divider(
                height: 1,
                indent: 40,
                endIndent: 14,
                color: context.cardBorderColor,
              ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
              child: Row(
                children: [
                  Icon(
                    entries[i].available
                        ? Icons.check_circle_rounded
                        : Icons.shopping_basket_outlined,
                    size: 17,
                    color: entries[i].available
                        ? AppColors.primaryEmerald
                        : AppColors.cautionGold,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      entries[i].label,
                      style: TextStyle(
                        color: context.textPrimaryColor,
                        fontSize: 13.5,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  if (!entries[i].available)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: AppColors.cautionGold.withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Text(
                        'Eksik',
                        style: TextStyle(
                          color: AppColors.cautionGold,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
