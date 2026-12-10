import 'package:flutter/material.dart';
import '../../data/islamic_bookshelf_models.dart';

class KulliyatShelfOrderTab extends StatefulWidget {
  final List<IslamicShelfBook> books;
  final IslamicBookshelfNotifier notifier;
  final ScrollController scrollController;
  final Color cardColor;
  final Color textColor;
  final Color subColor;
  final Color goldColor;
  final ValueChanged<String> onOpenCoverCustomizer;
  final ValueChanged<IslamicShelfBook>? onOpenBook;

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
    this.onOpenBook,
  });

  @override
  State<KulliyatShelfOrderTab> createState() => _KulliyatShelfOrderTabState();
}

class _KulliyatShelfOrderTabState extends State<KulliyatShelfOrderTab> {
  String _filter = 'all';

  List<IslamicShelfBook> get _filteredBooks {
    if (_filter == 'all') return widget.books;
    if (_filter == 'shelf') {
      return widget.books.where((b) => b.isVisible).toList();
    }
    return widget.books.where((b) => b.category.name == _filter).toList();
  }

  @override
  Widget build(BuildContext context) {
    final visibleCount = widget.books.where((b) => b.isVisible).length;
    final filtered = _filteredBooks;
    final filters = <({String key, String label})>[
      (key: 'all', label: 'Tümü (${widget.books.length})'),
      (key: 'shelf', label: 'Raftakiler ($visibleCount)'),
      for (final cat in IslamicBookCategory.values)
        (key: cat.name, label: cat.label),
    ];

    return Column(
      children: [
        SizedBox(
          height: 38,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: filters.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (_, idx) {
              final f = filters[idx];
              final selected = _filter == f.key;
              return ChoiceChip(
                label: Text(f.label, style: const TextStyle(fontSize: 11.5)),
                selected: selected,
                selectedColor: widget.goldColor.withValues(alpha: 0.22),
                onSelected: (_) => setState(() => _filter = f.key),
              );
            },
          ),
        ),
        const SizedBox(height: 8),
        Expanded(
          child: filtered.isEmpty
              ? Center(
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Text(
                      'Henüz rafınızda kitap yok. "Tümü" veya kategorilerden kitap ekleyebilirsiniz.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12.5, color: widget.subColor),
                    ),
                  ),
                )
              : ListView.separated(
                  controller: widget.scrollController,
                  padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
                  itemCount: filtered.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 8),
                  itemBuilder: (context, idx) {
                    final book = filtered[idx];
                    return _ShelfOrderBookTile(
                      book: book,
                      cardColor: widget.cardColor,
                      textColor: widget.textColor,
                      subColor: widget.subColor,
                      goldColor: widget.goldColor,
                      onSelectCover: () => widget.onOpenCoverCustomizer(book.id),
                      onMoveUp: () => widget.notifier.moveVisibleBookOrder(book.id, -1),
                      onMoveDown: () => widget.notifier.moveVisibleBookOrder(book.id, 1),
                      onAddToShelf: () => widget.notifier.setBookVisibility(book.id, true),
                      onRemoveFromShelf: () =>
                          widget.notifier.setBookVisibility(book.id, false),
                      onOpenBook: widget.onOpenBook == null
                          ? null
                          : () => widget.onOpenBook!(book),
                    );
                  },
                ),
        ),
      ],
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
  final VoidCallback onAddToShelf;
  final VoidCallback onRemoveFromShelf;
  final VoidCallback? onOpenBook;

  const _ShelfOrderBookTile({
    required this.book,
    required this.cardColor,
    required this.textColor,
    required this.subColor,
    required this.goldColor,
    required this.onSelectCover,
    required this.onMoveUp,
    required this.onMoveDown,
    required this.onAddToShelf,
    required this.onRemoveFromShelf,
    this.onOpenBook,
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
              ? goldColor.withValues(alpha: 0.35)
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
                        : textColor.withValues(alpha: 0.78),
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
          if (book.isVisible) ...[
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
              value: true,
              activeThumbColor: goldColor,
              onChanged: (_) => onRemoveFromShelf(),
            ),
          ] else ...[
            if (onOpenBook != null)
              IconButton(
                visualDensity: VisualDensity.compact,
                tooltip: 'Oku',
                icon: Icon(Icons.menu_book_rounded, color: subColor, size: 18),
                onPressed: onOpenBook,
              ),
            ElevatedButton.icon(
              key: Key('kulliyat_add_book_${book.id}'),
              onPressed: onAddToShelf,
              style: ElevatedButton.styleFrom(
                backgroundColor: goldColor.withValues(alpha: 0.16),
                foregroundColor: goldColor,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: BorderSide(color: goldColor.withValues(alpha: 0.4)),
                ),
              ),
              icon: const Icon(Icons.add_rounded, size: 15),
              label: const Text('Ekle', style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700)),
            ),
          ],
        ],
      ),
    );
  }
}
