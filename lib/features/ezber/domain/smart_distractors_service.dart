import 'dart:math';
import '../../../core/services/quran_page_repository.dart';

/// Selects smart and mutesabih (mutashabihat) distractor verses for Baglama drills.
class SmartDistractorsService {
  static final Random _random = Random();
  static final RegExp _arabicDiacritics = RegExp(r'[\u064B-\u065F\u0670\u06D6-\u06ED]');

  /// Normalizes Arabic text by stripping tashkeel and unifying alef forms.
  static String normalizeArabic(String input) {
    return input
        .replaceAll(_arabicDiacritics, '')
        .replaceAll(RegExp(r'[أإآٱ]'), 'ا')
        .replaceAll('ى', 'ي')
        .replaceAll('ة', 'ه')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  /// Scores mutesabih similarity between [a] and [b] on a 0..100 scale.
  static double computeMutesabihScore(QuranAyatModel a, QuranAyatModel b) {
    final wordsA = normalizeArabic(a.ayetText).split(' ').where((w) => w.isNotEmpty).toList();
    final wordsB = normalizeArabic(b.ayetText).split(' ').where((w) => w.isNotEmpty).toList();
    if (wordsA.isEmpty || wordsB.isEmpty) return 0.0;

    double score = 0.0;
    if (wordsA.first == wordsB.first) score += 35.0;
    if (wordsA.length > 1 && wordsB.length > 1 && wordsA[1] == wordsB[1]) {
      score += 25.0;
    }
    if (wordsA.last == wordsB.last) score += 20.0;

    final setA = wordsA.toSet();
    final setB = wordsB.toSet();
    final intersection = setA.intersection(setB).length;
    final union = setA.union(setB).length;
    if (union > 0) score += (intersection / union) * 20.0;

    final lengthDiff = (wordsA.length - wordsB.length).abs();
    score += max(0.0, 10.0 - lengthDiff * 1.5);
    return score.clamp(0.0, 100.0);
  }

  /// Generates [distractorCount] distractors prioritizing mutesabih similarity and same-surah neighbors.
  static List<QuranAyatModel> generateDistractors({
    required QuranAyatModel targetVerse,
    required List<QuranAyatModel> allAvailableVerses,
    int distractorCount = 3,
  }) {
    if (allAvailableVerses.isEmpty) return [];

    final uniqueMap = <String, QuranAyatModel>{};
    for (final v in allAvailableVerses) {
      final isTarget = v.id == targetVerse.id ||
          (v.sureId == targetVerse.sureId && v.ayetId == targetVerse.ayetId);
      if (isTarget) continue;
      uniqueMap.putIfAbsent('${v.sureId}_${v.ayetId}', () => v);
    }
    final candidates = uniqueMap.values.toList();
    if (candidates.isEmpty) return [];

    // Small single-page/single-surah pools prioritize close same-surah neighbors
    // while multi-page pools blend mutesabih lexical similarity.
    final scored = candidates.map((c) {
      final mutesabih = computeMutesabihScore(targetVerse, c);
      final sameSurahBonus = c.sureId == targetVerse.sureId ? 35.0 : 0.0;
      final distancePenalty = c.sureId == targetVerse.sureId
          ? min(12.0, (c.ayetId - targetVerse.ayetId).abs().toDouble())
          : 12.0;
      final totalScore = mutesabih + sameSurahBonus - distancePenalty;
      return (verse: c, score: totalScore);
    }).toList()
      ..sort((a, b) => b.score.compareTo(a.score));

    final result = scored.take(distractorCount).map((e) => e.verse).toList();
    if (result.length < distractorCount) {
      final remaining = candidates
          .where((v) => !result.any((r) => r.sureId == v.sureId && r.ayetId == v.ayetId))
          .toList()
        ..shuffle(_random);
      result.addAll(remaining.take(distractorCount - result.length));
    }
    return result;
  }
}
