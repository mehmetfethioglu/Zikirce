import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/taklit_tagsis_service.dart';

/// Standalone, low-density minimalist Brand Card
class TaklitTagsisBrandCard extends StatelessWidget {
  final TaklitTagsisBrandGroup group;
  final VoidCallback onTap;

  const TaklitTagsisBrandCard({
    super.key,
    required this.group,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final accentColor =
        group.hasHealthHazard ? AppColors.dangerRed : AppColors.cautionGold;

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.cardBorderColor, width: 1),
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(14),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Container(width: 4, color: accentColor),
                  Expanded(
                    child: _BrandCardContent(
                      group: group,
                      accentColor: accentColor,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _BrandCardContent extends StatelessWidget {
  final TaklitTagsisBrandGroup group;
  final Color accentColor;

  const _BrandCardContent({
    required this.group,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = context.isDarkMode;
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;

    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 12, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              Expanded(
                child: Text(
                  group.brandName,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                    letterSpacing: -0.2,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: accentColor.withValues(alpha: isDark ? 0.2 : 0.12),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  group.hasHealthHazard ? 'Sağlık' : 'Tağşiş',
                  style: TextStyle(
                    color: accentColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, size: 18, color: textSecondary),
            ],
          ),
          const SizedBox(height: 4),
          Text(
            group.primaryReasonSummary,
            style: TextStyle(
              color: isDark
                  ? textPrimary.withValues(alpha: 0.9)
                  : (group.hasHealthHazard
                      ? const Color(0xFFB91C1C)
                      : const Color(0xFFB45309)),
              fontSize: 12.5,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
          const SizedBox(height: 4),
          Text(
            '${group.primaryCategory} · ${group.productCount} ürün',
            style: TextStyle(
              color: textSecondary,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
          ),
        ],
      ),
    );
  }
}
