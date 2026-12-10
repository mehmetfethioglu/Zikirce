import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../data/islamic_bookshelf_models.dart';
import 'kulliyat_cover_customizer_tab.dart';
import 'kulliyat_management_sheet_chrome.dart';
import 'kulliyat_reader_settings_tab.dart';
import 'kulliyat_shelf_order_tab.dart';

class KulliyatManagementAndSettingsSheet extends ConsumerStatefulWidget {
  final bool isDark;
  final int initialSection;
  final String? initialCustomizeBookId;
  final ValueChanged<IslamicShelfBook>? onOpenBook;

  const KulliyatManagementAndSettingsSheet({
    super.key,
    required this.isDark,
    this.initialSection = 0,
    this.initialCustomizeBookId,
    this.onOpenBook,
  });

  @override
  ConsumerState<KulliyatManagementAndSettingsSheet> createState() =>
      _KulliyatManagementAndSettingsSheetState();
}

class _KulliyatManagementAndSettingsSheetState
    extends ConsumerState<KulliyatManagementAndSettingsSheet> {
  late int _section;
  String? _selectedBookId;

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection;
    _selectedBookId = widget.initialCustomizeBookId;
  }

  @override
  Widget build(BuildContext context) {
    final books = ref.watch(islamicBookshelfProvider);
    final notifier = ref.read(islamicBookshelfProvider.notifier);
    final readerSettings = ref.watch(islamicBookReaderSettingsProvider);
    final readerNotifier = ref.read(islamicBookReaderSettingsProvider.notifier);
    final selectedBook = books.isEmpty
        ? null
        : books.firstWhere(
            (b) => b.id == _selectedBookId,
            orElse: () => books.first,
          );

    return DraggableScrollableSheet(
      initialChildSize: 0.88,
      minChildSize: 0.56,
      maxChildSize: 0.95,
      expand: false,
      builder: (ctx, scrollCtrl) {
        return _KulliyatSheetContainer(
          isDark: widget.isDark,
          section: _section,
          books: books,
          selectedBook: selectedBook,
          notifier: notifier,
          readerSettings: readerSettings,
          readerNotifier: readerNotifier,
          scrollController: scrollCtrl,
          onSelectSection: (s) => setState(() => _section = s),
          onOpenCoverCustomizer: (bookId) => setState(() {
            _selectedBookId = bookId;
            _section = 1;
          }),
          onSelectBook: (bookId) => setState(() => _selectedBookId = bookId),
          onOpenBook: widget.onOpenBook == null
              ? null
              : (book) {
                  Navigator.of(context).pop();
                  widget.onOpenBook?.call(book);
                },
        );
      },
    );
  }
}

class _KulliyatSheetContainer extends StatelessWidget {
  final bool isDark;
  final int section;
  final List<IslamicShelfBook> books;
  final IslamicShelfBook? selectedBook;
  final IslamicBookshelfNotifier notifier;
  final IslamicBookReaderSettings readerSettings;
  final IslamicBookReaderSettingsNotifier readerNotifier;
  final ScrollController scrollController;
  final ValueChanged<int> onSelectSection;
  final ValueChanged<String> onOpenCoverCustomizer;
  final ValueChanged<String> onSelectBook;
  final ValueChanged<IslamicShelfBook>? onOpenBook;

  const _KulliyatSheetContainer({
    required this.isDark,
    required this.section,
    required this.books,
    required this.selectedBook,
    required this.notifier,
    required this.readerSettings,
    required this.readerNotifier,
    required this.scrollController,
    required this.onSelectSection,
    required this.onOpenCoverCustomizer,
    required this.onSelectBook,
    this.onOpenBook,
  });

  @override
  Widget build(BuildContext context) {
    final bg = isDark ? const Color(0xFF14181F) : const Color(0xFFF9F4E8);
    final card = isDark ? const Color(0xFF1E242E) : Colors.white;
    final text = isDark ? const Color(0xFFF3EBDC) : const Color(0xFF231812);
    final sub = isDark ? const Color(0xFFB5A992) : const Color(0xFF6B5744);
    const gold = Color(0xFFD4AF37);

    return Container(
      decoration: BoxDecoration(
        color: bg,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: gold.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: [
          KulliyatSheetHeader(
            textColor: text,
            subColor: sub,
            goldColor: gold,
            onReset: () {
              HapticFeedback.mediumImpact();
              notifier.resetLayoutKeepProgress();
            },
          ),
          KulliyatSectionTabBar(
            section: section,
            isDark: isDark,
            textColor: text,
            goldColor: gold,
            onSelectSection: onSelectSection,
          ),
          const SizedBox(height: 12),
          Expanded(
            child: _KulliyatSectionBody(
              section: section,
              books: books,
              selectedBook: selectedBook,
              notifier: notifier,
              readerSettings: readerSettings,
              readerNotifier: readerNotifier,
              scrollController: scrollController,
              cardColor: card,
              textColor: text,
              subColor: sub,
              goldColor: gold,
              onOpenCoverCustomizer: onOpenCoverCustomizer,
              onSelectBook: onSelectBook,
              onOpenBook: onOpenBook,
            ),
          ),
        ],
      ),
    );
  }
}

class _KulliyatSectionBody extends StatelessWidget {
  final int section;
  final List<IslamicShelfBook> books;
  final IslamicShelfBook? selectedBook;
  final IslamicBookshelfNotifier notifier;
  final IslamicBookReaderSettings readerSettings;
  final IslamicBookReaderSettingsNotifier readerNotifier;
  final ScrollController scrollController;
  final Color cardColor;
  final Color textColor;
  final Color subColor;
  final Color goldColor;
  final ValueChanged<String> onOpenCoverCustomizer;
  final ValueChanged<String> onSelectBook;
  final ValueChanged<IslamicShelfBook>? onOpenBook;

  const _KulliyatSectionBody({
    required this.section,
    required this.books,
    required this.selectedBook,
    required this.notifier,
    required this.readerSettings,
    required this.readerNotifier,
    required this.scrollController,
    required this.cardColor,
    required this.textColor,
    required this.subColor,
    required this.goldColor,
    required this.onOpenCoverCustomizer,
    required this.onSelectBook,
    this.onOpenBook,
  });

  @override
  Widget build(BuildContext context) {
    if (section == 0) {
      return KulliyatShelfOrderTab(
        books: books,
        notifier: notifier,
        scrollController: scrollController,
        cardColor: cardColor,
        textColor: textColor,
        subColor: subColor,
        goldColor: goldColor,
        onOpenCoverCustomizer: onOpenCoverCustomizer,
        onOpenBook: onOpenBook,
      );
    }
    if (section == 1) {
      final book = selectedBook;
      if (book == null) return const SizedBox.shrink();
      return KulliyatCoverCustomizerTab(
        books: books,
        selectedBook: book,
        notifier: notifier,
        scrollController: scrollController,
        cardColor: cardColor,
        textColor: textColor,
        subColor: subColor,
        goldColor: goldColor,
        onSelectBook: onSelectBook,
      );
    }
    return KulliyatReaderSettingsTab(
      settings: readerSettings,
      notifier: readerNotifier,
      scrollController: scrollController,
      cardColor: cardColor,
      textColor: textColor,
      subColor: subColor,
      goldColor: goldColor,
    );
  }
}
