import 'package:flutter/foundation.dart';

import '../../../data/models/multi_quote_session.dart';
import '../../../data/models/player_progress.dart';
import '../../../data/models/puzzle_level.dart';
import '../../leaderboard/domain/rank_change_tracker.dart';
import 'hunt_feedback_models.dart';

enum SessionPhase { wordHunt, timeOutChoice, quoteGuess, summary }

@immutable
class FloatingScorePop {
  const FloatingScorePop({
    required this.label,
    required this.isBonus,
    required this.nonce,
  });

  final String label;
  final bool isBonus;
  final int nonce;
}

@immutable
class QuoteBlankOption {
  const QuoteBlankOption({
    required this.wordKey,
    required this.display,
    required this.wasFoundOnBoard,
  });

  final String wordKey;
  final String display;
  final bool wasFoundOnBoard;
}

@immutable
class QuoteBlankQuestion {
  const QuoteBlankQuestion({
    required this.quoteIndex,
    required this.blankIndex,
    required this.wordKey,
    required this.display,
    required this.surface,
    required this.clue,
    required this.wasFoundOnBoard,
    required this.options,
    this.wrongTriedKeys = const <String>{},
    this.solved = false,
    this.revealedAfterMiss = false,
  });

  final int quoteIndex;
  final int blankIndex;
  final String wordKey;
  final String display;
  final String surface;
  final String clue;
  final bool wasFoundOnBoard;
  final List<QuoteBlankOption> options;
  final Set<String> wrongTriedKeys;
  final bool solved;
  final bool revealedAfterMiss;

  QuoteBlankQuestion copyWith({
    Set<String>? wrongTriedKeys,
    bool? solved,
    bool? revealedAfterMiss,
  }) {
    return QuoteBlankQuestion(
      quoteIndex: quoteIndex,
      blankIndex: blankIndex,
      wordKey: wordKey,
      display: display,
      surface: surface,
      clue: clue,
      wasFoundOnBoard: wasFoundOnBoard,
      options: options,
      wrongTriedKeys: wrongTriedKeys ?? this.wrongTriedKeys,
      solved: solved ?? this.solved,
      revealedAfterMiss: revealedAfterMiss ?? this.revealedAfterMiss,
    );
  }
}

@immutable
class SessionLaunchArgs {
  const SessionLaunchArgs({
    required this.packId,
    this.quoteCount = 4,
    this.anchorQuoteId,
    this.sessionKey,
    this.seed,
    this.runnerBonusSeconds = 0,
  });

  final String packId;
  final int quoteCount;
  final int? anchorQuoteId;
  final String? sessionKey;
  final int? seed;
  final int runnerBonusSeconds;

  @override
  bool operator ==(Object other) {
    return other is SessionLaunchArgs &&
        other.packId == packId &&
        other.quoteCount == quoteCount &&
        other.anchorQuoteId == anchorQuoteId &&
        other.sessionKey == sessionKey &&
        other.seed == seed &&
        other.runnerBonusSeconds == runnerBonusSeconds;
  }

  @override
  int get hashCode => Object.hash(
        packId,
        quoteCount,
        anchorQuoteId,
        sessionKey,
        seed,
        runnerBonusSeconds,
      );
}

@immutable
class MultiQuoteSessionState {
  const MultiQuoteSessionState({
    required this.session,
    required this.phase,
    required this.remainingSeconds,
    required this.totalSeconds,
    required this.isTimerPaused,
    required this.activePath,
    required this.foundWords,
    required this.bonusWords,
    required this.hintedCells,
    required this.spotlightWordKey,
    required this.comboCount,
    required this.comboSecondsLeft,
    required this.sessionBestCombo,
    required this.floatingPop,
    required this.meaningEcho,
    required this.feedback,
    required this.invalidShakeNonce,
    required this.guessQuestions,
    required this.currentQuoteIndex,
    required this.currentBlankIndex,
    required this.showCluePeek,
    required this.totalCorrectGuesses,
    required this.totalBlanks,
    required this.earnedCoins,
    required this.earnedStars,
    required this.isCompleted,
    this.earnedIrfanPoints = 0,
    this.earnedRunTimeSeconds = 0,
    this.appliedRunnerBonusSeconds = 0,
    this.timeExtensionsUsed = 0,
    this.isUnlimitedTime = false,
    this.celebrationNonce = 0,
    this.rankChange,
  });

  final MultiQuoteSession session;
  final SessionPhase phase;
  final int remainingSeconds;
  final int totalSeconds;
  final bool isTimerPaused;
  final List<(int, int)> activePath;
  final Set<String> foundWords;
  final Set<String> bonusWords;
  final Set<String> hintedCells;
  final String? spotlightWordKey;
  final int comboCount;
  final int comboSecondsLeft;
  final int sessionBestCombo;
  final FloatingScorePop? floatingPop;
  final MeaningEcho? meaningEcho;
  final PuzzleFeedback feedback;
  final int invalidShakeNonce;
  final List<List<QuoteBlankQuestion>> guessQuestions;
  final int currentQuoteIndex;
  final int currentBlankIndex;
  final bool showCluePeek;
  final int totalCorrectGuesses;
  final int totalBlanks;
  final int earnedCoins;
  final int earnedStars;
  final bool isCompleted;
  final int earnedIrfanPoints;
  final int earnedRunTimeSeconds;
  final int appliedRunnerBonusSeconds;
  final int timeExtensionsUsed;
  final bool isUnlimitedTime;
  final int celebrationNonce;
  final RankChangeEvent? rankChange;

  bool get nextExtensionGrantsUnlimited => timeExtensionsUsed >= 1;

  int get nextExtensionCost => switch (timeExtensionsUsed) {
        0 => 35,
        1 => 60,
        _ => 0,
      };

  PlacedWord? get spotlightWord {
    final targetKey = spotlightWordKey;
    if (targetKey == null) return null;
    for (final w in session.boardLevel.words) {
      if (w.word == targetKey) return w;
    }
    return null;
  }

  String get activePathWord {
    if (activePath.isEmpty) return '';
    final buf = StringBuffer();
    for (final (r, c) in activePath) {
      buf.write(session.boardLevel.letterAt(r, c));
    }
    return buf.toString();
  }

  List<QuoteBlankQuestion> get currentQuoteQuestions {
    if (currentQuoteIndex < 0 || currentQuoteIndex >= guessQuestions.length) {
      return const [];
    }
    return guessQuestions[currentQuoteIndex];
  }

  QuoteBlankQuestion? get currentBlankQuestion {
    final list = currentQuoteQuestions;
    if (currentBlankIndex < 0 || currentBlankIndex >= list.length) {
      return null;
    }
    return list[currentBlankIndex];
  }

  bool get isCurrentQuoteResolved {
    final list = currentQuoteQuestions;
    return list.isNotEmpty && list.every((q) => q.solved);
  }

  MultiQuoteSessionState copyWith({
    SessionPhase? phase,
    int? remainingSeconds,
    bool? isTimerPaused,
    List<(int, int)>? activePath,
    Set<String>? foundWords,
    Set<String>? bonusWords,
    Set<String>? hintedCells,
    String? spotlightWordKey,
    bool clearSpotlightWord = false,
    int? comboCount,
    int? comboSecondsLeft,
    int? sessionBestCombo,
    FloatingScorePop? floatingPop,
    MeaningEcho? meaningEcho,
    PuzzleFeedback? feedback,
    int? invalidShakeNonce,
    List<List<QuoteBlankQuestion>>? guessQuestions,
    int? currentQuoteIndex,
    int? currentBlankIndex,
    bool? showCluePeek,
    int? totalCorrectGuesses,
    int? earnedCoins,
    int? earnedStars,
    bool? isCompleted,
    int? earnedIrfanPoints,
    int? earnedRunTimeSeconds,
    int? appliedRunnerBonusSeconds,
    int? timeExtensionsUsed,
    bool? isUnlimitedTime,
    int? celebrationNonce,
    RankChangeEvent? rankChange,
  }) {
    return MultiQuoteSessionState(
      session: session,
      phase: phase ?? this.phase,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      totalSeconds: totalSeconds,
      isTimerPaused: isTimerPaused ?? this.isTimerPaused,
      activePath: activePath ?? this.activePath,
      foundWords: foundWords ?? this.foundWords,
      bonusWords: bonusWords ?? this.bonusWords,
      hintedCells: hintedCells ?? this.hintedCells,
      spotlightWordKey: clearSpotlightWord
          ? null
          : (spotlightWordKey ?? this.spotlightWordKey),
      comboCount: comboCount ?? this.comboCount,
      comboSecondsLeft: comboSecondsLeft ?? this.comboSecondsLeft,
      sessionBestCombo: sessionBestCombo ?? this.sessionBestCombo,
      floatingPop: floatingPop ?? this.floatingPop,
      meaningEcho: meaningEcho ?? this.meaningEcho,
      feedback: feedback ?? this.feedback,
      invalidShakeNonce: invalidShakeNonce ?? this.invalidShakeNonce,
      guessQuestions: guessQuestions ?? this.guessQuestions,
      currentQuoteIndex: currentQuoteIndex ?? this.currentQuoteIndex,
      currentBlankIndex: currentBlankIndex ?? this.currentBlankIndex,
      showCluePeek: showCluePeek ?? this.showCluePeek,
      totalCorrectGuesses: totalCorrectGuesses ?? this.totalCorrectGuesses,
      totalBlanks: totalBlanks,
      earnedCoins: earnedCoins ?? this.earnedCoins,
      earnedStars: earnedStars ?? this.earnedStars,
      isCompleted: isCompleted ?? this.isCompleted,
      earnedIrfanPoints: earnedIrfanPoints ?? this.earnedIrfanPoints,
      earnedRunTimeSeconds: earnedRunTimeSeconds ?? this.earnedRunTimeSeconds,
      appliedRunnerBonusSeconds:
          appliedRunnerBonusSeconds ?? this.appliedRunnerBonusSeconds,
      timeExtensionsUsed: timeExtensionsUsed ?? this.timeExtensionsUsed,
      isUnlimitedTime: isUnlimitedTime ?? this.isUnlimitedTime,
      celebrationNonce: celebrationNonce ?? this.celebrationNonce,
      rankChange: rankChange ?? this.rankChange,
    );
  }
}

/// Extension helpers on PlayerProgress keys used by sessions.
extension SessionCellKeyExt on PlayerProgress {
  static String keyOf(int r, int c) => PlayerProgress.cellKey(r, c);
}
