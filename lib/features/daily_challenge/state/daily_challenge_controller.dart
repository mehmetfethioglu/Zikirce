import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/services/turkish_letter_audio.dart';
import '../../../core/services/voice_narration_service.dart';
import '../../../core/utils/turkish_text.dart';
import '../../../data/models/daily_challenge_models.dart';
import '../../../data/models/dictionary_entry.dart';
import '../../progress/state/progress_controller.dart';
import '../data/daily_session_ledger.dart';
import '../domain/challenge_invite.dart';
import 'daily_challenge_state.dart';

final dailyChallengeControllerProvider = StateNotifierProvider.autoDispose
    .family<DailyChallengeController, DailyChallengeState,
        DailyChallengeLaunchArgs>((ref, args) {
  final invite = args.invite;
  final date = invite != null
      ? (DateTime.tryParse(invite.dateKey) ?? DateTime.now())
      : DateTime.now();
  final dict = ref.watch(dictionaryRepositoryProvider);
  final gen = ref.watch(dailyChallengeGeneratorProvider);
  final ledger = ref.watch(dailySessionLedgerProvider);
  final corpusKeys =
      DailyChallengeScoring.collectCorpusKeys(ref.watch(levelRepositoryProvider).levels);
  final progress = ref.read(progressControllerProvider).progress;
  final dateKey = invite?.dateKey ?? TurkishText.dateKey(date);
  final sessionIndex = invite?.sessionIndex ?? ledger.sessionsCompletedToday(dateKey);
  final questions = gen.generateForDate(
    date,
    dict,
    sessionIndex: sessionIndex,
    customSeed: invite?.customSeed,
    excludeKeys: invite != null ? const {} : ledger.seenWordKeysToday(dateKey),
    preferredKeys: corpusKeys,
  );

  return DailyChallengeController(
    parentRef: ref,
    dateKey: dateKey,
    questions: questions,
    alreadyCompletedToday: progress.completedDailyDates.contains(dateKey),
    sessionNumber: sessionIndex + 1,
    ledger: ledger,
    soundService: ref.watch(soundServiceProvider),
    voiceService: ref.watch(voiceNarrationServiceProvider),
    enableTimers: true,
  );
});

class DailyChallengeController extends StateNotifier<DailyChallengeState> {
  DailyChallengeController({
    required Ref parentRef,
    required String dateKey,
    required List<DailyQuestionItem> questions,
    required bool alreadyCompletedToday,
    int sessionNumber = 1,
    this.ledger,
    SoundService soundService = const NoopSoundService(),
    VoiceNarrationService voiceService = const NoopVoiceNarrationService(),
    this.enableTimers = true,
  })  : _ref = parentRef,
        _sound = soundService,
        _voice = voiceService,
        super(
          DailyChallengeState.initial(
            dateKey: dateKey,
            questions: questions,
            maxSeconds: lapOneSeconds,
            alreadyCompletedToday: alreadyCompletedToday,
            sessionNumber: sessionNumber,
          ),
        ) {
    _startedAtMs = DateTime.now().millisecondsSinceEpoch;
    _startTickTimer();
    _syncBgm();
    _ref.listen<(bool, bool, bool)>(
      progressControllerProvider.select(
        (s) => (
          s.progress.soundEnabled,
          s.progress.musicEnabled,
          s.progress.voiceNarrationEnabled,
        ),
      ),
      (_, next) {
        if (!mounted) return;
        _syncBgm();
        if (!next.$1 || !next.$3) {
          unawaited(_voice.stop());
          if (state.isNarratingClue) {
            _questionEpoch += 1;
            state = state.copyWith(isNarratingClue: false);
          }
        }
      },
    );
    unawaited(_voice.prefetchWords(questions.map((q) => q.target.key)));
    _beginQuestionNarration();
    _ref.read(telemetryServiceProvider).track('daily27_start', {
      'sessionNumber': sessionNumber,
      'dateKey': dateKey,
    });
  }

  static const double lapOneSeconds = 12.0;
  static const double lapTwoSeconds = 8.0;

  final Ref _ref;
  final DailySessionLedger? ledger;
  final SoundService _sound;
  final VoiceNarrationService _voice;
  final bool enableTimers;

  late final int _startedAtMs;
  Timer? _tickTimer;
  Timer? _revealTimer;
  int? _lastTickSecond;
  int _questionEpoch = 0;

  bool get _voiceAutoOn {
    final p = _ref.read(progressControllerProvider).progress;
    return p.soundEnabled && p.voiceNarrationEnabled;
  }

  void _beginQuestionNarration() {
    _questionEpoch += 1;
    if (!_voiceAutoOn || _voice is NoopVoiceNarrationService || state.isFinished) {
      if (state.isNarratingClue) state = state.copyWith(isNarratingClue: false);
      return;
    }
    final epoch = _questionEpoch;
    final key = state.activeQuestion.target.key;
    state = state.copyWith(isNarratingClue: true);
    unawaited(
      _voice
          .playSequence(
            [
              (key, VoiceClipKind.meaning),
              (key, VoiceClipKind.initialLetter),
            ],
            gap: meaningToInitialLetterGap,
          )
          .whenComplete(() {
        if (mounted && epoch == _questionEpoch && !state.isFinished && !state.isRevealing && state.isNarratingClue) {
          state = state.copyWith(isNarratingClue: false);
        }
      }),
    );
  }

  @override
  void dispose() {
    _questionEpoch += 1;
    _cancelTimers();
    unawaited(_sound.setBgmMood(BgmMood.none));
    unawaited(_voice.stop());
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
      if (!mounted || state.isFinished || state.isRevealing || state.isNarratingClue) return;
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
    _questionEpoch += 1;
    final current = state.activeQuestion;
    final isCorrect = chosen.key == current.target.key;

    final updatedStatuses = List<LetterNodeStatus>.from(state.statuses);
    updatedStatuses[state.activeIndex] =
        isCorrect ? LetterNodeStatus.correct : LetterNodeStatus.wrong;

    final nextCombo = isCorrect ? state.combo + 1 : 0;
    _playSound(isCorrect ? (nextCombo >= 3 ? GameSound.bonus : GameSound.found) : GameSound.invalid);
    final waitWordAudio = isCorrect && _voiceAutoOn && _voice is! NoopVoiceNarrationService && enableTimers;
    if (isCorrect && _voiceAutoOn && !waitWordAudio) {
      unawaited(_voice.playClip(current.target.key, VoiceClipKind.word));
    } else if (!waitWordAudio) {
      unawaited(_voice.stop());
    }

    state = state.copyWith(
      statuses: List<LetterNodeStatus>.unmodifiable(updatedStatuses),
      isRevealing: true,
      isNarratingClue: false,
      revealedAnswerDisplay: current.target.display,
      revealedMeaning: current.target.clue,
      revealedWasCorrect: isCorrect,
      combo: nextCombo,
      bestCombo: max(state.bestCombo, nextCombo),
    );
    if (waitWordAudio) {
      unawaited(_advanceAfterWordNarration(epoch: _questionEpoch, wordKey: current.target.key));
    } else {
      _scheduleAdvance();
    }
  }

  Future<void> _advanceAfterWordNarration({required int epoch, required String wordKey}) async {
    await Future.wait([
      Future<void>.delayed(const Duration(milliseconds: 700)),
      _voice.playClip(wordKey, VoiceClipKind.word, waitComplete: true).timeout(const Duration(milliseconds: 3500), onTimeout: () {}),
    ]);
    if (!mounted || state.isFinished || epoch != _questionEpoch) return;
    _advanceFrom(List<LetterNodeStatus>.from(state.statuses), currentIndex: state.activeIndex);
  }

  void passQuestion() {
    if (state.isFinished || state.isRevealing) return;
    _questionEpoch += 1;
    unawaited(_voice.stop());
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
    _questionEpoch += 1;
    unawaited(_voice.stop());
    final current = state.activeQuestion;
    final updatedStatuses = List<LetterNodeStatus>.from(state.statuses);
    updatedStatuses[state.activeIndex] = LetterNodeStatus.wrong;
    _playSound(GameSound.invalid);

    state = state.copyWith(
      statuses: List<LetterNodeStatus>.unmodifiable(updatedStatuses),
      isRevealing: true,
      isNarratingClue: false,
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
            isNarratingClue: false,
            clearReveal: true,
          );
          _syncBgm();
          _beginQuestionNarration();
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
          isNarratingClue: false,
          clearReveal: true,
        );
        _syncBgm();
        _beginQuestionNarration();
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
          isNarratingClue: false,
          clearReveal: true,
        );
        _syncBgm();
        _beginQuestionNarration();
        return;
      }
    }

    unawaited(_finishChallenge(statuses));
  }

  Future<void> _finishChallenge(List<LetterNodeStatus> finalStatuses) async {
    _questionEpoch += 1;
    _cancelTimers();
    unawaited(_sound.setBgmMood(BgmMood.none));
    unawaited(_voice.stop());
    final correctCount =
        finalStatuses.where((s) => s == LetterNodeStatus.correct).length;
    final earnedCoins = (correctCount * 4) +
        (state.alreadyCompletedToday ? 5 : 30) +
        (correctCount == 27 ? 60 : 0);
    final earnedPoints = DailyChallengeScoring.finalPoints(
      correctCount: correctCount,
      totalQuestions: state.questions.length,
      bestCombo: state.bestCombo,
    );
    var todayTotalPoints = earnedPoints;
    if (ledger != null) {
      final recorded = await ledger!.recordCompletedSession(
        dateKey: state.dateKey,
        earnedPoints: earnedPoints,
        questionKeys: state.questions.map((q) => q.target.key),
      );
      todayTotalPoints = recorded.todayPoints;
    }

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
      earnedPoints: earnedPoints,
      todayTotalPoints: todayTotalPoints,
    );

    final progress = _ref.read(progressControllerProvider).progress;
    final correctKeys = <String>{
      for (var i = 0; i < finalStatuses.length; i++)
        if (finalStatuses[i] == LetterNodeStatus.correct)
          state.questions[i].target.key,
    };
    final updated = DailyChallengeScoring.applyCompletionToProgress(
      progress: progress,
      dateKey: state.dateKey,
      earnedCoins: earnedCoins,
      correctCount: correctCount,
      bestCombo: state.bestCombo,
      correctKeys: correctKeys,
    );
    await _ref.read(progressControllerProvider.notifier).applyExternalProgress(updated);
    if (!mounted) return;
    _ref.read(telemetryServiceProvider).track('daily27_complete', {'sessionNumber': state.sessionNumber, 'earnedPoints': earnedPoints, 'correctCount': correctCount});
    unawaited(_ref.read(reviewPromptServiceProvider).maybeRequestReview(sessionsCompleted: updated.sessionsCompleted + 1, streakDays: updated.streakDays, earnedStars: 0));
  }
}
