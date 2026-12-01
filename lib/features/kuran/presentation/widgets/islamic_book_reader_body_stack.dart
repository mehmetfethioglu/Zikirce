import 'package:flutter/material.dart';

import '../../data/islamic_bookshelf_models.dart';
import 'islamic_book_reader_chrome.dart';
import 'islamic_book_reader_overlays.dart';

/// Okuyucunun sayfa gövdesi, yükleme/hata katmanları, seçim barı ve alt sayfa çubuğu.
class IslamicBookReaderBodyStack extends StatelessWidget {
  final IslamicShelfBook book;
  final IslamicBookReaderSettings settings;
  final PageController pageController;
  final bool isDownloadingCorpus;
  final double downloadProgress;
  final String? downloadError;
  final bool isReady;
  final String selectedText;
  final int currentPage;
  final VoidCallback onRetry;
  final ValueChanged<int> onPageChanged;
  final ValueChanged<String> onSelectionChanged;
  final Widget Function(BuildContext, SelectableRegionState) contextMenuBuilder;
  final Widget Function(int pageNo) pageBuilder;
  final ValueChanged<int> onHighlight;
  final VoidCallback onLugatLookup;
  final VoidCallback onShare;
  final VoidCallback onCopy;
  final VoidCallback onClearSelection;
  final ValueChanged<int> onSliderChanged;
  final ValueChanged<int> onJumpToPage;

  const IslamicBookReaderBodyStack({
    super.key,
    required this.book,
    required this.settings,
    required this.pageController,
    required this.isDownloadingCorpus,
    required this.downloadProgress,
    required this.downloadError,
    required this.isReady,
    required this.selectedText,
    required this.currentPage,
    required this.onRetry,
    required this.onPageChanged,
    required this.onSelectionChanged,
    required this.contextMenuBuilder,
    required this.pageBuilder,
    required this.onHighlight,
    required this.onLugatLookup,
    required this.onShare,
    required this.onCopy,
    required this.onClearSelection,
    required this.onSliderChanged,
    required this.onJumpToPage,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        LinearProgressIndicator(
          value: (currentPage / book.totalPages).clamp(0.0, 1.0),
          minHeight: 2.5,
          backgroundColor: settings.accentColor.withValues(alpha: 0.12),
          valueColor: AlwaysStoppedAnimation<Color>(settings.accentColor),
        ),
        Expanded(
          child: isDownloadingCorpus
              ? IslamicBookDownloadProgressView(
                  book: book,
                  settings: settings,
                  progress: downloadProgress,
                )
              : downloadError != null
                  ? IslamicBookDownloadErrorView(
                      book: book,
                      settings: settings,
                      errorText: downloadError,
                      onRetry: onRetry,
                    )
                  : !isReady
                      ? Center(
                          child: CircularProgressIndicator(
                            color: settings.accentColor,
                          ),
                        )
                      : Stack(
                          children: [
                            PageView.builder(
                              controller: pageController,
                              itemCount: book.totalPages,
                              onPageChanged: onPageChanged,
                              itemBuilder: (_, idx) => SelectionArea(
                                onSelectionChanged: (c) {
                                  final t = c?.plainText.trim() ?? '';
                                  if (t != selectedText) onSelectionChanged(t);
                                },
                                contextMenuBuilder: contextMenuBuilder,
                                child: pageBuilder(idx + 1),
                              ),
                            ),
                            if (selectedText.trim().isNotEmpty)
                              Positioned(
                                left: 14,
                                right: 14,
                                bottom: 10,
                                child: IslamicBookSelectionFloatingBar(
                                  settings: settings,
                                  selectedText: selectedText,
                                  onHighlight: onHighlight,
                                  onLugatLookup: onLugatLookup,
                                  onShare: onShare,
                                  onCopy: onCopy,
                                  onClear: onClearSelection,
                                ),
                              ),
                          ],
                        ),
        ),
        IslamicBookReaderBottomBar(
          currentPage: currentPage,
          totalPages: book.totalPages,
          settings: settings,
          onChanged: onSliderChanged,
          onJumpToPage: onJumpToPage,
        ),
      ],
    );
  }
}
