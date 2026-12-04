import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/services/voice_narration_service.dart';
import '../../../data/models/multi_quote_session.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../monetization/state/monetization_controller.dart';
import '../../progress/state/progress_controller.dart';
import 'hunt_feedback_models.dart';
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
  })  : _ref = parentRef,
        _dict = dictionary,
        _sound = soundService,
        _voice = voiceService,
        _rng = Random(quizSeed ?? session.boardLevel.id),
        super(
          SessionQuizBuilder.buildInitialState(
            session,
            extraSeconds: (isPlusActive ? 30 : 0) + difficultyBonusSeconds,
          ),
        ) {
    _startedAtMs = DateTime.now().millisecondsSinceEpoch;
    _startTimer();
    _syncBgm();
    unawaited(_voice.prefetchWords(session.boardLevel.words.map((w) => w.word)));
    if (_voiceAutoOn && state.spotlightWordKey != null) {
      unawaited(_voice.playClip(state.spotlightWordKey!, VoiceClipKind.meaning));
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
      unawaited(_voice.playClip(wordKey, VoiceClipKind.meaning));
    }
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
    if (!musicOn || state.phase != SessionPhase.wordHunt || state.isTimerPaused) {
      unawaited(_sound.setBgmMood(BgmMood.none));
      return;
    }
    final sec = state.remainingSeconds;
    final mood = state.isUnlimitedTime
        ? BgmMood.calm
        : (sec <= 10 ? BgmMood.urgent : (sec <= 20 ? BgmMood.tension : BgmMood.calm));
    unawaited(_sound.setBgmMood(mood));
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
    state = state.copyWith(
      phase: SessionPhase.wordHunt,
      remainingSeconds: seconds,
      timeExtensionsUsed: incrementUsed ? state.timeExtensionsUsed + 1 : state.timeExtensionsUsed,
      isUnlimitedTime: unlimited ?? state.isUnlimitedTime,
      floatingPop: FloatingScorePop(label: label, isBonus: true, nonce: _nonce),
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
    final kind = state.foundWords.contains(wordKey) ? VoiceClipKind.word : VoiceClipKind.meaning;
    unawaited(_voice.playClip(wordKey, kind));
  }

  void selectSpotlightWord(String wordKey) {
    state = state.copyWith(spotlightWordKey: wordKey);
    _speakSpotlight(wordKey);
  }

  void cycleSpotlightWord(int delta) {
    final words = state.session.boardLevel.words;
    if (words.isEmpty) return;
    final rem = words.where((w) => !state.foundWords.contains(w.word)).toList();
    final pool = rem.isNotEmpty ? rem : words;
    final curIdx = pool.indexWhere((w) => w.word == state.spotlightWordKey);
    final nextKey = pool[curIdx < 0 ? 0 : (curIdx + delta) % pool.length].word;
    state = state.copyWith(spotlightWordKey: nextKey);
    _speakSpotlight(nextKey);
  }

  void _speakFoundOutcome(HuntCommitOutcome outcome, MultiQuoteSessionState next) {
    final echoKey = next.meaningEcho?.wordKey;
    if (!_voiceAutoOn || echoKey == null) return;
    final nextSpot = next.spotlightWordKey;
    if (outcome == HuntCommitOutcome.foundTarget && nextSpot != null) {
      unawaited(_voice.playSequence([(echoKey, VoiceClipKind.word), (nextSpot, VoiceClipKind.meaning)]));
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
    switch (outcome) {
      case HuntCommitOutcome.foundTarget:
        _playSound(GameSound.found);
        _syncBgm();
        _speakFoundOutcome(outcome, nextState);
      case HuntCommitOutcome.finishedAllTargets:
        _playSound(GameSound.victory);
        _speakFoundOutcome(outcome, nextState);
        enterQuoteGuessPhase();
      case HuntCommitOutcome.bonusWord:
        _playSound(GameSound.bonus);
        _syncBgm();
        _speakFoundOutcome(outcome, nextState);
      case HuntCommitOutcome.invalid:
        _playSound(GameSound.invalid);
      case HuntCommitOutcome.ignored:
      case HuntCommitOutcome.alreadyFound:
        break;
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
    state = state.copyWith(
      hintedCells: nextHinted,
      feedback: PuzzleFeedback(
        kind: WordFeedbackKind.hintUsed,
        message: freePlus ? 'Cühela Plus: Ücretsiz ipucu!' : 'İlk harfler işaretlendi',
        nonce: _nonce,
      ),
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
    state = state.copyWith(
      feedback: PuzzleFeedback(
        kind: WordFeedbackKind.invalid,
        message: message,
        nonce: _nonce,
      ),
    );
  }

  void finishWordHuntEarly() => enterQuoteGuessPhase();

  void enterQuoteGuessPhase() {
    if (state.phase != SessionPhase.wordHunt &&
        state.phase != SessionPhase.timeOutChoice) {
      return;
    }
    _stopTimer();
    unawaited(_sound.setBgmMood(BgmMood.none));
    final questions = SessionQuizBuilder.buildQuestions(
      session: state.session,
      foundWords: state.foundWords,
      dictionary: _dict,
      rng: _rng,
    );
    state = state.copyWith(
      phase: SessionPhase.quoteGuess,
      activePath: const [],
      guessQuestions: questions,
      currentQuoteIndex: 0,
      currentBlankIndex: 0,
      showCluePeek: false,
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
      unawaited(_voice.playClip(blank.wordKey, VoiceClipKind.meaning));
    }
  }

  void submitBlankGuess(String chosenKey) {
    if (state.phase != SessionPhase.quoteGuess) return;
    final blank = state.currentBlankQuestion;
    if (blank == null || blank.solved) return;

    final updated = state.guessQuestions
        .map((q) => List<QuoteBlankQuestion>.from(q))
        .toList();
    final qIdx = state.currentQuoteIndex;
    final bIdx = state.currentBlankIndex;

    if (chosenKey == blank.wordKey) {
      _playSound(GameSound.found);
      if (_voiceAutoOn) unawaited(_voice.playClip(blank.wordKey, VoiceClipKind.word));
      updated[qIdx][bIdx] = blank.copyWith(solved: true);
      state = state.copyWith(
        guessQuestions: SessionQuizBuilder.freezeMatrix(updated),
        currentBlankIndex: SessionQuizBuilder.nextUnsolvedBlank(updated[qIdx]) ?? bIdx,
        showCluePeek: false,
        totalCorrectGuesses: state.totalCorrectGuesses + 1,
      );
      return;
    }

    _playSound(GameSound.invalid);
    final nextWrong = {...blank.wrongTriedKeys, chosenKey};
    final autoReveal = nextWrong.length >= 2;
    if (autoReveal && _voiceAutoOn) unawaited(_voice.playClip(blank.wordKey, VoiceClipKind.word));
    updated[qIdx][bIdx] = blank.copyWith(
      wrongTriedKeys: nextWrong,
      solved: autoReveal,
      revealedAfterMiss: autoReveal,
    );
    state = state.copyWith(
      invalidShakeNonce: state.invalidShakeNonce + 1,
      guessQuestions: SessionQuizBuilder.freezeMatrix(updated),
      currentBlankIndex:
          autoReveal ? (SessionQuizBuilder.nextUnsolvedBlank(updated[qIdx]) ?? bIdx) : bIdx,
      showCluePeek: false,
    );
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
      isCompleted: true,
    );
  }
}
