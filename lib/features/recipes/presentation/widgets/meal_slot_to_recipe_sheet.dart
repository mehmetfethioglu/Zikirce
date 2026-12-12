import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';
import 'meal_slot_picker_primitives.dart';

/// Bottom sheet allowing the user to pick a catalog recipe for a given date and slot.
class SlotToRecipeSheet extends StatefulWidget {
  final String planDateIso;
  final MealSlot slot;
  final List<EvaluatedRecipeMatch> matches;
  final int initialServings;
  final void Function(String recipeId, int servings)? onSelectRecipe;

  const SlotToRecipeSheet({
    super.key,
    required this.planDateIso,
    required this.slot,
    required this.matches,
    required this.initialServings,
    this.onSelectRecipe,
  });

  @override
  State<SlotToRecipeSheet> createState() => _SlotToRecipeSheetState();
}

class _SlotToRecipeSheetState extends State<SlotToRecipeSheet> {
  static const List<int> _portionOptions = [1, 2, 4, 6, 8];

  final TextEditingController _searchController = TextEditingController();
  String _query = '';
  bool _onlySlotAppropriate = true;
  late int _servings;

  @override
  void initState() {
    super.initState();
    _servings = widget.initialServings > 0 ? widget.initialServings : 2;
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<EvaluatedRecipeMatch> get _filteredMatches {
    final q = _query.trim().toLowerCase();
    return widget.matches.where((m) {
      if (_onlySlotAppropriate && !m.recipe.mealSlots.contains(widget.slot)) {
        return false;
      }
      if (q.isEmpty) return true;
      return m.recipe.title.toLowerCase().contains(q) ||
          m.recipe.subtitle.toLowerCase().contains(q) ||
          m.recipe.category.toLowerCase().contains(q) ||
          m.recipe.requiredTags.any((t) => t.toLowerCase().contains(q));
    }).toList();
  }

  void _pickRecipe(EvaluatedRecipeMatch match) {
    widget.onSelectRecipe?.call(match.recipe.id, _servings);
    Navigator.of(context).pop(
      MealSlotSelectionResult(
        planDateIso: widget.planDateIso,
        mealSlot: widget.slot,
        recipeId: match.recipe.id,
        servings: _servings,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final date = MealDateUtils.fromIsoDate(widget.planDateIso);
    final filtered = _filteredMatches;

    return Container(
      height: MediaQuery.of(context).size.height * 0.85,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: context.cardBorderColor),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 16,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const MealSlotDragHandle(),
          const SizedBox(height: 12),
          _SlotSheetHeader(date: date, slot: widget.slot),
          const SizedBox(height: 10),
          _RecipeSearchField(
            controller: _searchController,
            hasQuery: _query.isNotEmpty,
            onChanged: (val) => setState(() => _query = val),
            onClear: () {
              _searchController.clear();
              setState(() => _query = '');
            },
          ),
          const SizedBox(height: 10),
          _SlotFilterChips(
            slot: widget.slot,
            onlySlotAppropriate: _onlySlotAppropriate,
            onToggleSlotFilter: (onlySlot) =>
                setState(() => _onlySlotAppropriate = onlySlot),
          ),
          const SizedBox(height: 10),
          _PortionSelectorBar(
            options: _portionOptions,
            selected: _servings,
            onSelect: (val) => setState(() => _servings = val),
          ),
          const SizedBox(height: 10),
          Expanded(
            child: filtered.isEmpty
                ? MealSlotEmptyPickerNotice(
                    onlySlotAppropriate: _onlySlotAppropriate,
                    onShowAll: () =>
                        setState(() => _onlySlotAppropriate = false),
                  )
                : ListView.separated(
                    physics: const BouncingScrollPhysics(),
                    itemCount: filtered.length,
                    separatorBuilder: (_, _) => const SizedBox(height: 8),
                    itemBuilder: (context, index) {
                      final match = filtered[index];
                      return MealSlotCatalogPickerRow(
                        match: match,
                        onTap: () => _pickRecipe(match),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _SlotSheetHeader extends StatelessWidget {
  final DateTime date;
  final MealSlot slot;

  const _SlotSheetHeader({required this.date, required this.slot});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(slot.emoji, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${MealDateUtils.weekdayFullLabel(date)}, ${MealDateUtils.shortDayMonth(date)}',
                style: const TextStyle(
                  color: AppColors.primaryEmerald,
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              Text(
                '${slot.label} İçin Tarif Seç',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: () => Navigator.of(context).pop(),
          icon: Icon(
            Icons.close_rounded,
            color: context.textSecondaryColor,
          ),
        ),
      ],
    );
  }
}

class _RecipeSearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool hasQuery;
  final ValueChanged<String> onChanged;
  final VoidCallback onClear;

  const _RecipeSearchField({
    required this.controller,
    required this.hasQuery,
    required this.onChanged,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      onChanged: onChanged,
      decoration: InputDecoration(
        hintText: 'Tarif veya malzeme ara...',
        prefixIcon: const Icon(Icons.search_rounded, size: 20),
        suffixIcon: hasQuery
            ? IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded, size: 18),
              )
            : null,
        filled: true,
        fillColor: context.subtleSurfaceColor,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 10,
        ),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.cardBorderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: context.cardBorderColor),
        ),
      ),
    );
  }
}

class _SlotFilterChips extends StatelessWidget {
  final MealSlot slot;
  final bool onlySlotAppropriate;
  final ValueChanged<bool> onToggleSlotFilter;

  const _SlotFilterChips({
    required this.slot,
    required this.onlySlotAppropriate,
    required this.onToggleSlotFilter,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                MealSlotOptionChip(
                  label: '${slot.emoji} Öğüne Uygun',
                  selected: onlySlotAppropriate,
                  onTap: () => onToggleSlotFilter(true),
                ),
                const SizedBox(width: 8),
                MealSlotOptionChip(
                  label: '📖 Tüm Tarifler',
                  selected: !onlySlotAppropriate,
                  onTap: () => onToggleSlotFilter(false),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _PortionSelectorBar extends StatelessWidget {
  final List<int> options;
  final int selected;
  final ValueChanged<int> onSelect;

  const _PortionSelectorBar({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          'Porsiyon:',
          style: TextStyle(
            color: context.textSecondaryColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: MealSlotPortionChipRow(
            options: options,
            selected: selected,
            onSelect: onSelect,
          ),
        ),
      ],
    );
  }
}
