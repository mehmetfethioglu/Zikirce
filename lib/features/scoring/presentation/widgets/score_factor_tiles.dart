import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/organic_score_calculator.dart';

/// Itemized score breakdown tile for general scientific OrganicScore factors.
class StandardScoreFactorTile extends StatelessWidget {
  final ScoreFactor factor;

  const StandardScoreFactorTile({super.key, required this.factor});

  @override
  Widget build(BuildContext context) {
    final bool isBonus = factor.isPositive && factor.impact > 0;
    final bool isZeroNeutral = factor.impact == 0;
    final Color badgeColor = isBonus
        ? context.accentPrimary
        : (isZeroNeutral ? context.accentSecondary : context.accentDanger);
    final Color tileBg =
        (isBonus || isZeroNeutral) ? context.pastelSageTint : context.pastelBlushTint;
    final String impactText =
        isBonus ? '+${factor.impact}' : (isZeroNeutral ? 'Temiz' : '${factor.impact}');

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: tileBg, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(8)),
            child: Text(impactText, style: TextStyle(color: badgeColor, fontWeight: FontWeight.w800, fontSize: 11.5)),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Wrap(
                  spacing: 6,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      factor.title,
                      style: TextStyle(color: context.textPrimaryColor, fontSize: 13, fontWeight: FontWeight.w700),
                    ),
                    if (factor.standardRef != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                        decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(6)),
                        child: Text(
                          factor.standardRef!,
                          style: TextStyle(color: context.textSecondaryColor, fontSize: 9.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 2),
                Text(factor.description, style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Itemized tile displaying a personal family-sensitivity score adjustment.
class PersonalScoreFactorTile extends StatelessWidget {
  final ScoreFactor factor;

  const PersonalScoreFactorTile({super.key, required this.factor});

  @override
  Widget build(BuildContext context) {
    final bool isBonus = factor.isPositive && factor.impact >= 0;
    final Color badgeColor = isBonus ? context.accentPrimary : context.accentWarm;

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(color: context.pastelLavenderTint, borderRadius: BorderRadius.circular(14)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
            decoration: BoxDecoration(color: context.surfaceColor, borderRadius: BorderRadius.circular(8)),
            child: Text(
              factor.impact > 0 ? '+${factor.impact}%' : '${factor.impact}%',
              style: TextStyle(color: badgeColor, fontWeight: FontWeight.w800, fontSize: 11.5),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(factor.title, style: TextStyle(color: context.textPrimaryColor, fontSize: 13, fontWeight: FontWeight.w700)),
                const SizedBox(height: 2),
                Text(factor.description, style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
