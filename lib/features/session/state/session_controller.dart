import 'dart:async';
import 'dart:math';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/services/sound_service.dart';
import '../../../data/models/multi_quote_session.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../progress/state/progress_controller.dart';
import 'hunt_feedback_models.dart';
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
    final progress = ref.read(progressControllerProvider).progress;
    final pack = levelRepo.packById(args.packId) ?? levelRepo.packs.first;
    final session = generator.generate(
      pack: pack,
      bookQuotes: levelRepo.levelsInPack(pack.id),
      completedQuoteIds: progress.completedLevelIds,
      quoteCount: args.quoteCount,
      anchorQuoteId: args.anchorQuoteId,
      seed: args.seed,
    );

    return SessionController(
      parentRef: ref,
      session: session,
      dictionary: dictRepo,
      soundService: sound,
      enableTicker: true,
      sessionKey: args.sessionKey,
    );
  },
);

class SessionController extends StateNotifier<MultiQuoteSessionState> {
  SessionController({
    required Ref parentRef,
    required MultiQuoteSession session,
    required DictionaryRepository dictionary,
    SoundService soundService = const NoopSoundService(),
    this.enableTicker = true,
    int? quizSeed,
    this.sessionKey,
  })  : _ref = parentRef,
        _dict = dictionary,
        _sound = soundService,
        _rng = Random(quizSeed ?? session.boardLevel.id),
        super(_initialState(session)) {
    _startTimer();
    _syncBgm();
  }

  static MultiQuoteSessionState _initialState(MultiQuoteSession session) {
    return MultiQuoteSessionState(
      session: session,
      phase: SessionPhase.wordHunt,
      remainingSeconds: session.durationSeconds,
      totalSeconds: session.durationSeconds,
      isTimerPaused: false,
      activePath: const [],
      foundWords: const {},
      bonusWords: const {},
      hintedCells: const {},
      spotlightWordKey: session.boardLevel.words.isNotEmpty
          ? session.boardLevel.words.first.word
          : null,
      comboCount: 0,
      comboSecondsLeft: 0,
      sessionBestCombo: 0,
      floatingPop: null,
      meaningEcho: null,
      feedback: PuzzleFeedback.empty,
      invalidShakeNonce: 0,
      guessQuestions: const [],
      currentQuoteIndex: 0,
      currentBlankIndex: 0,
      showCluePeek: false,
      totalCorrectGuesses: 0,
      totalBlanks: session.quotes
          .fold<int>(0, (sum, slot) => sum + slot.targetWordKeys.length),
      earnedCoins: 0,
      earnedStars: 0,
      isCompleted: false,
    );
  }

  static const int hintCost = 15;
  static const int timeBoostCost = 25;
  static const int timeBoostSeconds = 20;
  static const int extensionSeconds = 25;

  final Ref _ref;
  final DictionaryRepository _dict;
  final SoundService _sound;
  final Random _rng;
  final String? sessionKey;
  final bool enableTicker;

  Timer? _ticker;
  int _nonce = 0;

  @override
  void dispose() {
    _stopTimer();
    unawaited(_sound.setBgmMood(BgmMood.none));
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
    final mood = sec <= 10
        ? BgmMood.urgent
        : (sec <= 20 ? BgmMood.tension : BgmMood.calm);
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
    if (!mounted || state.phase != SessionPhase.wordHunt || state.isTimerPaused) {
      return;
    }
    final nextSec = max(0, state.remainingSeconds - 1);
    final nextComboLeft = max(0, state.comboSecondsLeft - 1);
    if (nextSec <= 7 && nextSec > 0) _playSound(GameSound.tick);
    state = state.copyWith(
      remainingSeconds: nextSec,
      comboSecondsLeft: nextComboLeft,
      comboCount: nextComboLeft == 0 ? 0 : state.comboCount,
    );
    _syncBgm();
    if (nextSec == 0) {
      _handleTimerExpired();
    }
  }

  void _handleTimerExpired() {
    _stopTimer();
    unawaited(_sound.setBgmMood(BgmMood.none));
    if (state.foundWords.length >= state.session.targetWordCount) {
      enterQuoteGuessPhase();
      return;
    }
    _playSound(GameSound.invalid);
    state = state.copyWith(
      phase: SessionPhase.timeOutChoice,
      activePath: const [],
    );
  }

  Future<bool> buyTimeExtension() async {
    if (state.phase != SessionPhase.timeOutChoice) return false;
    final progress = _ref.read(progressControllerProvider).progress;
    final cost = state.nextExtensionCost;
    if (progress.coins < cost) return false;

    await _ref.read(progressControllerProvider.notifier).applyExternalProgress(
          progress.copyWith(coins: progress.coins - cost),
        );
    _playSound(GameSound.bonus);
    _nonce += 1;
    state = state.copyWith(
      phase: SessionPhase.wordHunt,
      remainingSeconds: extensionSeconds,
      timeExtensionsUsed: state.timeExtensionsUsed + 1,
      floatingPop: FloatingScorePop(
        label: '+$extensionSeconds sn',
        isBonus: true,
        nonce: _nonce,
      ),
    );
    _startTimer();
    _syncBgm();
    return true;
  }

  void togglePause() {
    if (state.phase != SessionPhase.wordHunt) return;
    state = state.copyWith(isTimerPaused: !state.isTimerPaused);
    _syncBgm();
  }

  void updateActivePath(List<(int, int)> path) {
    if (state.phase != SessionPhase.wordHunt) return;
    if (path.length > state.activePath.length &&
        _ref.read(progressControllerProvider).progress.soundEnabled) {
      unawaited(_sound.playTileNote(path.length - 1));
    }
    state = state.copyWith(activePath: List<(int, int)>.unmodifiable(path));
  }

  void selectSpotlightWord(String wordKey) =>
      state = state.copyWith(spotlightWordKey: wordKey);

  void cycleSpotlightWord(int delta) {
    final words = state.session.boardLevel.words;
    if (words.isEmpty) return;
    final rem = words.where((w) => !state.foundWords.contains(w.word)).toList();
    final pool = rem.isNotEmpty ? rem : words;
    final curIdx = pool.indexWhere((w) => w.word == state.spotlightWordKey);
    final nextIdx = curIdx < 0 ? 0 : (curIdx + delta) % pool.length;
    state = state.copyWith(spotlightWordKey: pool[nextIdx].word);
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
      case HuntCommitOutcome.finishedAllTargets:
        _playSound(GameSound.victory);
        enterQuoteGuessPhase();
      case HuntCommitOutcome.bonusWord:
        _playSound(GameSound.bonus);
        _syncBgm();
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
    if (progress.coins < hintCost) {
      _emitInvalid('Yetersiz Akçe ($hintCost gerekir)');
      return false;
    }
    final nextHinted = SessionHuntEngine.hintCellsForTarget(state);
    if (nextHinted == null) return false;

    await _ref.read(progressControllerProvider.notifier).applyExternalProgress(
          progress.copyWith(coins: progress.coins - hintCost),
        );
    _playSound(GameSound.bonus);
    _nonce += 1;
    state = state.copyWith(
      hintedCells: nextHinted,
      feedback: PuzzleFeedback(
        kind: WordFeedbackKind.hintUsed,
        message: 'İlk harfler işaretlendi',
        nonce: _nonce,
      ),
    );
    return true;
  }

  Future<bool> useTimeBoostJoker() async {
    if (state.phase != SessionPhase.wordHunt) return false;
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

  void toggleCluePeek() =>
      state = state.copyWith(showCluePeek: !state.showCluePeek);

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
      updated[qIdx][bIdx] = blank.copyWith(solved: true);
      state = state.copyWith(
        guessQuestions: _freezeMatrix(updated),
        currentBlankIndex: _nextUnsolvedBlank(updated[qIdx]) ?? bIdx,
        showCluePeek: false,
        totalCorrectGuesses: state.totalCorrectGuesses + 1,
      );
      return;
    }

    _playSound(GameSound.invalid);
    final nextWrong = {...blank.wrongTriedKeys, chosenKey};
    final autoReveal = nextWrong.length >= 2;
    updated[qIdx][bIdx] = blank.copyWith(
      wrongTriedKeys: nextWrong,
      solved: autoReveal,
      revealedAfterMiss: autoReveal,
    );
    state = state.copyWith(
      invalidShakeNonce: state.invalidShakeNonce + 1,
      guessQuestions: _freezeMatrix(updated),
      currentBlankIndex:
          autoReveal ? (_nextUnsolvedBlank(updated[qIdx]) ?? bIdx) : bIdx,
      showCluePeek: false,
    );
  }

  List<List<QuoteBlankQuestion>> _freezeMatrix(
    List<List<QuoteBlankQuestion>> rows,
  ) {
    return List<List<QuoteBlankQuestion>>.unmodifiable(
      rows.map((l) => List<QuoteBlankQuestion>.unmodifiable(l)),
    );
  }

  int? _nextUnsolvedBlank(List<QuoteBlankQuestion> blanks) {
    for (var i = 0; i < blanks.length; i++) {
      if (!blanks[i].solved) return i;
    }
    return null;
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
    final (stars, earnedCoins) = SessionQuizBuilder.calculateRewards(
      targetWordCount: state.session.targetWordCount,
      foundCount: state.foundWords.length,
      totalBlanks: state.totalBlanks,
      correctGuesses: state.totalCorrectGuesses,
      bonusWordsCount: state.bonusWords.length,
      bestCombo: state.sessionBestCombo,
    );
    final updated = SessionQuizBuilder.applyCompletionToProgress(
      progress: _ref.read(progressControllerProvider).progress,
      session: state.session,
      foundWords: state.foundWords,
      bonusWordsCount: state.bonusWords.length,
      stars: stars,
      earnedCoins: earnedCoins,
      bestCombo: state.sessionBestCombo,
      sessionKey: sessionKey,
    );
    _playSound(GameSound.victory);
    await _ref.read(progressControllerProvider.notifier).applyExternalProgress(updated);
    state = state.copyWith(
      phase: SessionPhase.summary,
      earnedCoins: earnedCoins,
      earnedStars: stars,
      isCompleted: true,
    );
  }
}
