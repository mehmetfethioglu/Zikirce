import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../family_profiles/domain/family_profile_engine.dart';
import '../domain/organic_score_calculator.dart';
import 'personal_sensitivity_modal.dart';
import 'widgets/score_factor_tiles.dart';

class TransparentScoreCard extends StatefulWidget {
  final OrganicScoreResult scoreResult;
  final PersonalMatchResult? personalMatch;
  final FamilyProfile? activeProfile;
  final VoidCallback? onSensitivityChanged;

  const TransparentScoreCard({
    super.key,
    required this.scoreResult,
    this.personalMatch,
    this.activeProfile,
    this.onSensitivityChanged,
  });

  @override
  State<TransparentScoreCard> createState() => _TransparentScoreCardState();
}

class _TransparentScoreCardState extends State<TransparentScoreCard> {
  bool _isExpanded = false;

  @override
  Widget build(BuildContext context) {
    final match = widget.personalMatch;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BioMinimalUi.cardDecoration(context, radius: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (match != null)
            _PersonalMatchBanner(
              match: match,
              activeProfile: widget.activeProfile,
              onSensitivityChanged: widget.onSensitivityChanged,
            ),
          InkWell(
            onTap: () => setState(() => _isExpanded = !_isExpanded),
            borderRadius: match == null
                ? BorderRadius.circular(20)
                : const BorderRadius.vertical(bottom: Radius.circular(20)),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 13, 12, 13),
              child: Row(
                children: [
                  Icon(Icons.receipt_long_rounded, color: context.accentPrimary, size: 19),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Açık Puan Karnesi',
                          style: TextStyle(color: context.textPrimaryColor, fontSize: 14.5, fontWeight: FontWeight.w700),
                        ),
                        Text(
                          'Puan kesintileri ve kazanımları',
                          style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5),
                        ),
                      ],
                    ),
                  ),
                  Icon(
                    _isExpanded ? Icons.keyboard_arrow_up_rounded : Icons.keyboard_arrow_down_rounded,
                    color: context.textSecondaryColor,
                  ),
                ],
              ),
            ),
          ),
          if (_isExpanded)
            _LedgerFactorsBody(scoreResult: widget.scoreResult, match: match),
        ],
      ),
    );
  }
}

class _PersonalMatchBanner extends StatelessWidget {
  final PersonalMatchResult match;
  final FamilyProfile? activeProfile;
  final VoidCallback? onSensitivityChanged;

  const _PersonalMatchBanner({
    required this.match,
    required this.activeProfile,
    required this.onSensitivityChanged,
  });

  Color _matchColor(BuildContext context, int pct) {
    if (pct >= 80) return context.accentPrimary;
    if (pct >= 60) return context.accentSecondary;
    if (pct >= 40) return context.accentWarm;
    return context.accentDanger;
  }

  Color _matchTint(BuildContext context, int pct) {
    if (pct >= 60) return context.pastelSageTint;
    if (pct >= 40) return context.pastelPeachTint;
    return context.pastelBlushTint;
  }

  @override
  Widget build(BuildContext context) {
    final surfaceColor = context.surfaceColor;
    final color = _matchColor(context, match.matchPercentage);
    final tint = _matchTint(context, match.matchPercentage);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tint,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(19)),
        border: Border(bottom: BorderSide(color: color.withValues(alpha: 0.18))),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: surfaceColor,
              border: Border.all(color: color.withValues(alpha: 0.45), width: 1.5),
            ),
            child: Center(
              child: Text('%${match.matchPercentage}', style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 12.5)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(match.statusLabel, style: TextStyle(color: color, fontWeight: FontWeight.w800, fontSize: 13.5)),
                const SizedBox(height: 2),
                Text('${match.profileName} hedeflerine göre', style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5)),
              ],
            ),
          ),
          if (activeProfile != null)
            InkWell(
              onTap: () => PersonalSensitivityModal.show(context, profile: activeProfile!, onSaved: onSensitivityChanged),
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                  color: surfaceColor,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: context.borderColor),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.tune_rounded, size: 14, color: context.accentSecondary),
                    const SizedBox(width: 4),
                    Text('Ayarla', style: TextStyle(color: context.textPrimaryColor, fontSize: 11, fontWeight: FontWeight.w700)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _LedgerFactorsBody extends StatelessWidget {
  final OrganicScoreResult scoreResult;
  final PersonalMatchResult? match;

  const _LedgerFactorsBody({required this.scoreResult, required this.match});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 14),
      child: Column(
        children: [
          if (scoreResult.factors.isEmpty)
            Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Bu ürün için ayrıntılı bileşen dökümü henüz kaydedilmedi.',
                style: TextStyle(color: context.textSecondaryColor, fontSize: 12),
                textAlign: TextAlign.center,
              ),
            )
          else
            ...scoreResult.factors.map((f) => StandardScoreFactorTile(factor: f)),
          if (match != null && match!.personalFactors.isNotEmpty) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 6),
              alignment: Alignment.centerLeft,
              child: Text(
                'Kişisel Hassasiyet Etkileri',
                style: TextStyle(color: context.accentLavender, fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
            ...match!.personalFactors.map((f) => PersonalScoreFactorTile(factor: f)),
          ],
        ],
      ),
    );
  }
}
