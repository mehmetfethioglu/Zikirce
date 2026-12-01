import '../../../core/services/quran_page_repository.dart';

/// Target scope kind for Kelime Takipli Dinleme / Talim sessions.
enum TalimTargetType { page, surah, juz, ashr }

/// Queue item metadata (verse index, besmele marker, repeat index).
class TalimPlaylistItemMeta {
  final int verseIndex;
  final bool isBesmele;
  final int repeatIteration;

  const TalimPlaylistItemMeta({
    required this.verseIndex,
    required this.isBesmele,
    this.repeatIteration = 0,
  });
}

/// Selection result returned by TalimSelectionBottomSheet.
class TalimSelectionResult {
  final TalimTargetType type;
  final int id; // pageNumber, surahId, or juzNumber
  final String title;
  final int? startAyah;
  final int? endAyah;
  final String? customTitle;

  const TalimSelectionResult({
    required this.type,
    required this.id,
    required this.title,
    this.startAyah,
    this.endAyah,
    this.customTitle,
  });
}

/// Loaded verses and corresponding meal lookup table for a talim session.
class LoadedTalimVerses {
  final List<QuranAyatModel> verses;
  final Map<String, String> meals;

  const LoadedTalimVerses({
    required this.verses,
    required this.meals,
  });
}
