import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../core/widgets/session_audio_controls.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../leaderboard/domain/irfan_score_policy.dart';
import '../../../progress/state/progress_controller.dart';
import '../../../session/presentation/widgets/quote_guess_cards.dart';
import '../../../session/presentation/widgets/session_arena_backdrop.dart';
import '../../../session/presentation/widgets/session_power_orb.dart';
import '../../../session/state/session_state.dart';
import '../widgets/daily_single_quote_panels.dart';

/// 2-minute daily single-quote ritual with spoiler-free emoji sharing.
class DailySingleQuoteScreen extends ConsumerStatefulWidget {
  const DailySingleQuoteScreen({super.key});

  @override
  ConsumerState<DailySingleQuoteScreen> createState() =>
      _DailySingleQuoteScreenState();
}

class _DailySingleQuoteScreenState
    extends ConsumerState<DailySingleQuoteScreen> {
  late final PuzzleLevel _level;
  late List<QuoteBlankQuestion> _blanks;
  final Stopwatch _stopwatch = Stopwatch();
  int _activeIdx = 0;
  bool _showClue = false;
  bool _completed = false;
  int _elapsedSeconds = 0;
  final Map<int, String> _emojiResults = {};

  @override
  void initState() {
    super.initState();
    final levelRepo = ref.read(levelRepositoryProvider);
    final dictRepo = ref.read(dictionaryRepositoryProvider);
    final now = DateTime.now();
    _level = levelRepo.getDailyLevel(now);
    final rng = Random(TurkishText.dateKey(now).hashCode);
    _blanks = [
      for (var i = 0; i < _level.words.length; i++)
        _buildQuestion(_level.words[i], i, dictRepo, rng),
    ];
    _stopwatch.start();
  }

  QuoteBlankQuestion _buildQuestion(
    PlacedWord word,
    int blankIdx,
    dynamic dictRepo,
    Random rng,
  ) {
    final options = <QuoteBlankOption>[
      QuoteBlankOption(
        wordKey: word.word,
        display: word.display,
        wasFoundOnBoard: false,
      ),
    ];
    final seen = {word.word};
    for (final d in dictRepo.getRandomDistractors(word.word, 6)) {
      if (options.length >= 4) break;
      if (seen.add(d.key as String)) {
        options.add(
          QuoteBlankOption(
            wordKey: d.key as String,
            display: d.display as String,
            wasFoundOnBoard: false,
          ),
        );
      }
    }
    options.shuffle(rng);
    return QuoteBlankQuestion(
      quoteIndex: 0,
      blankIndex: blankIdx,
      wordKey: word.word,
      display: word.display,
      surface: word.surface,
      clue: word.clue,
      wasFoundOnBoard: false,
      options: List<QuoteBlankOption>.unmodifiable(options),
    );
  }

  @override
  void dispose() {
    _stopwatch.stop();
    super.dispose();
  }

  void _onSelectOption(String chosenKey) {
    if (_completed || _activeIdx >= _blanks.length) return;
    final current = _blanks[_activeIdx];
    if (current.solved) return;

    if (chosenKey == current.wordKey) {
      final misses = current.wrongTriedKeys.length;
      _emojiResults[_activeIdx] =
          _showClue ? '🟧' : (misses == 0 ? '🟩' : '🟨');
      _blanks[_activeIdx] = current.copyWith(solved: true);
      _advanceOrComplete();
      return;
    }

    final nextWrong = {...current.wrongTriedKeys, chosenKey};
    final autoReveal = nextWrong.length >= 2;
    _blanks[_activeIdx] = current.copyWith(
      wrongTriedKeys: nextWrong,
      solved: autoReveal,
      revealedAfterMiss: autoReveal,
    );
    if (autoReveal) {
      _emojiResults[_activeIdx] = '🟧';
      _advanceOrComplete();
    } else {
      setState(() {});
    }
  }

  void _advanceOrComplete() {
    final nextIdx = _blanks.indexWhere((b) => !b.solved);
    if (nextIdx >= 0) {
      setState(() {
        _activeIdx = nextIdx;
        _showClue = false;
      });
      return;
    }

    _stopwatch.stop();
    final elapsed = _stopwatch.elapsed.inSeconds.clamp(1, 999);
    setState(() {
      _completed = true;
      _elapsedSeconds = elapsed;
    });
    ref.read(progressControllerProvider.notifier).completeDailySingleQuote(
          solvedWordKeys: _level.words.map((w) => w.word).toSet(),
        );
    final irfanPts = IrfanScorePolicy.forDailySingleQuote(
      solvedWords: _level.words.length,
      elapsedSeconds: elapsed,
    );
    final todayKey = TurkishText.dateKey(DateTime.now());
    unawaited(_recordIrfanPoints(todayKey, irfanPts, elapsed));
    ref.read(telemetryServiceProvider).track('daily_quote_complete', {
      'irfanPoints': irfanPts,
      'elapsedSeconds': elapsed,
    });
  }

  Future<void> _recordIrfanPoints(
    String todayKey,
    int irfanPts,
    int elapsed,
  ) async {
    final rec = await ref
        .read(dailySessionLedgerProvider)
        .addBonusPoints(dateKey: todayKey, points: irfanPts);
    await ref.read(cloudSyncServiceProvider).submitAndFetchDailyLeaderboard(
          dateKey: todayKey,
          score: rec.todayPoints,
          elapsedMs: elapsed * 1000,
        );
    ref.invalidate(scopedLeaderboardProvider);
    ref.invalidate(todayLeaderboardProvider);
    ref.invalidate(weeklyLeagueProvider);
  }

  String _buildShareText(int streakDays) {
    final now = DateTime.now();
    final dayNum = now.difference(DateTime(now.year, 1, 1)).inDays + 1;
    final grid = List.generate(
      _blanks.length,
      (i) => _emojiResults[i] ?? '🟩',
    ).join();
    final cleanCount = _blanks.where((b) => !b.revealedAfterMiss).length;
    return 'Cühela • Günün Vecizesi #$dayNum\n'
        '$grid ($cleanCount/${_blanks.length} • $_elapsedSeconds sn)\n'
        '🔥 $streakDays Günlük Seri • cuhela.app';
  }

  @override
  Widget build(BuildContext context) {
    final streak = ref.watch(
      progressControllerProvider.select((s) => s.progress.streakDays),
    );
    final activeBlank =
        !_completed && _activeIdx < _blanks.length ? _blanks[_activeIdx] : null;

    return Scaffold(
      backgroundColor: const Color(0xFF162E35),
      body: SessionArenaBackdrop(
        child: SafeArea(
          child: Column(
            children: [
              _DailyQuoteTopBar(
                stepLabel: _completed
                    ? 'Tamamlandı • $_elapsedSeconds sn'
                    : '${_activeIdx + 1} / ${_blanks.length} boşluk',
                onExit: () => Navigator.of(context).pop(),
              ),
              Expanded(
                child: ListView(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 24),
                  children: [
                    EditorialQuoteCard(
                      quote: _level,
                      blanks: _blanks,
                      activeBlankIndex: _activeIdx,
                      onTapBlank: (idx) {
                        if (!_completed && !_blanks[idx].solved) {
                          setState(() => _activeIdx = idx);
                        }
                      },
                    ),
                    const SizedBox(height: 16),
                    if (!_completed && activeBlank != null)
                      DailyBlankPanel(
                        blank: activeBlank,
                        showClue: _showClue,
                        onToggleClue: () =>
                            setState(() => _showClue = !_showClue),
                        onSelect: _onSelectOption,
                      )
                    else
                      DailyQuoteSummaryCard(
                        shareText: _buildShareText(streak),
                        onDone: () => Navigator.of(context).pop(),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DailyQuoteTopBar extends StatelessWidget {
  const _DailyQuoteTopBar({
    required this.stepLabel,
    required this.onExit,
  });

  final String stepLabel;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 8, 16, 8),
      child: Row(
        children: [
          SessionHeaderOrb(
            onPressed: onExit,
            icon: Icons.arrow_back_rounded,
            tooltip: 'Günün vecizesinden çık',
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Günün Tek Vecizesi',
                  style: TextStyle(
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
                Text(
                  stepLabel,
                  style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                    color: Color(0xFFF6E2B3),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          const SessionAudioButton.arenaOrb(size: 38),
        ],
      ),
    );
  }
}
