import 'package:flutter/foundation.dart';

import '../../../data/models/daily_challenge_models.dart';
import '../data/daily_session_ledger.dart';

enum LetterNodeStatus { upcoming, active, correct, passed, wrong }

@immutable
class DailyChallengeState {
  const DailyChallengeState({
    required this.dateKey,
    required this.questions,
    required this.statuses,
    required this.activeIndex,
    required this.lap,
    required this.remainingSeconds,
    required this.maxSeconds,
    required this.isRevealing,
    required this.revealedAnswerDisplay,
    required this.revealedMeaning,
    required this.revealedWasCorrect,
    required this.combo,
    required this.bestCombo,
    required this.isFinished,
    required this.earnedCoins,
    required this.alreadyCompletedToday,
    this.isNarratingClue = false,
    this.elapsedMs = 0,
    this.sessionNumber = 1,
    this.earnedPoints = 0,
    this.todayTotalPoints = 0,
  });

  factory DailyChallengeState.initial({
    required String dateKey,
    required List<DailyQuestionItem> questions,
    required double maxSeconds,
    required bool alreadyCompletedToday,
    int sessionNumber = 1,
  }) {
    return DailyChallengeState(
      dateKey: dateKey,
      questions: questions,
      statuses: List<LetterNodeStatus>.unmodifiable([
        LetterNodeStatus.active,
        for (var i = 1; i < questions.length; i++) LetterNodeStatus.upcoming,
      ]),
      activeIndex: 0,
      lap: 1,
      remainingSeconds: maxSeconds,
      maxSeconds: maxSeconds,
      isRevealing: false,
      revealedAnswerDisplay: null,
      revealedMeaning: null,
      revealedWasCorrect: null,
      combo: 0,
      bestCombo: 0,
      isFinished: false,
      earnedCoins: 0,
      alreadyCompletedToday: alreadyCompletedToday,
      sessionNumber: sessionNumber,
    );
  }

  final String dateKey;
  final List<DailyQuestionItem> questions;
  final List<LetterNodeStatus> statuses;
  final int activeIndex;
  final int lap;
  final double remainingSeconds;
  final double maxSeconds;
  final bool isRevealing;
  final String? revealedAnswerDisplay;
  final String? revealedMeaning;
  final bool? revealedWasCorrect;
  final int combo;
  final int bestCombo;
  final bool isFinished;
  final int earnedCoins;
  final bool alreadyCompletedToday;
  final bool isNarratingClue;
  final int elapsedMs;
  final int sessionNumber;
  final int earnedPoints;
  final int todayTotalPoints;

  DailyQuestionItem get activeQuestion => questions[activeIndex];

  int get correctCount =>
      statuses.where((s) => s == LetterNodeStatus.correct).length;

  int get passedCount =>
      statuses.where((s) => s == LetterNodeStatus.passed).length;

  int get wrongCount =>
      statuses.where((s) => s == LetterNodeStatus.wrong).length;

  int get resolvedCount => statuses
      .where(
        (s) => s == LetterNodeStatus.correct || s == LetterNodeStatus.wrong,
      )
      .length;

  int get livePoints => DailyChallengeScoring.livePoints(
        resolvedCount: resolvedCount,
        correctCount: correctCount,
        bestCombo: bestCombo,
      );

  String get rankTitle {
    final score = correctCount;
    if (score >= 25) return 'Allâme';
    if (score >= 20) return 'Mütefekkir';
    if (score >= 14) return 'Kâtip';
    return 'Mübtedî';
  }

  DailyChallengeState copyWith({
    List<LetterNodeStatus>? statuses,
    int? activeIndex,
    int? lap,
    double? remainingSeconds,
    double? maxSeconds,
    bool? isRevealing,
    String? revealedAnswerDisplay,
    String? revealedMeaning,
    bool? revealedWasCorrect,
    bool clearReveal = false,
    int? combo,
    int? bestCombo,
    bool? isFinished,
    int? earnedCoins,
    bool? isNarratingClue,
    int? elapsedMs,
    int? earnedPoints,
    int? todayTotalPoints,
  }) {
    return DailyChallengeState(
      dateKey: dateKey,
      questions: questions,
      statuses: statuses ?? this.statuses,
      activeIndex: activeIndex ?? this.activeIndex,
      lap: lap ?? this.lap,
      remainingSeconds: remainingSeconds ?? this.remainingSeconds,
      maxSeconds: maxSeconds ?? this.maxSeconds,
      isRevealing: isRevealing ?? this.isRevealing,
      revealedAnswerDisplay: clearReveal
          ? null
          : (revealedAnswerDisplay ?? this.revealedAnswerDisplay),
      revealedMeaning:
          clearReveal ? null : (revealedMeaning ?? this.revealedMeaning),
      revealedWasCorrect:
          clearReveal ? null : (revealedWasCorrect ?? this.revealedWasCorrect),
      combo: combo ?? this.combo,
      bestCombo: bestCombo ?? this.bestCombo,
      isFinished: isFinished ?? this.isFinished,
      earnedCoins: earnedCoins ?? this.earnedCoins,
      alreadyCompletedToday: alreadyCompletedToday,
      isNarratingClue: isNarratingClue ?? this.isNarratingClue,
      elapsedMs: elapsedMs ?? this.elapsedMs,
      sessionNumber: sessionNumber,
      earnedPoints: earnedPoints ?? this.earnedPoints,
      todayTotalPoints: todayTotalPoints ?? this.todayTotalPoints,
    );
  }
}
