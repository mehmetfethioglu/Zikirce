import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../data/datasources/database_helper.dart';
import '../../../../domain/entities/book_entity.dart';
import '../../domain/content_block.dart';
import '../../domain/ocr_precision_profile.dart';
import '../../domain/reading_mode_hysteresis.dart';
import '../../engine/epub_parser_engine.dart';
import '../../engine/ocr_proofreader_engine.dart';
import '../../engine/pdf_reflow_engine.dart';
import '../../engine/text_segmenter.dart';
import '../../services/reader_prefetch_queue.dart';
import '../../services/scanned_pdf_ocr_service.dart';
import '../../services/tesseract_model_manager.dart';
import 'ocr_precision_provider.dart';
import 'reader_state.dart';

/// Manages PDF/EPUB page loading, LRU memory cache, in-flight deduplication,
/// neighbor prefetching, optical mask enrichment, and per-page AI OCR rescans.
class ReaderPageLoader {
  final Ref _ref;
  final ReaderState Function() _getState;
  final void Function(ReaderState) _setState;
  final bool Function() _isMounted;

  final PdfReflowEngine pdfEngine = const PdfReflowEngine();
  final EpubParserEngine epubEngine = const EpubParserEngine();
  final Map<int, String> bookPageTextIndex = {};
  final Map<int, ReflowPageData> _memoryPageCache = {};
  final Map<int, Future<ReflowPageData>> _inFlightPageLoads = {};
  final List<double> _openingPageConfidences = [];
  int _activeLoadToken = 0;
  late final ReaderPrefetchQueue _prefetchQueue;

  ReaderPageLoader(this._ref, this._getState, this._setState, this._isMounted) {
    _prefetchQueue = ReaderPrefetchQueue(loadPage: prefetchBackgroundPdfPage);
  }

  bool isChapterBasedFormat(BookFormat format) =>
      format == BookFormat.epub ||
      format == BookFormat.markdown ||
      format == BookFormat.txt;

  void resetForNewBook() {
    bookPageTextIndex.clear();
    _memoryPageCache.clear();
    _inFlightPageLoads.clear();
    _activeLoadToken++;
    _prefetchQueue.cancelPending();
    _openingPageConfidences.clear();
  }

  void putMemoryPageCache(int pageNumber, ReflowPageData data) {
    _memoryPageCache.remove(pageNumber);
    _memoryPageCache[pageNumber] = data;
    if (_memoryPageCache.length > 16) {
      _memoryPageCache.remove(_memoryPageCache.keys.first);
    }
  }

  Future<ReflowPageData> loadChapterReflow(
    int chapterIndex, {
    BookEntity? bookOverride,
    List<EpubParsedChapter>? chaptersOverride,
  }) async {
    final state = _getState();
    final book = bookOverride ?? state.currentBook;
    final chapters = chaptersOverride ?? state.epubChapters;
    if (chapters.isEmpty) {
      return ReflowPageData(
        pageNumber: chapterIndex + 1,
        rawText: '',
        paragraphs: const [],
        hasTextContent: false,
      );
    }
    final safeIndex = chapterIndex.clamp(0, chapters.length - 1);
    final pageNumber = safeIndex + 1;
    final chapter = chapters[safeIndex];
    final filePath = book?.filePath ?? '';

    if (filePath.isNotEmpty && !filePath.startsWith('sample://')) {
      try {
        final cached = await const ScannedPdfOcrService()
            .tryGetCachedOrCorrectedPage(filePath: filePath, pageIndex: safeIndex);
        if (cached != null && cached.blocks.isNotEmpty) {
          return ReflowPageData(
            pageNumber: pageNumber,
            rawText: cached.rawText,
            paragraphs: toParagraphSegments(cached.blocks),
            contentBlocks: cached.blocks,
            hasTextContent: cached.blocks.isNotEmpty,
            isCoverOrImagePage: false,
            hasNonLatinOrVisualWarning: cached.hasNonLatinOrVisualWarning,
            ocrReviewReport: cached.ocrReviewReport,
          );
        }
      } catch (e) {
        debugPrint('ReaderPageLoader chapter cache load warning: $e');
      }
    }
    return _buildReflowDataFromChapter(chapter, pageNumber);
  }

  ReflowPageData _buildReflowDataFromChapter(EpubParsedChapter ch, int pageNum) {
    final hasTitle = ch.paragraphs.isNotEmpty &&
        ch.paragraphs.first.rawText.trim().toLowerCase() == ch.title.trim().toLowerCase();
    final blocks = <ContentBlock>[
      if (ch.title.trim().isNotEmpty && !hasTitle)
        TextBlock(text: ch.title.trim(), isHeading: true),
      for (final p in ch.paragraphs)
        TextBlock(
          text: p.rawText,
          isHeading: p.isHeading,
          isArabic: p.isArabic,
          footnoteAnchors: p.footnoteAnchors,
        ),
    ];
    final proofread = OcrProofreaderEngine.proofreadBlocks(blocks);
    final updatedRaw =
        proofread.blocks.whereType<TextBlock>().map((b) => b.text).join('\n\n');
    final updatedParas = toParagraphSegments(proofread.blocks);
    return ReflowPageData(
      pageNumber: pageNum,
      rawText: updatedRaw.isNotEmpty ? updatedRaw : ch.content,
      paragraphs: updatedParas.isNotEmpty ? updatedParas : ch.paragraphs,
      contentBlocks: proofread.blocks,
      hasTextContent: proofread.blocks.isNotEmpty || ch.content.trim().isNotEmpty,
      isCoverOrImagePage: false,
      ocrReviewReport: proofread.report,
    );
  }

  static List<ParagraphSegment> toParagraphSegments(List<ContentBlock> blocks) => [
        for (final b in blocks.whereType<TextBlock>())
          ParagraphSegment(
            rawText: b.text,
            isHeading: b.isHeading,
            isArabic: b.isArabic,
            footnoteAnchors: b.footnoteAnchors,
          ),
      ];

  Future<ReflowPageData> extractPdfPageDeduplicated(
    String filePath,
    int pageNumber, {
    bool forceAiOcr = false,
  }) {
    if (!forceAiOcr) {
      final cached = _memoryPageCache.remove(pageNumber);
      if (cached != null) {
        _memoryPageCache[pageNumber] = cached;
        return Future<ReflowPageData>.value(cached);
      }
      final existing = _inFlightPageLoads[pageNumber];
      if (existing != null) return existing;
    }

    final activeProfile = OcrPrecisionProfile.forMode(_ref.read(ocrPrecisionProvider));
    final future = pdfEngine
        .extractPage(
          filePath,
          pageNumber - 1,
          forceAiOcr: forceAiOcr,
          precisionProfile: activeProfile,
        )
        .then((data) {
      if (_isMounted()) putMemoryPageCache(pageNumber, data);
      return data;
    });
    _inFlightPageLoads[pageNumber] = future;
    future.whenComplete(() {
      if (identical(_inFlightPageLoads[pageNumber], future)) {
        _inFlightPageLoads.remove(pageNumber);
      }
    });
    return future;
  }

  Future<void> loadPdfPage(
    int pageNumber, {
    required Future<void> Function() onAfterPageLoaded,
  }) async {
    final state = _getState();
    final total = state.currentBook?.totalPages ?? 1;
    final validPage = pageNumber.clamp(1, total > 0 ? total : 1);
    final filePath = state.currentBook?.filePath ?? '';
    final loadToken = ++_activeLoadToken;
    _prefetchQueue.cancelPending();

    final memHit = _memoryPageCache.remove(validPage);
    if (memHit != null) {
      _memoryPageCache[validPage] = memHit;
      await _applyLoadedPdfPage(validPage, total, memHit, onAfterPageLoaded);
      return;
    }

    _setState(_getState().copyWith(currentPage: validPage, isLoading: true));
    final reflow = await extractPdfPageDeduplicated(filePath, validPage);
    if (!_isMounted() || loadToken != _activeLoadToken) return;
    await _applyLoadedPdfPage(validPage, total, reflow, onAfterPageLoaded);
  }

  Future<void> _applyLoadedPdfPage(
    int validPage,
    int total,
    ReflowPageData reflow,
    Future<void> Function() onAfterPageLoaded,
  ) async {
    if (reflow.rawText.trim().isNotEmpty) bookPageTextIndex[validPage] = reflow.rawText;
    final effectiveMode = _resolveEffectivePdfMode(reflow);
    _setState(_getState().copyWith(
      currentPage: validPage,
      currentReflowData: reflow,
      displayMode: effectiveMode,
      isLoading: false,
    ));
    if (effectiveMode == ReaderDisplayMode.opticalReflow &&
        reflow.opticalWordBlobs.isEmpty) {
      unawaited(ensureOpticalDataForCurrentPage());
    }
    await onAfterPageLoaded();
    unawaited(_prefetchQueue.prioritizeNeighbors(
      activePage: validPage,
      totalPages: total,
      initialDelay: const Duration(milliseconds: 220),
    ));
  }

  ReaderDisplayMode _resolveEffectivePdfMode(ReflowPageData reflow) {
    final state = _getState();
    var effectiveMode = state.displayMode;
    if (state.currentBook?.format == BookFormat.pdf &&
        !state.isOriginalPdfView &&
        !state.userLockedDisplayMode) {
      if (_openingPageConfidences.length < 3) {
        _openingPageConfidences.add(reflow.ocrConfidence);
      }
      final bookDefault = ReadingModeHysteresis.decideBookDefaultMode(
        initialPageConfidences: _openingPageConfidences,
        hasDenseNonLatin: reflow.hasNonLatinOrVisualWarning,
      );
      effectiveMode = ReadingModeHysteresis.resolveEffectiveModeForPage(
        activeBookMode: bookDefault,
        userExplicitlySelectedMode: false,
        pageConfidence: reflow.ocrConfidence,
        hasOpticalData: reflow.opticalWordBlobs.isNotEmpty,
      );
    }
    return effectiveMode;
  }

  Future<void> prefetchBackgroundPdfPage(int pageNumber) async {
    final filePath = _getState().currentBook?.filePath;
    if (filePath == null || filePath.isEmpty || pageNumber < 1) return;
    final prefetched = await extractPdfPageDeduplicated(filePath, pageNumber);
    if (prefetched.rawText.trim().isNotEmpty) bookPageTextIndex[pageNumber] = prefetched.rawText;
  }

  Future<void> ensureOpticalDataForCurrentPage() async {
    final state = _getState();
    final book = state.currentBook;
    final currentReflow = state.currentReflowData;
    if (book == null ||
        currentReflow == null ||
        book.format != BookFormat.pdf ||
        book.filePath.startsWith('sample://')) {
      return;
    }
    if (currentReflow.opticalWordBlobs.isNotEmpty &&
        (currentReflow.opticalAlphaMaskPath?.isNotEmpty ?? false)) {
      return;
    }
    final maskEntry = await const ScannedPdfOcrService().generateOpticalMaskOnly(
      filePath: book.filePath,
      pageIndex: (state.currentPage - 1).clamp(0, 999999),
    );
    if (maskEntry == null || !_isMounted() || _getState().currentPage != currentReflow.pageNumber) {
      return;
    }
    final updated = currentReflow.copyWith(
      opticalAlphaMaskPath: maskEntry.maskImagePath,
      opticalWordBlobs: maskEntry.wordBlobs,
      opticalImageWidth: maskEntry.imageWidth,
      opticalImageHeight: maskEntry.imageHeight,
      detectedSkewDeg: maskEntry.detectedSkewDeg,
    );
    putMemoryPageCache(currentReflow.pageNumber, updated);
    _setState(_getState().copyWith(currentReflowData: updated));
  }

  Future<void> rescanCurrentPageWithAiOcr({OcrPrecisionMode? overrideMode}) async {
    final state = _getState();
    final book = state.currentBook;
    if (book == null || book.format != BookFormat.pdf ||
        book.filePath.isEmpty || book.filePath.startsWith('sample://')) {
      return;
    }
    final pageNumber = state.currentPage;
    final pageIndex = (pageNumber - 1).clamp(0, 999999);
    final loadToken = ++_activeLoadToken;
    final profile = OcrPrecisionProfile.forMode(overrideMode ?? _ref.read(ocrPrecisionProvider));
    _prefetchQueue.cancelPending();
    _memoryPageCache.remove(pageNumber);
    _inFlightPageLoads.remove(pageNumber);
    _setState(_getState().copyWith(isLoading: true));
    if (overrideMode == OcrPrecisionMode.highPrecision) {
      unawaited(TesseractModelManager.instance.ensureModelsDownloadedInBackground());
    }
    try {
      await DatabaseHelper.instance.deleteScannedOcrPage(book.filePath, pageIndex);
      final reflow = await pdfEngine.extractPage(
        book.filePath, pageIndex, forceAiOcr: true, precisionProfile: profile,
      );
      if (!_isMounted() || loadToken != _activeLoadToken) return;
      if (reflow.rawText.trim().isNotEmpty) bookPageTextIndex[pageNumber] = reflow.rawText;
      putMemoryPageCache(pageNumber, reflow);
      _setState(_getState().copyWith(currentReflowData: reflow, isLoading: false));
    } catch (e) {
      debugPrint('ReaderPageLoader rescanCurrentPageWithAiOcr warning: $e');
      if (_isMounted()) _setState(_getState().copyWith(isLoading: false));
    }
  }

  void dispose() {
    _activeLoadToken++;
    _memoryPageCache.clear();
    _inFlightPageLoads.clear();
    _prefetchQueue.dispose();
  }
}
