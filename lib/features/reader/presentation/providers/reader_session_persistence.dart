import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/repository_providers.dart';
import '../../../../core/services/reading_notification_service.dart';
import '../../../../domain/entities/reading_session_entity.dart';
import '../../../speed_reading/presentation/providers/speed_reading_provider.dart';
import '../../domain/content_block.dart';
import '../../engine/text_segmenter.dart';
import '../../services/offline_ai_service.dart';
import 'reader_page_loader.dart';
import 'reader_state.dart';

/// Handles session timing, reading progress/streak persistence, home widget sync,
/// and page text extraction for AI insights / Concept Radar.
class ReaderSessionPersistence {
  final Ref _ref;
  final ReaderState Function() _getState;
  final void Function(ReaderState) _setState;
  final ReaderPageLoader _pageLoader;
  final OfflineAiService _aiService = const OfflineAiService();

  Timer? _sessionTimer;
  int _sessionSeconds = 0;
  int _lastSavedSessionSeconds = 0;
  int _unsavedStreakSeconds = 0;

  ReaderSessionPersistence(this._ref, this._getState, this._setState, this._pageLoader);

  void startSessionTimer({required VoidCallback onRitualExpired}) {
    _sessionTimer?.cancel();
    _sessionSeconds = 0;
    _lastSavedSessionSeconds = 0;
    _unsavedStreakSeconds = 0;
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      _sessionSeconds++;
      final state = _getState();
      if (!state.isRitualActive) return;
      final nextRem = state.ritualRemainingSeconds - 1;
      if (nextRem <= 0) {
        _setState(state.copyWith(
          isRitualActive: false,
          ritualRemainingSeconds: 0,
        ));
        onRitualExpired();
      } else {
        _setState(state.copyWith(ritualRemainingSeconds: nextRem));
      }
    });
  }

  String getCurrentPagePlainText() {
    final state = _getState();
    final reflowText = state.currentReflowData?.rawText.trim() ?? '';
    if (reflowText.isNotEmpty) return reflowText;
    if (state.epubChapters.isNotEmpty &&
        state.currentEpubChapterIndex >= 0 &&
        state.currentEpubChapterIndex < state.epubChapters.length) {
      return state.epubChapters[state.currentEpubChapterIndex].content.trim();
    }
    return '';
  }

  List<(int, String)> getCurrentPageIndexableBlocks() {
    final state = _getState();
    final reflowData = state.currentReflowData;
    final contentBlocks = reflowData?.contentBlocks ?? const <ContentBlock>[];
    if (contentBlocks.isNotEmpty) {
      return [
        for (int i = 0; i < contentBlocks.length; i++)
          if (contentBlocks[i] is TextBlock &&
              (contentBlocks[i] as TextBlock).text.trim().isNotEmpty)
            (i, (contentBlocks[i] as TextBlock).text),
      ];
    }

    final paragraphs = reflowData?.paragraphs ??
        (state.epubChapters.isNotEmpty &&
                state.currentEpubChapterIndex >= 0 &&
                state.currentEpubChapterIndex < state.epubChapters.length
            ? state.epubChapters[state.currentEpubChapterIndex].paragraphs
            : const <ParagraphSegment>[]);
    return [
      for (int i = 0; i < paragraphs.length; i++)
        if (!paragraphs[i].isCalligraphyFallback &&
            !paragraphs[i].isArabic &&
            !paragraphs[i].isHeading &&
            paragraphs[i].rawText.trim().isNotEmpty)
          (i, paragraphs[i].rawText),
    ];
  }

  PageAiInsights getPageInsights() =>
      _aiService.analyzeText(getCurrentPagePlainText());

  PageAiInsights collectInsightsForPages(Iterable<int> pages) {
    final buffer = StringBuffer();
    final seenPages = <int>{};
    for (final page in pages) {
      if (!seenPages.add(page)) continue;
      final pageText = _pageLoader.bookPageTextIndex[page]?.trim();
      if (pageText != null && pageText.isNotEmpty) {
        if (buffer.isNotEmpty) buffer.write('\n\n');
        buffer.write(pageText);
      }
    }
    var combined = buffer.toString().trim();
    if (combined.isEmpty) combined = getCurrentPagePlainText();
    if (combined.length > 8000) combined = combined.substring(0, 8000);
    return _aiService.analyzeText(combined);
  }

  Future<ConceptRadarResult> buildConceptRadar(String concept) async {
    final state = _getState();
    final currentText = state.currentReflowData?.rawText ?? '';
    if (currentText.trim().isNotEmpty) {
      _pageLoader.bookPageTextIndex[state.currentPage] = currentText;
    }

    final book = state.currentBook;
    if (book != null &&
        !_pageLoader.isChapterBasedFormat(book.format) &&
        _pageLoader.bookPageTextIndex.length < 5) {
      final total = book.totalPages > 0 ? book.totalPages : 5;
      final maxScan = total < 8 ? total : 8;
      for (int p = 1; p <= maxScan; p++) {
        if (_pageLoader.bookPageTextIndex.containsKey(p)) continue;
        try {
          final pageData = await _pageLoader.pdfEngine.extractPage(book.filePath, p - 1);
          if (pageData.rawText.trim().isNotEmpty) {
            _pageLoader.bookPageTextIndex[p] = pageData.rawText;
          }
        } catch (e) {
          debugPrint('ReaderSessionPersistence buildConceptRadar p$p warning: $e');
        }
      }
    }

    return _aiService.buildConcordance(
      concept: concept,
      pageTexts: Map<int, String>.unmodifiable(_pageLoader.bookPageTextIndex),
    );
  }

  Future<void> saveProgress() async {
    final state = _getState();
    final book = state.currentBook;
    if (book == null || book.id == null) return;

    final bookRepo = _ref.read(bookRepositoryProvider);
    final habitRepo = _ref.read(habitRepositoryProvider);
    final totalPages = book.totalPages > 0 ? book.totalPages : 1;
    final current = state.currentPage;
    final progress = (current / totalPages).clamp(0.0, 1.0);
    final delta = (_sessionSeconds - _lastSavedSessionSeconds).clamp(0, 86400);
    _lastSavedSessionSeconds = _sessionSeconds;
    _unsavedStreakSeconds += delta;

    await bookRepo.updateBookProgress(
      bookId: book.id!,
      currentPage: current,
      progressPercentage: progress,
      additionalReadingTimeSeconds: delta,
    );

    if (progress >= 1.0) {
      await _markBookCompletedIfNeeded(bookRepo, habitRepo, delta);
    }
    await _syncReadingTelemetry(bookRepo, habitRepo, progress, delta);
  }

  Future<void> _markBookCompletedIfNeeded(
    dynamic bookRepo,
    dynamic habitRepo,
    int delta,
  ) async {
    final state = _getState();
    final book = state.currentBook!;
    final wasCompleted = book.isCompleted;
    await bookRepo.markBookCompleted(book.id!);
    await habitRepo.addEarnedSeal('seal_first_book');
    await habitRepo.addEarnedSeal('seal_completed_${book.id}');
    if (!wasCompleted) {
      _setState(state.copyWith(
        currentBook: book.copyWith(
          isCompleted: true,
          progressPercentage: 1.0,
          totalReadingTimeSeconds: book.totalReadingTimeSeconds + delta,
        ),
        showCompletionCelebration: true,
      ));
    }
  }

  Future<void> _syncReadingTelemetry(
    dynamic bookRepo,
    dynamic habitRepo,
    double progress,
    int delta,
  ) async {
    final state = _getState();
    final book = state.currentBook!;
    final rawPageText = state.currentReflowData?.rawText.trim() ?? '';
    final pageText =
        rawPageText.length > 3500 ? rawPageText.substring(0, 3500) : rawPageText;
    final rawWordCount = pageText.isEmpty
        ? 0
        : pageText.split(RegExp(r'\s+')).where((w) => w.trim().isNotEmpty).length;
    final pageWords = rawWordCount >= 30 ? rawWordCount : 240;

    if (delta >= 12) {
      final wpm = ((pageWords / delta) * 60.0).clamp(90.0, 850.0).round();
      unawaited(_ref.read(speedReadingProvider.notifier).syncFromBookReading(
            measuredBookWpm: wpm,
            bookTitle: book.title,
            bookAuthor: book.author,
            pageNumber: state.currentPage,
            pageExcerpt: pageText.isNotEmpty ? pageText : null,
            complexityLabel: _aiService.analyzeText(pageText).complexityLevel,
          ));
    }

    if (_unsavedStreakSeconds >= 60) {
      final sessionDur = _unsavedStreakSeconds;
      _unsavedStreakSeconds = 0;
      final sessionWpm =
          ((pageWords / sessionDur.clamp(15, 3600)) * 60.0).clamp(90.0, 850.0);
      await habitRepo.updateStreak((sessionDur / 60).round());
      await bookRepo.recordReadingSession(ReadingSessionEntity(
        bookId: book.id!,
        sessionDate: DateTime.now(),
        durationSeconds: sessionDur,
        pagesRead: 1,
        wordsRead: pageWords,
        calculatedWpm: sessionWpm,
      ));
    }

    await _syncHomeWidget(bookRepo, habitRepo, progress, pageText);
  }

  Future<void> _syncHomeWidget(
    dynamic bookRepo,
    dynamic habitRepo,
    double progress,
    String pageText,
  ) async {
    final book = _getState().currentBook!;
    final habitProfileRes = await habitRepo.getHabitProfile();
    final sessionsRes = await bookRepo.getReadingSessions();
    final List<ReadingSessionEntity> sessions =
        (sessionsRes.dataOrNull as List<ReadingSessionEntity>?) ??
            const <ReadingSessionEntity>[];
    final now = DateTime.now();
    int todaySeconds = 0;
    for (final s in sessions) {
      if (s.sessionDate.year == now.year &&
          s.sessionDate.month == now.month &&
          s.sessionDate.day == now.day) {
        todaySeconds += s.durationSeconds;
      }
    }
    final todayMinutes = ((todaySeconds + _unsavedStreakSeconds) / 60).round();
    final profile = habitProfileRes.dataOrNull;
    final excerptLine = pageText.isNotEmpty
        ? pageText.split('\n').firstWhere(
              (l) => l.trim().length > 20,
              orElse: () => book.title,
            )
        : book.title;

    unawaited(_ref.read(readingNotificationProvider.notifier).syncHomeScreenWidget(
          streakDays: profile?.currentStreak ?? 0,
          todayMinutesRead: todayMinutes,
          dailyGoalMinutes: profile?.dailyGoalMinutes ?? 20,
          currentBookTitle: book.title,
          currentBookAuthor: book.author,
          progressPercent: (progress * 100).round().clamp(0, 100),
          dailyQuote: excerptLine.length > 120
              ? '${excerptLine.substring(0, 117)}...'
              : excerptLine,
        ));
  }

  void dispose() {
    _sessionTimer?.cancel();
  }
}
