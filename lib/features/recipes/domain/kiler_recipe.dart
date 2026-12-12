import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'recipe_enums.dart';
import 'recipe_registries.dart';

class KilerRecipe implements DaypartScorableRecipe {
  final String id;
  final String title;
  final String subtitle;
  final String emoji;
  @override
  final String category;
  final String regionId;
  final String originCity;
  final int prepMinutes;
  final int cookMinutes;
  final int defaultServings;
  final int portionGram;
  final int calories;
  final int proteinGrams;
  final int fiberGrams;
  final int carbsGrams;
  final int fatGrams;
  final int baseHealthScore;
  final RecipeDifficulty difficulty;
  final CookingMethod cookingMethod;
  final List<String> requiredTags;
  final List<String> optionalTags;
  final List<RecipeIngredient> ingredients;
  final List<String> steps;
  final bool containsGluten;
  final bool containsLactose;
  final bool isVegan;
  final bool isChildFriendly;
  final bool isLowGlycemic;
  final bool isLowSodium;
  final List<String> cleanLabelBadges;
  @override
  final List<MealSlot> mealSlots;
  final String chefTip;
  final String? imageAsset;
  final String? localImagePath;
  final String? imageUrl;
  final String? photoCredit;
  final String? videoUrl;
  final String sourceReference;
  final bool isCustom;

  const KilerRecipe({
    required this.id,
    required this.title,
    required this.subtitle,
    required this.emoji,
    required this.category,
    this.regionId = TurkishRegionRegistry.tumTurkiye,
    this.originCity = 'Anadolu Mutfağı',
    required this.prepMinutes,
    this.cookMinutes = 0,
    this.defaultServings = 2,
    this.portionGram = 250,
    required this.calories,
    required this.proteinGrams,
    this.fiberGrams = 5,
    this.carbsGrams = 22,
    this.fatGrams = 11,
    required this.baseHealthScore,
    this.difficulty = RecipeDifficulty.easy,
    this.cookingMethod = CookingMethod.pot,
    required this.requiredTags,
    this.optionalTags = const [],
    this.ingredients = const [],
    required this.steps,
    this.containsGluten = false,
    this.containsLactose = false,
    this.isVegan = false,
    this.isChildFriendly = true,
    this.isLowGlycemic = true,
    this.isLowSodium = true,
    this.cleanLabelBadges = const ['Katkısız Ev Yapımı', 'Rafine Şekersiz'],
    this.mealSlots = const [MealSlot.mainCourse],
    required this.chefTip,
    this.imageAsset,
    this.localImagePath,
    this.imageUrl,
    this.photoCredit,
    this.videoUrl,
    this.sourceReference = 'Geleneksel Ev Ölçüsü',
    this.isCustom = false,
  });

  @override
  int get totalMinutes => prepMinutes + cookMinutes;

  MealSlot get primarySlot =>
      mealSlots.isNotEmpty ? mealSlots.first : MealSlot.mainCourse;

  /// Total energy (kcal) scaled to [targetServings] (base macros are per 1 portion).
  int scaledCalories(int targetServings) {
    final safe = targetServings <= 0 ? 1 : targetServings;
    return calories * safe;
  }

  /// Total weight (grams) scaled to [targetServings].
  int scaledPortionGrams(int targetServings) {
    final safe = targetServings <= 0 ? 1 : targetServings;
    return portionGram * safe;
  }

  /// Scales any 1-serving macro gram value to [targetServings].
  int scaledMacro(int baseGrams, int targetServings) {
    final safe = targetServings <= 0 ? 1 : targetServings;
    return baseGrams * safe;
  }

  KilerRecipe copyWith({
    String? id, String? title, String? subtitle, String? emoji,
    String? category, String? regionId, String? originCity,
    int? prepMinutes, int? cookMinutes, int? defaultServings, int? portionGram,
    int? calories, int? proteinGrams, int? fiberGrams, int? carbsGrams,
    int? fatGrams, int? baseHealthScore, RecipeDifficulty? difficulty,
    CookingMethod? cookingMethod, List<String>? requiredTags,
    List<String>? optionalTags, List<RecipeIngredient>? ingredients,
    List<String>? steps, bool? containsGluten, bool? containsLactose,
    bool? isVegan, bool? isChildFriendly, bool? isLowGlycemic,
    bool? isLowSodium, List<String>? cleanLabelBadges,
    List<MealSlot>? mealSlots, String? chefTip,
    String? imageAsset, bool clearImageAsset = false,
    String? localImagePath, bool clearLocalImagePath = false,
    String? imageUrl, String? photoCredit,
    String? videoUrl, bool clearVideoUrl = false,
    String? sourceReference, bool? isCustom,
  }) {
    return KilerRecipe(
      id: id ?? this.id,
      title: title ?? this.title,
      subtitle: subtitle ?? this.subtitle,
      emoji: emoji ?? this.emoji,
      category: category ?? this.category,
      regionId: regionId ?? this.regionId,
      originCity: originCity ?? this.originCity,
      prepMinutes: prepMinutes ?? this.prepMinutes,
      cookMinutes: cookMinutes ?? this.cookMinutes,
      defaultServings: defaultServings ?? this.defaultServings,
      portionGram: portionGram ?? this.portionGram,
      calories: calories ?? this.calories,
      proteinGrams: proteinGrams ?? this.proteinGrams,
      fiberGrams: fiberGrams ?? this.fiberGrams,
      carbsGrams: carbsGrams ?? this.carbsGrams,
      fatGrams: fatGrams ?? this.fatGrams,
      baseHealthScore: baseHealthScore ?? this.baseHealthScore,
      difficulty: difficulty ?? this.difficulty,
      cookingMethod: cookingMethod ?? this.cookingMethod,
      requiredTags: requiredTags ?? this.requiredTags,
      optionalTags: optionalTags ?? this.optionalTags,
      ingredients: ingredients ?? this.ingredients,
      steps: steps ?? this.steps,
      containsGluten: containsGluten ?? this.containsGluten,
      containsLactose: containsLactose ?? this.containsLactose,
      isVegan: isVegan ?? this.isVegan,
      isChildFriendly: isChildFriendly ?? this.isChildFriendly,
      isLowGlycemic: isLowGlycemic ?? this.isLowGlycemic,
      isLowSodium: isLowSodium ?? this.isLowSodium,
      cleanLabelBadges: cleanLabelBadges ?? this.cleanLabelBadges,
      mealSlots: mealSlots ?? this.mealSlots,
      chefTip: chefTip ?? this.chefTip,
      imageAsset: clearImageAsset ? null : (imageAsset ?? this.imageAsset),
      localImagePath:
          clearLocalImagePath ? null : (localImagePath ?? this.localImagePath),
      imageUrl: imageUrl ?? this.imageUrl,
      photoCredit: photoCredit ?? this.photoCredit,
      videoUrl: clearVideoUrl ? null : (videoUrl ?? this.videoUrl),
      sourceReference: sourceReference ?? this.sourceReference,
      isCustom: isCustom ?? this.isCustom,
    );
  }

  Map<String, dynamic> toCustomDbMap(int createdAt) {
    final payload = {
      'regionId': regionId,
      'originCity': originCity,
      'portionGram': portionGram,
      'imageAsset': imageAsset,
      'localImagePath': localImagePath,
      'imageUrl': imageUrl,
      'photoCredit': photoCredit,
      'videoUrl': videoUrl,
      'sourceReference': sourceReference,
      'fiberGrams': fiberGrams,
      'carbsGrams': carbsGrams,
      'fatGrams': fatGrams,
      'baseHealthScore': baseHealthScore,
      'difficulty': difficulty.name,
      'cookingMethod': cookingMethod.code,
      'requiredTags': requiredTags,
      'optionalTags': optionalTags,
      'ingredients': ingredients.map((e) => e.toMap()).toList(),
      'steps': steps,
      'containsGluten': containsGluten,
      'containsLactose': containsLactose,
      'isVegan': isVegan,
      'isChildFriendly': isChildFriendly,
      'isLowGlycemic': isLowGlycemic,
      'isLowSodium': isLowSodium,
      'cleanLabelBadges': cleanLabelBadges,
      'mealSlots': mealSlots.map((e) => e.dbCode).toList(),
      'chefTip': chefTip,
    };

    return {
      'id': id,
      'title': title,
      'subtitle': subtitle,
      'emoji': emoji,
      'category': category,
      'prep_minutes': prepMinutes,
      'cook_minutes': cookMinutes,
      'servings': defaultServings,
      'calories': calories,
      'protein_grams': proteinGrams,
      'payload_json': jsonEncode(payload),
      'created_at': createdAt,
    };
  }

  static Map<String, dynamic> _decodePayload(String? rawPayload) {
    if (rawPayload == null || rawPayload.isEmpty) return {};
    try {
      final decoded = jsonDecode(rawPayload);
      if (decoded is Map<String, dynamic>) return decoded;
    } catch (e) {
      debugPrint('KilerRecipe.fromCustomDbMap payload decode error: $e');
    }
    return {};
  }

  static List<String> _stringList(dynamic raw, [List<String> fallback = const []]) {
    if (raw is! List) return fallback;
    return raw.map((e) => e.toString()).toList();
  }

  factory KilerRecipe.fromCustomDbMap(Map<String, dynamic> row) {
    final payload = _decodePayload(row['payload_json'] as String?);
    final rawIngredients = (payload['ingredients'] as List<dynamic>?) ?? const [];
    final parsedIngredients = rawIngredients
        .whereType<Map<String, dynamic>>()
        .map(RecipeIngredient.fromMap)
        .toList();
    final rawSlots = (payload['mealSlots'] as List<dynamic>?) ?? const [];
    final parsedSlots = rawSlots.map((e) => MealSlot.fromDb(e?.toString())).toList();

    return KilerRecipe(
      id: (row['id'] as String?) ?? 'custom_recipe',
      title: (row['title'] as String?) ?? 'Özel Tarif',
      subtitle: (row['subtitle'] as String?) ?? 'Ev yapımı özel tarif',
      emoji: (row['emoji'] as String?) ?? '🍲',
      category: (row['category'] as String?) ?? RecipeCategoryRegistry.vegOliveOil,
      regionId: (payload['regionId'] as String?) ?? TurkishRegionRegistry.tumTurkiye,
      originCity: (payload['originCity'] as String?) ?? 'Ev Mutfağı',
      prepMinutes: (row['prep_minutes'] as int?) ?? 15,
      cookMinutes: (row['cook_minutes'] as int?) ?? 15,
      defaultServings: (row['servings'] as int?) ?? 2,
      portionGram: (payload['portionGram'] as int?) ?? 250,
      calories: (row['calories'] as int?) ?? 280,
      proteinGrams: (row['protein_grams'] as int?) ?? 12,
      fiberGrams: (payload['fiberGrams'] as int?) ?? 5,
      carbsGrams: (payload['carbsGrams'] as int?) ?? 22,
      fatGrams: (payload['fatGrams'] as int?) ?? 10,
      baseHealthScore: (payload['baseHealthScore'] as int?) ?? 94,
      difficulty: RecipeDifficulty.fromName(payload['difficulty'] as String?),
      cookingMethod: CookingMethod.fromCode(payload['cookingMethod'] as String?),
      requiredTags: _stringList(payload['requiredTags']),
      optionalTags: _stringList(payload['optionalTags']),
      ingredients: parsedIngredients,
      steps: _stringList(payload['steps']),
      containsGluten: (payload['containsGluten'] as bool?) ?? false,
      containsLactose: (payload['containsLactose'] as bool?) ?? false,
      isVegan: (payload['isVegan'] as bool?) ?? false,
      isChildFriendly: (payload['isChildFriendly'] as bool?) ?? true,
      isLowGlycemic: (payload['isLowGlycemic'] as bool?) ?? true,
      isLowSodium: (payload['isLowSodium'] as bool?) ?? true,
      cleanLabelBadges: _stringList(
        payload['cleanLabelBadges'],
        const ['Özel Ev Tarifi', 'Katkısız'],
      ),
      mealSlots: parsedSlots.isEmpty ? const [MealSlot.mainCourse] : parsedSlots,
      chefTip: (payload['chefTip'] as String?) ??
          'Taze malzemelerle kısık ateşte pişirerek besin değerini koruyun.',
      imageAsset: payload['imageAsset'] as String?,
      localImagePath: payload['localImagePath'] as String?,
      imageUrl: payload['imageUrl'] as String?,
      photoCredit: payload['photoCredit'] as String?,
      videoUrl: payload['videoUrl'] as String?,
      sourceReference:
          (payload['sourceReference'] as String?) ?? 'Özel Ev Tarifi',
      isCustom: true,
    );
  }
}
