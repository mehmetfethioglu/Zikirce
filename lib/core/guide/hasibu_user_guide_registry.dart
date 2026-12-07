import '../utils/turkish_search.dart';
import 'hasibu_user_guide_models.dart';
import 'hasibu_user_guide_registry_pdks.dart';
import 'hasibu_user_guide_registry_settings.dart';

/// Hasibu sayfalarının merkezi Kullanım Kılavuzu kayıt defteri (OCP Registry).
class HasibuUserGuideRegistry {
  const HasibuUserGuideRegistry._();

  static const List<HasibuUserGuideSection> allSections =
      <HasibuUserGuideSection>[
    ...hasibuPdksGuideSections,
    ...hasibuSettingsGuideSections,
  ];

  /// Verilen [id] ile eşleşen kılavuz kaydını döndürür; yoksa `null`.
  static HasibuUserGuideSection? findById(String id) {
    for (final section in allSections) {
      if (section.id == id) return section;
    }
    return null;
  }

  /// Sayfa kimliğine karşılık gelen kılavuzu döndürür; bulunamazsa ilk kayda döner.
  static HasibuUserGuideSection resolveForTopic(String? topicId) {
    if (topicId != null && topicId.trim().isNotEmpty) {
      final exact = findById(topicId.trim());
      if (exact != null) return exact;
    }
    return allSections.first;
  }

  /// Başlık, özet, amaç, içerik maddeleri ve adımlar içinde Türkçe karakter duyarsız arama yapar.
  static List<HasibuUserGuideSection> search(
    String query, {
    HasibuGuideCategory? category,
  }) {
    final normalized = normalizeTurkishSearch(query);
    return allSections.where((section) {
      if (category != null && section.category != category) return false;
      if (normalized.isEmpty) return true;
      if (matchesTurkishSearch(section.title, normalized) ||
          matchesTurkishSearch(section.shortSummary, normalized) ||
          matchesTurkishSearch(section.purpose, normalized) ||
          matchesTurkishSearch(section.category.label, normalized)) {
        return true;
      }
      for (final item in section.whatIsHere) {
        if (matchesTurkishSearch(item, normalized)) return true;
      }
      for (final step in section.howToUseSteps) {
        if (matchesTurkishSearch(step, normalized)) return true;
      }
      for (final tip in section.tips) {
        if (matchesTurkishSearch(tip, normalized)) return true;
      }
      return false;
    }).toList(growable: false);
  }

  /// Verilen kılavuz listesini kategori sırasına göre gruplar.
  static Map<HasibuGuideCategory, List<HasibuUserGuideSection>> groupByCategory(
    List<HasibuUserGuideSection> sections,
  ) {
    final grouped = <HasibuGuideCategory, List<HasibuUserGuideSection>>{};
    for (final category in HasibuGuideCategory.values) {
      final items = sections
          .where((s) => s.category == category)
          .toList(growable: false);
      if (items.isNotEmpty) {
        grouped[category] = items;
      }
    }
    return grouped;
  }
}
