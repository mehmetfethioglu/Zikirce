import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_models.dart';
import '../../domain/recipe_models.dart';

/// Displays missing and low-stock ingredient tags for a daily kitchen prompt.
class PromptMissingTagsWrap extends StatelessWidget {
  final List<String> missingTags;
  final List<String> lowStockTags;

  const PromptMissingTagsWrap({
    super.key,
    required this.missingTags,
    required this.lowStockTags,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: 5,
      children: [
        ...missingTags.map(
          (tag) => _SmallTagPill(
            label: 'Eksik: ${QuickIngredientCatalog.displayNameForTag(tag)}',
            color: AppColors.dangerRed,
          ),
        ),
        ...lowStockTags.map(
          (tag) => _SmallTagPill(
            label: 'Az: ${QuickIngredientCatalog.displayNameForTag(tag)}',
            color: AppColors.cautionGold,
          ),
        ),
      ],
    );
  }
}

class _SmallTagPill extends StatelessWidget {
  final String label;
  final Color color;

  const _SmallTagPill({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(7),
        border: Border.all(color: color.withValues(alpha: 0.35)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 10,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

/// Renders contextual action buttons for a [KitchenDailyPrompt] card.
class PromptActionsSection extends StatelessWidget {
  final KitchenDailyPrompt prompt;
  final ValueChanged<KitchenDailyPrompt>? onAddMissingToShopping;
  final ValueChanged<KitchenDailyPrompt>? onBoughtMissingToPantry;
  final ValueChanged<KitchenDailyPrompt>? onSnoozeMissing;
  final ValueChanged<KitchenDailyPrompt>? onConfirmCooked;
  final ValueChanged<KitchenDailyPrompt>? onPostponePlanned;
  final ValueChanged<KitchenDailyPrompt>? onSkipPlanned;
  final ValueChanged<KitchenDailyPrompt>? onOpenUnplanned;
  final ValueChanged<KitchenDailyPrompt>? onSkipUnplanned;

  const PromptActionsSection({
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

  VoidCallback? _bind(ValueChanged<KitchenDailyPrompt>? cb) =>
      cb != null ? () => cb(prompt) : null;

  @override
  Widget build(BuildContext context) {
    final children = switch (prompt.type) {
      KitchenPromptType.todayMissingIngredients => [
          _CompactActionBtn(
            label: 'Alışverişe Ekle',
            icon: Icons.add_shopping_cart_rounded,
            color: AppColors.cautionGold,
            onPressed: _bind(onAddMissingToShopping),
          ),
          _CompactActionBtn(
            label: 'Aldım, Kilere Ekle',
            icon: Icons.kitchen_rounded,
            color: AppColors.primaryEmerald,
            outlined: true,
            onPressed: _bind(onBoughtMissingToPantry),
          ),
          _CompactTextBtn(
            label: 'Sonraya Bırak',
            onPressed: _bind(onSnoozeMissing),
          ),
        ],
      KitchenPromptType.plannedMealCookCheck => [
          _CompactActionBtn(
            label: 'Pişirdim',
            icon: Icons.soup_kitchen_rounded,
            color: AppColors.primaryEmerald,
            onPressed: _bind(onConfirmCooked),
          ),
          _CompactActionBtn(
            label: 'Ertele',
            icon: Icons.schedule_rounded,
            color: AppColors.cautionGold,
            outlined: true,
            onPressed: _bind(onPostponePlanned),
          ),
          _CompactTextBtn(
            label: 'Dışarıdaydım / Geç',
            onPressed: _bind(onSkipPlanned),
          ),
        ],
      KitchenPromptType.unplannedSlotPantryCheck => [
          _CompactActionBtn(
            label: 'Kilerden Ne Tükettin?',
            icon: Icons.inventory_2_rounded,
            color: AppColors.primaryEmerald,
            onPressed: _bind(onOpenUnplanned),
          ),
          _CompactTextBtn(
            label: 'Dışarıdaydım / Atla',
            onPressed: _bind(onSkipUnplanned),
          ),
        ],
    };

    return Wrap(spacing: 6, runSpacing: 6, children: children);
  }
}

class _CompactActionBtn extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color color;
  final bool outlined;
  final VoidCallback? onPressed;

  const _CompactActionBtn({
    required this.label,
    required this.icon,
    required this.color,
    this.outlined = false,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    const padding = EdgeInsets.symmetric(horizontal: 10, vertical: 7);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(10),
    );
    final text = Text(
      label,
      style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w800),
    );

    if (outlined) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        style: OutlinedButton.styleFrom(
          foregroundColor: color,
          side: BorderSide(color: color.withValues(alpha: 0.6)),
          padding: padding,
          minimumSize: Size.zero,
          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          shape: shape,
        ),
        icon: Icon(icon, size: 14),
        label: text,
      );
    }

    return ElevatedButton.icon(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        padding: padding,
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
        shape: shape,
      ),
      icon: Icon(icon, size: 14),
      label: text,
    );
  }
}

class _CompactTextBtn extends StatelessWidget {
  final String label;
  final VoidCallback? onPressed;

  const _CompactTextBtn({
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: context.textSecondaryColor,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
        minimumSize: Size.zero,
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ),
      child: Text(
        label,
        style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Selectable chip button for pantry consumption state choices in check-in rows.
class KitchenActionChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final Color color;
  final VoidCallback? onTap;

  const KitchenActionChoiceChip({
    super.key,
    required this.label,
    required this.selected,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? color : context.surfaceColor,
          borderRadius: BorderRadius.circular(9),
          border: Border.all(
            color: selected ? color : context.cardBorderColor,
          ),
        ),
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: selected ? Colors.white : context.textPrimaryColor,
            fontSize: 11,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}
