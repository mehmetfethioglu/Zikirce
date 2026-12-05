import 'dart:math';

import '../../core/utils/turkish_text.dart';
import '../models/daily_challenge_models.dart';
import '../models/dictionary_entry.dart';
import '../repositories/dictionary_repository.dart';

/// Builds a deterministic 27-letter, 27-question daily vocabulary challenge.
class DailyChallengeGenerator {
  const DailyChallengeGenerator();

  List<DailyQuestionItem> generateForDate(
    DateTime date,
    DictionaryRepository dictionary, {
    int sessionIndex = 0,
    int? customSeed,
    Set<String> excludeKeys = const <String>{},
    Set<String> preferredKeys = const <String>{},
  }) {
    final daySeed = date.year * 10000 + date.month * 100 + date.day;
    final seed = customSeed != null
        ? (customSeed & 0x7FFFFFFF)
        : (sessionIndex <= 0
            ? (daySeed ^ 0x5EED27)
            : ((daySeed ^ 0x5EED27 ^ ((sessionIndex + 1) * 0x9E3779B1)) &
                0x7FFFFFFF));
    final rng = Random(seed);
    final questions = <DailyQuestionItem>[];

    for (var i = 0; i < kDailyChallengeLetters.length; i++) {
      final letter = kDailyChallengeLetters[i];
      final rawPool = dictionary.entriesStartingWith(letter);

      final tierOneClean = rawPool.where(_isCleanChallengeTarget).toList();
      final fallbackPool = rawPool.where(_isBasicTarget).toList();
      final targetPool = tierOneClean.isNotEmpty
          ? tierOneClean
          : (fallbackPool.isNotEmpty ? fallbackPool : rawPool);

      if (targetPool.isEmpty) {
        throw StateError('No dictionary entries available for letter $letter');
      }

      final preferredPool = preferredKeys.isEmpty
          ? targetPool
          : targetPool
              .where((e) => preferredKeys.contains(e.key))
              .toList(growable: false);
      final basePool = preferredPool.isNotEmpty ? preferredPool : targetPool;

      final unseenPool = excludeKeys.isEmpty
          ? basePool
          : basePool
              .where((e) => !excludeKeys.contains(e.key))
              .toList(growable: false);
      final selectionPool = unseenPool.isNotEmpty ? unseenPool : basePool;

      final target = selectionPool[rng.nextInt(selectionPool.length)];
      final distractors = _pickSameLetterDistractors(
        target: target,
        sameLetterPool: rawPool,
        fallbackRepo: dictionary,
        rng: rng,
      );

      final options = <DictionaryEntry>[target, ...distractors]..shuffle(rng);
      questions.add(
        DailyQuestionItem(
          index: i,
          letter: letter,
          target: target,
          options: List<DictionaryEntry>.unmodifiable(options),
        ),
      );
    }

    return List<DailyQuestionItem>.unmodifiable(questions);
  }

  bool _isCleanChallengeTarget(DictionaryEntry e) {
    if (e.tier != 1) return false;
    return _isBasicTarget(e);
  }

  bool _isBasicTarget(DictionaryEntry e) {
    if (e.key.length < 4 || e.key.length > 11) return false;
    if (e.clue.length < 8 || e.clue.length > 95) return false;
    if (e.clue.contains(')') && !e.clue.contains('(')) return false;
    final clueNorm = e.normalizedClue.isNotEmpty
        ? e.normalizedClue
        : TurkishText.normalize(e.clue);
    if (clueNorm.contains(e.key)) return false;
    return true;
  }

  List<DictionaryEntry> _pickSameLetterDistractors({
    required DictionaryEntry target,
    required List<DictionaryEntry> sameLetterPool,
    required DictionaryRepository fallbackRepo,
    required Random rng,
  }) {
    final chosen = <DictionaryEntry>[];
    final seen = <String>{target.key};
    final preferred =
        sameLetterPool.where((e) => e.tier == 1 && e.key != target.key).toList();
    final primaryPool = preferred.length >= 6 ? preferred : sameLetterPool;

    if (primaryPool.isNotEmpty) {
      var attempts = 0;
      while (chosen.length < 3 && attempts < primaryPool.length * 4) {
        attempts += 1;
        final cand = primaryPool[rng.nextInt(primaryPool.length)];
        if (seen.add(cand.key)) {
          chosen.add(cand);
        }
      }
      // Linear fallback over entire same-letter pool if random sampling collided
      if (chosen.length < 3) {
        for (final cand in sameLetterPool) {
          if (seen.add(cand.key)) {
            chosen.add(cand);
            if (chosen.length >= 3) break;
          }
        }
      }
    }

    if (chosen.length < 3) {
      chosen.addAll(
        fallbackRepo.getRandomDistractors(target.key, 3 - chosen.length),
      );
    }
    return chosen.take(3).toList(growable: false);
  }
}
