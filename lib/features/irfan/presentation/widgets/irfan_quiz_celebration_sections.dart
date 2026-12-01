import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme_colors.dart';
import 'irfan_seljuk_star_painter.dart';

class CelebrationHeroHeader extends StatelessWidget {
  final String sessionTitle;
  final bool isTr;

  const CelebrationHeroHeader({
    super.key,
    required this.sessionTitle,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        TweenAnimationBuilder<double>(
          tween: Tween<double>(begin: 0.72, end: 1.0),
          duration: const Duration(milliseconds: 420),
          curve: Curves.easeOutBack,
          builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
          child: Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: IrfanSeljukStarBadge(
              size: 62,
              color: colors.accent,
              accentColor: const Color(0xFFD4A574),
            ),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          isTr ? 'İrfan Halkası Tamamlandı!' : 'Wisdom Circle Complete!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 22,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          sessionTitle,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: colors.secondaryTextAlt,
          ),
        ),
      ],
    );
  }
}

class CelebrationActionButtons extends StatelessWidget {
  final bool isTr;
  final VoidCallback onShare;
  final VoidCallback onReturnToHub;

  const CelebrationActionButtons({
    super.key,
    required this.isTr,
    required this.onShare,
    required this.onReturnToHub,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Column(
      children: [
        SizedBox(
          width: double.infinity,
          child: ElevatedButton.icon(
            onPressed: onShare,
            icon: const Icon(Icons.share_rounded, color: Colors.white, size: 19),
            label: Text(
              isTr
                  ? 'Hikmet Kartını Paylaş (Story / Kare)'
                  : 'Share Wisdom Card (Story / Square)',
              style: const TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
            style: ElevatedButton.styleFrom(
              backgroundColor: colors.accent,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton(
            onPressed: onReturnToHub,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(vertical: 13),
              side: BorderSide(color: colors.borderStroke),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: Text(
              isTr ? 'İrfan Meydanı\'na Dön' : 'Return to Wisdom Plaza',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class RewardSummaryChip extends StatelessWidget {
  final String emoji;
  final String label;

  const RewardSummaryChip({
    super.key,
    required this.emoji,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 14)),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}
