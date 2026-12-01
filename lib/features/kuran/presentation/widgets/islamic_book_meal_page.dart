import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../../core/services/quran_page_repository.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../providers/kuran_providers.dart';
import 'islamic_book_page_loader.dart';
import 'islamic_book_reader_overlays.dart';
import 'islamic_book_reader_styles.dart';
import 'islamic_book_rich_body.dart';
import 'islamic_book_rich_text_span_builder.dart';

typedef MealSharePassageCallback = void Function({
  required String quoteText,
  String? arabicText,
  String? customRef,
});

/// Kur'ân Meâli kategorisindeki kitapların Mushaf sayfa görünümü.
class IslamicBookQuranMealPage extends ConsumerWidget {
  final IslamicShelfBook book;
  final int pageNo;
  final IslamicBookReaderSettings settings;
  final IslamicBookPageLoader loader;
  final LugatRecognizerPool recognizerPool;
  final LugatWordTapCallback onLugatWordTap;
  final MealSharePassageCallback onSharePassage;
  final ValueChanged<BookHighlightItem> onShareHighlight;

  const IslamicBookQuranMealPage({
    super.key,
    required this.book,
    required this.pageNo,
    required this.settings,
    required this.loader,
    required this.recognizerPool,
    required this.onLugatWordTap,
    required this.onSharePassage,
    required this.onShareHighlight,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final allHighlights = ref.watch(
      islamicBookAnnotationsProvider.select((s) => s.highlights),
    );
    final pageHighlights = allHighlights
        .where((h) => h.bookId == book.id && h.pageNumber == pageNo)
        .toList();

    return FutureBuilder<(QuranPageData, Map<String, String>)>(
      future: loader.loadQuranMealPageData(ref, pageNo, book.sourceKey),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: settings.accentColor),
          );
        }
        final pageContent = snapshot.data!.$1;
        final resolvedMeals = snapshot.data!.$2;
        if (pageContent.quranAyats.isEmpty) {
          return const Center(child: Text('Sayfa verisi bulunamadı.'));
        }
        return _MealLoadedListView(
          book: book,
          pageNo: pageNo,
          pageContent: pageContent,
          resolvedMeals: resolvedMeals,
          settings: settings,
          pageHighlights: pageHighlights,
          recognizerPool: recognizerPool,
          onLugatWordTap: onLugatWordTap,
          onSharePassage: onSharePassage,
          onShareHighlight: onShareHighlight,
        );
      },
    );
  }
}

class _MealLoadedListView extends ConsumerWidget {
  final IslamicShelfBook book;
  final int pageNo;
  final QuranPageData pageContent;
  final Map<String, String> resolvedMeals;
  final IslamicBookReaderSettings settings;
  final List<BookHighlightItem> pageHighlights;
  final LugatRecognizerPool recognizerPool;
  final LugatWordTapCallback onLugatWordTap;
  final MealSharePassageCallback onSharePassage;
  final ValueChanged<BookHighlightItem> onShareHighlight;

  const _MealLoadedListView({
    required this.book,
    required this.pageNo,
    required this.pageContent,
    required this.resolvedMeals,
    required this.settings,
    required this.pageHighlights,
    required this.recognizerPool,
    required this.onLugatWordTap,
    required this.onSharePassage,
    required this.onShareHighlight,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ayats = pageContent.quranAyats;
    final firstSurahName =
        ayats.first.sure?.sureNameTurkish ?? 'Sûre ${ayats.first.sureId}';
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);

    return ListView(
      padding: EdgeInsets.fromLTRB(
        settings.horizontalMargin,
        16,
        settings.horizontalMargin,
        40,
      ),
      children: [
        _MealPageHeaderBanner(
          surahTitle: '$firstSurahName Sûresi',
          cuzSubtitle: '${pageContent.cuzNo}. Cüz • Sayfa $pageNo',
          settings: settings,
        ),
        const SizedBox(height: 16),
        for (final ayat in ayats)
          _MealAyahItemCard(
            book: book,
            ayat: ayat,
            mealText: resolvedMeals['${ayat.sureId}:${ayat.ayetId}'] ?? '',
            settings: settings,
            pageHighlights: pageHighlights,
            arabicFont: arabicFont,
            isBoldArabic: isBoldArabic,
            recognizerPool: recognizerPool,
            onLugatWordTap: onLugatWordTap,
            onSharePassage: onSharePassage,
          ),
        IslamicBookPageHighlightsFooter(
          book: book,
          pageNo: pageNo,
          settings: settings,
          quoteTextStyle: IslamicBookReaderStyles.resolveTurkishFont(
            settings,
            fontSize: settings.turkishFontSize - 2.0,
          ),
          onShareHighlight: onShareHighlight,
        ),
      ],
    );
  }
}

class _MealPageHeaderBanner extends StatelessWidget {
  final String surahTitle;
  final String cuzSubtitle;
  final IslamicBookReaderSettings settings;

  const _MealPageHeaderBanner({
    required this.surahTitle,
    required this.cuzSubtitle,
    required this.settings,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: settings.cardColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: settings.accentColor.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            surahTitle,
            style: GoogleFonts.merriweather(
              fontSize: 13.5,
              fontWeight: FontWeight.w700,
              color: settings.textColor,
            ),
          ),
          Text(
            cuzSubtitle,
            style: GoogleFonts.plusJakartaSans(
              fontSize: 11.5,
              fontWeight: FontWeight.w700,
              color: settings.accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _MealAyahItemCard extends StatelessWidget {
  final IslamicShelfBook book;
  final QuranAyatModel ayat;
  final String mealText;
  final IslamicBookReaderSettings settings;
  final List<BookHighlightItem> pageHighlights;
  final String arabicFont;
  final bool isBoldArabic;
  final LugatRecognizerPool recognizerPool;
  final LugatWordTapCallback onLugatWordTap;
  final MealSharePassageCallback onSharePassage;

  const _MealAyahItemCard({
    required this.book,
    required this.ayat,
    required this.mealText,
    required this.settings,
    required this.pageHighlights,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.recognizerPool,
    required this.onLugatWordTap,
    required this.onSharePassage,
  });

  @override
  Widget build(BuildContext context) {
    final surahName = ayat.sure?.sureNameTurkish ?? 'Sûre ${ayat.sureId}';

    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Container(
        padding: EdgeInsets.all(settings.isFlowingBookLayout ? 4 : 14),
        decoration: settings.isFlowingBookLayout
            ? null
            : BoxDecoration(
                color: settings.cardColor,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: settings.accentColor.withValues(alpha: 0.20),
                ),
              ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (settings.showArabicText && ayat.ayetText.trim().isNotEmpty) ...[
              IslamicBookUnifiedArabicText(
                rawArabic: ayat.ayetText,
                settings: settings,
                ayahNumber: ayat.ayetId.toString(),
                showStopMarker: true,
              ),
              const SizedBox(height: 8),
            ],
            Text.rich(
              TextSpan(
                children: [
                  TextSpan(
                    text: '[${ayat.ayetId}] ',
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: settings.turkishFontSize - 1.5,
                      fontWeight: FontWeight.w800,
                      color: settings.accentColor,
                    ),
                  ),
                  IslamicBookRichTextSpanBuilder.composeSpans(
                    text: mealText,
                    baseStyle: IslamicBookReaderStyles.resolveTurkishFont(settings),
                    pageHighlights: pageHighlights,
                    settings: settings,
                    arabicFontFamily: arabicFont,
                    isBoldArabic: isBoldArabic,
                    recognizerPool: recognizerPool,
                    onLugatWordTap: onLugatWordTap,
                  ),
                ],
              ),
              textAlign: settings.justifyText ? TextAlign.justify : TextAlign.left,
            ),
            Align(
              alignment: Alignment.centerRight,
              child: IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Âyeti Paylaş',
                icon: Icon(
                  Icons.ios_share_rounded,
                  size: 15,
                  color: settings.accentColor.withValues(alpha: 0.75),
                ),
                onPressed: () => onSharePassage(
                  quoteText: mealText,
                  arabicText: ayat.ayetText,
                  customRef:
                      '$surahName Sûresi, ${ayat.ayetId}. Âyet • ${book.shortTitle}',
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
