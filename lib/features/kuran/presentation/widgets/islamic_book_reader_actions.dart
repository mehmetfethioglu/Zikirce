import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import '../../data/islamic_book_corpus_service.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../data/risale_lugat_service.dart';
import '../../providers/kuran_providers.dart';
import 'islamic_book_annotations_sheet.dart';
import 'islamic_book_lugat_popup.dart';
import 'islamic_book_lugat_search_sheet.dart';
import 'islamic_book_page_loader.dart';
import 'islamic_book_reader_styles.dart';
import 'islamic_book_toc_sheet.dart';
import 'tahrir_bookshelf_section.dart';

/// Kitap okuyucu için ayraç, vurgulama, paylaşım, lügat ve çekmece koordinasyon yardımcıları.
class IslamicBookReaderActions {
  static Future<void> toggleBookmark({
    required BuildContext context,
    required WidgetRef ref,
    required IslamicShelfBook book,
    required int currentPage,
    required IslamicBookPageLoader loader,
    required bool Function() isMounted,
  }) async {
    HapticFeedback.mediumImpact();
    String title = IslamicBookReaderStyles.pageReferenceLabel(
      book,
      currentPage,
      cachedCorpusPage: loader.cachedCorpusPage(currentPage),
    );
    String snippet = book.subtitle;
    if (book.category == IslamicBookCategory.tafseer) {
      final loc = QuranAyahPageMapper.fromGlobalPage(currentPage);
      title = '${loc.surahName} Sûresi, ${loc.ayahId}. Âyet';
      snippet = '${book.shortTitle} • Âyet #$currentPage / 6236';
    } else if (loader.cachedCorpusPage(currentPage) case final p?) {
      title = p.chapterTitle.isNotEmpty ? p.chapterTitle : 'Sayfa $currentPage';
      snippet = p.turkishText;
    } else if (book.category == IslamicBookCategory.meal) {
      title = 'Sayfa $currentPage';
      snippet = '${book.shortTitle} • Mushaf Sayfası $currentPage';
    }
    final added =
        await ref.read(islamicBookAnnotationsProvider.notifier).toggleBookmark(
              bookId: book.id,
              pageNumber: currentPage,
              title: title,
              snippet: snippet,
            );
    if (!isMounted() || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content:
              Text(added ? 'Ayraç eklendi: $title' : 'Ayraç kaldırıldı: $title'),
          duration: const Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  static Future<void> addHighlight({
    required BuildContext context,
    required WidgetRef ref,
    required IslamicShelfBook book,
    required int currentPage,
    required String selectedText,
    required int colorIndex,
    required IslamicBookPageLoader loader,
    required VoidCallback onClearSelection,
    required bool Function() isMounted,
  }) async {
    final text = selectedText.trim();
    if (text.isEmpty) return;
    HapticFeedback.lightImpact();
    final refLabel = IslamicBookReaderStyles.pageReferenceLabel(
      book,
      currentPage,
      cachedCorpusPage: loader.cachedCorpusPage(currentPage),
    );
    await ref.read(islamicBookAnnotationsProvider.notifier).addHighlight(
          bookId: book.id,
          pageNumber: currentPage,
          selectedText: text,
          referenceLabel: refLabel,
          colorIndex: colorIndex,
        );
    ContextMenuController.removeAny();
    onClearSelection();
    if (!isMounted() || !context.mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(
        const SnackBar(
          content: Text('Seçilen metin vurgulandı ve kaydedildi.'),
          duration: Duration(seconds: 2),
          behavior: SnackBarBehavior.floating,
        ),
      );
  }

  static void sharePassage({
    required BuildContext context,
    required WidgetRef ref,
    required IslamicShelfBook book,
    required int currentPage,
    required IslamicBookPageLoader loader,
    required String quoteText,
    String? arabicText,
    String? customRef,
  }) {
    final cleaned = quoteText.trim();
    if (cleaned.isEmpty) return;
    HapticFeedback.lightImpact();
    ContextMenuController.removeAny();
    final refLabel = customRef ??
        IslamicBookReaderStyles.pageReferenceLabel(
          book,
          currentPage,
          cachedCorpusPage: loader.cachedCorpusPage(currentPage),
        );
    ZikirSharePreviewModal.show(
      context: context,
      zikirName: refLabel,
      arabicText: arabicText,
      virtue: cleaned,
      customSource: refLabel,
      category: book.category.label,
      currentCount: 0,
      targetCount: 1,
      totalCount: 0,
      arabicFontFamily: ref.read(arabicFontFamilyProvider),
      initialShowCounterStats: false,
    );
  }

  static void showLugatPopup({
    required BuildContext context,
    required WidgetRef ref,
    required RisaleLugatEntry entry,
    required String surfaceText,
    required IslamicShelfBook book,
    required IslamicBookReaderSettings settings,
    required int currentPage,
    required IslamicBookPageLoader loader,
    required VoidCallback onOpenLugatBookOnShelf,
  }) {
    showRisaleLugatPopupDialog(
      context: context,
      entry: entry,
      surfaceText: surfaceText,
      book: book,
      settings: settings,
      arabicFontFamily: ref.read(arabicFontFamilyProvider),
      onShareWord: () => sharePassage(
        context: context,
        ref: ref,
        book: book,
        currentPage: currentPage,
        loader: loader,
        quoteText:
            '${entry.headword}${entry.ottomanScript.isNotEmpty ? ' (${entry.ottomanScript})' : ''}: ${entry.definition}',
        arabicText: entry.ottomanScript.isNotEmpty ? entry.ottomanScript : null,
        customRef: 'Risale-i Nur Lügati • ${entry.headword} (${book.shortTitle})',
      ),
      onOpenFullSearch: (q) => openLugatSearchSheet(
        context: context,
        ref: ref,
        book: book,
        settings: settings,
        currentPage: currentPage,
        loader: loader,
        initialQuery: q,
        onOpenLugatBookOnShelf: onOpenLugatBookOnShelf,
      ),
    );
  }

  static void openLugatSearchSheet({
    required BuildContext context,
    required WidgetRef ref,
    required IslamicShelfBook book,
    required IslamicBookReaderSettings settings,
    required int currentPage,
    required IslamicBookPageLoader loader,
    String initialQuery = '',
    required VoidCallback onOpenLugatBookOnShelf,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => RisaleLugatSearchSheet(
        book: book,
        settings: settings,
        initialQuery: initialQuery,
        arabicFontFamily: ref.read(arabicFontFamilyProvider),
        onSelectEntry: (entry) {
          Navigator.of(ctx).pop();
          showLugatPopup(
            context: context,
            ref: ref,
            entry: entry,
            surfaceText: entry.headword,
            book: book,
            settings: settings,
            currentPage: currentPage,
            loader: loader,
            onOpenLugatBookOnShelf: onOpenLugatBookOnShelf,
          );
        },
        onOpenLugatBookOnShelf: () {
          Navigator.of(ctx).pop();
          onOpenLugatBookOnShelf();
        },
      ),
    );
  }

  static void openSettingsSheet(
    BuildContext context,
    IslamicBookReaderSettings settings,
  ) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => KulliyatManagementAndSettingsSheet(
        isDark: settings.isDarkTheme,
        initialSection: 2,
      ),
    );
  }

  static void openAnnotationsSheet({
    required BuildContext context,
    required WidgetRef ref,
    required IslamicShelfBook book,
    required IslamicBookReaderSettings settings,
    required int currentPage,
    required IslamicBookPageLoader loader,
    required ValueChanged<int> onJumpToPage,
  }) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => IslamicBookAnnotationsSheet(
        book: book,
        settings: settings,
        onSelectPage: (p) {
          Navigator.of(ctx).pop();
          onJumpToPage(p);
        },
        onShareHighlight: (h) {
          Navigator.of(ctx).pop();
          sharePassage(
            context: context,
            ref: ref,
            book: book,
            currentPage: currentPage,
            loader: loader,
            quoteText: h.selectedText,
            customRef: h.referenceLabel,
          );
        },
      ),
    );
  }

  static void openTocSheet({
    required BuildContext context,
    required IslamicShelfBook book,
    required int currentPage,
    required IslamicBookReaderSettings settings,
    required ValueChanged<int> onJumpToPage,
  }) {
    HapticFeedback.selectionClick();
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => IslamicBookTocSheet(
        book: book,
        currentPage: currentPage,
        settings: settings,
        onSelectPage: (p) {
          Navigator.of(ctx).pop();
          onJumpToPage(p);
        },
      ),
    );
  }
}
