import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/islamic_bookshelf_models.dart';

class KulliyatCoverCustomizerTab extends StatelessWidget {
  final List<IslamicShelfBook> books;
  final IslamicShelfBook selectedBook;
  final IslamicBookshelfNotifier notifier;
  final ScrollController scrollController;
  final Color cardColor;
  final Color textColor;
  final Color subColor;
  final Color goldColor;
  final ValueChanged<String> onSelectBook;

  const KulliyatCoverCustomizerTab({
    super.key,
    required this.books,
    required this.selectedBook,
    required this.notifier,
    required this.scrollController,
    required this.cardColor,
    required this.textColor,
    required this.subColor,
    required this.goldColor,
    required this.onSelectBook,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      children: [
        Text(
          'Özelleştirilecek Eseri Seçin',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: books.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (context, idx) {
              final b = books[idx];
              final isSelected = b.id == selectedBook.id;
              return ChoiceChip(
                label: Text(b.shortTitle),
                selected: isSelected,
                onSelected: (_) {
                  HapticFeedback.selectionClick();
                  onSelectBook(b.id);
                },
                selectedColor: goldColor.withValues(alpha: 0.24),
                backgroundColor: cardColor,
                labelStyle: TextStyle(
                  fontSize: 11.5,
                  fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                  color: isSelected ? textColor : subColor,
                ),
                side: BorderSide(
                  color: isSelected
                      ? goldColor
                      : subColor.withValues(alpha: 0.22),
                ),
              );
            },
          ),
        ),
        const SizedBox(height: 16),
        _CoverLivePreviewCard(
          selectedBook: selectedBook,
          cardColor: cardColor,
          textColor: textColor,
          subColor: subColor,
          goldColor: goldColor,
        ),
        const SizedBox(height: 16),
        Text(
          'Klasik Deri & Tezhip Renk Paleti',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w700,
            color: textColor,
          ),
        ),
        const SizedBox(height: 10),
        _CoverPaletteChipWrap(
          selectedBook: selectedBook,
          onSelectPalette: (paletteIndex) => notifier.customizeBookCover(
            bookId: selectedBook.id,
            paletteIndex: paletteIndex,
            coverStyle: selectedBook.coverStyle,
          ),
        ),
      ],
    );
  }
}

class _CoverLivePreviewCard extends StatelessWidget {
  final IslamicShelfBook selectedBook;
  final Color cardColor;
  final Color textColor;
  final Color subColor;
  final Color goldColor;

  const _CoverLivePreviewCard({
    required this.selectedBook,
    required this.cardColor,
    required this.textColor,
    required this.subColor,
    required this.goldColor,
  });

  @override
  Widget build(BuildContext context) {
    final palette = selectedBook.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: goldColor.withValues(alpha: 0.28)),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 112,
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  palette.secondaryLeather,
                  palette.primaryLeather,
                  palette.spineColor,
                ],
                begin: Alignment.centerLeft,
                end: Alignment.centerRight,
              ),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: palette.goldAccent, width: 1.0),
            ),
            child: Center(
              child: RotatedBox(
                quarterTurns: 3,
                child: Text(
                  selectedBook.shortTitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.merriweather(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: palette.textColor,
                  ),
                ),
              ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  selectedBook.title,
                  style: GoogleFonts.merriweather(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: textColor,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  selectedBook.author,
                  style: TextStyle(fontSize: 12, color: subColor),
                ),
                const SizedBox(height: 4),
                Text(
                  'Cilt Tonu: ${palette.name} • %${selectedBook.progressPercent} Okundu',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: goldColor,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoverPaletteChipWrap extends StatelessWidget {
  final IslamicShelfBook selectedBook;
  final ValueChanged<int> onSelectPalette;

  const _CoverPaletteChipWrap({
    required this.selectedBook,
    required this.onSelectPalette,
  });

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: BookCoverPalette.palettes.map((p) {
        final isSelected = p.index == selectedBook.paletteIndex;
        return GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            onSelectPalette(p.index);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: p.primaryLeather,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected
                    ? p.goldAccent
                    : p.goldAccent.withValues(alpha: 0.3),
                width: isSelected ? 2.0 : 1.0,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 10,
                  height: 10,
                  decoration: BoxDecoration(
                    color: p.goldAccent,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  p.name,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: isSelected ? FontWeight.w800 : FontWeight.w600,
                    color: p.textColor,
                  ),
                ),
              ],
            ),
          ),
        );
      }).toList(),
    );
  }
}
