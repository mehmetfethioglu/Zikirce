import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/alternative_recommendation_engine.dart';
import 'product_score_style.dart';

/// Horizontal carousel of healthier category alternatives for the scanned product.
class ProductAlternativesCarousel extends StatelessWidget {
  final RecommendationResult recommendation;
  final ValueChanged<AlternativeProduct> onSelectAlternative;

  const ProductAlternativesCarousel({
    super.key,
    required this.recommendation,
    required this.onSelectAlternative,
  });

  @override
  Widget build(BuildContext context) {
    final alts = recommendation.alternatives;
    if (alts.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          recommendation.isAlreadyOptimal
              ? 'Benzer Temiz Tercihler'
              : 'Sağlıklı Alternatifler',
          style: TextStyle(
            color: context.textPrimaryColor,
            fontWeight: FontWeight.w800,
            fontSize: 15.5,
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 148,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            itemCount: alts.length,
            itemBuilder: (context, index) => _AlternativeProductTile(
              alt: alts[index],
              onTap: () => onSelectAlternative(alts[index]),
            ),
          ),
        ),
      ],
    );
  }
}

class _AlternativeProductTile extends StatelessWidget {
  final AlternativeProduct alt;
  final VoidCallback onTap;

  const _AlternativeProductTile({required this.alt, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scoreColor = ProductScoreStyle.scoreColor(context, alt.score);
    final scoreTint = ProductScoreStyle.scoreTint(context, alt.score);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 210,
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.all(13),
        decoration: BioMinimalUi.cardDecoration(context, radius: 18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _AlternativeHeaderRow(
              brand: alt.brand,
              score: alt.score,
              scoreColor: scoreColor,
              scoreTint: scoreTint,
            ),
            const SizedBox(height: 6),
            Text(
              alt.name,
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 13,
                fontWeight: FontWeight.w700,
                height: 1.2,
              ),
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
            ),
            const SizedBox(height: 5),
            Expanded(
              child: Text(
                alt.reason,
                style: TextStyle(
                  color: context.textSecondaryColor,
                  fontSize: 11,
                  height: 1.25,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (alt.badges.isNotEmpty) _AlternativeBadgesRow(badges: alt.badges),
          ],
        ),
      ),
    );
  }
}

class _AlternativeHeaderRow extends StatelessWidget {
  final String brand;
  final int score;
  final Color scoreColor;
  final Color scoreTint;

  const _AlternativeHeaderRow({
    required this.brand,
    required this.score,
    required this.scoreColor,
    required this.scoreTint,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: Text(
            brand,
            style: TextStyle(
              color: context.accentPrimary,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ),
        const SizedBox(width: 6),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: scoreTint,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '$score',
            style: TextStyle(
              color: scoreColor,
              fontSize: 11,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }
}

class _AlternativeBadgesRow extends StatelessWidget {
  final List<String> badges;

  const _AlternativeBadgesRow({required this.badges});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: badges
          .take(2)
          .map(
            (b) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
              decoration: BoxDecoration(
                color: context.subtleSurfaceColor,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                b,
                style: TextStyle(
                  color: context.textSecondaryColor,
                  fontSize: 9.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}
