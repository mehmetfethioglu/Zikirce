import 'package:flutter/material.dart';

import '../../../kiler/domain/kiler_models.dart';
import '../../domain/recipe_models.dart';
import 'custom_recipe_form_list_tiles.dart';
import 'custom_recipe_form_primitives.dart';

/// Assembles a validated [KilerRecipe] instance from raw form values.
KilerRecipe assembleCustomKilerRecipe({
  required String title,
  required String subtitle,
  required String originCityRaw,
  required String emoji,
  required String category,
  required String regionId,
  required Set<MealSlot> mealSlots,
  required CookingMethod cookingMethod,
  required RecipeDifficulty difficulty,
  required int defaultServings,
  required String prepText,
  required String cookText,
  required String portionGramText,
  required String caloriesText,
  required String proteinText,
  required String chefTipText,
  required List<RecipeIngredient> ingredients,
  required List<String> steps,
  required RecipeDietaryFlags dietary,
}) {
  final reqTags = ingredients.where((i) => !i.isOptional).map((i) => i.tag).toSet().toList();
  final optTags = ingredients.where((i) => i.isOptional).map((i) => i.tag).toSet().toList();
  final prep = int.tryParse(prepText.trim()) ?? 15;
  final cook = int.tryParse(cookText.trim()) ?? 20;
  final portion = int.tryParse(portionGramText.trim()) ?? 250;
  final kcal = int.tryParse(caloriesText.trim()) ?? 320;
  final protein = int.tryParse(proteinText.trim()) ?? 18;
  final sub = subtitle.trim();
  final city = originCityRaw.trim();
  final tip = chefTipText.trim();

  return KilerRecipe(
    id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
    title: title,
    subtitle: sub.isEmpty ? 'Ev yapımı özel tarif' : sub,
    emoji: emoji,
    category: category,
    regionId: regionId,
    originCity: city.isEmpty ? 'Ev Mutfağı' : city,
    prepMinutes: prep >= 0 ? prep : 15,
    cookMinutes: cook >= 0 ? cook : 0,
    defaultServings: defaultServings,
    portionGram: portion > 0 ? portion : 250,
    calories: kcal > 0 ? kcal : 280,
    proteinGrams: protein >= 0 ? protein : 12,
    baseHealthScore: 94,
    difficulty: difficulty,
    cookingMethod: cookingMethod,
    requiredTags: reqTags.isNotEmpty ? reqTags : ingredients.map((i) => i.tag).toSet().toList(),
    optionalTags: optTags,
    ingredients: List<RecipeIngredient>.unmodifiable(ingredients),
    steps: List<String>.unmodifiable(steps),
    containsGluten: dietary.containsGluten,
    containsLactose: dietary.containsLactose,
    isVegan: dietary.isVegan,
    isChildFriendly: dietary.isChildFriendly,
    isLowGlycemic: dietary.isLowGlycemic,
    isLowSodium: dietary.isLowSodium,
    cleanLabelBadges: const ['Özel Ev Tarifi', 'Katkısız'],
    mealSlots: mealSlots.toList(),
    chefTip: tip.isEmpty ? 'Taze malzemelerle kısık ateşte pişirerek besin değerini koruyun.' : tip,
    sourceReference: 'Özel Ev Tarifi',
    isCustom: true,
  );
}

/// Identity section for choosing recipe emoji, title, and short subtitle.
class RecipeBasicInfoSection extends StatelessWidget {
  final String selectedEmoji;
  final ValueChanged<String> onEmojiSelected;
  final TextEditingController titleController;
  final TextEditingController subtitleController;
  final ValueChanged<String>? onTitleChanged;

  const RecipeBasicInfoSection({
    super.key,
    required this.selectedEmoji,
    required this.onEmojiSelected,
    required this.titleController,
    required this.subtitleController,
    this.onTitleChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RecipeFormSectionTitle(title: 'İkon & Tarif Başlığı'),
        RecipeEmojiSelector(choices: kRecipeEmojiChoices, selectedEmoji: selectedEmoji, onSelect: onEmojiSelected),
        const SizedBox(height: 10),
        RecipeFormTextField(controller: titleController, label: 'Tarif Adı *', hint: 'Örn: Zeytinyağlı Kabak Mücver', onChanged: onTitleChanged),
        const SizedBox(height: 10),
        RecipeFormTextField(controller: subtitleController, label: 'Kısa Açıklama', hint: 'Örn: Fırında çıtır, hafif akşam yemeği'),
      ],
    );
  }
}

/// Classification section for category, culinary region, meal slots, and method.
class RecipeClassificationSection extends StatelessWidget {
  final String selectedCategory;
  final ValueChanged<String> onCategoryChanged;
  final String selectedRegionId;
  final ValueChanged<String?> onRegionChanged;
  final TextEditingController originCityController;
  final Set<MealSlot> selectedSlots;
  final ValueChanged<MealSlot> onSlotToggled;
  final CookingMethod cookingMethod;
  final ValueChanged<CookingMethod> onCookingMethodChanged;
  final RecipeDifficulty difficulty;
  final ValueChanged<RecipeDifficulty> onDifficultyChanged;

  const RecipeClassificationSection({
    super.key,
    required this.selectedCategory,
    required this.onCategoryChanged,
    required this.selectedRegionId,
    required this.onRegionChanged,
    required this.originCityController,
    required this.selectedSlots,
    required this.onSlotToggled,
    required this.cookingMethod,
    required this.onCookingMethodChanged,
    required this.difficulty,
    required this.onDifficultyChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RecipeFormSectionTitle(title: 'Kategori'),
        RecipeChoiceWrap(
          items: RecipeCategoryRegistry.categories
              .map((c) => (label: '${c.emoji} ${c.shortLabel}', selected: selectedCategory == c.id, onTap: () => onCategoryChanged(c.id)))
              .toList(),
        ),
        const SizedBox(height: 16),
        const RecipeFormSectionTitle(title: 'Mutfak Bölgesi & İl / Yöre'),
        RecipeRegionDropdownField(selectedRegionId: selectedRegionId, onChanged: onRegionChanged),
        const SizedBox(height: 8),
        RecipeFormTextField(controller: originCityController, label: 'İl / Yöre', hint: 'Örn: Gaziantep, İzmir, Trabzon'),
        const SizedBox(height: 16),
        const RecipeFormSectionTitle(title: 'Uygun Öğünler'),
        RecipeChoiceWrap(
          items: MealSlot.values
              .map((s) => (label: '${s.emoji} ${s.label}', selected: selectedSlots.contains(s), onTap: () => onSlotToggled(s)))
              .toList(),
        ),
        const SizedBox(height: 16),
        const RecipeFormSectionTitle(title: 'Pişirme Metodu & Zorluk'),
        RecipeChoiceWrap(
          items: CookingMethod.values
              .map((m) => (label: '${m.emoji} ${m.label}', selected: cookingMethod == m, onTap: () => onCookingMethodChanged(m)))
              .toList(),
        ),
        const SizedBox(height: 8),
        RecipeChoiceWrap(
          runSpacing: 0,
          items: RecipeDifficulty.values
              .map((d) => (label: d.label, selected: difficulty == d, onTap: () => onDifficultyChanged(d)))
              .toList(),
        ),
      ],
    );
  }
}

/// Timing, serving size, and nutrition metrics section.
class RecipeNutritionSection extends StatelessWidget {
  final TextEditingController prepMinutesController;
  final TextEditingController cookMinutesController;
  final TextEditingController caloriesController;
  final TextEditingController proteinController;
  final TextEditingController portionGramController;
  final int defaultServings;
  final ValueChanged<int> onServingsChanged;

  const RecipeNutritionSection({
    super.key,
    required this.prepMinutesController,
    required this.cookMinutesController,
    required this.caloriesController,
    required this.proteinController,
    required this.portionGramController,
    required this.defaultServings,
    required this.onServingsChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RecipeFormSectionTitle(title: 'Süre, Porsiyon & Besin'),
        Row(
          children: [
            Expanded(child: RecipeFormTextField(controller: prepMinutesController, label: 'Hazırlık (dk)', hint: '15', keyboardType: TextInputType.number)),
            const SizedBox(width: 8),
            Expanded(child: RecipeFormTextField(controller: cookMinutesController, label: 'Pişirme (dk)', hint: '20', keyboardType: TextInputType.number)),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(child: RecipeFormTextField(controller: caloriesController, label: 'Kalori (kcal)', hint: '320', keyboardType: TextInputType.number)),
            const SizedBox(width: 8),
            Expanded(child: RecipeFormTextField(controller: proteinController, label: 'Protein (g)', hint: '18', keyboardType: TextInputType.number)),
          ],
        ),
        const SizedBox(height: 8),
        RecipeFormTextField(controller: portionGramController, label: '1 Porsiyon Gramajı (g)', hint: '250', keyboardType: TextInputType.number),
        const SizedBox(height: 10),
        RecipeChoiceWrap(
          runSpacing: 0,
          items: kRecipeServingChoices
              .map((c) => (label: '$c Porsiyon', selected: defaultServings == c, onTap: () => onServingsChanged(c)))
              .toList(),
        ),
      ],
    );
  }
}

/// Ingredient editor section with live tag resolution and added items list.
class RecipeIngredientsSection extends StatelessWidget {
  final List<QuickIngredientTemplate> quickTemplates;
  final TextEditingController nameController;
  final TextEditingController amountController;
  final QuickIngredientTemplate? resolvedPreview;
  final String selectedUnit;
  final bool ingredientOptional;
  final List<RecipeIngredient> ingredients;
  final ValueChanged<QuickIngredientTemplate> onQuickTemplateTap;
  final ValueChanged<String> onNameChanged;
  final ValueChanged<String> onUnitSelected;
  final ValueChanged<bool> onOptionalChanged;
  final VoidCallback onAddIngredient;
  final ValueChanged<int> onRemoveIngredient;

  const RecipeIngredientsSection({
    super.key,
    required this.quickTemplates,
    required this.nameController,
    required this.amountController,
    required this.resolvedPreview,
    required this.selectedUnit,
    required this.ingredientOptional,
    required this.ingredients,
    required this.onQuickTemplateTap,
    required this.onNameChanged,
    required this.onUnitSelected,
    required this.onOptionalChanged,
    required this.onAddIngredient,
    required this.onRemoveIngredient,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RecipeFormSectionTitle(title: 'Malzemeler (Otomatik Etiket Eşleştirme)'),
        QuickIngredientBar(templates: quickTemplates, onSelect: onQuickTemplateTap),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(flex: 3, child: RecipeFormTextField(controller: nameController, label: 'Malzeme Adı', hint: 'Örn: Kuru Soğan, Tavuk Göğsü', onChanged: onNameChanged)),
            const SizedBox(width: 8),
            Expanded(child: RecipeFormTextField(controller: amountController, label: 'Miktar', hint: '2', keyboardType: const TextInputType.numberWithOptions(decimal: true))),
          ],
        ),
        if (resolvedPreview != null) ...[const SizedBox(height: 6), TagResolutionPreviewTile(template: resolvedPreview!)],
        const SizedBox(height: 8),
        RecipeUnitSelectorStrip(selectedUnit: selectedUnit, onUnitSelected: onUnitSelected),
        const SizedBox(height: 6),
        RecipeIngredientActionsBar(isOptional: ingredientOptional, onOptionalChanged: onOptionalChanged, onAddPressed: onAddIngredient),
        if (ingredients.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...ingredients.asMap().entries.map((e) => AddedIngredientTile(ingredient: e.value, onRemove: () => onRemoveIngredient(e.key))),
        ],
      ],
    );
  }
}

/// Preparation steps, dietary flags, and chef tip section.
class RecipeStepsAndDietarySection extends StatelessWidget {
  final TextEditingController stepController;
  final TextEditingController chefTipController;
  final List<String> steps;
  final VoidCallback onAddStep;
  final ValueChanged<int> onRemoveStep;
  final RecipeDietaryFlags dietaryFlags;
  final ValueChanged<RecipeDietaryFlags> onDietaryChanged;

  const RecipeStepsAndDietarySection({
    super.key,
    required this.stepController,
    required this.chefTipController,
    required this.steps,
    required this.onAddStep,
    required this.onRemoveStep,
    required this.dietaryFlags,
    required this.onDietaryChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const RecipeFormSectionTitle(title: 'Hazırlanış Adımları'),
        RecipeStepInputRow(controller: stepController, onAddStep: onAddStep),
        if (steps.isNotEmpty) ...[
          const SizedBox(height: 8),
          ...steps.asMap().entries.map((e) => AddedStepTile(stepNumber: e.key + 1, text: e.value, onRemove: () => onRemoveStep(e.key))),
        ],
        const SizedBox(height: 18),
        const RecipeFormSectionTitle(title: 'Beslenme Profili & Şef Notu'),
        DietaryFilterWrap(flags: dietaryFlags, onChanged: onDietaryChanged),
        const SizedBox(height: 10),
        RecipeFormTextField(controller: chefTipController, label: 'Şefin Püf Noktası (İsteğe Bağlı)', hint: 'Örn: Servis öncesi taze limon suyu gezdirin'),
      ],
    );
  }
}
