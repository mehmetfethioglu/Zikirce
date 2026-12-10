import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/services/quran_page_repository.dart';
import 'smart_distractors_service.dart';
import 'verse_chunker_service.dart';

/// Difficulty levels controlling how many words are masked in Bosluk mode.
enum BoslukDifficulty {
  easy(1, 'Kolay · 1'),
  medium(2, 'Orta · 2'),
  hard(3, 'Zor · 3');

  final int blankCount;
  final String label;

  const BoslukDifficulty(this.blankCount, this.label);
}

/// Visual and behavioral metadata for an interactive talim mode.
class TalimModeMeta {
  final String normalizedMode;
  final String title;
  final String emoji;
  final Color color;

  const TalimModeMeta({
    required this.normalizedMode,
    required this.title,
    required this.emoji,
    required this.color,
  });

  factory TalimModeMeta.fromKey(String modeKey) {
    if (modeKey == 'Bulmaca' || modeKey == 'Yazarak') {
      return const TalimModeMeta(
        normalizedMode: 'Yazarak',
        title: 'Kelime Bulmaca',
        emoji: '🧩',
        color: Color(0xFF10B981),
      );
    }
    if (modeKey == 'Bosluk') {
      return const TalimModeMeta(
        normalizedMode: 'Bosluk',
        title: 'Boşluk Doldurma',
        emoji: '✍️',
        color: Color(0xFFF59E0B),
      );
    }
    if (modeKey == 'Baglama' || modeKey == 'Sonraki Ayet') {
      return const TalimModeMeta(
        normalizedMode: 'Baglama',
        title: 'Sonraki Ayet & Ulama',
        emoji: '🔗',
        color: Color(0xFF0284C7),
      );
    }
    return const TalimModeMeta(
      normalizedMode: 'Talim',
      title: 'Seslendirme & Tilavet',
      emoji: '🎙️',
      color: Color(0xFFA855F7),
    );
  }
}

/// Option state for blank-fill word questions.
class TalimBlankOption {
  final String text;
  final bool isCorrectTarget;
  bool isSelected = false;
  bool isRevealed = false;

  TalimBlankOption({
    required this.text,
    required this.isCorrectTarget,
  });
}

/// Option state for next-verse connection questions.
class TalimVerseOption {
  final QuranAyatModel verse;
  final bool isTarget;
  bool isSelected = false;
  bool isRevealed = false;

  TalimVerseOption({
    required this.verse,
    required this.isTarget,
  });
}

/// Prepared single or multi-blank question payload for a verse chunk.
class TalimBlankQuestion {
  final List<String> words;
  final List<int> blankIndices;
  final String targetWord;
  final String maskedText;
  final List<TalimBlankOption> options;

  const TalimBlankQuestion({
    required this.words,
    required this.blankIndices,
    required this.targetWord,
    required this.maskedText,
    required this.options,
  });
}

/// Generates practice questions and distractors for interactive talim modes.
class TalimQuestionGenerator {
  static TalimBlankQuestion? buildBlankQuestion({
    required VerseChunk chunk,
    required List<QuranAyatModel> allVerses,
    BoslukDifficulty difficulty = BoslukDifficulty.easy,
  }) {
    if (chunk.words.isEmpty) return null;

    final words = List<String>.from(chunk.words);
    final desiredCount = difficulty.blankCount.clamp(1, math.max(1, words.length - 1)).toInt();
    final blankIndices = _pickBalancedBlankIndices(words.length, desiredCount);
    final targetWords = [for (final idx in blankIndices) words[idx]];
    final targetWord = targetWords.first;

    final maskedWords = List<String>.from(words);
    for (int b = 0; b < blankIndices.length; b++) {
      maskedWords[blankIndices[b]] = '(${b + 1}) ____';
    }
    final maskedText = maskedWords.join(' ');

    final choices = <String>{...targetWords};
    final poolWords = <String>[];
    for (final v in allVerses) {
      for (final w in v.ayetText.split(RegExp(r'\s+'))) {
        final clean = w.trim();
        if (clean.length >= 2 && !choices.contains(clean)) {
          poolWords.add(clean);
        }
      }
    }
    poolWords.shuffle();
    final avgLen = targetWords.fold<int>(0, (s, w) => s + w.length) / targetWords.length;
    poolWords.sort((a, b) => (a.length - avgLen).abs().compareTo((b.length - avgLen).abs()));

    final targetChoiceTotal = math.max(4, desiredCount + 3);
    for (final w in poolWords) {
      if (choices.length >= targetChoiceTotal) break;
      choices.add(w);
    }

    final targetSet = targetWords.toSet();
    final options = choices
        .map((c) => TalimBlankOption(text: c, isCorrectTarget: targetSet.contains(c)))
        .toList()
      ..shuffle();

    return TalimBlankQuestion(
      words: words,
      blankIndices: blankIndices,
      targetWord: targetWord,
      maskedText: maskedText,
      options: options,
    );
  }

  static List<int> _pickBalancedBlankIndices(int wordCount, int desiredCount) {
    if (wordCount <= 1 || desiredCount <= 1) return [wordCount ~/ 2];
    final step = wordCount / (desiredCount + 1);
    final chosen = <int>{};
    for (int i = 1; i <= desiredCount; i++) {
      var idx = (step * i).round().clamp(0, wordCount - 1);
      while (chosen.contains(idx) && chosen.length < wordCount) {
        idx = (idx + 1) % wordCount;
      }
      chosen.add(idx);
    }
    return chosen.toList()..sort();
  }

  static List<TalimVerseOption> buildBaglamaOptions({
    required QuranAyatModel targetVerse,
    required List<QuranAyatModel> allVerses,
  }) {
    final distractors = SmartDistractorsService.generateDistractors(
      targetVerse: targetVerse,
      allAvailableVerses: allVerses,
      distractorCount: 3,
    );
    final allOptions = <QuranAyatModel>[targetVerse, ...distractors]..shuffle();

    return allOptions
        .map(
          (v) => TalimVerseOption(
            verse: v,
            isTarget: v.id == targetVerse.id ||
                (v.sureId == targetVerse.sureId && v.ayetId == targetVerse.ayetId),
          ),
        )
        .toList();
  }
}
