import '../../domain/content_block.dart';
import '../../engine/epub_parser_engine.dart';
import '../../engine/ocr_proofreader_engine.dart';
import '../../engine/text_segmenter.dart';
import '../../services/scanned_pdf_ocr_service.dart';
import 'reader_page_loader.dart';
import 'reader_state.dart';

/// Single-page OCR proofreading, manual correction, revert, ignore, and
/// custom auto-correct rule controller.
class ReaderOcrReviewController {
  final ReaderState Function() _getState;
  final void Function(ReaderState) _setState;
  final ReaderPageLoader _pageLoader;

  const ReaderOcrReviewController(this._getState, this._setState, this._pageLoader);

  Future<void> applyOcrWordCorrection({
    required String originalWord,
    required String correctedWord,
    int? blockIndex,
    bool addToAutoCorrectRules = false,
  }) async {
    final currentReflow = _getState().currentReflowData;
    if (currentReflow == null) return;
    final cleanOrig = originalWord.trim();
    final cleanCorr = correctedWord.trim();
    if (cleanOrig.isEmpty || cleanCorr.isEmpty) return;

    if (addToAutoCorrectRules) {
      await OcrProofreaderEngine.addAutoCorrectRule(cleanOrig, cleanCorr);
    }
    final updatedBlocks = OcrProofreaderEngine.replaceWordInBlocks(
      blocks: currentReflow.contentBlocks,
      targetWord: cleanOrig,
      replacementWord: cleanCorr,
      onlyBlockIndex: addToAutoCorrectRules ? null : blockIndex,
    );

    await _commitUpdatedPageBlocks(
      updatedBlocks,
      addedCorrection: OcrCorrectionItem(
        id: 'manual_${DateTime.now().millisecondsSinceEpoch}',
        originalWord: cleanOrig,
        correctedWord: cleanCorr,
        contextSnippet: '$cleanOrig ➔ $cleanCorr',
        blockIndex: blockIndex ?? 0,
        ruleCategory: addToAutoCorrectRules
            ? 'Kalıcı Otomatik Düzeltme Kuralı'
            : 'Sayfa İçi Tashih',
        confidence: 1.0,
      ),
      resolvedSuspiciousWord: cleanOrig,
    );
  }

  Future<void> revertOcrAutoCorrection(OcrCorrectionItem item) async {
    final currentReflow = _getState().currentReflowData;
    if (currentReflow == null) return;
    await OcrProofreaderEngine.addIgnoredWord(item.originalWord);

    final updatedBlocks = OcrProofreaderEngine.replaceWordInBlocks(
      blocks: currentReflow.contentBlocks,
      targetWord: item.correctedWord,
      replacementWord: item.originalWord,
      onlyBlockIndex: item.blockIndex,
    );
    final remainingAuto = currentReflow.ocrReviewReport.autoCorrections
        .where((c) => c.id != item.id)
        .toList();

    await _commitUpdatedPageBlocks(
      updatedBlocks,
      overrideAutoCorrections: remainingAuto,
    );
  }

  Future<void> ignoreOcrSuggestion(String suspiciousWord) async {
    final currentReflow = _getState().currentReflowData;
    if (currentReflow == null) return;
    await OcrProofreaderEngine.addIgnoredWord(suspiciousWord);

    final targetLower = OcrProofreaderEngine.toTurkishLower(suspiciousWord);
    final existingReport = currentReflow.ocrReviewReport;
    final remaining = existingReport.suggestions
        .where(
          (s) => OcrProofreaderEngine.toTurkishLower(s.suspiciousWord) != targetLower,
        )
        .toList();

    _setState(_getState().copyWith(
      currentReflowData: currentReflow.copyWith(
        ocrReviewReport: existingReport.copyWith(suggestions: remaining),
      ),
    ));
  }

  Future<void> recheckCurrentPage() async {
    final currentReflow = _getState().currentReflowData;
    if (currentReflow == null) return;

    await OcrProofreaderEngine.ensureInitialized();
    final proofread = OcrProofreaderEngine.proofreadBlocks(
      currentReflow.contentBlocks,
      unhealedRawText: currentReflow.rawText,
      cachedAutoCorrections: currentReflow.ocrReviewReport.autoCorrections,
    );
    await _commitUpdatedPageBlocks(
      proofread.blocks,
      overrideAutoCorrections: proofread.report.autoCorrections,
      overrideSuggestions: proofread.report.suggestions,
      overrideTotalWordsScanned: proofread.report.totalWordsScanned,
    );
  }

  Future<void> addCustomAutoCorrectRule(String wrongWord, String correctWord) async {
    await OcrProofreaderEngine.addAutoCorrectRule(wrongWord, correctWord);
    await recheckCurrentPage();
  }

  Future<void> removeCustomAutoCorrectRule(String wrongWordKey) async {
    await OcrProofreaderEngine.removeAutoCorrectRule(wrongWordKey);
    await recheckCurrentPage();
  }

  Future<void> unignoreOcrWord(String word) async {
    await OcrProofreaderEngine.removeIgnoredWord(word);
    await recheckCurrentPage();
  }

  Future<int> applyAllPageOcrSuggestions() async {
    final currentReflow = _getState().currentReflowData;
    if (currentReflow == null) return 0;

    final pending = currentReflow.ocrReviewReport.suggestions
        .where((s) => s.suggestions.isNotEmpty)
        .toList();
    if (pending.isEmpty) return 0;

    var workingBlocks = currentReflow.contentBlocks;
    final newlyApplied = [...currentReflow.ocrReviewReport.autoCorrections];
    int appliedCount = 0;

    for (final item in pending) {
      final best = item.suggestions.first;
      workingBlocks = OcrProofreaderEngine.replaceWordInBlocks(
        blocks: workingBlocks,
        targetWord: item.suspiciousWord,
        replacementWord: best,
      );
      newlyApplied.add(OcrCorrectionItem(
        id: 'batch_${DateTime.now().millisecondsSinceEpoch}_$appliedCount',
        originalWord: item.suspiciousWord,
        correctedWord: best,
        contextSnippet: item.contextSnippet,
        blockIndex: item.blockIndex,
        ruleCategory: 'Toplu Otomatik Tashih',
        confidence: 0.92,
      ));
      appliedCount++;
    }

    await _commitUpdatedPageBlocks(
      workingBlocks,
      overrideAutoCorrections: newlyApplied,
      clearAllSuggestions: true,
    );
    return appliedCount;
  }

  Future<void> _commitUpdatedPageBlocks(
    List<ContentBlock> updatedBlocks, {
    OcrCorrectionItem? addedCorrection,
    String? resolvedSuspiciousWord,
    List<OcrCorrectionItem>? overrideAutoCorrections,
    List<OcrSuggestionItem>? overrideSuggestions,
    int? overrideTotalWordsScanned,
    bool clearAllSuggestions = false,
  }) async {
    final state = _getState();
    final currentReflow = state.currentReflowData;
    if (currentReflow == null) return;

    final updatedParagraphs = ReaderPageLoader.toParagraphSegments(updatedBlocks);
    final updatedRawText =
        updatedBlocks.whereType<TextBlock>().map((b) => b.text).join('\n\n');
    final prevReport = currentReflow.ocrReviewReport;
    final resolvedLower = resolvedSuspiciousWord == null
        ? null
        : OcrProofreaderEngine.toTurkishLower(resolvedSuspiciousWord);

    final nextSuggestions = clearAllSuggestions
        ? const <OcrSuggestionItem>[]
        : (overrideSuggestions ??
            prevReport.suggestions
                .where((s) =>
                    resolvedLower == null ||
                    OcrProofreaderEngine.toTurkishLower(s.suspiciousWord) !=
                        resolvedLower)
                .toList());

    final nextReflow = currentReflow.copyWith(
      rawText: updatedRawText,
      paragraphs: updatedParagraphs,
      contentBlocks: updatedBlocks,
      ocrReviewReport: prevReport.copyWith(
        autoCorrections: overrideAutoCorrections ??
            [
              if (addedCorrection != null) addedCorrection,
              ...prevReport.autoCorrections,
            ],
        suggestions: nextSuggestions,
        totalWordsScanned: overrideTotalWordsScanned,
      ),
    );

    final nextChapters = _updateCurrentChapterIfNeeded(
      state: state,
      updatedRawText: updatedRawText,
      updatedParagraphs: updatedParagraphs,
    );
    _pageLoader.bookPageTextIndex[state.currentPage] = updatedRawText;
    _pageLoader.putMemoryPageCache(nextReflow.pageNumber, nextReflow);
    _setState(state.copyWith(
      currentReflowData: nextReflow,
      epubChapters: nextChapters,
    ));

    final bookPath = _getState().currentBook?.filePath ?? '';
    if (bookPath.isNotEmpty && !bookPath.startsWith('sample://')) {
      await const ScannedPdfOcrService().persistCorrectedPageBlocks(
        filePath: bookPath,
        pageIndex: (_getState().currentPage - 1).clamp(0, 99999),
        blocks: updatedBlocks,
        hasNonLatin: currentReflow.hasNonLatinOrVisualWarning,
      );
    }
  }

  List<EpubParsedChapter>? _updateCurrentChapterIfNeeded({
    required ReaderState state,
    required String updatedRawText,
    required List<ParagraphSegment> updatedParagraphs,
  }) {
    final book = state.currentBook;
    if (book == null ||
        !_pageLoader.isChapterBasedFormat(book.format) ||
        state.epubChapters.isEmpty ||
        state.currentEpubChapterIndex < 0 ||
        state.currentEpubChapterIndex >= state.epubChapters.length) {
      return null;
    }
    final idx = state.currentEpubChapterIndex;
    final oldChapter = state.epubChapters[idx];
    final nextChapters = List<EpubParsedChapter>.from(state.epubChapters);
    nextChapters[idx] = EpubParsedChapter(
      title: oldChapter.title,
      content: updatedRawText,
      paragraphs: updatedParagraphs,
    );
    return nextChapters;
  }
}
