import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/islamic_book_corpus_service.dart';
import '../../data/islamic_bookshelf_models.dart';

/// Külliyat okuyucu tipografi, lügat vurgu rengi ve sayfa etiket yardımcıları.
class IslamicBookReaderStyles {
  const IslamicBookReaderStyles._();

  static TextStyle resolveTurkishFont(
    IslamicBookReaderSettings settings, {
    double? fontSize,
    FontWeight fontWeight = FontWeight.w400,
    Color? color,
    double? height,
  }) {
    final sz = fontSize ?? settings.turkishFontSize;
    final h = height ?? settings.lineHeight;
    final c = color ?? settings.textColor;

    switch (settings.fontFamily) {
      case 'Lora':
        return GoogleFonts.lora(
          fontSize: sz,
          fontWeight: fontWeight,
          color: c,
          height: h,
        );
      case 'Crimson Pro':
        return GoogleFonts.crimsonPro(
          fontSize: sz + 1.0,
          fontWeight: fontWeight,
          color: c,
          height: h,
        );
      case 'Plus Jakarta Sans':
        return GoogleFonts.plusJakartaSans(
          fontSize: sz - 0.5,
          fontWeight: fontWeight,
          color: c,
          height: h,
        );
      case 'Merriweather':
      default:
        return GoogleFonts.merriweather(
          fontSize: sz - 0.5,
          fontWeight: fontWeight,
          color: c,
          height: h,
        );
    }
  }

  /// Tema indeksine göre göz yormayan sıcak kehribar/bakır lügat rengi.
  static Color resolveLugatWordColor(IslamicBookReaderSettings settings) {
    switch (settings.themeIndex) {
      case 0:
        return const Color(0xFFB5652B); // Parşömen sıcak bakır/kehribar
      case 1:
        return const Color(0xFFA85720); // Klasik Sahife tok kehribar/bronz
      case 2:
        return const Color(0xFFE59852); // Safir Gece parlak sıcak kehribar
      case 3:
        return const Color(0xFFE8A856); // Zümrüt altın kehribar
      case 4:
        return const Color(0xFFEDA658); // AMOLED sıcak altın kehribar
      default:
        return const Color(0xFFB5652B);
    }
  }

  static String pageCounterSubtitle(IslamicShelfBook book, int currentPage) {
    final safeTotal = book.totalPages > 0 ? book.totalPages : 1;
    final progressPct = ((currentPage / safeTotal) * 100).round().clamp(1, 100);

    if (book.category == IslamicBookCategory.tafseer) {
      final loc = QuranAyahPageMapper.fromGlobalPage(currentPage);
      return '${loc.surahName} ${loc.ayahId}. Âyet • $currentPage / ${book.totalPages} (%$progressPct)';
    }
    return 'Sayfa $currentPage / ${book.totalPages} • %$progressPct Okundu';
  }

  static String pageReferenceLabel(
    IslamicShelfBook book,
    int pageNo, {
    IslamicBookPageData? cachedCorpusPage,
  }) {
    if (book.category == IslamicBookCategory.tafseer) {
      final loc = QuranAyahPageMapper.fromGlobalPage(pageNo);
      return '${book.shortTitle} • ${loc.surahName} Sûresi, ${loc.ayahId}. Âyet';
    }
    if (cachedCorpusPage != null && cachedCorpusPage.chapterTitle.isNotEmpty) {
      return '${book.shortTitle} • ${cachedCorpusPage.chapterTitle} (s. $pageNo)';
    }
    return '${book.shortTitle} • Sayfa $pageNo';
  }
}
