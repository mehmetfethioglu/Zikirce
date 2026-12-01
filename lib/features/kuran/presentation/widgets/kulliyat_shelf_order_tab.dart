import 'package:flutter/material.dart';
import '../../data/islamic_bookshelf_models.dart';

class KulliyatShelfOrderTab extends StatelessWidget {
  final List<IslamicShelfBook> books;
  final IslamicBookshelfNotifier notifier;
  final ScrollController scrollController;
  final Color cardColor;
  final Color textColor;
  final Color subColor;
  final Color goldColor;
  final ValueChanged<String> onOpenCoverCustomizer;

  const KulliyatShelfOrderTab({
    super.key,
    required this.books,
    required this.notifier,
    required this.scrollController,
    required this.cardColor,
    required this.textColor,
    required this.subColor,
    required this.goldColor,
    required this.onOpenCoverCustomizer,
  });

  @override
  Widget build(BuildContext context) {
    return ListView.separated(
      controller: scrollController,
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
      itemCount: books.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final book = books[idx];
        return _ShelfOrderBookTile(
          book: book,
          cardColor: cardColor,
          textColor: textColor,
          subColor: subColor,
          goldColor: goldColor,
          onSelectCover: () => onOpenCoverCustomizer(book.id),
          onMoveUp: () => notifier.moveBookOrder(book.id, -1),
          onMoveDown: () => notifier.moveBookOrder(book.id, 1),
          onToggleVisible: () => notifier.toggleBookVisibility(book.id),
        );
      },
    );
  }
}

class _ShelfOrderBookTile extends StatelessWidget {
  final IslamicShelfBook book;
  final Color cardColor;
  final Color textColor;
  final Color subColor;
  final Color goldColor;
  final VoidCallback onSelectCover;
  final VoidCallback onMoveUp;
  final VoidCallback onMoveDown;
  final VoidCallback onToggleVisible;

  const _ShelfOrderBookTile({
    required this.book,
    required this.cardColor,
    required this.textColor,
    required this.subColor,
    required this.goldColor,
    required this.onSelectCover,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onToggleVisible,
  });

  @override
  Widget build(BuildContext context) {
    final palette = book.palette;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: book.isVisible
              ? goldColor.withValues(alpha: 0.25)
              : subColor.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onSelectCover,
            child: Container(
              width: 16,
              height: 44,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [palette.primaryLeather, palette.secondaryLeather],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
                borderRadius: BorderRadius.circular(4),
                border: Border.all(color: palette.goldAccent, width: 0.9),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  book.shortTitle,
                  style: TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w700,
                    color: book.isVisible
                        ? textColor
                        : subColor.withValues(alpha: 0.5),
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${book.category.label} • ${book.totalPages} Sayfa • %${book.progressPercent} Okundu',
                  style: TextStyle(fontSize: 11, color: subColor),
                ),
              ],
            ),
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.keyboard_arrow_up_rounded, color: subColor, size: 20),
            onPressed: onMoveUp,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            icon: Icon(Icons.keyboard_arrow_down_rounded, color: subColor, size: 20),
            onPressed: onMoveDown,
          ),
          IconButton(
            visualDensity: VisualDensity.compact,
            tooltip: 'Cilt Rengi',
            icon: Icon(Icons.palette_outlined, color: goldColor, size: 18),
            onPressed: onSelectCover,
          ),
          Switch.adaptive(
            value: book.isVisible,
            activeThumbColor: goldColor,
            onChanged: (_) => onToggleVisible(),
          ),
        ],
      ),
    );
  }
}
