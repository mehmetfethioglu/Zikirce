import 'dart:math';

import '../../../core/utils/turkish_text.dart';
import '../../../data/models/player_progress.dart';
import '../../../data/models/puzzle_level.dart';
import '../../../data/repositories/dictionary_repository.dart';
import 'hunt_feedback_models.dart';
import 'session_state.dart';

enum HuntCommitOutcome { ignored, foundTarget, finishedAllTargets, bonusWord, alreadyFound, invalid }

/// Pure state transitions for Phase 1 (timed multi-quote Letter Matrix hunt).
abstract final class SessionHuntEngine {
  static const int comboWindowSeconds = 8;

  static (HuntCommitOutcome, MultiQuoteSessionState) commitPath({
    required MultiQuoteSessionState state,
    required DictionaryRepository dictionary,
    required int nonce,
  }) {
    final raw = state.activePathWord;
    if (raw.length < 3) {
      return (HuntCommitOutcome.ignored, state.copyWith(activePath: const []));
    }
    final normF = TurkishText.normalize(raw);
    final normR = TurkishText.normalize(raw.split('').reversed.join());

    PlacedWord? matched;
    for (final w in state.session.boardLevel.words) {
      if (w.word == normF || w.word == normR) {
        matched = w;
        break;
      }
    }

    if (matched != null) {
      if (state.foundWords.contains(matched.word)) {
        return (
          HuntCommitOutcome.alreadyFound,
          state.copyWith(
            activePath: const [],
            feedback: PuzzleFeedback(
              kind: WordFeedbackKind.alreadyFound,
              message: '${matched.display} zaten açıldı',
              nonce: nonce,
            ),
          ),
        );
      }
      final nextFound = {...state.foundWords, matched.word};
      final nextCombo = state.comboCount + 1;
      final nextSpotlight = firstUnfoundKey(state.session.boardLevel.words, nextFound);
      final nextState = state.copyWith(
        activePath: const [],
        foundWords: nextFound,
        remainingSeconds: min(180, state.remainingSeconds + 4),
        comboCount: nextCombo,
        comboSecondsLeft: comboWindowSeconds,
        sessionBestCombo: max(state.sessionBestCombo, nextCombo),
        spotlightWordKey: nextSpotlight,
        clearSpotlightWord: nextSpotlight == null,
        celebrationNonce: state.celebrationNonce + 1,
        floatingPop: FloatingScorePop(
          label: nextCombo >= 2 ? '+4 sn · 🔥 x$nextCombo' : '+4 sn',
          isBonus: false,
          nonce: nonce,
        ),
        meaningEcho: MeaningEcho(
          wordKey: matched.word,
          display: matched.display,
          clue: matched.clue,
          bonusLabel: '+4 sn',
          nonce: nonce,
        ),
        feedback: PuzzleFeedback(
          kind: WordFeedbackKind.found,
          message: '${matched.display} +4 sn',
          nonce: nonce,
        ),
      );
      final allFound = nextFound.length >= state.session.targetWordCount;
      return (
        allFound ? HuntCommitOutcome.finishedAllTargets : HuntCommitOutcome.foundTarget,
        nextState,
      );
    }

    final bonusKey = dictionary.lookup(normF) != null
        ? normF
        : (dictionary.lookup(normR) != null ? normR : null);
    if (normF.length >= 4 && bonusKey != null) {
      if (state.bonusWords.contains(bonusKey)) {
        return (
          HuntCommitOutcome.alreadyFound,
          state.copyWith(
            activePath: const [],
            feedback: PuzzleFeedback(
              kind: WordFeedbackKind.alreadyFound,
              message: '$bonusKey zaten bulundu',
              nonce: nonce,
            ),
          ),
        );
      }
      final entry = dictionary.lookup(bonusKey);
      return (
        HuntCommitOutcome.bonusWord,
        state.copyWith(
          activePath: const [],
          bonusWords: {...state.bonusWords, bonusKey},
          remainingSeconds: min(180, state.remainingSeconds + 2),
          floatingPop: FloatingScorePop(
            label: '+2 sn · +5 Akçe',
            isBonus: true,
            nonce: nonce,
          ),
          meaningEcho: entry == null
              ? null
              : MeaningEcho(
                  wordKey: entry.key,
                  display: entry.display,
                  clue: entry.clue,
                  bonusLabel: 'Ekstra +5 Akçe',
                  nonce: nonce,
                ),
          feedback: PuzzleFeedback(
            kind: WordFeedbackKind.bonus,
            message: '${entry?.display ?? bonusKey} • +5 Akçe',
            nonce: nonce,
          ),
        ),
      );
    }

    return (
      HuntCommitOutcome.invalid,
      state.copyWith(
        activePath: const [],
        invalidShakeNonce: state.invalidShakeNonce + 1,
        feedback: PuzzleFeedback(
          kind: WordFeedbackKind.invalid,
          message: 'Bulunamadı',
          nonce: nonce,
        ),
      ),
    );
  }

  static String? firstUnfoundKey(List<PlacedWord> words, Set<String> found) {
    for (final w in words) {
      if (!found.contains(w.word)) return w.word;
    }
    return null;
  }

  static Set<String>? hintCellsForTarget(MultiQuoteSessionState state) {
    final target = state.spotlightWord ??
        state.session.boardLevel.words
            .where((w) => !state.foundWords.contains(w.word))
            .firstOrNull;
    if (target == null) return null;
    final nextHinted = Set<String>.from(state.hintedCells);
    for (final (r, c) in target.cells.take(2)) {
      nextHinted.add(PlayerProgress.cellKey(r, c));
    }
    return nextHinted;
  }
}
