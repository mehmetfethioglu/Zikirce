import '../kiler_core_models.dart';

/// Metadata template for a quick-add or unbarcoded pantry ingredient.
class QuickIngredientTemplate {
  final String tag;
  final String name;
  final String emoji;
  final String category;
  final StorageZone defaultZone;
  final int defaultShelfDays;
  final String defaultUnit;
  final int defaultHealthScore;
  final List<String> keywords;

  const QuickIngredientTemplate({
    required this.tag,
    required this.name,
    required this.emoji,
    required this.category,
    required this.defaultZone,
    required this.defaultShelfDays,
    required this.defaultUnit,
    this.defaultHealthScore = 95,
    this.keywords = const [],
  });
}
