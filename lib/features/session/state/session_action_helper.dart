import 'dart:math';

import '../../../core/services/sound_service.dart';
import '../../../data/repositories/dictionary_repository.dart';
import 'hunt_feedback_models.dart';
import 'session_hunt_engine.dart';
import 'session_quiz_builder.dart';
import 'session_state.dart';

/// Pure state transformations extracted from [SessionController].
abstract final class SessionActionHelper {
  static BgmMood bgmMoodFor(MultiQuoteSessionState state, {required bool musicOn}) {
    if (!musicOn || state.phase != SessionPhase.wordHunt || state.isTimerPaused) {
      return BgmMood.none;
    }
    if (state.isUnlimitedTime) return BgmMood.calm;
    final sec = state.remainingSeconds;
    return sec <= 10 ? BgmMood.urgent : (sec <= 20 ? BgmMood.tension : BgmMood.calm);
  }

  static GameSound? soundForHuntOutcome(HuntCommitOutcome outcome) {
    return switch (outcome) {
      HuntCommitOutcome.foundTarget => GameSound.found,
      HuntCommitOutcome.finishedAllTargets => GameSound.victory,
      HuntCommitOutcome.bonusWord => GameSound.bonus,
      HuntCommitOutcome.invalid => GameSound.invalid,
      HuntCommitOutcome.ignored || HuntCommitOutcome.alreadyFound => null,
    };
  }

  static String? pickNextSpotlightKey(MultiQuoteSessionState state, int delta) {
    final words = state.session.boardLevel.words;
    if (words.isEmpty) return null;
    final rem = words.where((w) => !state.foundWords.contains(w.word)).toList();
    final pool = rem.isNotEmpty ? rem : words;
    final curIdx = pool.indexWhere((w) => w.word == state.spotlightWordKey);
    return pool[curIdx < 0 ? 0 : (curIdx + delta) % pool.length].word;
  }

  static MultiQuoteSessionState buildInvalidFeedbackState(
    MultiQuoteSessionState state,
    String message,
    int nonce,
  ) {
    return state.copyWith(
      feedback: PuzzleFeedback(
        kind: WordFeedbackKind.invalid,
        message: message,
        nonce: nonce,
      ),
    );
  }

  static MultiQuoteSessionState buildQuoteGuessPhaseState(
    MultiQuoteSessionState state, {
    required DictionaryRepository dictionary,
    required Random rng,
  }) {
    final questions = SessionQuizBuilder.buildQuestions(
      session: state.session,
      foundWords: state.foundWords,
      dictionary: dictionary,
      rng: rng,
    );
    return state.copyWith(
      phase: SessionPhase.quoteGuess,
      activePath: const [],
      guessQuestions: questions,
      currentQuoteIndex: 0,
      currentBlankIndex: 0,
      showCluePeek: false,
    );
  }

  static MultiQuoteSessionState buildTimeExtensionState(
    MultiQuoteSessionState state, {
    required int seconds,
    required String label,
    required int nonce,
    bool incrementUsed = false,
    bool? unlimited,
  }) {
    return state.copyWith(
      phase: SessionPhase.wordHunt,
      remainingSeconds: seconds,
      timeExtensionsUsed: incrementUsed
          ? state.timeExtensionsUsed + 1
          : state.timeExtensionsUsed,
      isUnlimitedTime: unlimited ?? state.isUnlimitedTime,
      floatingPop: FloatingScorePop(label: label, isBonus: true, nonce: nonce),
    );
  }

  static MultiQuoteSessionState applyHintSuccess(
    MultiQuoteSessionState state, {
    required Set<String> hintedCells,
    required bool freePlus,
    required int nonce,
  }) {
    return state.copyWith(
      hintedCells: hintedCells,
      feedback: PuzzleFeedback(
        kind: WordFeedbackKind.hintUsed,
        message: freePlus
            ? 'Cühela Plus: Ücretsiz ipucu!'
            : 'İlk harfler işaretlendi',
        nonce: nonce,
      ),
    );
  }

  static ({
    MultiQuoteSessionState nextState,
    bool isCorrect,
    bool autoRevealed,
    String targetWordKey,
  })? applyBlankGuess(
    MultiQuoteSessionState state,
    String chosenKey,
  ) {
    if (state.phase != SessionPhase.quoteGuess) return null;
    final blank = state.currentBlankQuestion;
    if (blank == null || blank.solved) return null;

    final updated = state.guessQuestions
        .map((q) => List<QuoteBlankQuestion>.from(q))
        .toList();
    final qIdx = state.currentQuoteIndex;
    final bIdx = state.currentBlankIndex;

    if (chosenKey == blank.wordKey) {
      updated[qIdx][bIdx] = blank.copyWith(solved: true);
      final nextState = state.copyWith(
        guessQuestions: SessionQuizBuilder.freezeMatrix(updated),
        currentBlankIndex:
            SessionQuizBuilder.nextUnsolvedBlank(updated[qIdx]) ?? bIdx,
        showCluePeek: false,
        totalCorrectGuesses: state.totalCorrectGuesses + 1,
      );
      return (
        nextState: nextState,
        isCorrect: true,
        autoRevealed: false,
        targetWordKey: blank.wordKey,
      );
    }

    final nextWrong = {...blank.wrongTriedKeys, chosenKey};
    final autoReveal = nextWrong.length >= 2;
    updated[qIdx][bIdx] = blank.copyWith(
      wrongTriedKeys: nextWrong,
      solved: autoReveal,
      revealedAfterMiss: autoReveal,
    );
    final nextState = state.copyWith(
      invalidShakeNonce: state.invalidShakeNonce + 1,
      guessQuestions: SessionQuizBuilder.freezeMatrix(updated),
      currentBlankIndex: autoReveal
          ? (SessionQuizBuilder.nextUnsolvedBlank(updated[qIdx]) ?? bIdx)
          : bIdx,
      showCluePeek: false,
    );
    return (
      nextState: nextState,
      isCorrect: false,
      autoRevealed: autoReveal,
      targetWordKey: blank.wordKey,
    );
  }
}
