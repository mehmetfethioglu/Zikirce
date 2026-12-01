import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../data/islamic_book_corpus_service.dart';
import '../../data/islamic_bookshelf_models.dart';
import 'islamic_book_page_loader.dart';
import 'islamic_book_reader_overlays.dart';
import 'islamic_book_reader_styles.dart';
import 'islamic_book_rich_body.dart';
import 'islamic_book_rich_text_span_builder.dart';

typedef CorpusSharePassageCallback = void Function({
  required String quoteText,
  String? arabicText,
  String? customRef,
});

/// Hadis ve Risale-i Nur SQLite külliyat kitaplarının tek sayfa görünümü.
class IslamicBookCorpusSqlitePage extends ConsumerWidget {
  final IslamicShelfBook book;
  final int pageNo;
  final IslamicBookReaderSettings settings;
  final IslamicBookPageLoader loader;
  final LugatRecognizerPool recognizerPool;
  final LugatWordTapCallback onLugatWordTap;
  final CorpusSharePassageCallback onSharePassage;
  final ValueChanged<BookHighlightItem> onShareHighlight;

  const IslamicBookCorpusSqlitePage({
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

    return FutureBuilder<IslamicBookPageData?>(
      future: loader.loadCorpusPage(ref, book.sourceKey, pageNo),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: settings.accentColor),
          );
        }
        final page = snapshot.data!;
        return _CorpusLoadedListView(
          book: book,
          pageNo: pageNo,
          page: page,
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

class _CorpusLoadedListView extends StatelessWidget {
  final IslamicShelfBook book;
  final int pageNo;
  final IslamicBookPageData page;
  final IslamicBookReaderSettings settings;
  final List<BookHighlightItem> pageHighlights;
  final LugatRecognizerPool recognizerPool;
  final LugatWordTapCallback onLugatWordTap;
  final CorpusSharePassageCallback onSharePassage;
  final ValueChanged<BookHighlightItem> onShareHighlight;

  const _CorpusLoadedListView({
    required this.book,
    required this.pageNo,
    required this.page,
    required this.settings,
    required this.pageHighlights,
    required this.recognizerPool,
    required this.onLugatWordTap,
    required this.onSharePassage,
    required this.onShareHighlight,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: EdgeInsets.fromLTRB(
        settings.horizontalMargin,
        16,
        settings.horizontalMargin,
        40,
      ),
      children: [
        _CorpusHeaderCard(
          book: book,
          page: page,
          settings: settings,
          onShare: () => onSharePassage(
            quoteText: page.turkishText,
            arabicText: page.arabicText.isNotEmpty ? page.arabicText : null,
            customRef: page.reference.isNotEmpty
                ? page.reference
                : '${book.shortTitle} • ${page.chapterTitle}',
          ),
        ),
        const SizedBox(height: 16),
        if (settings.showArabicText && page.arabicText.trim().isNotEmpty) ...[
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: settings.cardColor.withValues(alpha: 0.68),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: settings.accentColor.withValues(alpha: 0.20),
              ),
            ),
            child: IslamicBookUnifiedArabicText(
              rawArabic: page.arabicText,
              settings: settings,
              textAlign: book.category == IslamicBookCategory.risale
                  ? TextAlign.center
                  : TextAlign.right,
            ),
          ),
          const SizedBox(height: 16),
        ],
        IslamicBookRichBody(
          text: page.turkishText,
          settings: settings,
          pageHighlights: pageHighlights,
          book: book,
          recognizerPool: recognizerPool,
          onLugatWordTap: onLugatWordTap,
        ),
        if (page.reference.isNotEmpty) ...[
          const SizedBox(height: 16),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'Kaynak: ${page.reference}',
              style: GoogleFonts.plusJakartaSans(
                fontSize: 11,
                fontStyle: FontStyle.italic,
                color: settings.textColor.withValues(alpha: 0.65),
              ),
            ),
          ),
        ],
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

class _CorpusHeaderCard extends StatelessWidget {
  final IslamicShelfBook book;
  final IslamicBookPageData page;
  final IslamicBookReaderSettings settings;
  final VoidCallback onShare;

  const _CorpusHeaderCard({
    required this.book,
    required this.page,
    required this.settings,
    required this.onShare,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: settings.cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: settings.accentColor.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (page.subtitle.isNotEmpty)
                  Text(
                    page.subtitle,
                    style: GoogleFonts.plusJakartaSans(
                      fontSize: 11,
                      fontWeight: FontWeight.w800,
                      color: settings.accentColor,
                    ),
                  ),
                const SizedBox(height: 3),
                Text(
                  page.chapterTitle,
                  style: IslamicBookReaderStyles.resolveTurkishFont(
                    settings,
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Paylaşım Kartı Oluştur',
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
