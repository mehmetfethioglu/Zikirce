import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_models.dart';
import '../../domain/recipe_models.dart';
import 'kitchen_prompt_action_widgets.dart';

/// Modal check-in sheet confirming pantry consumption for a planned cooked meal.
class PlannedMealCookCheckSheet extends StatefulWidget {
  final KitchenDailyPrompt prompt;

  const PlannedMealCookCheckSheet({
    super.key,
    required this.prompt,
  });

  static Future<Map<int, QuantityConsumptionAction>?> show(
    BuildContext context, {
    required KitchenDailyPrompt prompt,
  }) {
    return showModalBottomSheet<Map<int, QuantityConsumptionAction>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => PlannedMealCookCheckSheet(prompt: prompt),
    );
  }

  @override
  State<PlannedMealCookCheckSheet> createState() =>
      _PlannedMealCookCheckSheetState();
}

class _PlannedMealCookCheckSheetState extends State<PlannedMealCookCheckSheet> {
  final Map<int, QuantityConsumptionAction> _actions = {};

  @override
  void initState() {
    super.initState();
    for (final item in widget.prompt.suggestedPantryItems) {
      final id = item.id;
      if (id == null) continue;
      _actions[id] = item.quantityLevel == QuantityLevel.low
          ? QuantityConsumptionAction.finished
          : QuantityConsumptionAction.stepDown;
    }
  }

  void _setItemAction(int itemId, QuantityConsumptionAction? action) {
    setState(() {
      if (action == null) {
        _actions.remove(itemId);
      } else {
        _actions[itemId] = action;
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final items = widget.prompt.suggestedPantryItems;
    final recipeTitle = widget.prompt.recipe?.title ?? widget.prompt.title;
    final emoji = widget.prompt.recipe?.emoji ?? widget.prompt.mealSlot.emoji;

    return Container(
      height: MediaQuery.of(context).size.height * 0.74,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: context.cardBorderColor),
      ),
      padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _PlannedCookSheetHeader(
            emoji: emoji,
            recipeTitle: recipeTitle,
            slotLabel: widget.prompt.mealSlot.label,
            onClose: () => Navigator.of(context).pop(null),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: items.isEmpty
                ? Center(
                    child: Text(
                      'Bu yemek için kilerinizde eşleşen stok bulunamadı. Doğrudan pişirildi olarak kaydedebilirsiniz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: context.textSecondaryColor,
                        fontSize: 13,
                      ),
                    ),
                  )
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    itemCount: items.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final item = items[index];
                      final itemId = item.id;
                      final selectedAction =
                          itemId != null ? _actions[itemId] : null;
                      return _PlannedCookItemRow(
                        item: item,
                        selectedAction: selectedAction,
                        onSelect: itemId == null
                            ? null
                            : (action) => _setItemAction(itemId, action),
                      );
                    },
                  ),
          ),
          const SizedBox(height: 12),
          _PlannedCookActionBar(
            selectedCount: _actions.length,
            onCancel: () => Navigator.of(context).pop(null),
            onConfirm: () => Navigator.of(context).pop(
              Map<int, QuantityConsumptionAction>.from(_actions),
            ),
          ),
        ],
      ),
    );
  }
}

class _PlannedCookSheetHeader extends StatelessWidget {
  final String emoji;
  final String recipeTitle;
  final String slotLabel;
  final VoidCallback onClose;

  const _PlannedCookSheetHeader({
    required this.emoji,
    required this.recipeTitle,
    required this.slotLabel,
    required this.onClose,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Center(
          child: Container(
            width: 44,
            height: 4,
            decoration: BoxDecoration(
              color: context.textSecondaryColor.withValues(alpha: 0.3),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Text(emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '$recipeTitle Pişirildi',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 16.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '$slotLabel • Kullanılan kiler malzemelerini işaretleyin',
                    style: TextStyle(
                      color: context.textSecondaryColor,
                      fontSize: 11.5,
                    ),
                  ),
                ],
              ),
            ),
            IconButton(
              onPressed: onClose,
              icon: Icon(
                Icons.close_rounded,
                color: context.textSecondaryColor,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _PlannedCookActionBar extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onCancel;
  final VoidCallback onConfirm;

  const _PlannedCookActionBar({
    required this.selectedCount,
    required this.onCancel,
    required this.onConfirm,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        OutlinedButton(
          onPressed: onCancel,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text('Vazgeç'),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: ElevatedButton.icon(
            onPressed: onConfirm,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.check_circle_rounded, size: 19),
            label: Text(
              'Onayla ($selectedCount Malzeme Düş)',
              style: const TextStyle(
                fontWeight: FontWeight.w800,
                fontSize: 13,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _PlannedCookItemRow extends StatelessWidget {
  final PantryItem item;
  final QuantityConsumptionAction? selectedAction;
  final ValueChanged<QuantityConsumptionAction?>? onSelect;

  const _PlannedCookItemRow({
    required this.item,
    required this.selectedAction,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(11),
      decoration: BoxDecoration(
        color: context.subtleSurfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(item.storageZone.emoji, style: const TextStyle(fontSize: 16)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                item.quantityLevel.label,
                style: TextStyle(
                  color: context.textSecondaryColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: KitchenActionChoiceChip(
                  label: 'Azaldı',
                  selected:
                      selectedAction == QuantityConsumptionAction.stepDown,
                  color: AppColors.cautionGold,
                  onTap: onSelect != null
                      ? () => onSelect!(QuantityConsumptionAction.stepDown)
                      : null,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: KitchenActionChoiceChip(
                  label: 'Bitti',
                  selected:
                      selectedAction == QuantityConsumptionAction.finished,
                  color: AppColors.dangerRed,
                  onTap: onSelect != null
                      ? () => onSelect!(QuantityConsumptionAction.finished)
                      : null,
                ),
              ),
              const SizedBox(width: 6),
              Expanded(
                child: KitchenActionChoiceChip(
                  label: 'Kullanmadım',
                  selected: selectedAction == null,
                  color: AppColors.primaryEmerald,
                  onTap: onSelect != null ? () => onSelect!(null) : null,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
