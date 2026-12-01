import 'package:flutter/material.dart';

import '../../../../core/services/quran_page_repository.dart';

/// Mushaf sayfasının gündüz/gece sıcak parşömen renk paleti.
class MushafPagePalette {
  final Color pageBg;
  final Color innerSheetBg;
  final Color tezhipGold;
  final Color primaryTextColor;
  final Color secondaryTextColor;
  final Color headerFooterTextColor;
  final Color waqfColor;

  const MushafPagePalette({
    required this.pageBg,
    required this.innerSheetBg,
    required this.tezhipGold,
    required this.primaryTextColor,
    required this.secondaryTextColor,
    required this.headerFooterTextColor,
    required this.waqfColor,
  });

  factory MushafPagePalette.of(bool isDark) {
    return MushafPagePalette(
      pageBg: isDark ? const Color(0xFF101317) : const Color(0xFFFBF7EE),
      innerSheetBg: isDark ? const Color(0xFF15191F) : const Color(0xFFFDFBF6),
      tezhipGold: isDark ? const Color(0xFFC5A358) : const Color(0xFFA67C2E),
      primaryTextColor:
          isDark ? const Color(0xFFF4EFE6) : const Color(0xFF261E17),
      secondaryTextColor:
          isDark ? const Color(0xFFA59E92) : const Color(0xFF6B5848),
      headerFooterTextColor:
          isDark ? const Color(0xFFD4AF37) : const Color(0xFF8C5828),
      waqfColor: isDark ? const Color(0xFFFF5252) : const Color(0xFFD32F2F),
    );
  }
}

/// Mushaf sayfa tipografi, sûre gruplama ve metin temizleme saf yardımcıları.
class MushafPageHelpers {
  static ({double baseFontSize, double lineHeight}) resolveTypography({
    required QuranPageData pageData,
    required bool isTvMode,
    required double rawBaseFontSize,
    required double rawLineHeight,
  }) {
    final totalArabicChars = pageData.quranAyats.fold<int>(
      0,
      (sum, a) => sum + a.ayetText.length,
    );
    final userFontScale = (rawBaseFontSize / 34.0).clamp(0.55, 2.2);
    final tvOptimalBase = pageData.pageNo <= 2
        ? 44.0
        : (totalArabicChars < 380
            ? 40.0
            : (totalArabicChars < 480
                ? 37.0
                : (totalArabicChars <= 610 ? 34.5 : 32.5)));
    final baseFontSize =
        isTvMode ? (tvOptimalBase * userFontScale).clamp(20.0, 72.0) : rawBaseFontSize;

    final userLineScale = (rawLineHeight / 2.0).clamp(0.65, 1.45);
    final tvOptimalLineHeight = pageData.pageNo <= 2
        ? 1.85
        : (totalArabicChars < 480 ? 1.72 : 1.66);
    final lineHeight =
        isTvMode ? (tvOptimalLineHeight * userLineScale).clamp(1.25, 2.50) : rawLineHeight;

    return (baseFontSize: baseFontSize, lineHeight: lineHeight);
  }

  static List<List<QuranAyatModel>> groupAyatsBySurah(
    List<QuranAyatModel> ayats,
  ) {
    final groups = <List<QuranAyatModel>>[];
    int currentSureId = -1;
    var currentGroup = <QuranAyatModel>[];

    for (final ayat in ayats) {
      if (ayat.sureId != currentSureId) {
        if (currentGroup.isNotEmpty) {
          groups.add(currentGroup);
          currentGroup = <QuranAyatModel>[];
        }
        currentSureId = ayat.sureId;
      }
      currentGroup.add(ayat);
    }
    if (currentGroup.isNotEmpty) {
      groups.add(currentGroup);
    }
    return groups;
  }

  static String formatTopSurahVerseInfo(QuranPageData pageData) {
    final allAyats = pageData.quranAyats;
    if (allAyats.isEmpty) return '${pageData.mealSureLabel} Sûresi';
    final firstA = allAyats.first;
    final lastA = allAyats.last;
    if (firstA.sureId == lastA.sureId) {
      if (firstA.ayetId == lastA.ayetId) {
        return '${pageData.mealSureLabel} • ${firstA.ayetId}. Âyet';
      }
      return '${pageData.mealSureLabel} • ${firstA.ayetId}-${lastA.ayetId}. Âyetler';
    }
    final startName = firstA.sure?.sureNameTurkish ?? pageData.mealSureLabel;
    final endName = lastA.sure?.sureNameTurkish ?? pageData.mealSureLabel;
    return '$startName (${firstA.ayetId}) – $endName (${lastA.ayetId})';
  }

  static String stripHtmlTags(String html) {
    return html
        .replaceAll(RegExp(r'<br\s*/?>', caseSensitive: false), '\n')
        .replaceAll(RegExp(r'</p>', caseSensitive: false), '\n\n')
        .replaceAll(RegExp(r'<[^>]*>'), '')
        .replaceAll('&nbsp;', ' ')
        .replaceAll('&quot;', '"')
        .replaceAll(RegExp(r'\n{3,}'), '\n\n')
        .trim();
  }

  static Color resolveClassicAyahBg({
    required bool isSecdeAyah,
    required bool isDark,
  }) {
    if (!isSecdeAyah) return Colors.transparent;
    return isDark
        ? const Color(0xFFB45309).withValues(alpha: 0.16)
        : const Color(0xFFF59E0B).withValues(alpha: 0.12);
  }
}
