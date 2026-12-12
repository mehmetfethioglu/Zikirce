import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../scoring/domain/organic_score_calculator.dart';
import 'product_score_style.dart';

/// Displays brand, product title, and tappable OrganicScore hero badge card.
class ProductHeaderAndScoreSection extends StatelessWidget {
  final String brand;
  final String productName;
  final OrganicScoreResult? scoreResult;
  final VoidCallback onTapScore;

  const ProductHeaderAndScoreSection({
    super.key,
    required this.brand,
    required this.productName,
    required this.scoreResult,
    required this.onTapScore,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          brand,
          style: TextStyle(
            color: textSecondary,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          productName,
          style: TextStyle(
            color: textPrimary,
            fontSize: 22,
            fontWeight: FontWeight.w800,
            letterSpacing: -0.4,
            height: 1.2,
          ),
        ),
        const SizedBox(height: 16),
        if (scoreResult != null)
          _HeroScoreCard(scoreResult: scoreResult!, onTap: onTapScore),
      ],
    );
  }
}

class _HeroScoreCard extends StatelessWidget {
  final OrganicScoreResult scoreResult;
  final VoidCallback onTap;

  const _HeroScoreCard({required this.scoreResult, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final scoreColor =
        ProductScoreStyle.scoreColor(context, scoreResult.overallScore);
    final scoreTint =
        ProductScoreStyle.scoreTint(context, scoreResult.overallScore);

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BioMinimalUi.cardDecoration(
          context,
          fillColor: scoreTint,
          accentBorder: scoreColor.withValues(alpha: 0.25),
          radius: 24,
        ),
        child: Row(
          children: [
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 76,
                  height: 76,
                  child: CircularProgressIndicator(
                    value: scoreResult.overallScore < 0
                        ? 0.0
                        : scoreResult.overallScore / 100.0,
                    strokeWidth: 7,
                    strokeCap: StrokeCap.round,
                    backgroundColor: context.surfaceColor,
                    valueColor: AlwaysStoppedAnimation<Color>(scoreColor),
                  ),
                ),
                Text(
                  scoreResult.overallScore < 0
                      ? '?'
                      : '${scoreResult.overallScore}',
                  style: TextStyle(
                    color: scoreColor,
                    fontSize: 24,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    scoreResult.ratingCategory,
                    style: TextStyle(
                      color: scoreColor,
                      fontSize: 20,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    scoreResult.novaVerdict,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Skor detayları ›',
                    style: TextStyle(
                      color: scoreColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Prompt card shown when product ingredient data is incomplete, offering quick OCR or contribution.
class ProductEnrichmentCard extends StatelessWidget {
  final VoidCallback onQuickSnap;
  final VoidCallback onOpenContribution;

  const ProductEnrichmentCard({
    super.key,
    required this.onQuickSnap,
    required this.onOpenContribution,
  });

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BioMinimalUi.cardDecoration(
        context,
        fillColor: context.pastelPeachTint,
        accentBorder: context.accentWarm.withValues(alpha: 0.35),
        radius: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: context.accentWarm,
                size: 20,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'İçerik Bilgisi Eksik',
                  style: TextStyle(
                    color: context.accentWarm,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            'Etiketin arkasını çekerek skoru anında hesaplayın ve 24 saat reklamsız kullanım kazanın.',
            style: TextStyle(color: textPrimary, fontSize: 12.5, height: 1.35),
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: onQuickSnap,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.accentWarm,
                foregroundColor: context.onAccentPrimary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              icon: const Icon(Icons.camera_alt_rounded, size: 18),
              label: const Text(
                'İçindekiler Etiketini Tara (+24s Reklamsız)',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Center(
            child: TextButton.icon(
              onPressed: onOpenContribution,
              icon: Icon(Icons.edit_note_rounded, size: 16, color: textSecondary),
              label: Text(
                'Katkı Formunu Aç',
                style: TextStyle(color: textSecondary, fontSize: 12),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
