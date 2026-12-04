import 'dart:math';

import 'package:flutter/foundation.dart';

@immutable
class SrsCardState {
  const SrsCardState({
    required this.wordKey,
    this.easeFactor = 2.5,
    this.intervalDays = 0,
    this.repetitions = 0,
    this.lapses = 0,
    this.nextReviewEpochMs = 0,
  });

  factory SrsCardState.fromJson(String wordKey, Map<String, dynamic> json) {
    return SrsCardState(
      wordKey: wordKey,
      easeFactor: (json['ef'] as num?)?.toDouble() ?? 2.5,
      intervalDays: (json['iv'] as num?)?.toInt() ?? 0,
      repetitions: (json['rep'] as num?)?.toInt() ?? 0,
      lapses: (json['lap'] as num?)?.toInt() ?? 0,
      nextReviewEpochMs: (json['due'] as num?)?.toInt() ?? 0,
    );
  }

  final String wordKey;
  final double easeFactor;
  final int intervalDays;
  final int repetitions;
  final int lapses;
  final int nextReviewEpochMs;

  SrsCardState copyWith({
    double? easeFactor,
    int? intervalDays,
    int? repetitions,
    int? lapses,
    int? nextReviewEpochMs,
  }) {
    return SrsCardState(
      wordKey: wordKey,
      easeFactor: easeFactor ?? this.easeFactor,
      intervalDays: intervalDays ?? this.intervalDays,
      repetitions: repetitions ?? this.repetitions,
      lapses: lapses ?? this.lapses,
      nextReviewEpochMs: nextReviewEpochMs ?? this.nextReviewEpochMs,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'ef': double.parse(easeFactor.toStringAsFixed(2)),
      'iv': intervalDays,
      'rep': repetitions,
      'lap': lapses,
      'due': nextReviewEpochMs,
    };
  }
}

/// Pure SM-2 spaced-repetition scheduler for discovered vocabulary words.
abstract final class SrsEngine {
  static const int dayMs = 86400000;

  static SrsCardState review(
    SrsCardState card, {
    required bool correct,
    required int nowMs,
  }) {
    if (!correct) {
      final nextEf = max(1.3, card.easeFactor - 0.2);
      return card.copyWith(
        easeFactor: nextEf,
        intervalDays: 1,
        repetitions: 0,
        lapses: card.lapses + 1,
        nextReviewEpochMs: nowMs + dayMs,
      );
    }

    final nextRep = card.repetitions + 1;
    final int nextInterval;
    if (nextRep == 1) {
      nextInterval = 1;
    } else if (nextRep == 2) {
      nextInterval = 6;
    } else {
      nextInterval = max(1, (card.intervalDays * card.easeFactor).round());
    }
    final nextEf = min(2.8, card.easeFactor + 0.08);
    return card.copyWith(
      easeFactor: nextEf,
      intervalDays: nextInterval,
      repetitions: nextRep,
      nextReviewEpochMs: nowMs + nextInterval * dayMs,
    );
  }

  static List<String> selectDueWordKeys(
    Iterable<String> discoveredKeys,
    Map<String, SrsCardState> cards, {
    required int nowMs,
    required int limit,
  }) {
    if (limit <= 0) return const [];
    final unique = discoveredKeys.toSet().toList(growable: false);
    if (unique.isEmpty) return const [];

    int priorityBucket(String key) {
      final card = cards[key];
      if (card != null && card.nextReviewEpochMs <= nowMs) return 0;
      if (card == null) return 1;
      return 2;
    }

    unique.sort((a, b) {
      final ba = priorityBucket(a);
      final bb = priorityBucket(b);
      if (ba != bb) return ba.compareTo(bb);
      final ca = cards[a];
      final cb = cards[b];
      if (ca == null && cb == null) return a.compareTo(b);
      if (ca == null) return -1;
      if (cb == null) return 1;
      if (ba == 0) {
        final lapCmp = cb.lapses.compareTo(ca.lapses);
        if (lapCmp != 0) return lapCmp;
        return ca.nextReviewEpochMs.compareTo(cb.nextReviewEpochMs);
      }
      final efCmp = ca.easeFactor.compareTo(cb.easeFactor);
      if (efCmp != 0) return efCmp;
      return ca.nextReviewEpochMs.compareTo(cb.nextReviewEpochMs);
    });

    return unique.take(limit).toList(growable: false);
  }

  static int countDueWords(
    Iterable<String> discoveredKeys,
    Map<String, SrsCardState> cards, {
    required int nowMs,
  }) {
    var count = 0;
    for (final key in discoveredKeys) {
      final card = cards[key];
      if (card == null || card.nextReviewEpochMs <= nowMs) {
        count += 1;
      }
    }
    return count;
  }
}
