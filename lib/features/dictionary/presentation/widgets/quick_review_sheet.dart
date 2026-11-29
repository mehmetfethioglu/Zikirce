import 'dart:math';

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/dictionary_entry.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/repositories/dictionary_repository.dart';

class QuickReviewSheet extends StatefulWidget {
  const QuickReviewSheet({
    super.key,
    required this.progress,
    required this.dictionaryRepository,
    required this.onAnswer,
    required this.onFinish,
  });

  final PlayerProgress progress;
  final DictionaryRepository dictionaryRepository;
  final void Function(String wordKey, bool correct) onAnswer;
  final void Function(int correctCount) onFinish;

  @override
  State<QuickReviewSheet> createState() => _QuickReviewSheetState();
}

class _QuickReviewSheetState extends State<QuickReviewSheet> {
  late final List<_ReviewQuestion> _questions;
  int _currentIndex = 0;
  int _correctCount = 0;
  String? _selectedKey;
  bool _finished = false;

  @override
  void initState() {
    super.initState();
    _questions = _buildQuestions();
  }

  List<_ReviewQuestion> _buildQuestions() {
    final rng = Random();
    final discoveredEntries = <DictionaryEntry>[];
    for (final key in widget.progress.discoveredWords) {
      final e = widget.dictionaryRepository.lookup(key);
      if (e != null) discoveredEntries.add(e);
    }

    // Prioritize words with mastery 1 or 2
    discoveredEntries.sort((a, b) {
      final ma = widget.progress.masteryOf(a.key);
      final mb = widget.progress.masteryOf(b.key);
      return ma.compareTo(mb);
    });

    final targets = discoveredEntries.take(5).toList(growable: false);
    final questions = <_ReviewQuestion>[];
    for (final target in targets) {
      final distractors = widget.dictionaryRepository
          .getRandomDistractors(target.key, 3);
      final options = [target, ...distractors]..shuffle(rng);
      questions.add(_ReviewQuestion(target: target, options: options));
    }
    return questions;
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border(top: BorderSide(color: palette.border)),
      ),
      padding: EdgeInsets.fromLTRB(
        24,
        14,
        24,
        24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: _questions.isEmpty
          ? Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'Tekrar için en az 3 kelime keşfetmelisin.',
                  style: theme.textTheme.bodyLarge,
                ),
                const SizedBox(height: 16),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Tamam'),
                ),
              ],
            )
          : (_finished
              ? _buildSummary(context, palette, theme)
              : _buildQuestion(context, palette, theme)),
    );
  }

  Widget _buildQuestion(
    BuildContext context,
    AppPalette palette,
    ThemeData theme,
  ) {
    final q = _questions[_currentIndex];
    final answered = _selectedKey != null;

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Center(
          child: Container(
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: palette.border,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Text('Hızlı Tekrar', style: theme.textTheme.titleLarge),
            const Spacer(),
            Text(
              '${_currentIndex + 1} / ${_questions.length}',
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: palette.accent,
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        ClipRRect(
          borderRadius: BorderRadius.circular(999),
          child: LinearProgressIndicator(
            value: (_currentIndex + 1) / _questions.length,
            minHeight: 5,
            backgroundColor: palette.surfaceMuted,
            valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
          ),
        ),
        const SizedBox(height: 18),
        Text(
          'Aşağıdaki kelimelerden hangisinin anlamı budur?',
          style: theme.textTheme.bodyMedium,
        ),
        const SizedBox(height: 8),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: palette.canvas,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.border),
          ),
          child: Text(
            q.target.clue,
            style: theme.textTheme.titleMedium?.copyWith(height: 1.35),
          ),
        ),
        const SizedBox(height: 14),
        for (final option in q.options) ...[
          _buildOptionTile(option, q.target.key, answered, palette),
          const SizedBox(height: 8),
        ],
        if (answered) ...[
          const SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: () {
                if (_currentIndex + 1 >= _questions.length) {
                  setState(() => _finished = true);
                  widget.onFinish(_correctCount);
                } else {
                  setState(() {
                    _currentIndex += 1;
                    _selectedKey = null;
                  });
                }
              },
              child: Text(
                _currentIndex + 1 >= _questions.length
                    ? 'Sonucu Gör'
                    : 'Sonraki Soru',
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOptionTile(
    DictionaryEntry option,
    String correctKey,
    bool answered,
    AppPalette palette,
  ) {
    final isSelected = _selectedKey == option.key;
    final isCorrect = option.key == correctKey;

    Color bg = palette.surface;
    Color border = palette.border;
    Color fg = palette.ink;
    if (answered) {
      if (isCorrect) {
        bg = palette.accentSoft;
        border = palette.accent;
        fg = palette.accent;
      } else if (isSelected) {
        bg = palette.danger.withValues(alpha: 0.12);
        border = palette.danger;
        fg = palette.danger;
      }
    }

    return InkWell(
      onTap: answered
          ? null
          : () {
              final correct = option.key == correctKey;
              setState(() {
                _selectedKey = option.key;
                if (correct) _correctCount += 1;
              });
              widget.onAnswer(correctKey, correct);
            },
      borderRadius: BorderRadius.circular(12),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: border),
        ),
        child: Text(
          option.display,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: fg,
          ),
        ),
      ),
    );
  }

  Widget _buildSummary(
    BuildContext context,
    AppPalette palette,
    ThemeData theme,
  ) {
    final earnedBonus = _correctCount >= 3;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(
          earnedBonus ? Icons.verified_rounded : Icons.school_outlined,
          size: 42,
          color: palette.accent,
        ),
        const SizedBox(height: 12),
        Text(
          'Tekrar Tamamlandı',
          style: theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 6),
        Text(
          '${_questions.length} sorudan $_correctCount doğru bildin'
          '${earnedBonus ? " (+15 puan)" : "."}',
          style: theme.textTheme.bodyLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: FilledButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Sözlüğe Dön'),
          ),
        ),
      ],
    );
  }
}

class _ReviewQuestion {
  const _ReviewQuestion({required this.target, required this.options});

  final DictionaryEntry target;
  final List<DictionaryEntry> options;
}
