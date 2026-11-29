import 'package:flutter/foundation.dart';

import '../../../../domain/entities/book_entity.dart';
import '../../../../domain/entities/footnote_entity.dart';
import '../../../../domain/entities/highlight_entity.dart';
import '../../domain/reading_mode_hysteresis.dart';
import '../../engine/epub_parser_engine.dart';
import '../../engine/pdf_reflow_engine.dart';

/// Kitap geneli Gözden Geçir taramasında şüpheli kelime bulunan sayfa/bölüm özeti.
@immutable
class BookPageIssueSummary {
  final int pageNumber;
  final String title;
  final int suggestionCount;
  final int autoCorrectedCount;
  final List<String> previewWords;

  const BookPageIssueSummary({
    required this.pageNumber,
    required this.title,
    required this.suggestionCount,
    required this.autoCorrectedCount,
    this.previewWords = const [],
  });
}

/// Tüm kitabı Gözden Geçir tarama durumu.
@immutable
class BookOcrScanState {
  final bool isScanning;
  final int scannedPages;
  final int totalPages;
  final int totalAutoCorrected;
  final int totalRemainingSuggestions;
  final List<BookPageIssueSummary> pagesWithIssues;

  const BookOcrScanState({
    this.isScanning = false,
    this.scannedPages = 0,
    this.totalPages = 0,
    this.totalAutoCorrected = 0,
    this.totalRemainingSuggestions = 0,
    this.pagesWithIssues = const [],
  });

  BookOcrScanState copyWith({
    bool? isScanning,
    int? scannedPages,
    int? totalPages,
    int? totalAutoCorrected,
    int? totalRemainingSuggestions,
    List<BookPageIssueSummary>? pagesWithIssues,
  }) {
    return BookOcrScanState(
      isScanning: isScanning ?? this.isScanning,
      scannedPages: scannedPages ?? this.scannedPages,
      totalPages: totalPages ?? this.totalPages,
      totalAutoCorrected: totalAutoCorrected ?? this.totalAutoCorrected,
      totalRemainingSuggestions:
          totalRemainingSuggestions ?? this.totalRemainingSuggestions,
      pagesWithIssues: pagesWithIssues ?? this.pagesWithIssues,
    );
  }
}

/// Okuyucu ekranının değişmez (immutable) durum modeli.
@immutable
class ReaderState {
  final BookEntity? currentBook;
  final int currentPage;
  final bool isOriginalPdfView;
  final bool isLineFocusEnabled;
  final bool isLoading;
  final ReflowPageData? currentReflowData;
  final List<EpubParsedChapter> epubChapters;
  final int currentEpubChapterIndex;
  final String? activeTtsWord;
  final int ttsWordStart;
  final int ttsWordEnd;
  final bool isTtsPlaying;
  final List<InlineFootnoteEntity> footnotes;
  final List<HighlightEntity> currentPageHighlights;
  final bool isPdfAutoCrop;
  final bool isZenMode;
  final bool isXRaySplitMode;
  final bool isRitualActive;
  final int ritualRemainingSeconds;
  final bool showCompletionCelebration;
  final bool isOcrReviewHighlightEnabled;
  final BookOcrScanState bookOcrScan;
  final ReaderDisplayMode displayMode;
  final bool userLockedDisplayMode;

  const ReaderState({
    this.currentBook,
    this.currentPage = 1,
    this.isOriginalPdfView = false,
    this.isLineFocusEnabled = false,
    this.isLoading = true,
    this.currentReflowData,
    this.epubChapters = const [],
    this.currentEpubChapterIndex = 0,
    this.activeTtsWord,
    this.ttsWordStart = 0,
    this.ttsWordEnd = 0,
    this.isTtsPlaying = false,
    this.footnotes = const [],
    this.currentPageHighlights = const [],
    this.isPdfAutoCrop = false,
    this.isZenMode = false,
    this.isXRaySplitMode = false,
    this.isRitualActive = false,
    this.ritualRemainingSeconds = 900,
    this.showCompletionCelebration = false,
    this.isOcrReviewHighlightEnabled = false,
    this.bookOcrScan = const BookOcrScanState(),
    this.displayMode = ReaderDisplayMode.textReflow,
    this.userLockedDisplayMode = false,
  });

  ReaderState copyWith({
    BookEntity? currentBook,
    int? currentPage,
    bool? isOriginalPdfView,
    bool? isLineFocusEnabled,
    bool? isLoading,
    ReflowPageData? currentReflowData,
    List<EpubParsedChapter>? epubChapters,
    int? currentEpubChapterIndex,
    String? activeTtsWord,
    int? ttsWordStart,
    int? ttsWordEnd,
    bool? isTtsPlaying,
    List<InlineFootnoteEntity>? footnotes,
    List<HighlightEntity>? currentPageHighlights,
    bool? isPdfAutoCrop,
    bool? isZenMode,
    bool? isXRaySplitMode,
    bool? isRitualActive,
    int? ritualRemainingSeconds,
    bool? showCompletionCelebration,
    bool? isOcrReviewHighlightEnabled,
    BookOcrScanState? bookOcrScan,
    ReaderDisplayMode? displayMode,
    bool? userLockedDisplayMode,
  }) {
    return ReaderState(
      currentBook: currentBook ?? this.currentBook,
      currentPage: currentPage ?? this.currentPage,
      isOriginalPdfView: isOriginalPdfView ?? this.isOriginalPdfView,
      isLineFocusEnabled: isLineFocusEnabled ?? this.isLineFocusEnabled,
      isLoading: isLoading ?? this.isLoading,
      currentReflowData: currentReflowData ?? this.currentReflowData,
      epubChapters: epubChapters ?? this.epubChapters,
      currentEpubChapterIndex:
          currentEpubChapterIndex ?? this.currentEpubChapterIndex,
      activeTtsWord: activeTtsWord,
      ttsWordStart: ttsWordStart ?? this.ttsWordStart,
      ttsWordEnd: ttsWordEnd ?? this.ttsWordEnd,
      isTtsPlaying: isTtsPlaying ?? this.isTtsPlaying,
      footnotes: footnotes ?? this.footnotes,
      currentPageHighlights:
          currentPageHighlights ?? this.currentPageHighlights,
      isPdfAutoCrop: isPdfAutoCrop ?? this.isPdfAutoCrop,
      isZenMode: isZenMode ?? this.isZenMode,
      isXRaySplitMode: isXRaySplitMode ?? this.isXRaySplitMode,
      isRitualActive: isRitualActive ?? this.isRitualActive,
      ritualRemainingSeconds:
          ritualRemainingSeconds ?? this.ritualRemainingSeconds,
      showCompletionCelebration:
          showCompletionCelebration ?? this.showCompletionCelebration,
      isOcrReviewHighlightEnabled:
          isOcrReviewHighlightEnabled ?? this.isOcrReviewHighlightEnabled,
      bookOcrScan: bookOcrScan ?? this.bookOcrScan,
      displayMode: displayMode ?? this.displayMode,
      userLockedDisplayMode:
          userLockedDisplayMode ?? this.userLockedDisplayMode,
    );
  }
}
