import 'package:flutter/foundation.dart';

import 'puzzle_level.dart';

/// A single Risale-i Nur quote participating in a dynamic multi-quote session.
@immutable
class SessionQuoteSlot {
  const SessionQuoteSlot({
    required this.quote,
    required this.targetWordKeys,
  });

  final PuzzleLevel quote;
  final List<String> targetWordKeys;
}

/// Complete generated session combining 3–6 quotes onto one dynamic board.
@immutable
class MultiQuoteSession {
  const MultiQuoteSession({
    required this.pack,
    required this.quotes,
    required this.boardLevel,
    required this.wordToQuoteIds,
    required this.durationSeconds,
  });

  final QuotePack pack;
  final List<SessionQuoteSlot> quotes;
  final PuzzleLevel boardLevel;
  final Map<String, List<int>> wordToQuoteIds;
  final int durationSeconds;

  int get targetWordCount => boardLevel.words.length;
}
