import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/services/turkish_letter_audio.dart';
import '../../../core/services/voice_narration_service.dart';
import '../../../data/models/multi_quote_session.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../monetization/state/monetization_controller.dart';
import '../../progress/state/progress_controller.dart';
import 'session_action_helper.dart';
import 'session_completion_coordinator.dart';
import 'session_difficulty_policy.dart';
import 'session_hunt_engine.dart';
import 'session_quiz_builder.dart';
import 'session_state.dart';

final sessionControllerProvider = StateNotifierProvider.autoDispose
    .family<SessionController, MultiQuoteSessionState, SessionLaunchArgs>(
  (ref, args) {
    final levelRepo = ref.watch(levelRepositoryProvider);
    final dictRepo = ref.watch(dictionaryRepositoryProvider);
    final generator = ref.watch(sessionBoardGeneratorProvider);
    final sound = ref.watch(soundServiceProvider);
    final voice = ref.watch(voiceNarrationServiceProvider);
    final progress = ref.read(progressControllerProvider).progress;
    final isPlus = ref.read(monetizationControllerProvider).entitlement.isPlusActive;
    final pack = levelRepo.packById(args.packId) ?? levelRepo.packs.first;
    final doneCount = progress.sessionsCompleted;
    final session = generator.generate(
      pack: pack,
      bookQuotes: levelRepo.levelsInPack(pack.id),
      completedQuoteIds: progress.completedLevelIds,
      quoteCount: SessionDifficultyPolicy.effectiveQuoteCount(
        requested: args.quoteCount,
        sessionsCompleted: doneCount,
      ),
      maxUniqueWords: SessionDifficultyPolicy.maxUniqueWords(doneCount),
      anchorQuoteId: args.anchorQuoteId,
      seed: args.seed,
    );

    return SessionController(
      parentRef: ref, session: session, dictionary: dictRepo,
      soundService: sound, voiceService: voice, enableTicker: true,
      sessionKey: args.sessionKey, isPlusActive: isPlus,
      difficultyBonusSeconds: SessionDifficultyPolicy.onboardingBonusSeconds(doneCount),
      runnerBonusSeconds: args.runnerBonusSeconds,
    );
  },
);

class SessionController extends StateNotifier<MultiQuoteSessionState> {
  SessionController({
    required Ref parentRef,
    required MultiQuoteSession session,
    required DictionaryRepository dictionary,
    SoundService soundService = const NoopSoundService(),
    VoiceNarrationService voiceService = const NoopVoiceNarrationService(),
    this.enableTicker = true,
    int? quizSeed,
    this.sessionKey,
    this.isPlusActive = false,
    int difficultyBonusSeconds = 0,
    int runnerBonusSeconds = 0,
  })  : _ref = parentRef,
        _dict = dictionary,
        _sound = soundService,
        _voice = voiceService,
        _rng = Random(quizSeed ?? session.boardLevel.id),
        super(
          SessionQuizBuilder.buildInitialState(
            session,
            extraSeconds:
                (isPlusActive ? 30 : 0) + difficultyBonusSeconds + runnerBonusSeconds,
            appliedRunnerBonusSeconds: runnerBonusSeconds,
          ),
        ) {
    _startedAtMs = DateTime.now().millisecondsSinceEpoch;
    _startTimer();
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
        }
      },
    );
    unawaited(_voice.prefetchWords(session.boardLevel.words.map((w) => w.word)));
    if (_voiceAutoOn && state.spotlightWordKey != null) {
      _speakMeaningWithInitial(state.spotlightWordKey!);
    }
    _ref.read(telemetryServiceProvider).track('session_start', {
      'packId': session.pack.id,
      'quotes': session.quotes.length,
      'plus': isPlusActive,
    });
  }

  static const int hintCost = 15;
  static const int timeBoostCost = 25;
  static const int timeBoostSeconds = 20;
  static const int extensionSeconds = 25;

  final Ref _ref;
  final DictionaryRepository _dict;
  final SoundService _sound;
  final VoiceNarrationService _voice;
  final Random _rng;
  final String? sessionKey;
  final bool enableTicker;
  final bool isPlusActive;
  bool _usedFreePlusHint = false;
  late final int _startedAtMs;

  Timer? _ticker;
  int _nonce = 0;

  bool get _voiceAutoOn {
    final p = _ref.read(progressControllerProvider).progress;
    return p.soundEnabled && p.voiceNarrationEnabled;
  }

  void speakWord(String wordKey) {
    if (_ref.read(progressControllerProvider).progress.soundEnabled) {
      unawaited(_voice.playClip(wordKey, VoiceClipKind.word));
    }
  }

  void speakMeaning(String wordKey) {
    if (_ref.read(progressControllerProvider).progress.soundEnabled) {
      _speakMeaningWithInitial(wordKey);
    }
  }

  void _speakMeaningWithInitial(String wordKey) {
    unawaited(
      _voice.playSequence(
        [
          (wordKey, VoiceClipKind.meaning),
          (wordKey, VoiceClipKind.initialLetter),
        ],
        gap: meaningToInitialLetterGap,
      ),
    );
  }

  @override
  void dispose() {
    _stopTimer();
    unawaited(_sound.setBgmMood(BgmMood.none));
    unawaited(_voice.stop());
    super.dispose();
  }

  void _playSound(GameSound s) {
    if (_ref.read(progressControllerProvider).progress.soundEnabled) {
      unawaited(_sound.play(s));
    }
  }

  void _syncBgm() {
    final musicOn = _ref.read(progressControllerProvider).progress.musicEnabled;
    unawaited(_sound.setBgmMood(SessionActionHelper.bgmMoodFor(state, musicOn: musicOn)));
  }

  void _startTimer() {
    if (!enableTicker) return;
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => tickOneSecond());
  }

  void _stopTimer() {
    _ticker?.cancel();
    _ticker = null;
  }

  /// Advances the Phase-1 countdown timer by 1 second (exposed for deterministic tests).
  void tickOneSecond() {
    if (!mounted || state.phase != SessionPhase.wordHunt || state.isTimerPaused) return;
    final nextComboLeft = max(0, state.comboSecondsLeft - 1);
    if (state.isUnlimitedTime) {
      state = state.copyWith(comboSecondsLeft: nextComboLeft, comboCount: nextComboLeft == 0 ? 0 : state.comboCount);
      return;
    }
    final nextSec = max(0, state.remainingSeconds - 1);
    if (nextSec <= 7 && nextSec > 0) _playSound(GameSound.tick);
    state = state.copyWith(
      remainingSeconds: nextSec,
      comboSecondsLeft: nextComboLeft,
      comboCount: nextComboLeft == 0 ? 0 : state.comboCount,
    );
    _syncBgm();
    if (nextSec == 0) _handleTimerExpired();
  }

  void _handleTimerExpired() {
    _stopTimer();
    unawaited(_sound.setBgmMood(BgmMood.none));
    unawaited(_voice.stop());
    if (state.foundWords.length >= state.session.targetWordCount) {
      enterQuoteGuessPhase();
      return;
    }
    if (state.timeExtensionsUsed >= 2) {
      state = state.copyWith(isUnlimitedTime: true);
      _startTimer();
      _syncBgm();
      return;
    }
    _playSound(GameSound.invalid);
    state = state.copyWith(phase: SessionPhase.timeOutChoice, activePath: const []);
  }

  Future<bool> buyTimeExtension() async {
    if (state.phase != SessionPhase.timeOutChoice) return false;
    final progress = _ref.read(progressControllerProvider).progress;
    final cost = state.nextExtensionCost;
    if (progress.coins < cost) return false;
    final grantsUnlimited = state.nextExtensionGrantsUnlimited;
    await _ref.read(progressControllerProvider.notifier).applyExternalProgress(progress.copyWith(coins: progress.coins - cost));
    _resumeHuntWithSeconds(
      seconds: extensionSeconds,
      label: grantsUnlimited ? '∞ Süresiz!' : '+$extensionSeconds sn',
      incrementUsed: true,
      unlimited: grantsUnlimited,
    );
    return true;
  }

  /// Grants bonus word-hunt seconds from a rewarded offer / Plus perk.
  void grantRewardedTimeExtension({int seconds = 20}) {
    if (state.phase != SessionPhase.timeOutChoice) return;
    _resumeHuntWithSeconds(seconds: seconds, label: '+$seconds sn');
  }

  void _resumeHuntWithSeconds({required int seconds, required String label, bool incrementUsed = false, bool? unlimited}) {
    _playSound(GameSound.bonus);
    _nonce += 1;
    state = SessionActionHelper.buildTimeExtensionState(
      state,
      seconds: seconds,
      label: label,
      nonce: _nonce,
      incrementUsed: incrementUsed,
      unlimited: unlimited,
    );
    _startTimer();
    _syncBgm();
  }

  void togglePause() {
    if (state.phase != SessionPhase.wordHunt) return;
    final nextPaused = !state.isTimerPaused;
    state = state.copyWith(isTimerPaused: nextPaused);
    _syncBgm();
    if (nextPaused) unawaited(_voice.stop());
  }

  void updateActivePath(List<(int, int)> path) {
    if (state.phase != SessionPhase.wordHunt) return;
    if (path.length > state.activePath.length && _ref.read(progressControllerProvider).progress.soundEnabled) {
      unawaited(_sound.playTileNote(path.length - 1));
    }
    state = state.copyWith(activePath: List<(int, int)>.unmodifiable(path));
  }

  void _speakSpotlight(String wordKey) {
    if (!_voiceAutoOn) return;
    if (state.foundWords.contains(wordKey)) {
      unawaited(_voice.playClip(wordKey, VoiceClipKind.word));
    } else {
      _speakMeaningWithInitial(wordKey);
    }
  }

  void selectSpotlightWord(String wordKey) {
    state = state.copyWith(spotlightWordKey: wordKey);
    _speakSpotlight(wordKey);
  }

  void cycleSpotlightWord(int delta) {
    final nextKey = SessionActionHelper.pickNextSpotlightKey(state, delta);
    if (nextKey == null) return;
    state = state.copyWith(spotlightWordKey: nextKey);
    _speakSpotlight(nextKey);
  }

  void _speakFoundOutcome(HuntCommitOutcome outcome, MultiQuoteSessionState next) {
    final echoKey = next.meaningEcho?.wordKey;
    if (!_voiceAutoOn || echoKey == null) return;
    final nextSpot = next.spotlightWordKey;
    if (outcome == HuntCommitOutcome.foundTarget && nextSpot != null) {
      unawaited(
        _voice.playSequence(
          [
            (echoKey, VoiceClipKind.word),
            (nextSpot, VoiceClipKind.meaning),
            (nextSpot, VoiceClipKind.initialLetter),
          ],
          gap: meaningToInitialLetterGap,
        ),
      );
    } else {
      unawaited(_voice.playClip(echoKey, VoiceClipKind.word));
    }
  }

  void commitPath() {
    if (state.phase != SessionPhase.wordHunt) return;
    _nonce += 1;
    final (outcome, nextState) = SessionHuntEngine.commitPath(
      state: state,
      dictionary: _dict,
      nonce: _nonce,
    );
    state = nextState;
    final sfx = SessionActionHelper.soundForHuntOutcome(outcome);
    if (sfx != null) _playSound(sfx);
    if (outcome == HuntCommitOutcome.foundTarget ||
        outcome == HuntCommitOutcome.bonusWord) {
      _syncBgm();
      _speakFoundOutcome(outcome, nextState);
    } else if (outcome == HuntCommitOutcome.finishedAllTargets) {
      _speakFoundOutcome(outcome, nextState);
      enterQuoteGuessPhase();
    }
  }

  Future<bool> useHintJoker() async {
    if (state.phase != SessionPhase.wordHunt) return false;
    final progress = _ref.read(progressControllerProvider).progress;
    final freePlus = isPlusActive && !_usedFreePlusHint;
    if (!freePlus && progress.coins < hintCost) {
      _emitInvalid('Yetersiz Akçe ($hintCost gerekir)');
      return false;
    }
    final nextHinted = SessionHuntEngine.hintCellsForTarget(state);
    if (nextHinted == null) return false;

    if (freePlus) {
      _usedFreePlusHint = true;
    } else {
      await _ref.read(progressControllerProvider.notifier).applyExternalProgress(
            progress.copyWith(coins: progress.coins - hintCost),
          );
    }
    _playSound(GameSound.bonus);
    _nonce += 1;
    state = SessionActionHelper.applyHintSuccess(
      state,
      hintedCells: nextHinted,
      freePlus: freePlus,
      nonce: _nonce,
    );
    return true;
  }

  Future<bool> useTimeBoostJoker() async {
    if (state.phase != SessionPhase.wordHunt || state.isUnlimitedTime) return false;
    final progress = _ref.read(progressControllerProvider).progress;
    if (progress.coins < timeBoostCost) {
      _emitInvalid('Yetersiz Akçe ($timeBoostCost gerekir)');
      return false;
    }
    await _ref.read(progressControllerProvider.notifier).applyExternalProgress(
          progress.copyWith(coins: progress.coins - timeBoostCost),
        );
    _playSound(GameSound.bonus);
    _nonce += 1;
    state = state.copyWith(
      remainingSeconds: state.remainingSeconds + timeBoostSeconds,
      floatingPop: FloatingScorePop(
        label: '+$timeBoostSeconds sn',
        isBonus: true,
        nonce: _nonce,
      ),
    );
    _syncBgm();
    return true;
  }

  void _emitInvalid(String message) {
    _nonce += 1;
    state = SessionActionHelper.buildInvalidFeedbackState(state, message, _nonce);
  }

  void finishWordHuntEarly() => enterQuoteGuessPhase();

  void enterQuoteGuessPhase() {
    if (state.phase != SessionPhase.wordHunt &&
        state.phase != SessionPhase.timeOutChoice) {
      return;
    }
    _stopTimer();
    unawaited(_sound.setBgmMood(BgmMood.none));
    state = SessionActionHelper.buildQuoteGuessPhaseState(
      state,
      dictionary: _dict,
      rng: _rng,
    );
  }

  void selectBlank(int blankIdx) {
    final list = state.currentQuoteQuestions;
    if (blankIdx < 0 || blankIdx >= list.length || list[blankIdx].solved) return;
    state = state.copyWith(currentBlankIndex: blankIdx, showCluePeek: false);
  }

  void toggleCluePeek() {
    final nextShow = !state.showCluePeek;
    state = state.copyWith(showCluePeek: nextShow);
    final blank = state.currentBlankQuestion;
    if (nextShow && blank != null && _voiceAutoOn) {
      _speakMeaningWithInitial(blank.wordKey);
    }
  }

  void submitBlankGuess(String chosenKey) {
    final result = SessionActionHelper.applyBlankGuess(state, chosenKey);
    if (result == null) return;
    if (result.isCorrect) {
      _playSound(GameSound.found);
      if (_voiceAutoOn) {
        unawaited(_voice.playClip(result.targetWordKey, VoiceClipKind.word));
      }
    } else {
      _playSound(GameSound.invalid);
      if (result.autoRevealed && _voiceAutoOn) {
        unawaited(_voice.playClip(result.targetWordKey, VoiceClipKind.word));
      }
    }
    state = result.nextState;
  }

  Future<void> nextQuoteOrSummary() async {
    if (state.phase != SessionPhase.quoteGuess ||
        !state.isCurrentQuoteResolved) {
      return;
    }
    if (state.currentQuoteIndex + 1 < state.session.quotes.length) {
      state = state.copyWith(
        currentQuoteIndex: state.currentQuoteIndex + 1,
        currentBlankIndex: 0,
        showCluePeek: false,
      );
      return;
    }
    if (state.isCompleted) {
      state = state.copyWith(phase: SessionPhase.summary);
      return;
    }
    _playSound(GameSound.victory);
    final elapsedMs =
        (DateTime.now().millisecondsSinceEpoch - _startedAtMs).clamp(0, 3600000);
    final outcome = await SessionCompletionCoordinator.completeSession(
      ref: _ref,
      state: state,
      sessionKey: sessionKey,
      elapsedMs: elapsedMs,
    );
    if (!mounted) return;
    state = state.copyWith(
      phase: SessionPhase.summary,
      earnedCoins: outcome.earnedCoins,
      earnedStars: outcome.earnedStars,
      earnedIrfanPoints: outcome.earnedIrfanPoints,
      earnedRunTimeSeconds: outcome.earnedRunTimeSeconds,
      isCompleted: true,
      rankChange: outcome.rankChange,
    );
  }
}
