import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/utils/streak_calculator.dart';
import '../../../core/utils/turkish_text.dart';
import '../../../data/models/daily_challenge_models.dart';
import '../../../data/models/dictionary_entry.dart';
import '../../progress/state/progress_controller.dart';
import 'daily_challenge_state.dart';

final dailyChallengeControllerProvider = StateNotifierProvider.autoDispose<
    DailyChallengeController, DailyChallengeState>((ref) {
  final now = DateTime.now();
  final dict = ref.watch(dictionaryRepositoryProvider);
  final gen = ref.watch(dailyChallengeGeneratorProvider);
  final sound = ref.watch(soundServiceProvider);
  final progress = ref.read(progressControllerProvider).progress;
  final dateKey = TurkishText.dateKey(now);
  final questions = gen.generateForDate(now, dict);

    return DailyChallengeController(
      parentRef: ref,
      dateKey: dateKey,
      questions: questions,
      alreadyCompletedToday: progress.completedDailyDates.contains(dateKey),
      soundService: sound,
      enableTimers: true,
    );
  });

class DailyChallengeController extends StateNotifier<DailyChallengeState> {
  DailyChallengeController({
    required Ref parentRef,
    required String dateKey,
    required List<DailyQuestionItem> questions,
    required bool alreadyCompletedToday,
    SoundService soundService = const NoopSoundService(),
    this.enableTimers = true,
  })  : _ref = parentRef,
        _sound = soundService,
        super(
          DailyChallengeState(
            dateKey: dateKey,
            questions: questions,
            statuses: List<LetterNodeStatus>.unmodifiable([
              LetterNodeStatus.active,
              for (var i = 1; i < questions.length; i++)
                LetterNodeStatus.upcoming,
            ]),
            activeIndex: 0,
            lap: 1,
            remainingSeconds: lapOneSeconds,
            maxSeconds: lapOneSeconds,
            isRevealing: false,
            revealedAnswerDisplay: null,
            revealedMeaning: null,
            revealedWasCorrect: null,
            combo: 0,
            bestCombo: 0,
            isFinished: false,
            earnedCoins: 0,
            alreadyCompletedToday: alreadyCompletedToday,
          ),
        ) {
    _startedAtMs = DateTime.now().millisecondsSinceEpoch;
    _startTickTimer();
    _syncBgm();
  }

  static const double lapOneSeconds = 12.0;
  static const double lapTwoSeconds = 8.0;

  final Ref _ref;
  final SoundService _sound;
  final bool enableTimers;

  late final int _startedAtMs;
  Timer? _tickTimer;
  Timer? _revealTimer;
  int? _lastTickSecond;

  @override
  void dispose() {
    _cancelTimers();
    unawaited(_sound.setBgmMood(BgmMood.none));
    super.dispose();
  }

  void _cancelTimers() {
    _tickTimer?.cancel();
    _tickTimer = null;
    _revealTimer?.cancel();
    _revealTimer = null;
  }

  void _playSound(GameSound sound) {
    if (_ref.read(progressControllerProvider).progress.soundEnabled) {
      unawaited(_sound.play(sound));
    }
  }

  void _syncBgm() {
    final musicOn = _ref.read(progressControllerProvider).progress.musicEnabled;
    if (!musicOn || state.isFinished) {
      unawaited(_sound.setBgmMood(BgmMood.none));
      return;
    }
    final mood = state.lap >= 2 ? BgmMood.urgent : BgmMood.tension;
    unawaited(_sound.setBgmMood(mood));
  }

  void _startTickTimer() {
    if (!enableTimers) return;
    _tickTimer?.cancel();
    _tickTimer = Timer.periodic(const Duration(milliseconds: 100), (_) {
      if (!mounted || state.isFinished || state.isRevealing) return;
      final next = max(0.0, state.remainingSeconds - 0.1);
      if (next <= 3.0 && next > 0.0) {
        final sec = next.ceil();
        if (sec != _lastTickSecond) {
          _lastTickSecond = sec;
          _playSound(GameSound.tick);
        }
      }
      state = state.copyWith(remainingSeconds: next);
      if (next <= 0.001) {
        _handleTimeout();
      }
    });
  }

  void selectOption(DictionaryEntry chosen) {
    if (state.isFinished || state.isRevealing) return;
    final current = state.activeQuestion;
    final isCorrect = chosen.key == current.target.key;

    final updatedStatuses = List<LetterNodeStatus>.from(state.statuses);
    updatedStatuses[state.activeIndex] =
        isCorrect ? LetterNodeStatus.correct : LetterNodeStatus.wrong;

    final nextCombo = isCorrect ? state.combo + 1 : 0;
    _playSound(
      isCorrect
          ? (nextCombo >= 3 ? GameSound.bonus : GameSound.found)
          : GameSound.invalid,
    );

    state = state.copyWith(
      statuses: List<LetterNodeStatus>.unmodifiable(updatedStatuses),
      isRevealing: true,
      revealedAnswerDisplay: current.target.display,
      revealedMeaning: current.target.clue,
      revealedWasCorrect: isCorrect,
      combo: nextCombo,
      bestCombo: max(state.bestCombo, nextCombo),
    );
    _scheduleAdvance();
  }

  void passQuestion() {
    if (state.isFinished || state.isRevealing) return;
    final updatedStatuses = List<LetterNodeStatus>.from(state.statuses);

    // On lap 2, if no other passed question remains, passing closes it as wrong
    if (state.lap >= 2) {
      final hasOtherPassed = updatedStatuses.asMap().entries.any(
            (e) => e.key != state.activeIndex && e.value == LetterNodeStatus.passed,
          );
      updatedStatuses[state.activeIndex] = hasOtherPassed
          ? LetterNodeStatus.passed
          : LetterNodeStatus.wrong;
    } else {
      updatedStatuses[state.activeIndex] = LetterNodeStatus.passed;
    }

    _playSound(GameSound.tap);
    _advanceFrom(updatedStatuses, currentIndex: state.activeIndex);
  }

  void _handleTimeout() {
    if (state.isFinished || state.isRevealing) return;
    final current = state.activeQuestion;
    final updatedStatuses = List<LetterNodeStatus>.from(state.statuses);
    updatedStatuses[state.activeIndex] = LetterNodeStatus.wrong;
    _playSound(GameSound.invalid);

    state = state.copyWith(
      statuses: List<LetterNodeStatus>.unmodifiable(updatedStatuses),
      isRevealing: true,
      revealedAnswerDisplay: current.target.display,
      revealedMeaning: current.target.clue,
      revealedWasCorrect: false,
      combo: 0,
    );
    _scheduleAdvance();
  }

  void _scheduleAdvance() {
    if (!enableTimers) {
      _advanceFrom(
        List<LetterNodeStatus>.from(state.statuses),
        currentIndex: state.activeIndex,
      );
      return;
    }
    _revealTimer?.cancel();
    _revealTimer = Timer(const Duration(milliseconds: 850), () {
      if (!mounted || state.isFinished) return;
      _advanceFrom(
        List<LetterNodeStatus>.from(state.statuses),
        currentIndex: state.activeIndex,
      );
    });
  }

  void _advanceFrom(
    List<LetterNodeStatus> statuses, {
    required int currentIndex,
  }) {
    _lastTickSecond = null;
    final total = statuses.length;
    if (state.lap == 1) {
      for (var i = currentIndex + 1; i < total; i++) {
        if (statuses[i] == LetterNodeStatus.upcoming) {
          statuses[i] = LetterNodeStatus.active;
          state = state.copyWith(
            statuses: List<LetterNodeStatus>.unmodifiable(statuses),
            activeIndex: i,
            remainingSeconds: lapOneSeconds,
            maxSeconds: lapOneSeconds,
            isRevealing: false,
            clearReveal: true,
          );
          _syncBgm();
          return;
        }
      }
      // End of lap 1: check for any passed nodes in lap 2
      final firstPassed = statuses.indexOf(LetterNodeStatus.passed);
      if (firstPassed != -1) {
        statuses[firstPassed] = LetterNodeStatus.active;
        state = state.copyWith(
          statuses: List<LetterNodeStatus>.unmodifiable(statuses),
          activeIndex: firstPassed,
          lap: 2,
          remainingSeconds: lapTwoSeconds,
          maxSeconds: lapTwoSeconds,
          isRevealing: false,
          clearReveal: true,
        );
        _syncBgm();
        return;
      }
      unawaited(_finishChallenge(statuses));
      return;
    }

    // Lap 2: find next passed node wrapping after currentIndex
    for (var offset = 1; offset <= total; offset++) {
      final candidate = (currentIndex + offset) % total;
      if (statuses[candidate] == LetterNodeStatus.passed) {
        statuses[candidate] = LetterNodeStatus.active;
        state = state.copyWith(
          statuses: List<LetterNodeStatus>.unmodifiable(statuses),
          activeIndex: candidate,
          remainingSeconds: lapTwoSeconds,
          maxSeconds: lapTwoSeconds,
          isRevealing: false,
          clearReveal: true,
        );
        _syncBgm();
        return;
      }
    }

    unawaited(_finishChallenge(statuses));
  }

  Future<void> _finishChallenge(List<LetterNodeStatus> finalStatuses) async {
    _cancelTimers();
    unawaited(_sound.setBgmMood(BgmMood.none));
    final correctCount =
        finalStatuses.where((s) => s == LetterNodeStatus.correct).length;
    final earnedCoins = (correctCount * 4) +
        (state.alreadyCompletedToday ? 5 : 30) +
        (correctCount == 27 ? 60 : 0);

    final elapsedMs =
        (DateTime.now().millisecondsSinceEpoch - _startedAtMs).clamp(0, 3600000);
    _playSound(GameSound.victory);
    state = state.copyWith(
      statuses: List<LetterNodeStatus>.unmodifiable(finalStatuses),
      isRevealing: false,
      clearReveal: true,
      isFinished: true,
      earnedCoins: earnedCoins,
      elapsedMs: elapsedMs,
    );

    final progress = _ref.read(progressControllerProvider).progress;
    final alreadyDone = progress.completedDailyDates.contains(state.dateKey);
    var streak = progress.streakDays;
    var freezes = progress.streakFreezeCount;
    var lastDate = progress.lastDailyDate;
    if (!alreadyDone) {
      final next = StreakCalculator.computeNext(
        lastDateStr: progress.lastDailyDate,
        todayStr: state.dateKey,
        currentStreak: progress.streakDays,
        freezeCount: progress.streakFreezeCount,
      );
      streak = next.$1;
      freezes = next.$2;
      lastDate = state.dateKey;
    }

    final correctKeys = <String>{
      for (var i = 0; i < finalStatuses.length; i++)
        if (finalStatuses[i] == LetterNodeStatus.correct)
          state.questions[i].target.key,
    };
    final prevScore = progress.dailyChallengeScores[state.dateKey] ?? 0;
    final updatedScores = Map<String, int>.from(progress.dailyChallengeScores)
      ..[state.dateKey] = max(prevScore, correctCount);

    final nextMastery = Map<String, int>.from(progress.wordMastery);
    for (final k in correctKeys) {
      nextMastery[k] = min(3, max(nextMastery[k] ?? 0, 2));
    }

    final updated = progress.copyWith(
      coins: progress.coins + earnedCoins,
      completedDailyDates: {...progress.completedDailyDates, state.dateKey},
      streakDays: streak,
      streakFreezeCount: freezes,
      lastDailyDate: lastDate,
      discoveredWords: {...progress.discoveredWords, ...correctKeys},
      wordMastery: Map<String, int>.unmodifiable(nextMastery),
      bestCombo: max(progress.bestCombo, state.bestCombo),
      dailyChallengeScores: Map<String, int>.unmodifiable(updatedScores),
    );
    await _ref.read(progressControllerProvider.notifier).applyExternalProgress(updated);
  }
}
