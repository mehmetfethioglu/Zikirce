import 'package:flutter/foundation.dart';

enum WordFeedbackKind { none, found, alreadyFound, bonus, invalid, hintUsed }

@immutable
class PuzzleFeedback {
  const PuzzleFeedback({
    required this.kind,
    required this.message,
    required this.nonce,
  });

  static const empty = PuzzleFeedback(
    kind: WordFeedbackKind.none,
    message: '',
    nonce: 0,
  );

  final WordFeedbackKind kind;
  final String message;
  final int nonce;
}

@immutable
class MeaningEcho {
  const MeaningEcho({
    required this.wordKey,
    required this.display,
    required this.clue,
    required this.bonusLabel,
    required this.nonce,
  });

  final String wordKey;
  final String display;
  final String clue;
  final String bonusLabel;
  final int nonce;
}
