import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../ocr/domain/ingredient_parser.dart';
import 'product_score_style.dart';

/// Displays detected E-numbers/additives or a clean confirmation banner.
class ProductAdditivesCard extends StatelessWidget {
  final IngredientParseResult? ocrResult;

  const ProductAdditivesCard({super.key, required this.ocrResult});

  @override
  Widget build(BuildContext context) {
    final additives = ocrResult?.additives ?? const <DetectedAdditive>[];
    final textPrimary = context.textPrimaryColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BioMinimalUi.cardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Katkı Maddeleri',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              if (additives.isNotEmpty)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                  decoration: BoxDecoration(
                    color: context.pastelPeachTint,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(
                    '${additives.length} madde',
                    style: TextStyle(
                      color: context.accentWarm,
                      fontWeight: FontWeight.w700,
                      fontSize: 11,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          if (additives.isEmpty)
            const _CleanAdditivesBanner()
          else
            ...List.generate(
              additives.length,
              (index) => _AdditiveRow(
                additive: additives[index],
                showDivider: index > 0,
              ),
            ),
        ],
      ),
    );
  }
}

class _CleanAdditivesBanner extends StatelessWidget {
  const _CleanAdditivesBanner();

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
      decoration: BoxDecoration(
        color: context.pastelSageTint,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(
            Icons.check_circle_outline_rounded,
            color: context.accentPrimary,
            size: 18,
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              'Riskli katkı maddesi tespit edilmedi',
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _AdditiveRow extends StatelessWidget {
  final DetectedAdditive additive;
  final bool showDivider;

  const _AdditiveRow({required this.additive, required this.showDivider});

  @override
  Widget build(BuildContext context) {
    final riskColor = ProductScoreStyle.riskColor(context, additive.riskLevel);
    final riskTint = ProductScoreStyle.riskTint(context, additive.riskLevel);
    final riskLabel = ProductScoreStyle.riskLabel(additive.riskLevel);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (showDivider) const Divider(height: 20),
        Row(
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: riskTint,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                additive.code,
                style: TextStyle(
                  color: riskColor,
                  fontWeight: FontWeight.w800,
                  fontSize: 11.5,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                additive.name,
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 13,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: riskTint,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                riskLabel,
                style: TextStyle(
                  color: riskColor,
                  fontWeight: FontWeight.w700,
                  fontSize: 10.5,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 5),
        Text(
          additive.healthHazards.isNotEmpty
              ? additive.healthHazards
              : 'Kategori: ${additive.category}',
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: context.textSecondaryColor,
            fontSize: 12,
            height: 1.35,
          ),
        ),
      ],
    );
  }
}

/// Tappable AI summary preview card opening the full biochemistry report modal.
class ProductAiSummaryCard extends StatelessWidget {
  final String aiSummary;
  final bool isLowScoreOrFlagged;
  final VoidCallback onTap;

  const ProductAiSummaryCard({
    super.key,
    required this.aiSummary,
    required this.isLowScoreOrFlagged,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final aiHeaderColor =
        isLowScoreOrFlagged ? context.accentDanger : context.accentSecondary;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        margin: const EdgeInsets.only(bottom: 16),
        padding: const EdgeInsets.all(16),
        decoration: BioMinimalUi.cardDecoration(
          context,
          fillColor: isLowScoreOrFlagged
              ? context.pastelBlushTint
              : context.surfaceColor,
          accentBorder: isLowScoreOrFlagged
              ? context.accentDanger.withValues(alpha: 0.38)
              : null,
          radius: 20,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  isLowScoreOrFlagged
                      ? Icons.warning_amber_rounded
                      : Icons.auto_awesome_rounded,
                  color: aiHeaderColor,
                  size: 18,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Özet Değerlendirme',
                    style: TextStyle(
                      color: aiHeaderColor,
                      fontWeight: FontWeight.w800,
                      fontSize: 14,
                    ),
                  ),
                ),
                Icon(Icons.open_in_full_rounded, size: 15, color: aiHeaderColor),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              aiSummary,
              maxLines: 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: context.textPrimaryColor,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerRight,
              child: Text(
                'Devamını oku ›',
                style: TextStyle(
                  color: aiHeaderColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
