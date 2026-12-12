import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../kiler/domain/kiler_models.dart';
import '../../domain/recipe_models.dart';
import 'custom_recipe_form_primitives.dart';

/// Horizontal selector for choosing a representative recipe emoji.
class RecipeEmojiSelector extends StatelessWidget {
  final List<String> choices;
  final String selectedEmoji;
  final ValueChanged<String> onSelect;

  const RecipeEmojiSelector({super.key, required this.choices, required this.selectedEmoji, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 44,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: choices.length,
        separatorBuilder: (_, _) => const SizedBox(width: 8),
        itemBuilder: (context, index) {
          final emoji = choices[index];
          final selected = emoji == selectedEmoji;
          return InkWell(
            onTap: () => onSelect(emoji),
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: 44,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: selected ? AppColors.primaryEmerald.withValues(alpha: 0.18) : context.subtleSurfaceColor,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: selected ? AppColors.primaryEmerald : context.cardBorderColor),
              ),
              child: Text(emoji, style: const TextStyle(fontSize: 22)),
            ),
          );
        },
      ),
    );
  }
}

/// Horizontal strip of quick-add starter ingredient templates.
class QuickIngredientBar extends StatelessWidget {
  final List<QuickIngredientTemplate> templates;
  final ValueChanged<QuickIngredientTemplate> onSelect;

  const QuickIngredientBar({super.key, required this.templates, required this.onSelect});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 36,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        itemCount: templates.length,
        separatorBuilder: (_, _) => const SizedBox(width: 6),
        itemBuilder: (context, index) {
          final tpl = templates[index];
          return ActionChip(
            label: Text('+ ${tpl.emoji} ${tpl.name}', style: const TextStyle(fontSize: 11.5)),
            onPressed: () => onSelect(tpl),
          );
        },
      ),
    );
  }
}

/// Live badge displaying the normalized tag preview for typed ingredient text.
class TagResolutionPreviewTile extends StatelessWidget {
  final QuickIngredientTemplate template;

  const TagResolutionPreviewTile({super.key, required this.template});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.primaryEmerald.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.35)),
      ),
      child: Text(
        '${template.emoji} Otomatik Etiket: #${template.tag} • ${template.category}',
        style: const TextStyle(color: AppColors.primaryEmerald, fontSize: 11.5, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Shared card wrapper for removable form list rows (ingredients and steps).
class RemovableFormItemCard extends StatelessWidget {
  final double horizontalPadding;
  final Widget child;
  final VoidCallback onRemove;

  const RemovableFormItemCard({super.key, this.horizontalPadding = 12, required this.child, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 6),
      padding: EdgeInsets.symmetric(horizontal: horizontalPadding, vertical: 8),
      decoration: BoxDecoration(
        color: context.subtleSurfaceColor,
        borderRadius: BorderRadius.circular(11),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Row(
        children: [
          Expanded(child: child),
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: onRemove,
            icon: const Icon(Icons.close_rounded, size: 18, color: AppColors.dangerRed),
          ),
        ],
      ),
    );
  }
}

/// List row displaying an added ingredient with normalized tag and remove icon.
class AddedIngredientTile extends StatelessWidget {
  final RecipeIngredient ingredient;
  final VoidCallback onRemove;

  const AddedIngredientTile({super.key, required this.ingredient, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return RemovableFormItemCard(
      onRemove: onRemove,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            ingredient.scaledLabel(1, 1),
            style: TextStyle(color: context.textPrimaryColor, fontSize: 13, fontWeight: FontWeight.w700),
          ),
          Text(
            '#${ingredient.tag}${ingredient.isOptional ? ' • İsteğe Bağlı' : ''}',
            style: TextStyle(color: context.textSecondaryColor, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

/// List row displaying a numbered preparation step with a remove action.
class AddedStepTile extends StatelessWidget {
  final int stepNumber;
  final String text;
  final VoidCallback onRemove;

  const AddedStepTile({super.key, required this.stepNumber, required this.text, required this.onRemove});

  @override
  Widget build(BuildContext context) {
    return RemovableFormItemCard(
      horizontalPadding: 10,
      onRemove: onRemove,
      child: Row(
        children: [
          CircleAvatar(
            radius: 11,
            backgroundColor: AppColors.primaryEmerald,
            child: Text(
              '$stepNumber',
              style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(text, style: TextStyle(color: context.textPrimaryColor, fontSize: 12.5)),
          ),
        ],
      ),
    );
  }
}

/// Horizontal strip of selectable ingredient measurement unit chips.
class RecipeUnitSelectorStrip extends StatelessWidget {
  final String selectedUnit;
  final ValueChanged<String> onUnitSelected;

  const RecipeUnitSelectorStrip({super.key, required this.selectedUnit, required this.onUnitSelected});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: kRecipeUnitChoices
            .map((u) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: RecipeFormChoiceChip(label: u, selected: selectedUnit == u, onTap: () => onUnitSelected(u)),
                ))
            .toList(),
      ),
    );
  }
}

/// Optional toggle chip paired with the primary add-ingredient action button.
class RecipeIngredientActionsBar extends StatelessWidget {
  final bool isOptional;
  final ValueChanged<bool> onOptionalChanged;
  final VoidCallback onAddPressed;

  const RecipeIngredientActionsBar({super.key, required this.isOptional, required this.onOptionalChanged, required this.onAddPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: [
          FilterChip(label: const Text('İsteğe Bağlı', style: TextStyle(fontSize: 12)), selected: isOptional, onSelected: onOptionalChanged),
          ElevatedButton.icon(
            onPressed: onAddPressed,
            style: ElevatedButton.styleFrom(backgroundColor: AppColors.primaryEmerald, foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11))),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Malzeme Ekle'),
          ),
        ],
      ),
    );
  }
}

/// Input field paired with an add button for adding preparation steps.
class RecipeStepInputRow extends StatelessWidget {
  final TextEditingController controller;
  final VoidCallback onAddStep;

  const RecipeStepInputRow({super.key, required this.controller, required this.onAddStep});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: RecipeFormTextField(
            controller: controller,
            label: 'Adım Açıklaması',
            hint: 'Örn: Sebzeleri 10 dk kısık ateşte pişirin',
            onSubmitted: (_) => onAddStep(),
          ),
        ),
        const SizedBox(width: 8),
        Padding(
          padding: const EdgeInsets.only(top: 4),
          child: ElevatedButton(
            onPressed: onAddStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Icon(Icons.add_rounded),
          ),
        ),
      ],
    );
  }
}

/// Immutable bundle of dietary profile flags for custom recipes.
class RecipeDietaryFlags {
  final bool containsGluten;
  final bool containsLactose;
  final bool isVegan;
  final bool isChildFriendly;
  final bool isLowGlycemic;
  final bool isLowSodium;

  const RecipeDietaryFlags({
    this.containsGluten = false,
    this.containsLactose = false,
    this.isVegan = false,
    this.isChildFriendly = true,
    this.isLowGlycemic = true,
    this.isLowSodium = true,
  });

  /// Returns a copy with any provided dietary flag overridden.
  RecipeDietaryFlags copyWith({
    bool? containsGluten,
    bool? containsLactose,
    bool? isVegan,
    bool? isChildFriendly,
    bool? isLowGlycemic,
    bool? isLowSodium,
  }) {
    return RecipeDietaryFlags(
      containsGluten: containsGluten ?? this.containsGluten,
      containsLactose: containsLactose ?? this.containsLactose,
      isVegan: isVegan ?? this.isVegan,
      isChildFriendly: isChildFriendly ?? this.isChildFriendly,
      isLowGlycemic: isLowGlycemic ?? this.isLowGlycemic,
      isLowSodium: isLowSodium ?? this.isLowSodium,
    );
  }
}

/// Wrap of dietary profile filter chips (gluten, lactose, vegan, etc.).
class DietaryFilterWrap extends StatelessWidget {
  final RecipeDietaryFlags flags;
  final ValueChanged<RecipeDietaryFlags> onChanged;

  const DietaryFilterWrap({super.key, required this.flags, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    final items = [
      (label: 'Gluten İçerir', selected: flags.containsGluten, apply: (bool v) => flags.copyWith(containsGluten: v)),
      (label: 'Laktoz İçerir', selected: flags.containsLactose, apply: (bool v) => flags.copyWith(containsLactose: v)),
      (label: 'Vegan', selected: flags.isVegan, apply: (bool v) => flags.copyWith(isVegan: v)),
      (label: 'Çocuk Dostu', selected: flags.isChildFriendly, apply: (bool v) => flags.copyWith(isChildFriendly: v)),
      (label: 'Düşük Glisemik', selected: flags.isLowGlycemic, apply: (bool v) => flags.copyWith(isLowGlycemic: v)),
      (label: 'Az Tuzlu', selected: flags.isLowSodium, apply: (bool v) => flags.copyWith(isLowSodium: v)),
    ];

    return Wrap(
      spacing: 6,
      runSpacing: 6,
      children: items
          .map((item) => FilterChip(label: Text(item.label), selected: item.selected, onSelected: (v) => onChanged(item.apply(v))))
          .toList(),
    );
  }
}
