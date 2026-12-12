import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_models.dart';
import 'kitchen_prompt_action_widgets.dart';

/// Scrollable pantry item list body for the unplanned meal check-in sheet.
class UnplannedPantryItemsBody extends StatelessWidget {
  final List<PantryItem> pantryItems;
  final List<PantryItem> suggestedItems;
  final List<PantryItem> nonSuggestedItems;
  final List<PantryItem> filteredItems;
  final bool isSearching;
  final String slotLabel;
  final Map<int, QuantityConsumptionAction> selections;
  final void Function(int itemId, QuantityConsumptionAction action)
      onSelectAction;

  const UnplannedPantryItemsBody({
    super.key,
    required this.pantryItems,
    required this.suggestedItems,
    required this.nonSuggestedItems,
    required this.filteredItems,
    required this.isSearching,
    required this.slotLabel,
    required this.selections,
    required this.onSelectAction,
  });

  @override
  Widget build(BuildContext context) {
    if (pantryItems.isEmpty) {
      return Center(
        child: Text(
          'Kilerinizde henüz kayıtlı ürün yok.',
          style: TextStyle(color: context.textSecondaryColor, fontSize: 13),
        ),
      );
    }

    if (isSearching) {
      return ListView.separated(
        physics: const BouncingScrollPhysics(),
        itemCount: filteredItems.length,
        separatorBuilder: (_, _) => const SizedBox(height: 8),
        itemBuilder: (context, index) {
          final item = filteredItems[index];
          final id = item.id;
          return UnplannedPantryCheckInRow(
            item: item,
            selectedAction: id != null ? selections[id] : null,
            onSelectAction:
                id == null ? null : (action) => onSelectAction(id, action),
          );
        },
      );
    }

    return ListView(
      physics: const BouncingScrollPhysics(),
      children: [
        if (suggestedItems.isNotEmpty) ...[
          Text(
            'Önerilenler ($slotLabel)',
            style: const TextStyle(
              color: AppColors.primaryEmerald,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          ...suggestedItems.map((item) {
            final id = item.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: UnplannedPantryCheckInRow(
                item: item,
                selectedAction: id != null ? selections[id] : null,
                onSelectAction:
                    id == null ? null : (action) => onSelectAction(id, action),
              ),
            );
          }),
          const SizedBox(height: 8),
        ],
        if (nonSuggestedItems.isNotEmpty) ...[
          Text(
            'Tüm Kiler Ürünleri',
            style: TextStyle(
              color: context.textSecondaryColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 6),
          ...nonSuggestedItems.map((item) {
            final id = item.id;
            return Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: UnplannedPantryCheckInRow(
                item: item,
                selectedAction: id != null ? selections[id] : null,
                onSelectAction:
                    id == null ? null : (action) => onSelectAction(id, action),
              ),
            );
          }),
        ],
      ],
    );
  }
}

/// Pantry item row with step-down and finished choice chips for unplanned use.
class UnplannedPantryCheckInRow extends StatelessWidget {
  final PantryItem item;
  final QuantityConsumptionAction? selectedAction;
  final ValueChanged<QuantityConsumptionAction>? onSelectAction;

  const UnplannedPantryCheckInRow({
    super.key,
    required this.item,
    required this.selectedAction,
    required this.onSelectAction,
  });

  @override
  Widget build(BuildContext context) {
    final isSelected = selectedAction != null;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: isSelected
            ? AppColors.primaryEmerald.withValues(alpha: 0.08)
            : context.subtleSurfaceColor,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(
          color: isSelected
              ? AppColors.primaryEmerald.withValues(alpha: 0.5)
              : context.cardBorderColor,
        ),
      ),
      child: Row(
        children: [
          Text(item.storageZone.emoji, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  '${item.quantityLevel.label} • ${item.unitLabel}',
                  style: TextStyle(
                    color: context.textSecondaryColor,
                    fontSize: 10.5,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          KitchenActionChoiceChip(
            label: 'Azaldı',
            selected: selectedAction == QuantityConsumptionAction.stepDown,
            color: AppColors.cautionGold,
            onTap: onSelectAction != null
                ? () => onSelectAction!(QuantityConsumptionAction.stepDown)
                : null,
          ),
          const SizedBox(width: 6),
          KitchenActionChoiceChip(
            label: 'Bitti',
            selected: selectedAction == QuantityConsumptionAction.finished,
            color: AppColors.dangerRed,
            onTap: onSelectAction != null
                ? () => onSelectAction!(QuantityConsumptionAction.finished)
                : null,
          ),
        ],
      ),
    );
  }
}
