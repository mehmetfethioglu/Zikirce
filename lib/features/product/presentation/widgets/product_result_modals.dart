import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../scoring/domain/organic_score_calculator.dart';
import 'product_score_style.dart';

/// Opens the 3-component transparent OrganicScore breakdown bottom sheet.
void showScoreCalculationModal(
  BuildContext context, {
  required OrganicScoreResult scoreResult,
}) {
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (_) => _ScoreCalculationSheet(scoreResult: scoreResult),
  );
}

class _ScoreCalculationSheet extends StatelessWidget {
  final OrganicScoreResult scoreResult;

  const _ScoreCalculationSheet({required this.scoreResult});

  @override
  Widget build(BuildContext context) {
    final scoreColor =
        ProductScoreStyle.scoreColor(context, scoreResult.overallScore);
    final scoreTint =
        ProductScoreStyle.scoreTint(context, scoreResult.overallScore);

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: context.cardBorderColor),
      ),
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: context.textSecondaryColor.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 16),
            _ScoreModalHeader(),
            const SizedBox(height: 14),
            _ScoreSummaryBanner(
              scoreResult: scoreResult,
              scoreColor: scoreColor,
              scoreTint: scoreTint,
            ),
            const SizedBox(height: 16),
            FormulaComponentRow(
              icon: Icons.science_outlined,
              title: 'Katkı Maddesi Hijyeni (%40)',
              score: scoreResult.additiveScore,
              description: 'E-kodları ve sentetik koruyucular değerlendirilir.',
              color: context.accentPrimary,
            ),
            const SizedBox(height: 10),
            FormulaComponentRow(
              icon: Icons.restaurant_outlined,
              title: 'Besin Değerleri Dengesi (%40)',
              score: scoreResult.nutriScore,
              description:
                  'Şeker, doymuş yağ, tuz, lif ve protein dengesi ölçülür.',
              color: context.accentSecondary,
            ),
            const SizedBox(height: 10),
            FormulaComponentRow(
              icon: Icons.factory_outlined,
              title: 'NOVA İşleme Düzeyi (%20)',
              score: scoreResult.novaScore,
              description: scoreResult.novaVerdict,
              color: context.accentWarm,
            ),
            const SizedBox(height: 14),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(11),
              decoration: BoxDecoration(
                color: context.subtleSurfaceColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                'Formül: (Katkı × 0.40) + (Besin × 0.40) + (NOVA × 0.20)',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: context.textSecondaryColor,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ScoreModalHeader extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: context.pastelSageTint,
            shape: BoxShape.circle,
          ),
          child: Icon(
            Icons.analytics_outlined,
            color: context.accentPrimary,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'OrganicScore Hesabı',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '3 bileşenli şeffaf puanlama',
                style: TextStyle(color: context.textSecondaryColor, fontSize: 12),
              ),
            ],
          ),
        ),
        IconButton(
          icon: Icon(Icons.close, color: context.textSecondaryColor),
          onPressed: () => Navigator.pop(context),
        ),
      ],
    );
  }
}

class _ScoreSummaryBanner extends StatelessWidget {
  final OrganicScoreResult scoreResult;
  final Color scoreColor;
  final Color scoreTint;

  const _ScoreSummaryBanner({
    required this.scoreResult,
    required this.scoreColor,
    required this.scoreTint,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: scoreTint,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Row(
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Toplam Puan',
                style: TextStyle(color: context.textSecondaryColor, fontSize: 12),
              ),
              Row(
                crossAxisAlignment: CrossAxisAlignment.baseline,
                textBaseline: TextBaseline.alphabetic,
                children: [
                  Text(
                    scoreResult.overallScore < 0
                        ? '?'
                        : '${scoreResult.overallScore}',
                    style: TextStyle(
                      color: scoreColor,
                      fontSize: 30,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    scoreResult.overallScore < 0 ? ' (Belirsiz)' : ' / 100',
                    style: TextStyle(
                      color: context.textSecondaryColor,
                      fontSize: 13.5,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              scoreResult.ratingCategory,
              style: TextStyle(
                color: scoreColor,
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Progress-bar breakdown row for one OrganicScore formula pillar.
class FormulaComponentRow extends StatelessWidget {
  final IconData icon;
  final String title;
  final double score;
  final String description;
  final Color color;

  const FormulaComponentRow({
    super.key,
    required this.icon,
    required this.title,
    required this.score,
    required this.description,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BioMinimalUi.cardDecoration(context, radius: 14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 17),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Text(
                '${score.round()} / 100',
                style: TextStyle(
                  color: color,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: (score / 100.0).clamp(0.0, 1.0),
              backgroundColor: context.cardBorderColor,
              valueColor: AlwaysStoppedAnimation<Color>(color),
              minHeight: 5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            description,
            style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5),
          ),
        ],
      ),
    );
  }
}
