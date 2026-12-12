import 'package:flutter/material.dart';

import '../../../kiler/domain/kiler_models.dart';
import '../../domain/recipe_models.dart';
import 'custom_recipe_form_list_tiles.dart';
import 'custom_recipe_form_primitives.dart';
import 'custom_recipe_form_sections.dart';

/// Modal bottom sheet form to create a custom KilerRecipe with automatic
/// IngredientNormalizer tag resolution.
class CustomRecipeFormSheet extends StatefulWidget {
  final ValueChanged<KilerRecipe> onSave;

  const CustomRecipeFormSheet({super.key, required this.onSave});

  /// Presents the custom recipe creation bottom sheet modal.
  static Future<void> show(
    BuildContext context, {
    required ValueChanged<KilerRecipe> onSave,
  }) async {
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => CustomRecipeFormSheet(onSave: onSave),
    );
  }

  @override
  State<CustomRecipeFormSheet> createState() => _CustomRecipeFormSheetState();
}

class _CustomRecipeFormSheetState extends State<CustomRecipeFormSheet> {
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _subtitleController = TextEditingController();
  final TextEditingController _originCityController = TextEditingController();
  final TextEditingController _prepMinutesController = TextEditingController(text: '15');
  final TextEditingController _cookMinutesController = TextEditingController(text: '20');
  final TextEditingController _portionGramController = TextEditingController(text: '250');
  final TextEditingController _caloriesController = TextEditingController(text: '320');
  final TextEditingController _proteinController = TextEditingController(text: '18');
  final TextEditingController _ingredientNameController = TextEditingController();
  final TextEditingController _ingredientAmountController = TextEditingController(text: '1');
  final TextEditingController _stepController = TextEditingController();
  final TextEditingController _chefTipController = TextEditingController();

  String _selectedEmoji = '🍲';
  String _selectedCategory = RecipeCategoryRegistry.vegOliveOil;
  String _selectedRegionId = TurkishRegionRegistry.tumTurkiye;
  final Set<MealSlot> _selectedSlots = {MealSlot.mainCourse};
  CookingMethod _cookingMethod = CookingMethod.pot;
  RecipeDifficulty _difficulty = RecipeDifficulty.easy;
  int _defaultServings = 2;

  String _selectedUnit = 'Adet';
  bool _ingredientOptional = false;
  QuickIngredientTemplate? _resolvedPreview;

  final List<RecipeIngredient> _ingredients = [];
  final List<String> _steps = [];

  RecipeDietaryFlags _dietaryFlags = const RecipeDietaryFlags();
  String? _validationError;

  @override
  void dispose() {
    _titleController.dispose();
    _subtitleController.dispose();
    _originCityController.dispose();
    _prepMinutesController.dispose();
    _cookMinutesController.dispose();
    _portionGramController.dispose();
    _caloriesController.dispose();
    _proteinController.dispose();
    _ingredientNameController.dispose();
    _ingredientAmountController.dispose();
    _stepController.dispose();
    _chefTipController.dispose();
    super.dispose();
  }

  void _onIngredientInputChanged(String raw) {
    final trimmed = raw.trim();
    setState(() {
      _resolvedPreview =
          trimmed.isEmpty ? null : IngredientNormalizer.resolveMetadata(trimmed);
    });
  }

  void _addIngredientFromInput() {
    final raw = _ingredientNameController.text.trim();
    if (raw.isEmpty) return;

    final resolved = IngredientNormalizer.resolveMetadata(raw);
    final amountRaw = _ingredientAmountController.text.trim().replaceAll(',', '.');
    final amount = double.tryParse(amountRaw) ?? 1.0;

    setState(() {
      _ingredients.add(
        RecipeIngredient(
          tag: resolved.tag,
          name: raw,
          amount: amount > 0 ? amount : 1.0,
          unit: _selectedUnit,
          isOptional: _ingredientOptional,
        ),
      );
      _ingredientNameController.clear();
      _ingredientAmountController.text = '1';
      _ingredientOptional = false;
      _resolvedPreview = null;
      _validationError = null;
    });
  }

  void _addQuickTemplateIngredient(QuickIngredientTemplate tpl) {
    setState(() {
      _ingredients.add(
        RecipeIngredient(tag: tpl.tag, name: tpl.name, amount: 1, unit: 'Adet'),
      );
      _validationError = null;
    });
  }

  void _addStepFromInput() {
    final text = _stepController.text.trim();
    if (text.isEmpty) return;
    setState(() {
      _steps.add(text);
      _stepController.clear();
      _validationError = null;
    });
  }

  void _toggleSlot(MealSlot slot) {
    setState(() {
      if (_selectedSlots.contains(slot)) {
        if (_selectedSlots.length > 1) _selectedSlots.remove(slot);
      } else {
        _selectedSlots.add(slot);
      }
    });
  }

  void _handleSave() {
    final title = _titleController.text.trim();
    if (title.isEmpty) {
      setState(() => _validationError = 'Lütfen tarif adını girin.');
      return;
    }
    if (_ingredientNameController.text.trim().isNotEmpty) {
      _addIngredientFromInput();
    }
    if (_stepController.text.trim().isNotEmpty) {
      _addStepFromInput();
    }
    if (_ingredients.isEmpty) {
      setState(() => _validationError = 'En az 1 malzeme ekleyin.');
      return;
    }
    if (_steps.isEmpty) {
      setState(() => _validationError = 'En az 1 hazırlanış adımı ekleyin.');
      return;
    }

    final recipe = assembleCustomKilerRecipe(
      title: title,
      subtitle: _subtitleController.text,
      originCityRaw: _originCityController.text,
      emoji: _selectedEmoji,
      category: _selectedCategory,
      regionId: _selectedRegionId,
      mealSlots: _selectedSlots,
      cookingMethod: _cookingMethod,
      difficulty: _difficulty,
      defaultServings: _defaultServings,
      prepText: _prepMinutesController.text,
      cookText: _cookMinutesController.text,
      portionGramText: _portionGramController.text,
      caloriesText: _caloriesController.text,
      proteinText: _proteinController.text,
      chefTipText: _chefTipController.text,
      ingredients: _ingredients,
      steps: _steps,
      dietary: _dietaryFlags,
    );

    widget.onSave(recipe);
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final quickTemplates = kRecipeQuickStarterTags
        .map(QuickIngredientCatalog.findByTag)
        .whereType<QuickIngredientTemplate>()
        .toList();

    return RecipeFormSheetShell(
      validationError: _validationError,
      onClose: () => Navigator.of(context).pop(),
      onSave: _handleSave,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          RecipeBasicInfoSection(
            selectedEmoji: _selectedEmoji,
            onEmojiSelected: (e) => setState(() => _selectedEmoji = e),
            titleController: _titleController,
            subtitleController: _subtitleController,
            onTitleChanged: (_) {
              if (_validationError != null) setState(() => _validationError = null);
            },
          ),
          const SizedBox(height: 16),
          RecipeClassificationSection(
            selectedCategory: _selectedCategory,
            onCategoryChanged: (c) => setState(() => _selectedCategory = c),
            selectedRegionId: _selectedRegionId,
            onRegionChanged: (r) {
              if (r != null) setState(() => _selectedRegionId = r);
            },
            originCityController: _originCityController,
            selectedSlots: _selectedSlots,
            onSlotToggled: _toggleSlot,
            cookingMethod: _cookingMethod,
            onCookingMethodChanged: (m) => setState(() => _cookingMethod = m),
            difficulty: _difficulty,
            onDifficultyChanged: (d) => setState(() => _difficulty = d),
          ),
          const SizedBox(height: 16),
          RecipeNutritionSection(
            prepMinutesController: _prepMinutesController,
            cookMinutesController: _cookMinutesController,
            caloriesController: _caloriesController,
            proteinController: _proteinController,
            portionGramController: _portionGramController,
            defaultServings: _defaultServings,
            onServingsChanged: (s) => setState(() => _defaultServings = s),
          ),
          const SizedBox(height: 18),
          RecipeIngredientsSection(
            quickTemplates: quickTemplates,
            nameController: _ingredientNameController,
            amountController: _ingredientAmountController,
            resolvedPreview: _resolvedPreview,
            selectedUnit: _selectedUnit,
            ingredientOptional: _ingredientOptional,
            ingredients: _ingredients,
            onQuickTemplateTap: _addQuickTemplateIngredient,
            onNameChanged: _onIngredientInputChanged,
            onUnitSelected: (u) => setState(() => _selectedUnit = u),
            onOptionalChanged: (v) => setState(() => _ingredientOptional = v),
            onAddIngredient: _addIngredientFromInput,
            onRemoveIngredient: (i) => setState(() => _ingredients.removeAt(i)),
          ),
          const SizedBox(height: 18),
          RecipeStepsAndDietarySection(
            stepController: _stepController,
            chefTipController: _chefTipController,
            steps: _steps,
            onAddStep: _addStepFromInput,
            onRemoveStep: (i) => setState(() => _steps.removeAt(i)),
            dietaryFlags: _dietaryFlags,
            onDietaryChanged: (f) => setState(() => _dietaryFlags = f),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
