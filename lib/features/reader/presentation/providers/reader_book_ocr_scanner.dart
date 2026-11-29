import 'package:flutter/foundation.dart';

import '../../../../domain/entities/book_entity.dart';
import '../../engine/epub_parser_engine.dart';
import '../../engine/ocr_proofreader_engine.dart';
import '../../engine/pdf_reflow_engine.dart';
import '../../services/scanned_pdf_ocr_service.dart';
import 'reader_page_loader.dart';
import 'reader_state.dart';

/// Orchestrates whole-book OCR proofreading scans across EPUB chapters or PDF pages.
class ReaderBookOcrScanner {
  final ReaderState Function() _getState;
  final void Function(ReaderState) _setState;
  final ReaderPageLoader _pageLoader;
  bool _cancelRequested = false;

  ReaderBookOcrScanner(this._getState, this._setState, this._pageLoader);

  void requestCancel({bool updateState = true}) {
    _cancelRequested = true;
    if (updateState && _getState().bookOcrScan.isScanning) {
      _setState(_getState().copyWith(
        bookOcrScan: _getState().bookOcrScan.copyWith(isScanning: false),
      ));
    }
  }

  Future<void> scanEntireBookForOcr({int maxPdfPages = 80}) async {
    final state = _getState();
    final book = state.currentBook;
    if (book == null || state.bookOcrScan.isScanning) return;

    await OcrProofreaderEngine.ensureInitialized();
    _cancelRequested = false;

    final isChapterBased = _pageLoader.isChapterBasedFormat(book.format);
    final totalPages = isChapterBased
        ? state.epubChapters.length
        : (book.totalPages > 0 ? book.totalPages : 1).clamp(1, maxPdfPages);
    if (totalPages <= 0) return;

    _setState(state.copyWith(
      bookOcrScan: BookOcrScanState(
        isScanning: true,
        scannedPages: 0,
        totalPages: totalPages,
      ),
    ));

    final issues = <BookPageIssueSummary>[];
    final updatedChapters = isChapterBased
        ? List<EpubParsedChapter>.from(state.epubChapters)
        : null;
    int totalAuto = 0;
    int totalSuggestions = 0;

    for (int pageNum = 1; pageNum <= totalPages; pageNum++) {
      if (_cancelRequested) break;
      final outcome = await _scanBookPage(
        book: book,
        pageNum: pageNum,
        isChapterBased: isChapterBased,
        updatedChapters: updatedChapters,
      );
      if (_cancelRequested) break;

      if (outcome != null) {
        totalAuto += outcome.report.autoCorrectedCount;
        totalSuggestions += outcome.report.suggestionCount;
        if (outcome.report.suggestionCount > 0) {
          issues.add(BookPageIssueSummary(
            pageNumber: pageNum,
            title: outcome.title,
            suggestionCount: outcome.report.suggestionCount,
            autoCorrectedCount: outcome.report.autoCorrectedCount,
            previewWords: outcome.report.suggestions
                .take(4)
                .map((s) => s.suspiciousWord)
                .toList(),
          ));
        }
        if (pageNum == _getState().currentPage && outcome.reflow != null) {
          _setState(_getState().copyWith(currentReflowData: outcome.reflow));
        }
      }

      _setState(_getState().copyWith(
        epubChapters: updatedChapters,
        bookOcrScan: BookOcrScanState(
          isScanning: !_cancelRequested && pageNum < totalPages,
          scannedPages: pageNum,
          totalPages: totalPages,
          totalAutoCorrected: totalAuto,
          totalRemainingSuggestions: totalSuggestions,
          pagesWithIssues: List<BookPageIssueSummary>.unmodifiable(issues),
        ),
      ));
      await Future<void>.delayed(Duration.zero);
    }

    if (_getState().bookOcrScan.isScanning) {
      _setState(_getState().copyWith(
        bookOcrScan: _getState().bookOcrScan.copyWith(isScanning: false),
      ));
    }
  }

  Future<({String title, OcrPageReviewReport report, ReflowPageData? reflow})?>
      _scanBookPage({
    required BookEntity book,
    required int pageNum,
    required bool isChapterBased,
    required List<EpubParsedChapter>? updatedChapters,
  }) async {
    final pageIndex = pageNum - 1;
    try {
      if (isChapterBased) {
        return _scanChapterPage(
          book: book,
          pageNum: pageNum,
          pageIndex: pageIndex,
          updatedChapters: updatedChapters,
        );
      }
      return _scanPdfPage(book: book, pageNum: pageNum, pageIndex: pageIndex);
    } catch (e) {
      debugPrint('ReaderBookOcrScanner page $pageNum warning: $e');
      return null;
    }
  }

  Future<({String title, OcrPageReviewReport report, ReflowPageData? reflow})?>
      _scanChapterPage({
    required BookEntity book,
    required int pageNum,
    required int pageIndex,
    required List<EpubParsedChapter>? updatedChapters,
  }) async {
    final chapters = _getState().epubChapters;
    if (pageIndex < 0 || pageIndex >= chapters.length) return null;
    final chapter = chapters[pageIndex];
    final reflow = await _pageLoader.loadChapterReflow(
      pageIndex,
      bookOverride: book,
    );
    if (updatedChapters != null && reflow.rawText.trim().isNotEmpty) {
      updatedChapters[pageIndex] = EpubParsedChapter(
        title: chapter.title,
        content: reflow.rawText,
        paragraphs: reflow.paragraphs,
      );
    }
    _indexAndPersistIfNeeded(book, pageNum, pageIndex, reflow);
    final title = chapter.title.trim().isNotEmpty
        ? chapter.title.trim()
        : 'Bölüm $pageNum';
    return (title: title, report: reflow.ocrReviewReport, reflow: reflow);
  }

  Future<({String title, OcrPageReviewReport report, ReflowPageData? reflow})?>
      _scanPdfPage({
    required BookEntity book,
    required int pageNum,
    required int pageIndex,
  }) async {
    if (book.filePath.isNotEmpty && !book.filePath.startsWith('sample://')) {
      final cached = await const ScannedPdfOcrService().tryGetCachedOrCorrectedPage(
        filePath: book.filePath,
        pageIndex: pageIndex,
      );
      if (cached != null) {
        if (cached.rawText.trim().isNotEmpty) {
          _pageLoader.bookPageTextIndex[pageNum] = cached.rawText;
        }
        final cachedReflow = ReflowPageData(
          pageNumber: pageNum,
          rawText: cached.rawText,
          paragraphs: ReaderPageLoader.toParagraphSegments(cached.blocks),
          contentBlocks: cached.blocks,
          hasTextContent: cached.blocks.isNotEmpty,
          hasNonLatinOrVisualWarning: cached.hasNonLatinOrVisualWarning,
          ocrReviewReport: cached.ocrReviewReport,
          ocrEngine: cached.ocrEngine,
        );
        return (
          title: 'Sayfa $pageNum',
          report: cached.ocrReviewReport,
          reflow: cachedReflow,
        );
      }
    }

    final reflow = await _pageLoader.pdfEngine.extractPage(book.filePath, pageIndex);
    _indexAndPersistIfNeeded(book, pageNum, pageIndex, reflow);
    return (
      title: 'Sayfa $pageNum',
      report: reflow.ocrReviewReport,
      reflow: reflow,
    );
  }

  Future<void> _indexAndPersistIfNeeded(
    BookEntity book,
    int pageNum,
    int pageIndex,
    ReflowPageData reflow,
  ) async {
    if (reflow.rawText.trim().isNotEmpty) {
      _pageLoader.bookPageTextIndex[pageNum] = reflow.rawText;
    }
    if (reflow.ocrReviewReport.autoCorrectedCount > 0 &&
        reflow.contentBlocks.isNotEmpty &&
        book.filePath.isNotEmpty &&
        !book.filePath.startsWith('sample://')) {
      await const ScannedPdfOcrService().persistCorrectedPageBlocks(
        filePath: book.filePath,
        pageIndex: pageIndex,
        blocks: reflow.contentBlocks,
        hasNonLatin: reflow.hasNonLatinOrVisualWarning,
      );
    }
  }
}
