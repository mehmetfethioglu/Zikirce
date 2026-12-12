/// Top-level mode of the Yemek & Tarifler module.
enum YemekModuleMode {
  explore('📖 Tarif Keşfet'),
  mealList('📅 Yemek Listem');

  final String label;
  const YemekModuleMode(this.label);
}

/// Filter tabs for exploring recipes.
enum RecipeFilterTab {
  all('Tümü'),
  readyNow('Hemen Pişir (%100)'),
  wasteSaver('İsraf Önleyici ⏳'),
  almostReady('1-2 Eksikli'),
  quick('Pratik (<20 dk)'),
  highProtein('Yüksek Protein 💪'),
  favorites('Favorilerim ❤️'),
  custom('Özel Tariflerim 📝');

  final String label;
  const RecipeFilterTab(this.label);
}

enum RecipeDifficulty {
  easy('Kolay'),
  medium('Orta'),
  chef('Özenli');

  final String label;
  const RecipeDifficulty(this.label);

  static RecipeDifficulty fromName(String? name) {
    for (final d in RecipeDifficulty.values) {
      if (d.name == name) return d;
    }
    return RecipeDifficulty.easy;
  }
}

enum CookingMethod {
  pot('pot', 'Tencere', '🍲'),
  oven('oven', 'Fırın (Kızartmasız)', '🔥'),
  pan('pan', 'Tava / Sote', '🍳'),
  raw('raw', 'Çiğ / Pratik', '🥗'),
  blender('blender', 'Blender', '🥣');

  final String code;
  final String label;
  final String emoji;
  const CookingMethod(this.code, this.label, this.emoji);

  static CookingMethod fromCode(String? code) {
    for (final m in CookingMethod.values) {
      if (m.code == code || m.name == code) return m;
    }
    return CookingMethod.pot;
  }
}

enum MealSlot {
  breakfast('BREAKFAST', 'Kahvaltı', '🍳'),
  soupStarter('SOUP_STARTER', 'Çorba & Başlangıç', '🥣'),
  mainCourse('MAIN_COURSE', 'Ana Yemek', '🍲'),
  sideSnack('SIDE_SNACK', 'Salata / Ara Öğün', '🥗');

  final String dbCode;
  final String label;
  final String emoji;
  const MealSlot(this.dbCode, this.label, this.emoji);

  static MealSlot fromDb(String? code) {
    for (final s in MealSlot.values) {
      if (s.dbCode == code || s.name == code) return s;
    }
    return MealSlot.mainCourse;
  }
}

/// Dynamic time-of-day window used to prioritize contextually relevant recipes.
enum RecipeDaypart {
  morning('🌅', 'Sabah Vakti', 'Kahvaltılıklar öncelikli'),
  lunch('☀️', 'Öğle Vakti', 'Yemekler & çorbalar öncelikli'),
  dinner('🌇', 'Akşam Yemeği', 'Ana yemekler & çorbalar öncelikli'),
  lateNight('🌙', 'Gece Vakti', 'Hafif & pratik tarifler öncelikli');

  final String emoji;
  final String label;
  final String sortHint;
  const RecipeDaypart(this.emoji, this.label, this.sortHint);

  static RecipeDaypart fromDateTime(DateTime now) {
    final int hour = now.hour;
    if (hour >= 5 && hour < 12) return RecipeDaypart.morning;
    if (hour >= 12 && hour < 16) return RecipeDaypart.lunch;
    if (hour >= 16 && hour < 22) return RecipeDaypart.dinner;
    return RecipeDaypart.lateNight;
  }
}

enum MealPlanPreset {
  zeroWasteSmart(
    'İsraf Önleyici Kiler',
    '⏳',
    'Dolapta tazeliği yaklaşan ve evde olan malzemeleri ilk günlerde değerlendirir',
  ),
  cleanFamilyBalanced(
    'Dengeli Temiz Aile',
    '🏡',
    'Çorba, sebze, bakliyat ve et dengeli geleneksel ev menüsü',
  ),
  highProteinFit(
    'Yüksek Protein & Fit',
    '💪',
    'Yüksek proteinli, düşük glisemik indeksli temiz öğünler',
  ),
  quickWeekdays(
    'Pratik Hafta İçi',
    '⚡',
    'Hafta içi 25 dk altı hızlı ve sağlıklı tarifler',
  ),
  regionalAnatolianTour(
    '7 Bölge Yöresel Sofra',
    '🗺️',
    'Haftanın 7 günü Türkiye\'nin 7 bölgesinden kiler uyumlu yöresel menü',
  );

  final String label;
  final String emoji;
  final String description;
  const MealPlanPreset(this.label, this.emoji, this.description);
}

/// Measured recipe ingredient with dynamic portion scaling.
class RecipeIngredient {
  final String tag;
  final String name;
  final double amount;
  final String unit;
  final bool isOptional;
  final bool isPantryStaple;

  const RecipeIngredient({
    required this.tag,
    required this.name,
    required this.amount,
    required this.unit,
    this.isOptional = false,
    this.isPantryStaple = false,
  });

  double scaledAmount(int targetServings, int baseServings) {
    final safeBase = baseServings <= 0 ? 1 : baseServings;
    final safeTarget = targetServings <= 0 ? 1 : targetServings;
    return (amount * safeTarget) / safeBase;
  }

  String scaledLabel(int targetServings, int baseServings) {
    final val = scaledAmount(targetServings, baseServings);
    final formatted = _formatAmount(val);
    final cleanUnit = unit.trim();
    if (cleanUnit.isEmpty) {
      return '$formatted $name'.trim();
    }
    return '$formatted $cleanUnit $name'.trim();
  }

  static String _formatAmount(double value) {
    if (value <= 0) return '1';
    final roundedQuarter = (value * 4).round() / 4.0;
    final intPart = roundedQuarter.floor();
    final frac = roundedQuarter - intPart;

    String? fracSymbol;
    if ((frac - 0.25).abs() < 0.05) {
      fracSymbol = '¼';
    } else if ((frac - 0.5).abs() < 0.05) {
      fracSymbol = '½';
    } else if ((frac - 0.75).abs() < 0.05) {
      fracSymbol = '¾';
    }

    if (frac < 0.05) {
      return '$intPart';
    }
    if (frac > 0.95) {
      return '${intPart + 1}';
    }
    if (fracSymbol != null) {
      return intPart == 0 ? fracSymbol : '$intPart $fracSymbol';
    }
    return value.toStringAsFixed(1).replaceAll('.', ',');
  }

  Map<String, dynamic> toMap() => {
        'tag': tag,
        'name': name,
        'amount': amount,
        'unit': unit,
        'isOptional': isOptional,
        'isPantryStaple': isPantryStaple,
      };

  factory RecipeIngredient.fromMap(Map<String, dynamic> map) {
    return RecipeIngredient(
      tag: (map['tag'] as String?) ?? '',
      name: (map['name'] as String?) ?? '',
      amount: ((map['amount'] as num?) ?? 1).toDouble(),
      unit: (map['unit'] as String?) ?? 'Adet',
      isOptional: (map['isOptional'] as bool?) ?? false,
      isPantryStaple: (map['isPantryStaple'] as bool?) ?? false,
    );
  }
}
