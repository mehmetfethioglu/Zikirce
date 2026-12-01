import 'package:flutter/material.dart';
import '../../../core/services/quran_page_repository.dart';
import 'smart_distractors_service.dart';
import 'verse_chunker_service.dart';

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

/// Prepared blank-fill question payload for a verse chunk.
class TalimBlankQuestion {
  final String targetWord;
  final String maskedText;
  final List<TalimBlankOption> options;

  const TalimBlankQuestion({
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
  }) {
    if (chunk.words.isEmpty) return null;

    final blankIdx = chunk.words.length ~/ 2;
    final targetWord = chunk.words[blankIdx];
    final maskedText = chunk.text.replaceAll(targetWord, '_____');

    final choices = <String>{targetWord};
    for (final v in allVerses) {
      final wList = v.ayetText.split(RegExp(r'\s+'));
      for (final w in wList) {
        if (w.isNotEmpty && w != targetWord && choices.length < 3) {
          choices.add(w);
        }
      }
      if (choices.length >= 3) break;
    }

    final options = choices
        .map((c) => TalimBlankOption(text: c, isCorrectTarget: c == targetWord))
        .toList()
      ..shuffle();

    return TalimBlankQuestion(
      targetWord: targetWord,
      maskedText: maskedText,
      options: options,
    );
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
                (v.sureId == targetVerse.sureId &&
                    v.ayetId == targetVerse.ayetId),
          ),
        )
        .toList();
  }
}
