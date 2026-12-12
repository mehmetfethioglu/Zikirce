import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';
import 'meal_slot_picker_primitives.dart';

/// Bottom sheet allowing the user to assign a recipe to a weekly day, slot, and serving count.
class RecipeToSlotSheet extends StatefulWidget {
  final KilerRecipe recipe;
  final String? weekMondayIso;
  final String? initialDateIso;
  final MealSlot? initialSlot;
  final int? initialServings;
  final void Function(String dateIso, MealSlot slot, int servings)? onConfirm;

  const RecipeToSlotSheet({
    super.key,
    required this.recipe,
    this.weekMondayIso,
    this.initialDateIso,
    this.initialSlot,
    this.initialServings,
    this.onConfirm,
  });

  @override
  State<RecipeToSlotSheet> createState() => _RecipeToSlotSheetState();
}

class _RecipeToSlotSheetState extends State<RecipeToSlotSheet> {
  static const List<int> _portionOptions = [1, 2, 4, 6, 8];

  late DateTime _weekMonday;
  late String _selectedDateIso;
  late MealSlot _selectedSlot;
  late int _servings;

  @override
  void initState() {
    super.initState();
    final nowIso = MealDateUtils.toIsoDate(DateTime.now());
    _selectedDateIso = widget.initialDateIso ?? nowIso;
    final anchor = widget.weekMondayIso != null
        ? MealDateUtils.fromIsoDate(widget.weekMondayIso!)
        : MealDateUtils.fromIsoDate(_selectedDateIso);
    _weekMonday = MealDateUtils.startOfWeekMonday(anchor);
    _selectedSlot = widget.initialSlot ?? widget.recipe.primarySlot;
    final baseServings = widget.initialServings ?? widget.recipe.defaultServings;
    _servings = baseServings > 0 ? baseServings : 2;
  }

  void _shiftWeek(int deltaWeeks) {
    setState(() {
      _weekMonday = _weekMonday.add(Duration(days: 7 * deltaWeeks));
      _selectedDateIso = MealDateUtils.toIsoDate(_weekMonday);
    });
  }

  void _confirm() {
    widget.onConfirm?.call(_selectedDateIso, _selectedSlot, _servings);
    Navigator.of(context).pop(
      MealSlotSelectionResult(
        planDateIso: _selectedDateIso,
        mealSlot: _selectedSlot,
        recipeId: widget.recipe.id,
        servings: _servings,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final days = MealDateUtils.daysOfWeek(_weekMonday);

    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: context.cardBorderColor),
      ),
      padding: EdgeInsets.fromLTRB(
        20,
        12,
        20,
        MediaQuery.of(context).viewInsets.bottom + 20,
      ),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const MealSlotDragHandle(),
            const SizedBox(height: 12),
            _RecipeSheetHeader(recipe: widget.recipe),
            const SizedBox(height: 14),
            _WeekDaySelector(
              weekMonday: _weekMonday,
              days: days,
              selectedDateIso: _selectedDateIso,
              onShiftWeek: _shiftWeek,
              onSelectDate: (iso) => setState(() => _selectedDateIso = iso),
            ),
            const SizedBox(height: 16),
            _SectionLabel(label: 'Öğün Seçimi'),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: MealSlot.values.map((slot) {
                return MealSlotOptionChip(
                  label: '${slot.emoji} ${slot.label}',
                  selected: slot == _selectedSlot,
                  onTap: () => setState(() => _selectedSlot = slot),
                );
              }).toList(),
            ),
            const SizedBox(height: 16),
            _SectionLabel(label: 'Porsiyon Sayısı'),
            const SizedBox(height: 8),
            MealSlotPortionChipRow(
              options: _portionOptions,
              selected: _servings,
              onSelect: (val) => setState(() => _servings = val),
            ),
            const SizedBox(height: 20),
            _ConfirmPlanButton(
              selectedDateIso: _selectedDateIso,
              selectedSlot: _selectedSlot,
              servings: _servings,
              onPressed: _confirm,
            ),
          ],
        ),
      ),
    );
  }
}

class _RecipeSheetHeader extends StatelessWidget {
  final KilerRecipe recipe;

  const _RecipeSheetHeader({required this.recipe});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(recipe.emoji, style: const TextStyle(fontSize: 28)),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Yemek Planına Ekle',
                style: TextStyle(
                  color: AppColors.primaryEmerald,
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.8,
                ),
              ),
              Text(
                recipe.title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 16.5,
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

class _WeekDaySelector extends StatelessWidget {
  final DateTime weekMonday;
  final List<DateTime> days;
  final String selectedDateIso;
  final ValueChanged<int> onShiftWeek;
  final ValueChanged<String> onSelectDate;

  const _WeekDaySelector({
    required this.weekMonday,
    required this.days,
    required this.selectedDateIso,
    required this.onShiftWeek,
    required this.onSelectDate,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _SectionLabel(label: 'Gün Seçimi'),
            const Spacer(),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => onShiftWeek(-1),
              icon: const Icon(Icons.chevron_left_rounded, size: 20),
            ),
            Text(
              MealDateUtils.weekRangeLabel(weekMonday),
              style: TextStyle(
                color: context.textSecondaryColor,
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
              ),
            ),
            IconButton(
              visualDensity: VisualDensity.compact,
              onPressed: () => onShiftWeek(1),
              icon: const Icon(Icons.chevron_right_rounded, size: 20),
            ),
          ],
        ),
        const SizedBox(height: 6),
        SizedBox(
          height: 64,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: days.length,
            separatorBuilder: (_, _) => const SizedBox(width: 8),
            itemBuilder: (context, index) {
              final date = days[index];
              final iso = MealDateUtils.toIsoDate(date);
              return MealSlotDayPickerPill(
                date: date,
                selected: iso == selectedDateIso,
                onTap: () => onSelectDate(iso),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _SectionLabel extends StatelessWidget {
  final String label;

  const _SectionLabel({required this.label});

  @override
  Widget build(BuildContext context) {
    return Text(
      label,
      style: TextStyle(
        color: context.textPrimaryColor,
        fontSize: 13.5,
        fontWeight: FontWeight.w800,
      ),
    );
  }
}

class _ConfirmPlanButton extends StatelessWidget {
  final String selectedDateIso;
  final MealSlot selectedSlot;
  final int servings;
  final VoidCallback onPressed;

  const _ConfirmPlanButton({
    required this.selectedDateIso,
    required this.selectedSlot,
    required this.servings,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final dayLabel = MealDateUtils.shortDayMonth(
      MealDateUtils.fromIsoDate(selectedDateIso),
    );

    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryEmerald,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        icon: const Icon(Icons.event_available_rounded),
        label: Text(
          '$dayLabel • ${selectedSlot.label} ($servings Kişilik) Ekle',
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontSize: 13.5,
          ),
        ),
      ),
    );
  }
}
