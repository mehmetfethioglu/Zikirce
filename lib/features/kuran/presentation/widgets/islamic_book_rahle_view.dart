import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/tv_mode_provider.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../providers/kuran_providers.dart';
import 'islamic_book_page_loader.dart';
import 'rahle_open_book_spread_widget.dart';

typedef RahleJumpToPageCallback = void Function(
  int page,
  int totalPages, {
  required int subLeafIndex,
});

/// Külliyat okuyucuda Rahle çift yaprak görünümü, sayfa/yaprak çözümleme ve ileri/geri gezinme yönetimi.
class IslamicBookRahleView extends ConsumerWidget {
  final IslamicShelfBook book;
  final IslamicBookReaderSettings settings;
  final int currentPage;
  final int rahleSubLeafIndex;
  final bool isBookmarked;
  final IslamicBookPageLoader loader;
  final RahleJumpToPageCallback onJumpToPage;
  final ValueChanged<int> onUpdateSubLeafIndex;
  final VoidCallback onOpenTableOfContents;
  final VoidCallback onToggleBookmark;
  final VoidCallback onOpenSettings;
  final VoidCallback? onExitSpreadMode;
  final VoidCallback onExit;

  const IslamicBookRahleView({
    super.key,
    required this.book,
    required this.settings,
    required this.currentPage,
    required this.rahleSubLeafIndex,
    required this.isBookmarked,
    required this.loader,
    required this.onJumpToPage,
    required this.onUpdateSubLeafIndex,
    required this.onOpenTableOfContents,
    required this.onToggleBookmark,
    required this.onOpenSettings,
    this.onExitSpreadMode,
    required this.onExit,
  });

  RahleSpreadLeafData _resolveLeftLeaf(
    int safeSubIdx,
    List<RahleSpreadLeafData> leavesCurr,
  ) {
    if (leavesCurr.isNotEmpty) return leavesCurr[safeSubIdx];
    return RahleSpreadLeafData(
      pageNumber: currentPage,
      headerTitle: book.shortTitle,
      subtitle: 'Sayfa $currentPage',
      bodyText: '',
    );
  }

  RahleSpreadLeafData _resolveRightLeaf({
    required int safeSubIdx,
    required List<RahleSpreadLeafData> leavesCurr,
    required List<RahleSpreadLeafData> leavesNext,
  }) {
    if (safeSubIdx + 1 < leavesCurr.length) {
      return leavesCurr[safeSubIdx + 1];
    }
    if (leavesNext.isNotEmpty) {
      return leavesNext.first;
    }
    return RahleSpreadLeafData(
      pageNumber: currentPage,
      leafIndex: 1,
      totalLeavesForPage: 1,
      headerTitle: book.shortTitle,
      subtitle: 'Eserin Son Yaprağı',
      bodyText:
          'Elhamdülillâh, "${book.title}" eserinin son yaprağına ulaştınız.\n\nKumandadan Sol Ok (◄) ile önceki yapraklara dönebilir, Yukarı Ok (▲) ile İçindekiler fihristini açabilirsiniz.',
      footerReference: book.author,
    );
  }

  String _formatSpreadSubtitle(
    RahleSpreadLeafData leftLeaf,
    RahleSpreadLeafData rightLeaf,
  ) {
    final safeTotal = book.totalPages > 0 ? book.totalPages : 1;
    final progressPct = ((currentPage / safeTotal) * 100).round().clamp(1, 100);
    if (rightLeaf.pageNumber != leftLeaf.pageNumber) {
      return 'Sayfa ${leftLeaf.pageNumber} – ${rightLeaf.pageNumber} / ${book.totalPages} • %$progressPct Okundu';
    }
    return '${leftLeaf.leafBadgeLabel} / ${book.totalPages} • %$progressPct Okundu';
  }

  void _handleNextSpread({
    required int safeSubIdx,
    required List<RahleSpreadLeafData> leavesCurr,
    required List<RahleSpreadLeafData> leavesNext,
  }) {
    if (safeSubIdx + 2 < leavesCurr.length) {
      onUpdateSubLeafIndex(safeSubIdx + 2);
      return;
    }
    if (safeSubIdx + 1 < leavesCurr.length) {
      if (currentPage < book.totalPages) {
        onJumpToPage(currentPage + 1, book.totalPages, subLeafIndex: 0);
      }
      return;
    }
    // Sağ yaprak zaten leavesNext.first gösteriyordu.
    if (leavesNext.length > 1 && currentPage < book.totalPages) {
      onJumpToPage(currentPage + 1, book.totalPages, subLeafIndex: 1);
    } else if (currentPage + 2 <= book.totalPages) {
      onJumpToPage(currentPage + 2, book.totalPages, subLeafIndex: 0);
    } else if (currentPage < book.totalPages) {
      onJumpToPage(currentPage + 1, book.totalPages, subLeafIndex: 0);
    }
  }

  void _handlePreviousSpread({required int safeSubIdx}) {
    if (safeSubIdx >= 2) {
      onUpdateSubLeafIndex(safeSubIdx - 2);
      return;
    }
    if (safeSubIdx == 1) {
      onUpdateSubLeafIndex(0);
      return;
    }
    if (currentPage <= 1) return;

    final prevPage = (currentPage - 1).clamp(1, book.totalPages);
    final cachedPrev = loader.cachedRahleLeaves(prevPage);
    if (cachedPrev != null && cachedPrev.length >= 2) {
      final targetSub = (cachedPrev.length - 2).clamp(0, cachedPrev.length - 1);
      onJumpToPage(prevPage, book.totalPages, subLeafIndex: targetSub);
    } else if (currentPage >= 3 &&
        (cachedPrev == null || cachedPrev.length == 1)) {
      onJumpToPage(currentPage - 2, book.totalPages, subLeafIndex: 0);
    } else {
      onJumpToPage(prevPage, book.totalPages, subLeafIndex: 0);
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final isTvMode = ref.watch(isTvModeProvider);

    return FutureBuilder<(List<RahleSpreadLeafData>, List<RahleSpreadLeafData>)>(
      future: loader.loadCurrentAndNextPageLeaves(ref, book, currentPage),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return Center(
            child: CircularProgressIndicator(color: settings.accentColor),
          );
        }

        final leavesCurr = snapshot.data!.$1;
        final leavesNext = snapshot.data!.$2;
        final safeSubIdx = rahleSubLeafIndex.clamp(
          0,
          leavesCurr.isNotEmpty ? leavesCurr.length - 1 : 0,
        );
        final leftLeafData = _resolveLeftLeaf(safeSubIdx, leavesCurr);
        final rightLeafData = _resolveRightLeaf(
          safeSubIdx: safeSubIdx,
          leavesCurr: leavesCurr,
          leavesNext: leavesNext,
        );

        final canGoNext =
            currentPage < book.totalPages || safeSubIdx + 1 < leavesCurr.length;
        final canGoPrev = currentPage > 1 || safeSubIdx > 0;

        return RahleOpenBookSpreadWidget(
          bookTitle: book.title,
          spreadSubtitle: _formatSpreadSubtitle(leftLeafData, rightLeafData),
          paperColor: settings.backgroundColor,
          inkColor: settings.textColor,
          accentColor: settings.accentColor,
          leatherColor: book.palette.spineColor,
          isDark: settings.isDarkTheme,
          isRtl: false,
          isBookmarked: isBookmarked,
          onNextSpread: canGoNext
              ? () => _handleNextSpread(
                    safeSubIdx: safeSubIdx,
                    leavesCurr: leavesCurr,
                    leavesNext: leavesNext,
                  )
              : null,
          onPreviousSpread:
              canGoPrev ? () => _handlePreviousSpread(safeSubIdx: safeSubIdx) : null,
          onOpenTableOfContents: onOpenTableOfContents,
          onToggleBookmark: onToggleBookmark,
          onOpenSettings: onOpenSettings,
          onExitSpreadMode: !isTvMode ? onExitSpreadMode : null,
          onExit: onExit,
          leftLeaf: RahleAutoFitLeafContent(
            leaf: leftLeafData,
            paperColor: settings.backgroundColor,
            inkColor: settings.textColor,
            accentColor: settings.accentColor,
            isDark: settings.isDarkTheme,
            baseFontSize: settings.turkishFontSize,
            arabicFontFamily: arabicFont,
          ),
          rightLeaf: RahleAutoFitLeafContent(
            leaf: rightLeafData,
            paperColor: settings.backgroundColor,
            inkColor: settings.textColor,
            accentColor: settings.accentColor,
            isDark: settings.isDarkTheme,
            baseFontSize: settings.turkishFontSize,
            arabicFontFamily: arabicFont,
          ),
        );
      },
    );
  }
}
