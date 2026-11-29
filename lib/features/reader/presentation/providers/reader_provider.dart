import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../../domain/entities/book_entity.dart';
import '../../../../domain/entities/highlight_entity.dart';
import '../../domain/ocr_precision_profile.dart';
import '../../domain/reading_mode_hysteresis.dart';
import '../../engine/ocr_proofreader_engine.dart';
import '../../services/ambient_audio_service.dart';
import '../../services/offline_ai_service.dart';
import '../../services/tts_service.dart';
import 'reader_book_ocr_scanner.dart';
import 'reader_ocr_review_controller.dart';
import 'reader_page_loader.dart';
import 'reader_session_persistence.dart';
import 'reader_state.dart';

export 'reader_state.dart';

/// Thin orchestrator delegating page loading, OCR review, book scanning,
/// session persistence, and media controls to specialized SOLID controllers.
class ReaderNotifier extends StateNotifier<ReaderState> {
  final Ref _ref;
  final TtsService ttsService = TtsService();
  final AmbientAudioService ambientService = AmbientAudioService();

  late final ReaderPageLoader _pageLoader;
  late final ReaderOcrReviewController _ocrController;
  late final ReaderBookOcrScanner _bookScanner;
  late final ReaderSessionPersistence _sessionPersistence;

  ReaderNotifier(this._ref) : super(const ReaderState()) {
    _pageLoader = ReaderPageLoader(
      _ref, () => state, (next) => state = next, () => mounted,
    );
    _ocrController = ReaderOcrReviewController(
      () => state, (next) => state = next, _pageLoader,
    );
    _bookScanner = ReaderBookOcrScanner(
      () => state, (next) => state = next, _pageLoader,
    );
    _sessionPersistence = ReaderSessionPersistence(
      _ref, () => state, (next) => state = next, _pageLoader,
    );
    _bindTtsCallbacks();
  }

  void _bindTtsCallbacks() {
    ttsService.onWordProgress = (progress) {
      state = state.copyWith(
        activeTtsWord: progress.currentWord,
        ttsWordStart: progress.startOffset,
        ttsWordEnd: progress.endOffset,
      );
    };
    ttsService.onStateChanged = (ttsState) {
      final isPlaying = ttsState == TtsState.playing;
      state = state.copyWith(
        isTtsPlaying: isPlaying,
        activeTtsWord: isPlaying ? state.activeTtsWord : null,
      );
      unawaited(ambientService.setTtsDucking(isPlaying));
    };
  }

  Future<void> openBook(
    BookEntity book, {
    bool forceOriginalPdfView = false,
  }) async {
    _sessionPersistence.startSessionTimer(
      onRitualExpired: () => unawaited(ambientService.stop()),
    );
    _pageLoader.resetForNewBook();
    _bookScanner.requestCancel(updateState: false);
    await OcrProofreaderEngine.ensureInitialized();

    final initialMode = (forceOriginalPdfView && book.format == BookFormat.pdf)
        ? ReaderDisplayMode.originalPdf
        : ReaderDisplayMode.textReflow;
    state = state.copyWith(
      currentBook: book,
      currentPage: book.currentPage,
      isOriginalPdfView: initialMode == ReaderDisplayMode.originalPdf,
      displayMode: initialMode,
      userLockedDisplayMode: forceOriginalPdfView,
      isXRaySplitMode: false,
      isLoading: true,
      showCompletionCelebration: false,
      bookOcrScan: const BookOcrScanState(),
    );

    if (_pageLoader.isChapterBasedFormat(book.format)) {
      await _openChapterBook(book);
    } else {
      await _pageLoader.loadPdfPage(
        book.currentPage,
        onAfterPageLoaded: _onAfterPdfPageLoaded,
      );
    }
    await _loadFootnotes(book.id ?? 1);
  }

  Future<void> _openChapterBook(BookEntity book) async {
    final chapters = book.format == BookFormat.epub
        ? await _pageLoader.epubEngine.parseEpub(book.filePath)
        : await _pageLoader.epubEngine.parseMarkdownOrTxt(book.filePath);
    for (int i = 0; i < chapters.length; i++) {
      _pageLoader.bookPageTextIndex[i + 1] = chapters[i].content;
    }

    final targetIndex =
        chapters.isEmpty ? 0 : (book.currentPage - 1).clamp(0, chapters.length - 1);
    final pageNum = targetIndex + 1;
    final updatedBook =
        chapters.isNotEmpty ? book.copyWith(totalPages: chapters.length) : book;
    final reflow = chapters.isNotEmpty
        ? await _pageLoader.loadChapterReflow(
            targetIndex,
            bookOverride: updatedBook,
            chaptersOverride: chapters,
          )
        : null;
    if (reflow != null && reflow.rawText.trim().isNotEmpty) {
      _pageLoader.bookPageTextIndex[pageNum] = reflow.rawText;
    }
    state = state.copyWith(
      currentBook: updatedBook,
      epubChapters: chapters,
      currentEpubChapterIndex: targetIndex,
      currentPage: pageNum,
      currentReflowData: reflow,
      isLoading: false,
    );
    await loadCurrentPageHighlights();
  }

  Future<void> _onAfterPdfPageLoaded() async {
    await loadCurrentPageHighlights();
    unawaited(_sessionPersistence.saveProgress());
  }

  Future<void> ensureOpticalDataForCurrentPage() =>
      _pageLoader.ensureOpticalDataForCurrentPage();

  Future<void> _loadFootnotes(int bookId) async {
    final res = await _ref.read(bookRepositoryProvider).getFootnotesForBook(bookId);
    if (res.isSuccess) state = state.copyWith(footnotes: res.dataOrNull ?? []);
  }

  Future<void> loadCurrentPageHighlights() async {
    final bookId = state.currentBook?.id;
    if (bookId == null) return;
    final res =
        await _ref.read(highlightRepositoryProvider).getHighlightsForBook(bookId);
    if (res.isSuccess) {
      final all = res.dataOrNull ?? const <HighlightEntity>[];
      state = state.copyWith(
        currentPageHighlights: all.where((h) => h.pageNumber == state.currentPage).toList(),
      );
    }
  }

  Future<void> jumpToPage(int pageNumber) async {
    final book = state.currentBook;
    if (book == null) return;
    if (_pageLoader.isChapterBasedFormat(book.format)) {
      if (state.epubChapters.isEmpty) return;
      await _jumpToChapter((pageNumber - 1).clamp(0, state.epubChapters.length - 1));
    } else {
      await _pageLoader.loadPdfPage(
        pageNumber,
        onAfterPageLoaded: _onAfterPdfPageLoaded,
      );
    }
  }

  Future<void> _jumpToChapter(int targetIndex) async {
    final pageNum = targetIndex + 1;
    final reflow = await _pageLoader.loadChapterReflow(targetIndex);
    if (reflow.rawText.trim().isNotEmpty) {
      _pageLoader.bookPageTextIndex[pageNum] = reflow.rawText;
    }
    state = state.copyWith(
      currentEpubChapterIndex: targetIndex,
      currentPage: pageNum,
      currentReflowData: reflow,
    );
    await loadCurrentPageHighlights();
    unawaited(_sessionPersistence.saveProgress());
  }

  void syncPdfPage(int pageNumber) {
    if (state.currentPage != pageNumber) {
      state = state.copyWith(currentPage: pageNumber);
      unawaited(loadCurrentPageHighlights());
      unawaited(_sessionPersistence.saveProgress());
    }
  }

  Future<void> nextPage() async {
    final book = state.currentBook;
    if (book == null) return;
    if (_pageLoader.isChapterBasedFormat(book.format)) {
      if (state.currentEpubChapterIndex < state.epubChapters.length - 1) {
        await _jumpToChapter(state.currentEpubChapterIndex + 1);
      }
    } else if (state.currentPage < book.totalPages) {
      await _pageLoader.loadPdfPage(
        state.currentPage + 1,
        onAfterPageLoaded: _onAfterPdfPageLoaded,
      );
    }
  }

  Future<void> previousPage() async {
    final book = state.currentBook;
    if (book == null) return;
    if (_pageLoader.isChapterBasedFormat(book.format)) {
      if (state.currentEpubChapterIndex > 0) {
        await _jumpToChapter(state.currentEpubChapterIndex - 1);
      }
    } else if (state.currentPage > 1) {
      await _pageLoader.loadPdfPage(
        state.currentPage - 1,
        onAfterPageLoaded: _onAfterPdfPageLoaded,
      );
    }
  }

  void setDisplayMode(ReaderDisplayMode mode, {bool userInitiated = true}) {
    state = state.copyWith(
      displayMode: mode,
      isOriginalPdfView: mode == ReaderDisplayMode.originalPdf,
      isXRaySplitMode: false,
      userLockedDisplayMode: userInitiated,
    );
    if (mode == ReaderDisplayMode.opticalReflow) {
      unawaited(ensureOpticalDataForCurrentPage());
    }
  }

  void toggleDualView() => setDisplayMode(
        state.isOriginalPdfView
            ? ReaderDisplayMode.textReflow
            : ReaderDisplayMode.originalPdf,
        userInitiated: true,
      );

  void toggleXRaySplitMode() => state = state.copyWith(
        isXRaySplitMode: !state.isXRaySplitMode,
        isOriginalPdfView: false,
      );

  void setOriginalPdfView(bool isOriginal) => setDisplayMode(
        isOriginal ? ReaderDisplayMode.originalPdf : ReaderDisplayMode.textReflow,
        userInitiated: true,
      );

  void toggleLineFocus() =>
      state = state.copyWith(isLineFocusEnabled: !state.isLineFocusEnabled);

  void togglePdfAutoCrop() =>
      state = state.copyWith(isPdfAutoCrop: !state.isPdfAutoCrop);

  void toggleZenMode() => state = state.copyWith(isZenMode: !state.isZenMode);

  void toggleOcrReviewHighlight() => state = state.copyWith(
        isOcrReviewHighlightEnabled: !state.isOcrReviewHighlightEnabled,
      );

  Future<void> applyOcrWordCorrection({
    required String originalWord,
    required String correctedWord,
    int? blockIndex,
    bool addToAutoCorrectRules = false,
  }) =>
      _ocrController.applyOcrWordCorrection(
        originalWord: originalWord,
        correctedWord: correctedWord,
        blockIndex: blockIndex,
        addToAutoCorrectRules: addToAutoCorrectRules,
      );

  Future<void> revertOcrAutoCorrection(OcrCorrectionItem item) =>
      _ocrController.revertOcrAutoCorrection(item);

  Future<void> ignoreOcrSuggestion(String suspiciousWord) =>
      _ocrController.ignoreOcrSuggestion(suspiciousWord);

  Future<void> recheckCurrentPage() => _ocrController.recheckCurrentPage();

  Future<void> addCustomAutoCorrectRule(String wrongWord, String correctWord) =>
      _ocrController.addCustomAutoCorrectRule(wrongWord, correctWord);

  Future<void> removeCustomAutoCorrectRule(String wrongWordKey) =>
      _ocrController.removeCustomAutoCorrectRule(wrongWordKey);

  Future<void> unignoreOcrWord(String word) =>
      _ocrController.unignoreOcrWord(word);

  Future<int> applyAllPageOcrSuggestions() =>
      _ocrController.applyAllPageOcrSuggestions();

  void cancelBookOcrScan() => _bookScanner.requestCancel();

  Future<void> scanEntireBookForOcr({int maxPdfPages = 80}) =>
      _bookScanner.scanEntireBookForOcr(maxPdfPages: maxPdfPages);

  Future<void> startMutalaaRitual({
    int durationMinutes = 15,
    AmbientSoundType sound = AmbientSoundType.ney,
  }) async {
    state = state.copyWith(
      isRitualActive: true,
      ritualRemainingSeconds: durationMinutes * 60,
      isLineFocusEnabled: true,
    );
    if (ambientService.currentType == AmbientSoundType.none) {
      await ambientService.playSound(sound);
    }
  }

  Future<void> stopMutalaaRitual() async {
    state = state.copyWith(isRitualActive: false, isLineFocusEnabled: false);
    await ambientService.stop();
  }

  void clearCompletionCelebration() =>
      state = state.copyWith(showCompletionCelebration: false);

  Future<void> toggleTts() async {
    if (ttsService.isPlaying) {
      await ttsService.pause();
    } else {
      final text = state.currentReflowData?.rawText ??
          (state.epubChapters.isNotEmpty
              ? state.epubChapters[state.currentEpubChapterIndex].content
              : '');
      await ttsService.speak(text);
    }
  }

  String getCurrentPagePlainText() => _sessionPersistence.getCurrentPagePlainText();

  List<(int, String)> getCurrentPageIndexableBlocks() =>
      _sessionPersistence.getCurrentPageIndexableBlocks();

  PageAiInsights getPageInsights() => _sessionPersistence.getPageInsights();

  PageAiInsights collectInsightsForPages(Iterable<int> pages) =>
      _sessionPersistence.collectInsightsForPages(pages);

  Future<ConceptRadarResult> buildConceptRadar(String concept) =>
      _sessionPersistence.buildConceptRadar(concept);

  Future<void> rescanCurrentPageWithAiOcr({OcrPrecisionMode? overrideMode}) =>
      _pageLoader.rescanCurrentPageWithAiOcr(overrideMode: overrideMode);

  @override
  void dispose() {
    _bookScanner.requestCancel(updateState: false);
    _pageLoader.dispose();
    _sessionPersistence.dispose();
    ttsService.dispose();
    ambientService.dispose();
    unawaited(_sessionPersistence.saveProgress());
    super.dispose();
  }
}

final readerProvider = StateNotifierProvider<ReaderNotifier, ReaderState>((ref) {
  return ReaderNotifier(ref);
});
