import 'dart:math';

import '../../../data/models/multi_quote_session.dart';
import '../../../data/models/player_progress.dart';
import '../../../data/models/puzzle_level.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../progress/state/retention_engine.dart';
import 'hunt_feedback_models.dart';
import 'session_state.dart';

/// Builds Phase-2 quote-guessing questions and calculates session rewards.
abstract final class SessionQuizBuilder {
  static MultiQuoteSessionState buildInitialState(
    MultiQuoteSession session, {
    int extraSeconds = 0,
    int appliedRunnerBonusSeconds = 0,
  }) {
    final totalSecs = session.durationSeconds + extraSeconds;
    return MultiQuoteSessionState(
      session: session,
      phase: SessionPhase.wordHunt,
      remainingSeconds: totalSecs,
      totalSeconds: totalSecs,
      appliedRunnerBonusSeconds: appliedRunnerBonusSeconds,
      isTimerPaused: false,
      activePath: const [],
      foundWords: const {},
      bonusWords: const {},
      hintedCells: const {},
      spotlightWordKey: session.boardLevel.words.isNotEmpty
          ? session.boardLevel.words.first.word
          : null,
      comboCount: 0,
      comboSecondsLeft: 0,
      sessionBestCombo: 0,
      floatingPop: null,
      meaningEcho: null,
      feedback: PuzzleFeedback.empty,
      invalidShakeNonce: 0,
      guessQuestions: const [],
      currentQuoteIndex: 0,
      currentBlankIndex: 0,
      showCluePeek: false,
      totalCorrectGuesses: 0,
      totalBlanks: session.quotes
          .fold<int>(0, (sum, slot) => sum + slot.targetWordKeys.length),
      earnedCoins: 0,
      earnedStars: 0,
      isCompleted: false,
    );
  }

  static List<List<QuoteBlankQuestion>> buildQuestions({
    required MultiQuoteSession session,
    required Set<String> foundWords,
    required DictionaryRepository dictionary,
    required Random rng,
  }) {
    final sessionWords = session.boardLevel.words;
    final result = <List<QuoteBlankQuestion>>[];

    for (var qIdx = 0; qIdx < session.quotes.length; qIdx++) {
      final quote = session.quotes[qIdx].quote;
      final blanks = <QuoteBlankQuestion>[];
      for (var bIdx = 0; bIdx < quote.words.length; bIdx++) {
        final target = quote.words[bIdx];
        final options = _buildBlankOptions(
          target: target,
          sessionWords: sessionWords,
          foundWords: foundWords,
          dictionary: dictionary,
          rng: rng,
        );
        blanks.add(
          QuoteBlankQuestion(
            quoteIndex: qIdx,
            blankIndex: bIdx,
            wordKey: target.word,
            display: target.display,
            surface: target.surface,
            clue: target.clue,
            wasFoundOnBoard: foundWords.contains(target.word),
            options: options,
          ),
        );
      }
      result.add(List<QuoteBlankQuestion>.unmodifiable(blanks));
    }
    return List<List<QuoteBlankQuestion>>.unmodifiable(result);
  }

  static List<QuoteBlankOption> _buildBlankOptions({
    required PlacedWord target,
    required List<PlacedWord> sessionWords,
    required Set<String> foundWords,
    required DictionaryRepository dictionary,
    required Random rng,
  }) {
    final options = <QuoteBlankOption>[
      QuoteBlankOption(
        wordKey: target.word,
        display: target.display,
        wasFoundOnBoard: foundWords.contains(target.word),
      ),
    ];
    final seen = <String>{target.word};

    final otherFound = sessionWords
        .where((w) => w.word != target.word && foundWords.contains(w.word))
        .toList()
      ..shuffle(rng);
    for (final w in otherFound) {
      if (options.length >= 3) break;
      if (seen.add(w.word)) {
        options.add(
          QuoteBlankOption(
            wordKey: w.word,
            display: w.display,
            wasFoundOnBoard: true,
          ),
        );
      }
    }

    if (options.length < 4) {
      final sameSession = sessionWords
          .where((w) => w.word != target.word)
          .toList()
        ..shuffle(rng);
      for (final w in sameSession) {
        if (options.length >= 4) break;
        if (seen.add(w.word)) {
          options.add(
            QuoteBlankOption(
              wordKey: w.word,
              display: w.display,
              wasFoundOnBoard: foundWords.contains(w.word),
            ),
          );
        }
      }
    }

    if (options.length < 4) {
      for (final d in dictionary.getRandomDistractors(target.word, 6)) {
        if (options.length >= 4) break;
        if (seen.add(d.key)) {
          options.add(
            QuoteBlankOption(
              wordKey: d.key,
              display: d.display,
              wasFoundOnBoard: foundWords.contains(d.key),
            ),
          );
        }
      }
    }

    options.shuffle(rng);
    return List<QuoteBlankOption>.unmodifiable(options);
  }

  static (int stars, int coins) calculateRewards({
    required int targetWordCount,
    required int foundCount,
    required int totalBlanks,
    required int correctGuesses,
    required int bonusWordsCount,
    required int bestCombo,
  }) {
    final safeTargets = max(1, targetWordCount);
    final safeBlanks = max(1, totalBlanks);
    final combined =
        (foundCount / safeTargets) * 0.45 + (correctGuesses / safeBlanks) * 0.55;
    final stars = combined >= 0.85 ? 3 : (combined >= 0.55 ? 2 : 1);
    final coins = (foundCount * 4) +
        (correctGuesses * 5) +
        (bonusWordsCount * 5) +
        (stars * 10) +
        (bestCombo >= 3 ? 15 : 0);
    return (stars, coins);
  }

  static PlayerProgress applyCompletionToProgress({
    required PlayerProgress progress,
    required MultiQuoteSession session,
    required Set<String> foundWords,
    required int bonusWordsCount,
    required int stars,
    required int earnedCoins,
    required int bestCombo,
    String? sessionKey,
  }) {
    final unlockedWords = <String>{
      ...foundWords,
      for (final slot in session.quotes) ...slot.targetWordKeys,
    };
    final nextMastery = Map<String, int>.from(progress.wordMastery);
    for (final key in unlockedWords) {
      final prev = nextMastery[key] ?? 0;
      final boost = foundWords.contains(key) ? 2 : 1;
      nextMastery[key] = min(3, max(prev, boost));
    }
    final nextSessionStars = Map<String, int>.from(progress.sessionStars);
    if (sessionKey != null && sessionKey.isNotEmpty) {
      final prevStars = nextSessionStars[sessionKey] ?? 0;
      nextSessionStars[sessionKey] = max(prevStars, stars.clamp(0, 3));
    }

    final baseUpdated = progress.copyWith(
      coins: progress.coins + earnedCoins,
      completedLevelIds: {
        ...progress.completedLevelIds,
        ...session.quotes.map((s) => s.quote.id),
      },
      discoveredWords: {...progress.discoveredWords, ...unlockedWords},
      wordMastery: Map<String, int>.unmodifiable(nextMastery),
      sessionStars: Map<String, int>.unmodifiable(nextSessionStars),
      totalBonusWords: progress.totalBonusWords + bonusWordsCount,
      totalStarsEarned: progress.totalStarsEarned + stars,
      sessionsCompleted: progress.sessionsCompleted + 1,
      bestCombo: max(progress.bestCombo, bestCombo),
      dailyQuotesCompleted:
          progress.dailyQuotesCompleted + session.quotes.length,
    );
    final (withJar, _) =
        RetentionEngine.addBonusWordsToJar(baseUpdated, bonusWordsCount);
    return withJar;
  }

  static List<List<QuoteBlankQuestion>> freezeMatrix(
    List<List<QuoteBlankQuestion>> rows,
  ) {
    return List<List<QuoteBlankQuestion>>.unmodifiable(
      rows.map((l) => List<QuoteBlankQuestion>.unmodifiable(l)),
    );
  }

  static int? nextUnsolvedBlank(List<QuoteBlankQuestion> blanks) {
    for (var i = 0; i < blanks.length; i++) {
      if (!blanks[i].solved) return i;
    }
    return null;
  }
}
