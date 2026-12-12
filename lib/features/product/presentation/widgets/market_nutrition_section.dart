import 'package:flutter/material.dart';

import 'market_allergen_and_nutrition_cards.dart';
import 'market_identity_card.dart';
import 'market_nutrition_normalizer.dart';
import 'market_tgk_ingredients_card.dart';

/// Atomic, responsive TGK & Turkish Market product metadata section (SRP, 120 FPS const-first).
/// Renders only the subsections that carry verified non-empty data.
class MarketNutritionSection extends StatelessWidget {
  final Map<String, double> nutriments;
  final String ingredientsText;
  final List<String> marketChains;
  final List<String> allergens;
  final String? netQuantity;
  final String? legalProducer;
  final double? referencePriceTry;

  const MarketNutritionSection({
    super.key,
    required this.nutriments,
    this.ingredientsText = '',
    this.marketChains = const [],
    this.allergens = const [],
    this.netQuantity,
    this.legalProducer,
    this.referencePriceTry,
  });

  @override
  Widget build(BuildContext context) {
    final List<String> cleanChains =
        MarketNutritionNormalizer.normalizeChains(marketChains);
    final String? cleanNetQty =
        (netQuantity != null && netQuantity!.trim().isNotEmpty)
            ? netQuantity!.trim()
            : null;
    final String? cleanProducer =
        (legalProducer != null && legalProducer!.trim().isNotEmpty)
            ? legalProducer!.trim()
            : null;
    final double? cleanPrice = (referencePriceTry != null &&
            referencePriceTry!.isFinite &&
            referencePriceTry! > 0)
        ? referencePriceTry
        : null;
    final List<String> cleanAllergens =
        MarketNutritionNormalizer.normalizeAllergens(allergens);
    final String cleanIngredients = ingredientsText.trim();
    final List<ResolvedNutrient> resolvedNutrients =
        MarketNutritionNormalizer.resolveNutrients(nutriments);

    final bool hasMarketIdentity = cleanChains.isNotEmpty ||
        cleanNetQty != null ||
        cleanProducer != null ||
        cleanPrice != null;
    final bool hasAllergens = cleanAllergens.isNotEmpty;
    final bool hasIngredients = cleanIngredients.isNotEmpty;
    final bool hasNutrition = resolvedNutrients.isNotEmpty;

    if (!hasMarketIdentity &&
        !hasAllergens &&
        !hasIngredients &&
        !hasNutrition) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hasMarketIdentity)
          MarketIdentityCard(
            marketChains: cleanChains,
            netQuantity: cleanNetQty,
            legalProducer: cleanProducer,
            referencePriceTry: cleanPrice,
          ),
        if (hasAllergens)
          AllergenWarningCard(allergens: cleanAllergens),
        if (hasIngredients)
          TgkIngredientsCard(ingredientsText: cleanIngredients),
        if (hasNutrition)
          NutritionFactsCard(nutrients: resolvedNutrients),
      ],
    );
  }
}
