import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/services/tafseer_service.dart';
import '../../../../core/utils/quran_word_highlighter.dart';
import '../../data/islamic_book_corpus_service.dart';
import '../../data/islamic_bookshelf_models.dart';
import 'islamic_book_reader_styles.dart';
import 'islamic_book_rich_body.dart';
import 'islamic_book_rich_text_span_builder.dart';

/// Tefsir sayfası üst sûre/âyet başlık kartı.
class TafseerHeaderBadge extends StatelessWidget {
  final IslamicShelfBook book;
  final int globalAyahPage;
  final QuranGlobalAyahLocation loc;
  final IslamicBookReaderSettings settings;
  final String arabicFont;
  final VoidCallback onShare;

  const TafseerHeaderBadge({
    super.key,
    required this.book,
    required this.globalAyahPage,
    required this.loc,
    required this.settings,
    required this.arabicFont,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: settings.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: settings.accentColor.withValues(alpha: 0.30)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${loc.surahName} Sûresi • ${loc.ayahId}. Âyet',
                  style: GoogleFonts.merriweather(
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                    color: settings.textColor,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${book.title} • Âyet #$globalAyahPage / 6236',
                  style: GoogleFonts.plusJakartaSans(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: settings.accentColor,
                  ),
                ),
              ],
            ),
          ),
          if (loc.surahArabicName.isNotEmpty)
            Text(
              QuranWordHighlighter.formatArabicTextForFont(
                loc.surahArabicName,
                arabicFont,
              ),
              style: TextStyle(
                fontFamily: arabicFont,
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: settings.accentColor,
              ),
            ),
          const SizedBox(width: 6),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Bu Âyeti Paylaş',
            icon: Icon(
              Icons.ios_share_rounded,
              size: 18,
              color: settings.accentColor,
            ),
            onPressed: onShare,
          ),
        ],
      ),
    );
  }
}

/// Tefsir sayfasındaki âyetin Arapça hattı ve meâl kutusu.
class TafseerAyahMealCard extends StatelessWidget {
  final QuranGlobalAyahLocation loc;
  final IslamicBookReaderSettings settings;
  final String rawArabic;
  final String mealText;
  final List<BookHighlightItem> pageHighlights;
  final String arabicFont;
  final bool isBoldArabic;
  final LugatRecognizerPool recognizerPool;
  final LugatWordTapCallback onLugatWordTap;

  const TafseerAyahMealCard({
    super.key,
    required this.loc,
    required this.settings,
    required this.rawArabic,
    required this.mealText,
    required this.pageHighlights,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.recognizerPool,
    required this.onLugatWordTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: settings.cardColor.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: settings.accentColor.withValues(alpha: 0.22)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (settings.showArabicText && rawArabic.isNotEmpty) ...[
            IslamicBookUnifiedArabicText(
              rawArabic: rawArabic,
              settings: settings,
              ayahNumber: loc.ayahId.toString(),
              showStopMarker: true,
            ),
            const SizedBox(height: 12),
            Divider(
              height: 1,
              color: settings.accentColor.withValues(alpha: 0.18),
            ),
            const SizedBox(height: 12),
          ],
          if (mealText.isNotEmpty)
            Text.rich(
              IslamicBookRichTextSpanBuilder.composeSpans(
                text: mealText,
                baseStyle: IslamicBookReaderStyles.resolveTurkishFont(
                  settings,
                  fontWeight: FontWeight.w600,
                ),
                pageHighlights: pageHighlights,
                settings: settings,
                arabicFontFamily: arabicFont,
                isBoldArabic: isBoldArabic,
                recognizerPool: recognizerPool,
                onLugatWordTap: onLugatWordTap,
              ),
              textAlign:
                  settings.justifyText ? TextAlign.justify : TextAlign.left,
            ),
        ],
      ),
    );
  }
}

/// Tefsir izahı bölüm başlığı satırı.
class TafseerSectionHeading extends StatelessWidget {
  final IslamicShelfBook book;
  final IslamicBookReaderSettings settings;
  final TafseerEntryResult? tafseer;

  const TafseerSectionHeading({
    super.key,
    required this.book,
    required this.settings,
    required this.tafseer,
  });

  @override
  Widget build(BuildContext context) {
    final heading = tafseer != null && tafseer!.isVerseRange
        ? '${book.shortTitle} (${tafseer!.rangeLabel} Tefsiri)'
        : '${book.shortTitle} İzahı';
    return Row(
      children: [
        Container(
          width: 4,
          height: 16,
          decoration: BoxDecoration(
            color: settings.accentColor,
            borderRadius: BorderRadius.circular(2),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            heading,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
              color: settings.accentColor,
            ),
          ),
        ),
      ],
    );
  }
}
