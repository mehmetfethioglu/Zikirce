import 'package:flutter/material.dart';

import '../../data/tilavet_secdesi_data.dart';
import 'tilavet_secdesi_verse_info_header_meal.dart';

/// Tilâvet secdesinin manevî hikmetini ve hadîs-i şerîfi sunan bölüm.
class TilavetSecdeHikmetSection extends StatelessWidget {
  final TilavetSecdeInfoPalette palette;

  const TilavetSecdeHikmetSection({super.key, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TilavetSecdeSectionTitleRow(
            icon: Icons.lightbulb_outline_rounded,
            title: 'Tilâvet Secdesinin Hikmeti',
            accentColor: palette.amberGold,
            textColor: palette.primaryText,
          ),
          const SizedBox(height: 8),
          Text(
            TilavetSecdesiData.hikmetIntro,
            style: TextStyle(
              fontSize: 13.5,
              height: 1.48,
              color: palette.secondaryText,
            ),
          ),
          const SizedBox(height: 12),
          for (final point in TilavetSecdesiData.hikmetPoints) ...[
            _HikmetPointTile(point: point, palette: palette),
            const SizedBox(height: 8),
          ],
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: palette.amberSoftBg,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: palette.amberGold.withValues(alpha: 0.32),
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Hadîs-i Şerîf',
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 12.2,
                    fontWeight: FontWeight.w800,
                    color: palette.amberGold,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  TilavetSecdesiData.hadithText,
                  style: TextStyle(
                    fontSize: 12.8,
                    fontStyle: FontStyle.italic,
                    height: 1.45,
                    color: palette.primaryText,
                  ),
                ),
                const SizedBox(height: 6),
                Align(
                  alignment: Alignment.centerRight,
                  child: Text(
                    TilavetSecdesiData.hadithSource,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: palette.amberGold,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HikmetPointTile extends StatelessWidget {
  final TilavetHikmetPoint point;
  final TilavetSecdeInfoPalette palette;

  const _HikmetPointTile({required this.point, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.innerSurfaceBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: palette.borderColor),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: palette.emeraldSoftBg,
            ),
            child: Center(
              child: Text(point.icon, style: const TextStyle(fontSize: 16)),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  point.title,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.primaryText,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  point.description,
                  style: TextStyle(
                    fontSize: 12.6,
                    height: 1.42,
                    color: palette.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tilâvet secdesinin mezheplere göre fıkhî hükmünü gösteren bölüm.
class TilavetSecdeHukumSection extends StatelessWidget {
  final TilavetSecdeInfoPalette palette;

  const TilavetSecdeHukumSection({super.key, required this.palette});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.cardBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: palette.borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          TilavetSecdeSectionTitleRow(
            icon: Icons.balance_rounded,
            title: 'Tilâvet Secdesinin Hükmü',
            accentColor: palette.emerald,
            textColor: palette.primaryText,
          ),
          const SizedBox(height: 10),
          for (int i = 0; i < TilavetSecdesiData.hukumRules.length; i++) ...[
            _HukumRuleCard(
              rule: TilavetSecdesiData.hukumRules[i],
              palette: palette,
            ),
            if (i < TilavetSecdesiData.hukumRules.length - 1)
              const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }
}

class _HukumRuleCard extends StatelessWidget {
  final TilavetHukumRule rule;
  final TilavetSecdeInfoPalette palette;

  const _HukumRuleCard({required this.rule, required this.palette});

  @override
  Widget build(BuildContext context) {
    final badgeColor = rule.isPrimary ? palette.amberGold : palette.emerald;
    final badgeBg =
        rule.isPrimary ? palette.amberSoftBg : palette.emeraldSoftBg;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.innerSurfaceBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: rule.isPrimary
              ? palette.amberGold.withValues(alpha: 0.4)
              : palette.borderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  rule.mezhep,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: palette.primaryText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeBg,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  rule.hukumBadge,
                  style: TextStyle(
                    fontFamily: 'Outfit',
                    fontSize: 11.2,
                    fontWeight: FontWeight.w800,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 5),
          Text(
            rule.description,
            style: TextStyle(
              fontSize: 12.6,
              height: 1.42,
              color: palette.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}
