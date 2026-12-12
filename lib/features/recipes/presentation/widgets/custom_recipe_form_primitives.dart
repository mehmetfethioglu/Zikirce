import 'package:flutter/material.dart';

import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';

/// Shared emoji choices shown in the custom recipe header picker.
const List<String> kRecipeEmojiChoices = [
  '🍲', '🥗', '🍳', '🥣', '🍗', '🐟', '🍝', '🥘', '🥞', '🍰',
];

/// Shared unit choices for custom recipe ingredients.
const List<String> kRecipeUnitChoices = [
  'Adet', 'gr', 'Kg', 'ml', 'Yemek Kaşığı', 'Su Bardağı', 'Demet', 'Paket',
];

/// Shared serving count choices for custom recipes.
const List<int> kRecipeServingChoices = [1, 2, 4, 6, 8];

/// Quick starter ingredient tags offered as one-tap action chips.
const List<String> kRecipeQuickStarterTags = [
  'zeytinyagi', 'sogan', 'sarimsak', 'domates', 'yumurta',
  'tavuk', 'kiyma', 'yogurt', 'kirmizi_mercimek', 'bulgur',
];

/// Shared [InputDecoration] factory for form text fields and dropdowns.
InputDecoration recipeFormInputDecoration(BuildContext context, {required String label, String? hint}) {
  final border = OutlineInputBorder(
    borderRadius: BorderRadius.circular(12),
    borderSide: BorderSide(color: context.cardBorderColor),
  );
  return InputDecoration(
    labelText: label,
    hintText: hint,
    filled: true,
    fillColor: context.subtleSurfaceColor,
    contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
    border: border,
    enabledBorder: border,
  );
}

/// Outer modal sheet container wrapping handle, header, error, body, and CTA.
class RecipeFormSheetShell extends StatelessWidget {
  final String? validationError;
  final VoidCallback onClose;
  final VoidCallback onSave;
  final Widget child;

  const RecipeFormSheetShell({
    super.key,
    required this.validationError,
    required this.onClose,
    required this.onSave,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: MediaQuery.of(context).size.height * 0.9,
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: context.cardBorderColor),
      ),
      padding: EdgeInsets.fromLTRB(20, 12, 20, MediaQuery.of(context).viewInsets.bottom + 18),
      child: Column(
        children: [
          const RecipeFormSheetHandle(),
          const SizedBox(height: 10),
          RecipeFormHeader(onClose: onClose),
          if (validationError != null) ...[const SizedBox(height: 8), RecipeFormErrorBanner(message: validationError!)],
          const SizedBox(height: 10),
          Expanded(child: SingleChildScrollView(physics: const BouncingScrollPhysics(), child: child)),
          const SizedBox(height: 10),
          RecipeFormSaveButton(onPressed: onSave),
        ],
      ),
    );
  }
}

/// Drag handle pill displayed at the top of the custom recipe form sheet.
class RecipeFormSheetHandle extends StatelessWidget {
  const RecipeFormSheetHandle({super.key});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 44,
        height: 4,
        decoration: BoxDecoration(
          color: context.textSecondaryColor.withValues(alpha: 0.3),
          borderRadius: BorderRadius.circular(4),
        ),
      ),
    );
  }
}

/// Top header bar for the custom recipe form modal sheet.
class RecipeFormHeader extends StatelessWidget {
  final VoidCallback onClose;

  const RecipeFormHeader({super.key, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const Text('📝', style: TextStyle(fontSize: 24)),
        const SizedBox(width: 8),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Özel Tarif Oluştur',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              Text(
                'Malzemeler otomatik olarak dolap etiketleriyle eşleşir',
                style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5),
              ),
            ],
          ),
        ),
        IconButton(
          onPressed: onClose,
          icon: Icon(Icons.close_rounded, color: context.textSecondaryColor),
        ),
      ],
    );
  }
}

/// Bold section title with standard bottom spacing for custom recipe form blocks.
class RecipeFormSectionTitle extends StatelessWidget {
  final String title;
  final double bottomSpacing;

  const RecipeFormSectionTitle({super.key, required this.title, this.bottomSpacing = 8});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: bottomSpacing),
      child: Text(
        title,
        style: TextStyle(color: context.textPrimaryColor, fontSize: 13.5, fontWeight: FontWeight.w800),
      ),
    );
  }
}

/// Validation warning banner displayed when form submission fails checks.
class RecipeFormErrorBanner extends StatelessWidget {
  final String message;

  const RecipeFormErrorBanner({super.key, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        color: AppColors.dangerRed.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.dangerRed.withValues(alpha: 0.45)),
      ),
      child: Text(
        '⚠️ $message',
        style: const TextStyle(color: AppColors.dangerRed, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

/// Styled input field shared across all text inputs in the recipe form.
class RecipeFormTextField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final String hint;
  final TextInputType? keyboardType;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  const RecipeFormTextField({
    super.key,
    required this.controller,
    required this.label,
    required this.hint,
    this.keyboardType,
    this.onChanged,
    this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    return TextField(
      controller: controller,
      keyboardType: keyboardType,
      onChanged: onChanged,
      onSubmitted: onSubmitted,
      decoration: recipeFormInputDecoration(context, label: label, hint: hint),
    );
  }
}

/// Selectable chip primitive used for categories, units, slots, and servings.
class RecipeFormChoiceChip extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const RecipeFormChoiceChip({super.key, required this.label, required this.selected, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryEmerald.withValues(alpha: 0.16) : context.subtleSurfaceColor,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: selected ? AppColors.primaryEmerald : context.cardBorderColor),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? AppColors.primaryEmerald : context.textPrimaryColor,
            fontSize: 11.5,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

/// Reusable wrap of selectable [RecipeFormChoiceChip] items.
class RecipeChoiceWrap extends StatelessWidget {
  final List<({String label, bool selected, VoidCallback onTap})> items;
  final double runSpacing;

  const RecipeChoiceWrap({super.key, required this.items, this.runSpacing = 6});

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 6,
      runSpacing: runSpacing,
      children: items
          .map((item) => RecipeFormChoiceChip(label: item.label, selected: item.selected, onTap: item.onTap))
          .toList(),
    );
  }
}

/// Dropdown selector for Turkish culinary regions.
class RecipeRegionDropdownField extends StatelessWidget {
  final String selectedRegionId;
  final ValueChanged<String?> onChanged;

  const RecipeRegionDropdownField({super.key, required this.selectedRegionId, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return DropdownButtonFormField<String>(
      initialValue: selectedRegionId,
      isExpanded: true,
      decoration: recipeFormInputDecoration(context, label: 'Coğrafi Bölge'),
      items: TurkishRegionRegistry.allRegions.map((region) {
        return DropdownMenuItem<String>(
          value: region.id,
          child: Text(
            '${region.emoji} ${region.label}',
            overflow: TextOverflow.ellipsis,
            style: TextStyle(color: context.textPrimaryColor, fontSize: 13.5, fontWeight: FontWeight.w600),
          ),
        );
      }).toList(),
      onChanged: onChanged,
    );
  }
}

/// Primary submit button pinned at the bottom of the custom recipe form sheet.
class RecipeFormSaveButton extends StatelessWidget {
  final VoidCallback onPressed;

  const RecipeFormSaveButton({super.key, required this.onPressed});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onPressed,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.primaryEmerald,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        ),
        icon: const Icon(Icons.save_rounded),
        label: const Text(
          'Özel Tarifi Kaydet',
          style: TextStyle(fontWeight: FontWeight.w800, fontSize: 14.5),
        ),
      ),
    );
  }
}
