import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';
import 'kitchen_prompt_action_widgets.dart';

/// Card presenting a single [KitchenDailyPrompt] with tags and quick actions.
class KitchenPromptCard extends StatelessWidget {
  final KitchenDailyPrompt prompt;
  final ValueChanged<KitchenDailyPrompt>? onAddMissingToShopping;
  final ValueChanged<KitchenDailyPrompt>? onBoughtMissingToPantry;
  final ValueChanged<KitchenDailyPrompt>? onSnoozeMissing;
  final ValueChanged<KitchenDailyPrompt>? onConfirmCooked;
  final ValueChanged<KitchenDailyPrompt>? onPostponePlanned;
  final ValueChanged<KitchenDailyPrompt>? onSkipPlanned;
  final ValueChanged<KitchenDailyPrompt>? onOpenUnplanned;
  final ValueChanged<KitchenDailyPrompt>? onSkipUnplanned;

  const KitchenPromptCard({
    super.key,
    required this.prompt,
    required this.onAddMissingToShopping,
    required this.onBoughtMissingToPantry,
    required this.onSnoozeMissing,
    required this.onConfirmCooked,
    required this.onPostponePlanned,
    required this.onSkipPlanned,
    required this.onOpenUnplanned,
    required this.onSkipUnplanned,
  });

  Color get _accentColor {
    switch (prompt.type) {
      case KitchenPromptType.todayMissingIngredients:
        return AppColors.cautionGold;
      case KitchenPromptType.plannedMealCookCheck:
        return AppColors.primaryEmerald;
      case KitchenPromptType.unplannedSlotPantryCheck:
        return AppColors.primaryMint;
    }
  }

  String get _badgeText {
    switch (prompt.type) {
      case KitchenPromptType.todayMissingIngredients:
        return prompt.isTomorrowPreview
            ? 'Yarın İçin Eksik'
            : 'Bugün İçin Eksik';
      case KitchenPromptType.plannedMealCookCheck:
        return 'Pişirme Yoklaması';
      case KitchenPromptType.unplannedSlotPantryCheck:
        return 'Boş Öğün Kontrolü';
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _accentColor;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PromptCardHeader(
            accent: accent,
            badgeText: _badgeText,
            slotLabel: '${prompt.mealSlot.emoji} ${prompt.mealSlot.label}',
          ),
          const SizedBox(height: 6),
          Text(
            prompt.title,
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            prompt.subtitle,
            style: TextStyle(
              color: context.textSecondaryColor,
              fontSize: 11.5,
            ),
          ),
          if (prompt.missingTags.isNotEmpty ||
              prompt.lowStockTags.isNotEmpty) ...[
            const SizedBox(height: 8),
            PromptMissingTagsWrap(
              missingTags: prompt.missingTags,
              lowStockTags: prompt.lowStockTags,
            ),
          ],
          const SizedBox(height: 10),
          PromptActionsSection(
            prompt: prompt,
            onAddMissingToShopping: onAddMissingToShopping,
            onBoughtMissingToPantry: onBoughtMissingToPantry,
            onSnoozeMissing: onSnoozeMissing,
            onConfirmCooked: onConfirmCooked,
            onPostponePlanned: onPostponePlanned,
            onSkipPlanned: onSkipPlanned,
            onOpenUnplanned: onOpenUnplanned,
            onSkipUnplanned: onSkipUnplanned,
          ),
        ],
      ),
    );
  }
}

class _PromptCardHeader extends StatelessWidget {
  final Color accent;
  final String badgeText;
  final String slotLabel;

  const _PromptCardHeader({
    required this.accent,
    required this.badgeText,
    required this.slotLabel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
          decoration: BoxDecoration(
            color: accent.withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(7),
          ),
          child: Text(
            badgeText,
            style: TextStyle(
              color: accent,
              fontSize: 10,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Text(
            slotLabel,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.textSecondaryColor,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
