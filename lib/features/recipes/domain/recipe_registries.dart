import 'recipe_enums.dart';

/// Geographical region metadata for Türkiye's 7 regional cuisines.
class TurkishRegionMeta {
  final String id;
  final String label;
  final String shortLabel;
  final String emoji;
  final String subtitle;

  const TurkishRegionMeta({
    required this.id,
    required this.label,
    required this.shortLabel,
    required this.emoji,
    required this.subtitle,
  });
}

/// OCP registry for Türkiye's 7 geographical cuisines + common Anatolian home kitchen.
class TurkishRegionRegistry {
  static const String all = 'tum_turler';
  static const String marmara = 'marmara';
  static const String ege = 'ege';
  static const String akdeniz = 'akdeniz';
  static const String icAnadolu = 'ic_anadolu';
  static const String karadeniz = 'karadeniz';
  static const String doguAnadolu = 'dogu_anadolu';
  static const String guneydogu = 'guneydogu';
  static const String tumTurkiye = 'tum_turkiye';

  static const List<TurkishRegionMeta> sevenRegions = [
    TurkishRegionMeta(
      id: marmara,
      label: 'Marmara Bölgesi',
      shortLabel: 'Marmara',
      emoji: '🏰',
      subtitle: 'Saray mutfağı, Bursa, Trakya & zeytinyağlılar',
    ),
    TurkishRegionMeta(
      id: ege,
      label: 'Ege Bölgesi',
      shortLabel: 'Ege',
      emoji: '🫒',
      subtitle: 'Enginar, zeytinyağlı sebzeler & İzmir-Bodrum klasikleri',
    ),
    TurkishRegionMeta(
      id: akdeniz,
      label: 'Akdeniz Bölgesi',
      shortLabel: 'Akdeniz',
      emoji: '🍊',
      subtitle: 'Tahinli piyaz, Hatay-Adana-Mersin yöresel sofrası',
    ),
    TurkishRegionMeta(
      id: icAnadolu,
      label: 'İç Anadolu Bölgesi',
      shortLabel: 'İç Anadolu',
      emoji: '🌾',
      subtitle: 'Kayseri mantısı, Ankara tava, bakliyat & erişte',
    ),
    TurkishRegionMeta(
      id: karadeniz,
      label: 'Karadeniz Bölgesi',
      shortLabel: 'Karadeniz',
      emoji: '🌊',
      subtitle: 'Kuymak, karalahana, hamsili pilav & yayla lezzetleri',
    ),
    TurkishRegionMeta(
      id: doguAnadolu,
      label: 'Doğu Anadolu Bölgesi',
      shortLabel: 'Doğu Anadolu',
      emoji: '🏔️',
      subtitle: 'Ayran aşı, dövme keşkek, Harput & yayla aşları',
    ),
    TurkishRegionMeta(
      id: guneydogu,
      label: 'Güneydoğu Anadolu',
      shortLabel: 'Güneydoğu',
      emoji: '🌶️',
      subtitle: 'Gaziantep-Urfa-Mardin şifa çorbaları, köz & kebaplar',
    ),
  ];

  static const List<TurkishRegionMeta> allRegions = [
    ...sevenRegions,
    TurkishRegionMeta(
      id: tumTurkiye,
      label: 'Ortak Ev Mutfağı',
      shortLabel: 'Ev Klasikleri',
      emoji: '🇹🇷',
      subtitle: 'Türkiye genelinde günlük pişen pratik sağlıklı tarifler',
    ),
  ];

  static TurkishRegionMeta? findById(String? regionId) {
    if (regionId == null || regionId.isEmpty) return null;
    for (final region in allRegions) {
      if (region.id == regionId) return region;
    }
    return null;
  }

  static bool matchesRegion(String recipeRegionId, String? selectedRegionId) {
    if (selectedRegionId == null ||
        selectedRegionId.isEmpty ||
        selectedRegionId == all) {
      return true;
    }
    return recipeRegionId == selectedRegionId;
  }
}

class RecipeCategoryMeta {
  final String id;
  final String label;
  final String emoji;
  final String shortLabel;

  const RecipeCategoryMeta({
    required this.id,
    required this.label,
    required this.emoji,
    required this.shortLabel,
  });
}

/// OCP registry of all 7 standard Kilerce recipe categories.
class RecipeCategoryRegistry {
  static const String breakfast = 'Kahvaltı & Pratik';
  static const String soup = 'Çorba';
  static const String meatFish = 'Et, Tavuk & Balık';
  static const String vegOliveOil = 'Sebze & Zeytinyağlı';
  static const String legumesGrains = 'Bakliyat & Pilav';
  static const String saladMeze = 'Salata & Meze';
  static const String healthyDessertKids = 'Sağlıklı Tatlı & Çocuk';

  static const List<RecipeCategoryMeta> categories = [
    RecipeCategoryMeta(
      id: breakfast,
      label: breakfast,
      emoji: '🍳',
      shortLabel: 'Kahvaltı',
    ),
    RecipeCategoryMeta(
      id: soup,
      label: soup,
      emoji: '🥣',
      shortLabel: 'Çorba',
    ),
    RecipeCategoryMeta(
      id: meatFish,
      label: meatFish,
      emoji: '🍗',
      shortLabel: 'Et & Balık',
    ),
    RecipeCategoryMeta(
      id: vegOliveOil,
      label: vegOliveOil,
      emoji: '🥬',
      shortLabel: 'Sebze',
    ),
    RecipeCategoryMeta(
      id: legumesGrains,
      label: legumesGrains,
      emoji: '🫘',
      shortLabel: 'Bakliyat',
    ),
    RecipeCategoryMeta(
      id: saladMeze,
      label: saladMeze,
      emoji: '🥗',
      shortLabel: 'Salata',
    ),
    RecipeCategoryMeta(
      id: healthyDessertKids,
      label: healthyDessertKids,
      emoji: '🍯',
      shortLabel: 'Tatlı & Çocuk',
    ),
  ];

  static RecipeCategoryMeta? findById(String? category) {
    if (category == null) return null;
    for (final c in categories) {
      if (c.id == category) return c;
    }
    return null;
  }

  static bool matchesCategory(String recipeCategory, String? filterCategory) {
    if (filterCategory == null || filterCategory.isEmpty) return true;
    if (recipeCategory == filterCategory) return true;
    // Backward compatibility if any older caller passes 'Et & Tavuk'
    if (filterCategory == 'Et & Tavuk' && recipeCategory == meatFish) {
      return true;
    }
    if (filterCategory == meatFish && recipeCategory == 'Et & Tavuk') {
      return true;
    }
    return false;
  }
}

/// Minimal contract required by [RecipeDaypartRegistry] to keep the domain DAG acyclic.
abstract interface class DaypartScorableRecipe {
  String get category;
  List<MealSlot> get mealSlots;
  int get totalMinutes;
}

/// OCP strategy registry scoring recipe suitability for each [RecipeDaypart].
class RecipeDaypartRegistry {
  static bool _isBreakfast(DaypartScorableRecipe r) =>
      r.category == RecipeCategoryRegistry.breakfast ||
      r.mealSlots.contains(MealSlot.breakfast);

  static bool _isMainMeal(DaypartScorableRecipe r) =>
      r.mealSlots.contains(MealSlot.mainCourse) ||
      r.category == RecipeCategoryRegistry.meatFish ||
      r.category == RecipeCategoryRegistry.vegOliveOil ||
      r.category == RecipeCategoryRegistry.legumesGrains;

  static bool _isSoup(DaypartScorableRecipe r) =>
      r.mealSlots.contains(MealSlot.soupStarter) ||
      r.category == RecipeCategoryRegistry.soup;

  static bool _isLightOrSide(DaypartScorableRecipe r) =>
      r.mealSlots.contains(MealSlot.sideSnack) ||
      r.category == RecipeCategoryRegistry.saladMeze;

  static bool _isDessert(DaypartScorableRecipe r) =>
      r.category == RecipeCategoryRegistry.healthyDessertKids;

  static final Map<RecipeDaypart, int Function(DaypartScorableRecipe)>
      _scorers = {
    RecipeDaypart.morning: (r) =>
        _isBreakfast(r) ? 3 : (_isLightOrSide(r) || _isSoup(r) ? 1 : 0),
    RecipeDaypart.lunch: (r) => !_isBreakfast(r) && (_isMainMeal(r) || _isSoup(r))
        ? 3
        : (_isLightOrSide(r) ? 2 : (_isDessert(r) ? 1 : 0)),
    RecipeDaypart.dinner: (r) =>
        !_isBreakfast(r) && (_isMainMeal(r) || _isSoup(r))
            ? 3
            : (_isLightOrSide(r) ? 2 : (_isDessert(r) ? 1 : 0)),
    RecipeDaypart.lateNight: (r) =>
        _isSoup(r) || _isLightOrSide(r) || _isBreakfast(r) || r.totalMinutes <= 20
            ? 3
            : (_isDessert(r) ? 2 : 1),
  };

  static int priorityForRecipe(
    DaypartScorableRecipe recipe,
    RecipeDaypart daypart,
  ) {
    final scorer = _scorers[daypart] ?? _scorers[RecipeDaypart.dinner]!;
    return scorer(recipe);
  }
}
