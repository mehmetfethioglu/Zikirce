import 'kiler_catalog_pantry_and_produce.dart';
import 'kiler_catalog_specialty.dart';
import 'kiler_catalog_staples.dart';
import 'quick_ingredient_template.dart';

/// Curated catalog of quick-add pantry ingredient templates and tag lookups.
class QuickIngredientCatalog {
  static const List<String> categories = [
    'Sebze & Meyve',
    'Et, Tavuk & Yumurta',
    'Süt & Kahvaltılık',
    'Bakliyat & Tahıl',
    'Sos, Yağ & Baharat',
  ];

  static const List<QuickIngredientTemplate> templates = [
    ...kilerStaplesTemplates,
    ...kilerPantryAndProduceTemplates,
    ...kilerSpecialtyTemplates,
  ];

  static QuickIngredientTemplate? findByTag(String tag) {
    for (final tpl in templates) {
      if (tpl.tag == tag) return tpl;
    }
    return null;
  }

  static String displayNameForTag(String tag) {
    final tpl = findByTag(tag);
    if (tpl != null) return tpl.name;
    return tag.replaceAll('_', ' ');
  }
}
