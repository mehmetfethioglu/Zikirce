import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_models.dart';
import '../../domain/recipe_models.dart';
import 'unplanned_pantry_checkin_row.dart';

/// Modal sheet for recording pantry consumption during an unplanned meal slot.
class UnplannedPantryCheckInSheet extends StatefulWidget {
  final MealSlot slot;
  final String dateIso;
  final List<PantryItem> pantryItems;
  final List<PantryItem> suggestedItems;

  const UnplannedPantryCheckInSheet({
    super.key,
    required this.slot,
    required this.dateIso,
    required this.pantryItems,
    required this.suggestedItems,
  });

  static Future<Map<int, QuantityConsumptionAction>?> show(
    BuildContext context, {
    required MealSlot slot,
    required String dateIso,
    required List<PantryItem> pantryItems,
    required List<PantryItem> suggestedItems,
  }) {
    return showModalBottomSheet<Map<int, QuantityConsumptionAction>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => UnplannedPantryCheckInSheet(
        slot: slot,
        dateIso: dateIso,
        pantryItems: pantryItems,
        suggestedItems: suggestedItems,
      ),
    );
  }

  @override
  State<UnplannedPantryCheckInSheet> createState() =>
      _UnplannedPantryCheckInSheetState();
}

class _UnplannedPantryCheckInSheetState
    extends State<UnplannedPantryCheckInSheet> {
  final TextEditingController _searchController = TextEditingController();
  final Map<int, QuantityConsumptionAction> _selections = {};

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  void _toggleSelection(int itemId, QuantityConsumptionAction action) {
    setState(() {
      if (_selections[itemId] == action) {
        _selections.remove(itemId);
      } else {
        _selections[itemId] = action;
      }
    });
  }

  List<PantryItem> _filteredItems() {
    final q = IngredientNormalizer.asciiLower(_searchController.text);
    if (q.isEmpty) return widget.pantryItems;
    return widget.pantryItems.where((item) {
      return IngredientNormalizer.asciiLower(item.name).contains(q) ||
          IngredientNormalizer.asciiLower(item.category).contains(q) ||
          IngredientNormalizer.asciiLower(item.brand).contains(q);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final query = _searchController.text.trim();
    final isSearching = query.isNotEmpty;
    final filtered = _filteredItems();
    final suggestedIds =
        widget.suggestedItems.map((e) => e.id).whereType<int>().toSet();
    final nonSuggestedItems = widget.pantryItems
        .where((e) => e.id == null || !suggestedIds.contains(e.id))
        .toList();

    return Container(
      height: MediaQuery.of(context).size.height * 0.84,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: context.cardBorderColor),
      ),
      padding: EdgeInsets.only(
        top: 12,
        left: 18,
        right: 18,
        bottom: MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _UnplannedSheetHeader(
            slot: widget.slot,
            dateIso: widget.dateIso,
            onClose: () => Navigator.of(context).pop(null),
          ),
          const SizedBox(height: 10),
          _UnplannedSearchField(
            controller: _searchController,
            isSearching: isSearching,
            onChanged: (_) => setState(() {}),
            onClear: () {
              _searchController.clear();
              setState(() {});
            },
          ),
          const SizedBox(height: 10),
          Expanded(
            child: UnplannedPantryItemsBody(
              pantryItems: widget.pantryItems,
              suggestedItems: widget.suggestedItems,
              nonSuggestedItems: nonSuggestedItems,
              filteredItems: filtered,
              isSearching: isSearching,
              slotLabel: widget.slot.label,
              selections: _selections,
              onSelectAction: _toggleSelection,
            ),
          ),
          const SizedBox(height: 10),
          _UnplannedActionBar(
            selectedCount: _selections.length,
            onCancel: () => Navigator.of(context).pop(null),
            onSave: () => Navigator.of(context).pop(
              Map<int, QuantityConsumptionAction>.from(_selections),
            ),
          ),
        ],
      ),
    );
  }
}

class _UnplannedSheetHeader extends StatelessWidget {
  final MealSlot slot;
  final String dateIso;
  final VoidCallback onClose;

  const _UnplannedSheetHeader({
    required this.slot,
    required this.dateIso,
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
            Text(slot.emoji, style: const TextStyle(fontSize: 26)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${slot.label} • Kilerden Ne Tükettiniz?',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: context.textPrimaryColor,
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text(
                    '$dateIso • Azalan veya biten ürünleri işaretleyin',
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

class _UnplannedSearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool isSearching;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _UnplannedSearchField({
    required this.controller,
    required this.isSearching,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: 'Kilerde ürün ara (örn. yumurta, yoğurt, peynir)...',
        hintStyle: TextStyle(
          color: context.textSecondaryColor,
          fontSize: 12.5,
        ),
        prefixIcon: const Icon(
          Icons.search_rounded,
          color: AppColors.primaryEmerald,
        ),
        suffixIcon: isSearching
            ? IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 18),
              )
            : null,
        filled: true,
        fillColor: Theme.of(context).scaffoldBackgroundColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 12,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.cardBorderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: context.cardBorderColor),
        ),
      ),
    );
  }
}

class _UnplannedActionBar extends StatelessWidget {
  final int selectedCount;
  final VoidCallback onCancel;
  final VoidCallback onSave;

  const _UnplannedActionBar({
    required this.selectedCount,
    required this.onCancel,
    required this.onSave,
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
            onPressed: selectedCount == 0 ? null : onSave,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 14),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            icon: const Icon(Icons.check_rounded, size: 19),
            label: Text(
              selectedCount == 0
                  ? 'En Az 1 Ürün Seçin'
                  : 'Tüketimi Kaydet ($selectedCount)',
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
