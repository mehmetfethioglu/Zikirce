import '../../../../core/database/app_database.dart';
import '../../../../core/database/zikir_seed_data.dart';
import '../../../../core/localization/app_localizations.dart';

/// Shared pure layout & filtering helpers for Zikir cards.
class ZikirCardStyleHelper {
  const ZikirCardStyleHelper._();

  static List<String> getCategories(AppLocalizations l10n) => [
        l10n.translate('ZikirList_CatAll'),
        l10n.translate('ZikirList_CatFavorites'),
        l10n.translate('ZikirList_CatHadith'),
        l10n.translate('ZikirList_CatEsma'),
        l10n.translate('ZikirList_CatDuas'),
        l10n.translate('ZikirList_CatCustom'),
      ];

  static List<Zikir> filterAndSort({
    required List<Zikir> zikirs,
    required int selectedCategoryIndex,
    required String searchQuery,
  }) {
    final q = searchQuery.trim().toLowerCase();
    return ZikirSeedData.sortBySeedOrder(
      zikirs.where((z) {
        final lowerCat = z.category.toLowerCase();
        final matchesCat = selectedCategoryIndex == 0 ||
            (selectedCategoryIndex == 1 && z.isFavorite) ||
            (selectedCategoryIndex == 2 &&
                (lowerCat.contains('hadis') || lowerCat.contains('hadith'))) ||
            (selectedCategoryIndex == 3 &&
                (lowerCat.contains('esma') || lowerCat.contains('asma'))) ||
            (selectedCategoryIndex == 4 &&
                (lowerCat.contains('dua') || lowerCat.contains('prayer'))) ||
            (selectedCategoryIndex == 5 &&
                (lowerCat.contains('özel') || lowerCat.contains('custom')));
        final matchesQuery = q.isEmpty ||
            z.name.toLowerCase().contains(q) ||
            (z.arabic != null && z.arabic!.contains(q));
        return matchesCat && matchesQuery;
      }).toList(),
    );
  }

  static double resolveArabicFontSize(String arabicText, bool isExpanded) {
    final len = arabicText.trim().length;
    final double baseSize;
    if (len <= 22) {
      baseSize = 42.0;
    } else if (len <= 48) {
      baseSize = 36.0;
    } else if (len <= 95) {
      baseSize = 30.0;
    } else if (len <= 160) {
      baseSize = 25.0;
    } else {
      baseSize = 22.0;
    }
    return isExpanded ? (baseSize * 0.82).clamp(20.0, 32.0) : baseSize;
  }

  static String getVirtueSectionTitle(String category, AppLocalizations l10n) {
    final lowerCat = category.toLowerCase();
    final isDuaCat = lowerCat.contains('dua') || lowerCat.contains('prayer');
    final isEsmaCat = lowerCat.contains('esma') || lowerCat.contains('asma');
    if (l10n.isTurkish) {
      if (isDuaCat) return 'Âyet Meâli & Kaynak';
      if (isEsmaCat) return 'İsmin Mânâsı & Fazileti';
      return 'Sahih Hadis-i Şerif & Fazileti';
    }
    if (isDuaCat) return 'Verse Meaning & Source';
    if (isEsmaCat) return 'Meaning & Virtues';
    return 'Authentic Hadith & Virtues';
  }
}
