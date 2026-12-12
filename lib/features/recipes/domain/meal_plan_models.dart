import '../../family_profiles/domain/family_profile_engine.dart';
import '../../kiler/domain/kiler_models.dart';
import 'kiler_recipe.dart';
import 'recipe_enums.dart';

class EvaluatedRecipeMatch {
  final KilerRecipe recipe;
  final List<String> matchedRequiredTags;
  final List<String> missingRequiredTags;
  final List<String> matchedOptionalTags;
  final List<PantryItem> expiringIngredientsUsed;
  final List<PantryItem> longWaitingIngredientsUsed;
  final int combinedHealthScore;
  final List<String> profileWarnings;
  final bool isFavorite;
  final int cookCount;

  const EvaluatedRecipeMatch({
    required this.recipe,
    required this.matchedRequiredTags,
    required this.missingRequiredTags,
    required this.matchedOptionalTags,
    required this.expiringIngredientsUsed,
    this.longWaitingIngredientsUsed = const [],
    required this.combinedHealthScore,
    required this.profileWarnings,
    this.isFavorite = false,
    this.cookCount = 0,
  });

  bool get isReadyToCook => missingRequiredTags.isEmpty;
  bool get isAlmostReady =>
      missingRequiredTags.isNotEmpty && missingRequiredTags.length <= 2;
  bool get rescuesStagnantItems => longWaitingIngredientsUsed.isNotEmpty;
  bool get preventsFoodWaste =>
      expiringIngredientsUsed.isNotEmpty || longWaitingIngredientsUsed.isNotEmpty;
  bool get isProfileSafe => profileWarnings.isEmpty;

  double get matchRatio {
    if (recipe.requiredTags.isEmpty) return 1.0;
    return matchedRequiredTags.length / recipe.requiredTags.length;
  }

  int get matchPercent => (matchRatio * 100).round();

  static final Map<String, String? Function(KilerRecipe recipe, String name)>
      _restrictionRules = {
    'GLUTEN': (r, name) => r.containsGluten ? '$name: Gluten içerir' : null,
    'LACTOSE': (r, name) =>
        r.containsLactose ? '$name: Süt/Laktoz içerir' : null,
    'VEGAN': (r, name) => !r.isVegan ? '$name: Hayvansal gıda içerir' : null,
    'HIGH_SUGAR': (r, name) =>
        !r.isLowGlycemic ? '$name: Yüksek glisemik karbonhidrat içerir' : null,
    'HIGH_SODIUM': (r, name) =>
        !r.isLowSodium ? '$name: Tuz/Sodyum hassasiyeti uyarısı' : null,
  };

  /// Checks active FamilyProfile restrictions against recipe attributes via OCP table.
  static List<String> evaluateProfileWarnings(
    KilerRecipe recipe,
    FamilyProfile? profile,
  ) {
    if (profile == null) return const [];
    final List<String> warnings = [];

    for (final r in profile.restrictions) {
      final evaluator = _restrictionRules[r];
      if (evaluator == null) continue;
      final warning = evaluator(recipe, profile.profileName);
      if (warning != null) {
        warnings.add(warning);
      }
    }
    return warnings;
  }
}

class MealPlanEntry {
  final int? id;
  final String planDate;
  final MealSlot mealSlot;
  final String recipeId;
  final int servings;
  final bool isCooked;
  final int addedAt;

  const MealPlanEntry({
    this.id,
    required this.planDate,
    required this.mealSlot,
    required this.recipeId,
    this.servings = 2,
    this.isCooked = false,
    required this.addedAt,
  });

  MealPlanEntry copyWith({
    int? id,
    String? planDate,
    MealSlot? mealSlot,
    String? recipeId,
    int? servings,
    bool? isCooked,
    int? addedAt,
  }) {
    return MealPlanEntry(
      id: id ?? this.id,
      planDate: planDate ?? this.planDate,
      mealSlot: mealSlot ?? this.mealSlot,
      recipeId: recipeId ?? this.recipeId,
      servings: servings ?? this.servings,
      isCooked: isCooked ?? this.isCooked,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'plan_date': planDate,
        'meal_slot': mealSlot.dbCode,
        'recipe_id': recipeId,
        'servings': servings,
        'is_cooked': isCooked ? 1 : 0,
        'added_at': addedAt,
      };

  factory MealPlanEntry.fromMap(Map<String, dynamic> map) {
    return MealPlanEntry(
      id: map['id'] as int?,
      planDate: (map['plan_date'] as String?) ?? '',
      mealSlot: MealSlot.fromDb(map['meal_slot'] as String?),
      recipeId: (map['recipe_id'] as String?) ?? '',
      servings: (map['servings'] as int?) ?? 2,
      isCooked: ((map['is_cooked'] as int?) ?? 0) == 1,
      addedAt: (map['added_at'] as int?) ?? 0,
    );
  }
}

class MealCookLog {
  final int? id;
  final String recipeId;
  final String recipeTitle;
  final int servings;
  final int cookedAt;

  const MealCookLog({
    this.id,
    required this.recipeId,
    required this.recipeTitle,
    required this.servings,
    required this.cookedAt,
  });

  factory MealCookLog.fromMap(Map<String, dynamic> map) {
    return MealCookLog(
      id: map['id'] as int?,
      recipeId: (map['recipe_id'] as String?) ?? '',
      recipeTitle: (map['recipe_title'] as String?) ?? '',
      servings: (map['servings'] as int?) ?? 2,
      cookedAt: (map['cooked_at'] as int?) ?? 0,
    );
  }
}

class PlannedShoppingGap {
  final String tag;
  final String displayName;
  final String emoji;
  final String category;
  final int neededMealCount;
  final List<String> recipeTitles;
  final bool isLowStock;

  const PlannedShoppingGap({
    required this.tag,
    required this.displayName,
    required this.emoji,
    required this.category,
    required this.neededMealCount,
    required this.recipeTitles,
    this.isLowStock = false,
  });
}

class DailyNutritionSummary {
  final int totalCalories;
  final int totalProtein;
  final int totalFiber;
  final int averageCleanScore;
  final int plannedCount;
  final int cookedCount;
  final double readyInPantryRatio;

  const DailyNutritionSummary({
    required this.totalCalories,
    required this.totalProtein,
    required this.totalFiber,
    required this.averageCleanScore,
    required this.plannedCount,
    required this.cookedCount,
    required this.readyInPantryRatio,
  });

  static const DailyNutritionSummary empty = DailyNutritionSummary(
    totalCalories: 0,
    totalProtein: 0,
    totalFiber: 0,
    averageCleanScore: 0,
    plannedCount: 0,
    cookedCount: 0,
    readyInPantryRatio: 0,
  );
}

class MealDateUtils {
  static const List<String> _shortWeekdays = [
    'Pzt',
    'Sal',
    'Çar',
    'Per',
    'Cum',
    'Cmt',
    'Paz',
  ];

  static const List<String> _fullWeekdays = [
    'Pazartesi',
    'Salı',
    'Çarşamba',
    'Perşembe',
    'Cuma',
    'Cumartesi',
    'Pazar',
  ];

  static const List<String> _shortMonths = [
    'Oca',
    'Şub',
    'Mar',
    'Nis',
    'May',
    'Haz',
    'Tem',
    'Ağu',
    'Eyl',
    'Eki',
    'Kas',
    'Ara',
  ];

  static DateTime startOfWeekMonday(DateTime date) {
    final normalized = DateTime(date.year, date.month, date.day);
    return normalized.subtract(Duration(days: normalized.weekday - 1));
  }

  static String toIsoDate(DateTime date) {
    final y = date.year.toString().padLeft(4, '0');
    final m = date.month.toString().padLeft(2, '0');
    final d = date.day.toString().padLeft(2, '0');
    return '$y-$m-$d';
  }

  static DateTime fromIsoDate(String isoDate) {
    final parts = isoDate.split('-');
    if (parts.length != 3) return DateTime.now();
    final y = int.tryParse(parts[0]) ?? DateTime.now().year;
    final m = int.tryParse(parts[1]) ?? DateTime.now().month;
    final d = int.tryParse(parts[2]) ?? DateTime.now().day;
    return DateTime(y, m, d);
  }

  static List<DateTime> daysOfWeek(DateTime monday) {
    final base = startOfWeekMonday(monday);
    return List<DateTime>.generate(7, (i) => base.add(Duration(days: i)));
  }

  static String weekdayShortLabel(DateTime date) =>
      _shortWeekdays[(date.weekday - 1).clamp(0, 6)];

  static String weekdayFullLabel(DateTime date) =>
      _fullWeekdays[(date.weekday - 1).clamp(0, 6)];

  static String shortDayMonth(DateTime date) =>
      '${date.day} ${_shortMonths[(date.month - 1).clamp(0, 11)]}';

  static String weekRangeLabel(DateTime monday) {
    final start = startOfWeekMonday(monday);
    final end = start.add(const Duration(days: 6));
    return '${shortDayMonth(start)} – ${shortDayMonth(end)}';
  }
}
