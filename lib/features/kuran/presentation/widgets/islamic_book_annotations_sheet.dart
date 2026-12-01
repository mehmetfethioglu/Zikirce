import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../data/islamic_bookshelf_models.dart';

/// Kitap Ayraçlar ve Vurgulamalar Alt Çekmecesi
class IslamicBookAnnotationsSheet extends ConsumerStatefulWidget {
  final IslamicShelfBook book;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectPage;
  final ValueChanged<BookHighlightItem> onShareHighlight;

  const IslamicBookAnnotationsSheet({
    super.key,
    required this.book,
    required this.settings,
    required this.onSelectPage,
    required this.onShareHighlight,
  });

  @override
  ConsumerState<IslamicBookAnnotationsSheet> createState() =>
      _IslamicBookAnnotationsSheetState();
}

class _IslamicBookAnnotationsSheetState
    extends ConsumerState<IslamicBookAnnotationsSheet> {
  int _tabIndex = 0; // 0: Ayraçlar, 1: Vurgulamalar

  @override
  Widget build(BuildContext context) {
    final allBookmarks = ref.watch(
      islamicBookAnnotationsProvider.select((s) => s.bookmarks),
    );
    final allHighlights = ref.watch(
      islamicBookAnnotationsProvider.select((s) => s.highlights),
    );
    final bookmarks = allBookmarks
        .where((b) => b.bookId == widget.book.id)
        .toList()
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    final highlights = allHighlights
        .where((h) => h.bookId == widget.book.id)
        .toList()
      ..sort((a, b) => a.pageNumber.compareTo(b.pageNumber));
    final settings = widget.settings;

    return DraggableScrollableSheet(
      initialChildSize: 0.72,
      minChildSize: 0.45,
      maxChildSize: 0.92,
      expand: false,
      builder: (context, scrollController) {
        return Container(
          decoration: BoxDecoration(
            color: settings.backgroundColor,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border:
                Border.all(color: settings.accentColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            children: [
              const SizedBox(height: 10),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: settings.textColor.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 12, 20, 10),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    '${widget.book.shortTitle} • Ayraç & Vurgular',
                    style: GoogleFonts.merriweather(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w700,
                      color: settings.textColor,
                    ),
                  ),
                ),
              ),
              _AnnotationsTabBar(
                tabIndex: _tabIndex,
                bookmarkCount: bookmarks.length,
                highlightCount: highlights.length,
                settings: settings,
                onSelectTab: (index) => setState(() => _tabIndex = index),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: _tabIndex == 0
                    ? _BookmarksTabContent(
                        bookmarks: bookmarks,
                        scrollController: scrollController,
                        settings: settings,
                        onSelectPage: widget.onSelectPage,
                        onRemoveBookmark: (id) => ref
                            .read(islamicBookAnnotationsProvider.notifier)
                            .removeBookmark(id),
                      )
                    : _HighlightsTabContent(
                        highlights: highlights,
                        scrollController: scrollController,
                        settings: settings,
                        onSelectPage: widget.onSelectPage,
                        onShareHighlight: widget.onShareHighlight,
                        onRemoveHighlight: (id) => ref
                            .read(islamicBookAnnotationsProvider.notifier)
                            .removeHighlight(id),
                      ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _AnnotationsTabBar extends StatelessWidget {
  final int tabIndex;
  final int bookmarkCount;
  final int highlightCount;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectTab;

  const _AnnotationsTabBar({
    required this.tabIndex,
    required this.bookmarkCount,
    required this.highlightCount,
    required this.settings,
    required this.onSelectTab,
  });

  @override
  Widget build(BuildContext context) {
    final labelStyle = TextStyle(fontWeight: FontWeight.w700, color: settings.textColor);
    final selectedBg = settings.accentColor.withValues(alpha: 0.22);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Row(
        children: [
          Expanded(
            child: ChoiceChip(
              label: Text('Ayraçlar ($bookmarkCount)'),
              selected: tabIndex == 0,
              onSelected: (_) => onSelectTab(0),
              selectedColor: selectedBg,
              backgroundColor: settings.cardColor,
              labelStyle: labelStyle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: ChoiceChip(
              label: Text('Vurgulamalar ($highlightCount)'),
              selected: tabIndex == 1,
              onSelected: (_) => onSelectTab(1),
              selectedColor: selectedBg,
              backgroundColor: settings.cardColor,
              labelStyle: labelStyle,
            ),
          ),
        ],
      ),
    );
  }
}

class _AnnotationsEmptyState extends StatelessWidget {
  final String message;
  final Color textColor;

  const _AnnotationsEmptyState({required this.message, required this.textColor});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Text(
        message,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 12.5, color: textColor.withValues(alpha: 0.65)),
      ),
    );
  }
}

class _BookmarksTabContent extends StatelessWidget {
  final List<BookBookmarkItem> bookmarks;
  final ScrollController scrollController;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectPage;
  final ValueChanged<String> onRemoveBookmark;

  const _BookmarksTabContent({
    required this.bookmarks,
    required this.scrollController,
    required this.settings,
    required this.onSelectPage,
    required this.onRemoveBookmark,
  });

  @override
  Widget build(BuildContext context) {
    if (bookmarks.isEmpty) {
      return _AnnotationsEmptyState(
        message:
            'Henüz kaydedilmiş bir ayraç bulunmuyor.\nÜst bardaki ayraç simgesine dokunarak ekleyebilirsiniz.',
        textColor: settings.textColor,
      );
    }
    return ListView.separated(
      controller: scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: bookmarks.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final b = bookmarks[idx];
        return ListTile(
          tileColor: settings.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: settings.accentColor.withValues(alpha: 0.22)),
          ),
          leading: Icon(Icons.bookmark_rounded, color: settings.accentColor),
          title: Text(
            b.title,
            style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: settings.textColor),
          ),
          subtitle: Text(
            b.snippet,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 11.5, color: settings.textColor.withValues(alpha: 0.7)),
          ),
          trailing: IconButton(
            icon: Icon(Icons.delete_outline_rounded, color: settings.textColor.withValues(alpha: 0.6), size: 19),
            onPressed: () => onRemoveBookmark(b.id),
          ),
          onTap: () => onSelectPage(b.pageNumber),
        );
      },
    );
  }
}

class _HighlightsTabContent extends StatelessWidget {
  final List<BookHighlightItem> highlights;
  final ScrollController scrollController;
  final IslamicBookReaderSettings settings;
  final ValueChanged<int> onSelectPage;
  final ValueChanged<BookHighlightItem> onShareHighlight;
  final ValueChanged<String> onRemoveHighlight;

  const _HighlightsTabContent({
    required this.highlights,
    required this.scrollController,
    required this.settings,
    required this.onSelectPage,
    required this.onShareHighlight,
    required this.onRemoveHighlight,
  });

  @override
  Widget build(BuildContext context) {
    if (highlights.isEmpty) {
      return _AnnotationsEmptyState(
        message:
            'Henüz vurgulanmış bir metin bulunmuyor.\nKitap içindeki herhangi bir cümleyi basılı tutup seçerek vurgulayabilirsiniz.',
        textColor: settings.textColor,
      );
    }
    return ListView.separated(
      controller: scrollController,
      padding: const EdgeInsets.all(16),
      itemCount: highlights.length,
      separatorBuilder: (_, __) => const SizedBox(height: 8),
      itemBuilder: (context, idx) {
        final h = highlights[idx];
        return ListTile(
          tileColor: settings.cardColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: BorderSide(color: BookHighlightItem.badgeColorForIndex(h.colorIndex), width: 1.2),
          ),
          title: Text(
            '“${h.selectedText}”',
            maxLines: 3,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: settings.textColor),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              h.referenceLabel,
              style: TextStyle(fontSize: 11, color: settings.accentColor, fontWeight: FontWeight.w700),
            ),
          ),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.ios_share_rounded, color: settings.accentColor, size: 18),
                onPressed: () => onShareHighlight(h),
              ),
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.delete_outline_rounded, color: settings.textColor.withValues(alpha: 0.6), size: 18),
                onPressed: () => onRemoveHighlight(h.id),
              ),
            ],
          ),
          onTap: () => onSelectPage(h.pageNumber),
        );
      },
    );
  }
}
