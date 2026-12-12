import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';

/// Displays the full, uninterrupted Turkish Food Codex (TGK) ingredients text without truncation.
class TgkIngredientsCard extends StatelessWidget {
  final String ingredientsText;

  const TgkIngredientsCard({super.key, required this.ingredientsText});

  @override
  Widget build(BuildContext context) {
    final Color surfaceColor = context.surfaceColor;
    final Color subtleBg = context.subtleSurfaceColor;
    final Color borderColor = context.cardBorderColor;
    final Color textPrimary = context.textPrimaryColor;
    final Color textSecondary = context.textSecondaryColor;

    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.description_outlined,
                size: 18,
                color: AppColors.primaryEmerald,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Tam İçindekiler Beyanı (TGK)',
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: subtleBg,
              borderRadius: BorderRadius.circular(12),
            ),
            child: SelectableText(
              ingredientsText,
              style: TextStyle(
                color: textSecondary,
                fontSize: 12.5,
                height: 1.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
