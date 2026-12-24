import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../app/router/safe_navigation.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/cloud_sync_engine.dart';
import '../../../../core/services/screen_awake_service.dart';
import '../../../../core/widgets/tv_focusable.dart';
import '../../data/islamic_bookshelf_models.dart';
import '../../data/risale_lugat_service.dart';
import '../widgets/islamic_book_corpus_page.dart';
import '../widgets/islamic_book_meal_page.dart';
import '../widgets/islamic_book_page_loader.dart';
import '../widgets/islamic_book_rahle_view.dart';
import '../widgets/islamic_book_reader_actions.dart';
import '../widgets/islamic_book_reader_body_stack.dart';
import '../widgets/islamic_book_reader_chrome.dart';
import '../widgets/islamic_book_reader_styles.dart';
import '../widgets/islamic_book_rich_text_span_builder.dart';
import '../widgets/islamic_book_tafseer_page.dart';

/// Külliyat Kitap Okuyucu (Meâl, 6.236 Âyetlik Tefsir, Hadis ve Risale-i Nur) ince orkestratörü.
class IslamicBookReaderScreen extends ConsumerStatefulWidget {
  final String bookId;

  const IslamicBookReaderScreen({super.key, required this.bookId});

  @override
  ConsumerState<IslamicBookReaderScreen> createState() =>
      _IslamicBookReaderScreenState();
}

class _IslamicBookReaderScreenState
    extends ConsumerState<IslamicBookReaderScreen> {
  final IslamicBookPageLoader _loader = IslamicBookPageLoader();
  final LugatRecognizerPool _recognizerPool = LugatRecognizerPool();
  late PageController _pageController;
  int _currentPage = 1;
  int _rahleSubLeafIndex = 0;
  bool _isReady = false;
  bool _isDownloadingCorpus = false;
  double _downloadProgress = 0.0;
  String? _downloadError;
  String _selectedText = '';
  bool _userDismissedAutoBookSpread = false;

  IslamicShelfBook _currentBook() {
    final books = ref.read(islamicBookshelfProvider);
    return books.firstWhere((b) => b.id == widget.bookId, orElse: () => books.first);
  }

  @override
  void initState() {
    super.initState();
    final book = _currentBook();
    _currentPage =
        book.hasStartedReading ? book.currentPage.clamp(1, book.totalPages) : 1;
    _pageController = PageController(initialPage: _currentPage - 1);
    WidgetsBinding.instance.addPostFrameCallback((_) => _syncTvAndCloud(book));
    _initializeBook(book);
  }

  void _syncTvAndCloud(IslamicShelfBook book) {
    if (!mounted) return;
    if (ref.read(isTvModeProvider)) {
      ScreenAwakeService.setKeepAwake(true);
      if (!ref.read(islamicBookReaderSettingsProvider).isRahleSpreadMode) {
        ref.read(islamicBookReaderSettingsProvider.notifier).toggleRahleSpreadMode();
      }
    }
    unawaited(
      CloudSyncEngine.instance.pullAndMerge(ref, isBackground: true).then((merged) {
        if (!merged || !mounted) return;
        final syncedBook = _currentBook();
        if (syncedBook.currentPage > _currentPage) {
          _jumpToPage(syncedBook.currentPage, syncedBook.totalPages);
        }
      }),
    );
  }

  Future<void> _initializeBook(IslamicShelfBook book) async {
    final ok = await _loader.ensureBookReady(
      ref,
      book,
      isMounted: () => mounted,
      onState: (downloading, progress, err) {
        if (!mounted) return;
        setState(() {
          _isDownloadingCorpus = downloading;
          _downloadProgress = progress;
          _downloadError = err;
        });
      },
    );
    if (!ok || !mounted) return;
    await ref
        .read(islamicBookshelfProvider.notifier)
        .updateBookProgress(book.id, _currentPage);
    if (!mounted) return;
    setState(() {
      _isDownloadingCorpus = false;
      _isReady = true;
    });
  }

  @override
  void dispose() {
    _recognizerPool.dispose();
    _loader.clearCaches();
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(IslamicShelfBook book, int pageIndex) {
    if (!mounted) return;
    final pageNo = (pageIndex + 1).clamp(1, book.totalPages);
    setState(() {
      _currentPage = pageNo;
      _rahleSubLeafIndex = 0;
      _selectedText = '';
    });
    ref.read(islamicBookshelfProvider.notifier).updateBookProgress(book.id, pageNo);
  }

  void _jumpToPage(int pageNumber, int totalPages, {int subLeafIndex = 0}) {
    if (!mounted) return;
    final target = pageNumber.clamp(1, totalPages);
    setState(() {
      _currentPage = target;
      _rahleSubLeafIndex = subLeafIndex;
      _selectedText = '';
    });
    ref
        .read(islamicBookshelfProvider.notifier)
        .updateBookProgress(_currentBook().id, target);
    if (_pageController.hasClients) _pageController.jumpToPage(target - 1);
  }

  void _openLugatBookOnShelf(IslamicShelfBook book) {
    if (book.id == 'book_rn_lugat') return;
    Navigator.of(context).pushReplacement(
      MaterialPageRoute<void>(
        builder: (_) => const IslamicBookReaderScreen(bookId: 'book_rn_lugat'),
      ),
    );
  }

  void _lookupSelectedLugat(IslamicShelfBook book, IslamicBookReaderSettings settings) {
    final q = _selectedText.trim();
    if (q.isEmpty) return;
    ContextMenuController.removeAny();
    final found = RisaleLugatService.instance.lookupWord(q, includeStopwords: true);
    if (found != null) {
      IslamicBookReaderActions.showLugatPopup(
        context: context, ref: ref, entry: found, surfaceText: q,
        book: book, settings: settings, currentPage: _currentPage,
        loader: _loader, onOpenLugatBookOnShelf: () => _openLugatBookOnShelf(book),
      );
    } else {
      IslamicBookReaderActions.openLugatSearchSheet(
        context: context, ref: ref, book: book, settings: settings,
        currentPage: _currentPage, loader: _loader, initialQuery: q,
        onOpenLugatBookOnShelf: () => _openLugatBookOnShelf(book),
      );
    }
  }

  Widget _resolveCategoryPage(IslamicShelfBook book, int pageNo, IslamicBookReaderSettings settings) {
    void onShare({required String quoteText, String? arabicText, String? customRef}) =>
        IslamicBookReaderActions.sharePassage(
          context: context, ref: ref, book: book, currentPage: _currentPage,
          loader: _loader, quoteText: quoteText, arabicText: arabicText, customRef: customRef,
        );
    void onShareHl(BookHighlightItem h) =>
        onShare(quoteText: h.selectedText, customRef: h.referenceLabel);
    void onWordTap(RisaleLugatEntry e, String surface) =>
        IslamicBookReaderActions.showLugatPopup(
          context: context, ref: ref, entry: e, surfaceText: surface,
          book: book, settings: settings, currentPage: _currentPage,
          loader: _loader, onOpenLugatBookOnShelf: () => _openLugatBookOnShelf(book),
        );

    switch (book.category) {
      case IslamicBookCategory.tafseer:
        return IslamicBookSingleAyahTafseerPage(book: book, globalAyahPage: pageNo, settings: settings, loader: _loader, recognizerPool: _recognizerPool, onLugatWordTap: onWordTap, onSharePassage: onShare, onShareHighlight: onShareHl);
      case IslamicBookCategory.hadith:
      case IslamicBookCategory.risale:
        return IslamicBookCorpusSqlitePage(book: book, pageNo: pageNo, settings: settings, loader: _loader, recognizerPool: _recognizerPool, onLugatWordTap: onWordTap, onSharePassage: onShare, onShareHighlight: onShareHl);
      case IslamicBookCategory.meal:
      case IslamicBookCategory.quran:
        return IslamicBookQuranMealPage(book: book, pageNo: pageNo, settings: settings, loader: _loader, recognizerPool: _recognizerPool, onLugatWordTap: onWordTap, onSharePassage: onShare, onShareHighlight: onShareHl);
    }
  }

  Widget _composeSelectionMenu(SelectableRegionState state, IslamicShelfBook book, IslamicBookReaderSettings settings) {
    return AdaptiveTextSelectionToolbar.buttonItems(
      anchors: state.contextMenuAnchors,
      buttonItems: [
        ...state.contextMenuButtonItems,
        if (_selectedText.trim().isNotEmpty) ...[
          ContextMenuButtonItem(label: 'Lügat Mânâsı', onPressed: () => _lookupSelectedLugat(book, settings)),
          ContextMenuButtonItem(label: 'Vurgula', onPressed: () => _addHighlight(book, 0)),
          ContextMenuButtonItem(
            label: 'Paylaşım Kartı',
            onPressed: () => IslamicBookReaderActions.sharePassage(
              context: context, ref: ref, book: book, currentPage: _currentPage, loader: _loader, quoteText: _selectedText,
            ),
          ),
        ],
      ],
    );
  }

  void _addHighlight(IslamicShelfBook book, int colorIndex) {
    IslamicBookReaderActions.addHighlight(
      context: context, ref: ref, book: book, currentPage: _currentPage,
      selectedText: _selectedText, colorIndex: colorIndex, loader: _loader,
      onClearSelection: () => setState(() => _selectedText = ''), isMounted: () => mounted,
    );
  }

  @override
  Widget build(BuildContext context) {
    final books = ref.watch(islamicBookshelfProvider);
    final book = books.firstWhere((b) => b.id == widget.bookId, orElse: () => books.first);
    final settings = ref.watch(islamicBookReaderSettingsProvider);
    final annotations = ref.watch(islamicBookAnnotationsProvider);
    final isBookmarked = annotations.isBookmarked(book.id, _currentPage);
    final bookHighlightsCount = annotations.bookmarksForBook(book.id).length + annotations.highlightsForBook(book.id).length;

    ref.listen<bool>(islamicBookReaderSettingsProvider.select((s) => s.isRahleSpreadMode), (prev, next) {
      if (!mounted) return;
      if (prev == true && next == false) setState(() => _userDismissedAutoBookSpread = true);
      if (prev == false && next == true) setState(() => _userDismissedAutoBookSpread = false);
    });

    final isTvMode = ref.watch(isTvModeProvider);
    final layout = FoldableLayoutInfo.of(context);
    final canDisplayRahleSpread = isTvMode || layout.supportsTwoPageSpread;
    final isRahleActive = canDisplayRahleSpread && (isTvMode || settings.isRahleSpreadMode || (layout.isBookPosture && !_userDismissedAutoBookSpread));

    return TvRemoteNumberJumpWrapper(
      maxPage: book.totalPages,
      onJumpToPage: (target) => _jumpToPage(target, book.totalPages),
      child: isRahleActive && !_isDownloadingCorpus && _downloadError == null && _isReady
          ? Scaffold(
              backgroundColor: settings.backgroundColor,
              body: IslamicBookRahleView(
                book: book, settings: settings, currentPage: _currentPage, rahleSubLeafIndex: _rahleSubLeafIndex,
                isBookmarked: isBookmarked, loader: _loader,
                onJumpToPage: (p, total, {subLeafIndex = 0}) => _jumpToPage(p, total, subLeafIndex: subLeafIndex),
                onUpdateSubLeafIndex: (idx) => setState(() => _rahleSubLeafIndex = idx),
                onOpenTableOfContents: () => IslamicBookReaderActions.openTocSheet(context: context, book: book, currentPage: _currentPage, settings: settings, onJumpToPage: (p) => _jumpToPage(p, book.totalPages)),
                onToggleBookmark: () => IslamicBookReaderActions.toggleBookmark(context: context, ref: ref, book: book, currentPage: _currentPage, loader: _loader, isMounted: () => mounted),
                onOpenSettings: () => IslamicBookReaderActions.openSettingsSheet(context, settings),
                onExitSpreadMode: !isTvMode ? () { setState(() => _userDismissedAutoBookSpread = true); if (settings.isRahleSpreadMode) ref.read(islamicBookReaderSettingsProvider.notifier).toggleRahleSpreadMode(); } : null,
                onExit: () => safePopOrGo(context, fallbackLocation: '/kuran'),
              ),
            )
          : Scaffold(
              backgroundColor: settings.backgroundColor,
              appBar: IslamicBookReaderAppBar(
                book: book, pageCounterSubtitle: IslamicBookReaderStyles.pageCounterSubtitle(book, _currentPage),
                settings: settings, isBookmarked: isBookmarked, bookHighlightsCount: bookHighlightsCount,
                canDisplayRahleSpread: canDisplayRahleSpread, isRahleActive: isRahleActive,
                onBack: () => safePopOrGo(context, fallbackLocation: '/kuran'),
                onToggleRahle: () { final wasDismissed = _userDismissedAutoBookSpread; HapticFeedback.selectionClick(); setState(() => _userDismissedAutoBookSpread = false); if (!(layout.isBookPosture && wasDismissed)) ref.read(islamicBookReaderSettingsProvider.notifier).toggleRahleSpreadMode(); },
                onOpenLugatSearch: () => IslamicBookReaderActions.openLugatSearchSheet(context: context, ref: ref, book: book, settings: settings, currentPage: _currentPage, loader: _loader, onOpenLugatBookOnShelf: () => _openLugatBookOnShelf(book)),
                onToggleBookmark: () => IslamicBookReaderActions.toggleBookmark(context: context, ref: ref, book: book, currentPage: _currentPage, loader: _loader, isMounted: () => mounted),
                onOpenAnnotations: () => IslamicBookReaderActions.openAnnotationsSheet(context: context, ref: ref, book: book, settings: settings, currentPage: _currentPage, loader: _loader, onJumpToPage: (p) => _jumpToPage(p, book.totalPages)),
                onOpenToc: () => IslamicBookReaderActions.openTocSheet(context: context, book: book, currentPage: _currentPage, settings: settings, onJumpToPage: (p) => _jumpToPage(p, book.totalPages)),
                onOpenSettings: () => IslamicBookReaderActions.openSettingsSheet(context, settings),
              ),
              body: IslamicBookReaderBodyStack(
                book: book, settings: settings, pageController: _pageController,
                isDownloadingCorpus: _isDownloadingCorpus, downloadProgress: _downloadProgress, downloadError: _downloadError,
                isReady: _isReady, selectedText: _selectedText, currentPage: _currentPage,
                onRetry: () => _initializeBook(book), onPageChanged: (idx) => _onPageChanged(book, idx),
                onSelectionChanged: (txt) => setState(() => _selectedText = txt),
                contextMenuBuilder: (_, state) => _composeSelectionMenu(state, book, settings),
                pageBuilder: (pageNo) => _resolveCategoryPage(book, pageNo, settings),
                onHighlight: (cIdx) => _addHighlight(book, cIdx),
                onLugatLookup: () => _lookupSelectedLugat(book, settings),
                onShare: () => IslamicBookReaderActions.sharePassage(context: context, ref: ref, book: book, currentPage: _currentPage, loader: _loader, quoteText: _selectedText),
                onCopy: () { Clipboard.setData(ClipboardData(text: _selectedText)); setState(() => _selectedText = ''); ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Metin panoya kopyalandı.'))); },
                onClearSelection: () => setState(() => _selectedText = ''),
                onSliderChanged: (v) => setState(() => _currentPage = v),
                onJumpToPage: (p) => _jumpToPage(p, book.totalPages),
              ),
            ),
    );
  }
}
