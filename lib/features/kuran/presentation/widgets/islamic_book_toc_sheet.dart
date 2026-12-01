import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/islamic_bookshelf_models.dart';
import 'islamic_book_toc_lists.dart';

/// İçindekiler (Sûre / Âyet / Hadis Kitabı / Risale Bölümü) ve Kitap İçi Arama Çekmecesi
class IslamicBookTocSheet extends ConsumerStatefulWidget {
  final IslamicShelfBook book;
  final int currentPage;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectPage;

  const IslamicBookTocSheet({
    super.key,
    required this.book,
    required this.currentPage,
    required this.settings,
    required this.onSelectPage,
  });

  @override
  ConsumerState<IslamicBookTocSheet> createState() =>
      _IslamicBookTocSheetState();
}

class _IslamicBookTocSheetState extends ConsumerState<IslamicBookTocSheet> {
  String _searchQuery = '';

  @override
  Widget build(BuildContext context) {
    final bgColor = widget.settings.backgroundColor;
    final cardColor = widget.settings.cardColor;
    final textColor = widget.settings.textColor;
    final accentColor = widget.settings.accentColor;
    final category = widget.book.category;
    final isCorpus = category == IslamicBookCategory.hadith ||
        category == IslamicBookCategory.risale;
    final isTafseer = category == IslamicBookCategory.tafseer;

    return DraggableScrollableSheet(
      initialChildSize: 0.78,
      minChildSize: 0.5,
      maxChildSize: 0.94,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: accentColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: textColor.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              _TocHeader(
                shortTitle: widget.book.shortTitle,
                currentPage: widget.currentPage,
                totalPages: widget.book.totalPages,
                textColor: textColor,
                accentColor: accentColor,
              ),
              _TocSearchField(
                isTafseer: isTafseer,
                cardColor: cardColor,
                textColor: textColor,
                accentColor: accentColor,
                onChanged: (v) => setState(() => _searchQuery = v.trim()),
              ),
              Expanded(
                child: isCorpus
                    ? IslamicBookCorpusChaptersList(
                        sourceKey: widget.book.sourceKey,
                        searchQuery: _searchQuery,
                        scrollController: scrollController,
                        settings: widget.settings,
                        onSelectPage: widget.onSelectPage,
                      )
                    : IslamicBookSurahAyahList(
                        isTafseer: isTafseer,
                        searchQuery: _searchQuery,
                        scrollController: scrollController,
                        settings: widget.settings,
                        onSelectPage: widget.onSelectPage,
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _TocHeader extends StatelessWidget {
  final String shortTitle;
  final int currentPage;
  final int totalPages;
  final Color textColor;
  final Color accentColor;

  const _TocHeader({
    required this.shortTitle,
    required this.currentPage,
    required this.totalPages,
    required this.textColor,
    required this.accentColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'İçindekiler • $shortTitle',
            style: GoogleFonts.merriweather(
              fontSize: 15.5,
              fontWeight: FontWeight.w700,
              color: textColor,
            ),
          ),
          Text(
            '$currentPage / $totalPages',
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w700,
              color: accentColor,
            ),
          ),
        ],
      ),
    );
  }
}

class _TocSearchField extends StatelessWidget {
  final bool isTafseer;
  final Color cardColor;
  final Color textColor;
  final Color accentColor;
  final ValueChanged<String> onChanged;

  const _TocSearchField({
    required this.isTafseer,
    required this.cardColor,
    required this.textColor,
    required this.accentColor,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: TextField(
        onChanged: onChanged,
        style: TextStyle(fontSize: 13.5, color: textColor),
        decoration: InputDecoration(
          hintText: isTafseer
              ? 'Sûre adı ara (örn: Bakara, Yâsîn)...'
              : 'Bölüm başlığı veya metin içinde ara...',
          hintStyle: TextStyle(
            fontSize: 12.5,
            color: textColor.withValues(alpha: 0.5),
          ),
          prefixIcon: Icon(
            Icons.search_rounded,
            color: accentColor,
            size: 19,
          ),
          filled: true,
          fillColor: cardColor,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 8,
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide(
              color: accentColor.withValues(alpha: 0.25),
            ),
          ),
        ),
      ),
    );
  }
}
