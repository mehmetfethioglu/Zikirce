import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/services/quran_page_repository.dart';
import '../../../../core/services/tafseer_service.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../data/islamic_book_corpus_service.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../providers/kuran_providers.dart';
import 'islamic_book_page_loader.dart';
import 'islamic_book_reader_overlays.dart';
import 'islamic_book_reader_styles.dart';
import 'islamic_book_rich_body.dart';
import 'islamic_book_rich_text_span_builder.dart';
import 'islamic_book_tafseer_cards.dart';

typedef TafseerSharePassageCallback = void Function({
  required String quoteText,
  String? arabicText,
  String? customRef,
});

/// Tek âyetlik tefsir görünümü (1..6236 global âyet indeksi).
class IslamicBookSingleAyahTafseerPage extends ConsumerWidget {
  final IslamicShelfBook book;
  final int globalAyahPage;
  final IslamicBookReaderSettings settings;
  final IslamicBookPageLoader loader;
  final LugatRecognizerPool recognizerPool;
  final LugatWordTapCallback onLugatWordTap;
  final TafseerSharePassageCallback onSharePassage;
  final ValueChanged<BookHighlightItem> onShareHighlight;

  const IslamicBookSingleAyahTafseerPage({
    super.key,
    required this.book,
    required this.globalAyahPage,
    required this.settings,
    required this.loader,
    required this.recognizerPool,
    required this.onLugatWordTap,
    required this.onSharePassage,
    required this.onShareHighlight,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = QuranAyahPageMapper.fromGlobalPage(globalAyahPage);
    final allHighlights = ref.watch(
      islamicBookAnnotationsProvider.select((s) => s.highlights),
    );
    final pageHighlights = allHighlights
        .where((h) => h.bookId == book.id && h.pageNumber == globalAyahPage)
        .toList();
    final future = loader.loadSingleAyahAndTafseer(ref, book.sourceKey, loc);

    return FutureBuilder<(QuranAyatModel?, String, TafseerEntryResult?)>(
      future: future,
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: settings.accentColor),
          );
        }
        return _TafseerLoadedContent(
          book: book,
          globalAyahPage: globalAyahPage,
          loc: loc,
          settings: settings,
          ayat: snapshot.data!.$1,
          fallbackMeal: snapshot.data!.$2,
          tafseer: snapshot.data!.$3,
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

class _TafseerLoadedContent extends ConsumerWidget {
  final IslamicShelfBook book;
  final int globalAyahPage;
  final QuranGlobalAyahLocation loc;
  final IslamicBookReaderSettings settings;
  final QuranAyatModel? ayat;
  final String fallbackMeal;
  final TafseerEntryResult? tafseer;
  final List<BookHighlightItem> pageHighlights;
  final LugatRecognizerPool recognizerPool;
  final LugatWordTapCallback onLugatWordTap;
  final TafseerSharePassageCallback onSharePassage;
  final ValueChanged<BookHighlightItem> onShareHighlight;

  const _TafseerLoadedContent({
    required this.book,
    required this.globalAyahPage,
    required this.loc,
    required this.settings,
    required this.ayat,
    required this.fallbackMeal,
    required this.tafseer,
    required this.pageHighlights,
    required this.recognizerPool,
    required this.onLugatWordTap,
    required this.onSharePassage,
    required this.onShareHighlight,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final rawArabic = ayat?.ayetText ?? '';
    final mealText =
        tafseer?.mealText.isNotEmpty == true ? tafseer!.mealText : fallbackMeal;
    final tefsirBody = tafseer?.tefsirText ?? '';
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
        TafseerHeaderBadge(
          book: book,
          globalAyahPage: globalAyahPage,
          loc: loc,
          settings: settings,
          arabicFont: arabicFont,
          onShare: () => onSharePassage(
            quoteText: mealText.isNotEmpty ? mealText : tefsirBody,
            arabicText: rawArabic,
            customRef:
                '${loc.surahName} Sûresi, ${loc.ayahId}. Âyet • ${book.shortTitle}',
          ),
        ),
        const SizedBox(height: 16),
        TafseerAyahMealCard(
          loc: loc,
          settings: settings,
          rawArabic: rawArabic,
          mealText: mealText,
          pageHighlights: pageHighlights,
          arabicFont: arabicFont,
          isBoldArabic: isBoldArabic,
          recognizerPool: recognizerPool,
          onLugatWordTap: onLugatWordTap,
        ),
        const SizedBox(height: 18),
        TafseerSectionHeading(book: book, settings: settings, tafseer: tafseer),
        const SizedBox(height: 10),
        IslamicBookRichBody(
          text: tefsirBody.isNotEmpty
              ? tefsirBody
              : 'Bu âyet-i kerîmenin tefsiri bir önceki âyet grubu bütünlüğü içinde beyan edilmiştir.',
          settings: settings,
          pageHighlights: pageHighlights,
          book: book,
          recognizerPool: recognizerPool,
          onLugatWordTap: onLugatWordTap,
        ),
        IslamicBookPageHighlightsFooter(
          book: book,
          pageNo: globalAyahPage,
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
