import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/session/session_providers.dart';
import '../data/irfan_repository.dart';
import '../domain/irfan_models.dart';
import 'irfan_quiz_joker_mixin.dart';
import 'irfan_wallet_port.dart';

export 'irfan_wallet_port.dart';

/// Active quiz session controller managing entry fees, smart hourglass, jokers, rewards, and SM-2 updates.
final irfanQuizNotifierProvider =
    StateNotifierProvider<IrfanQuizNotifier, IrfanQuizSessionState>((ref) {
  return IrfanQuizNotifier(ref);
});

class IrfanQuizNotifier extends StateNotifier<IrfanQuizSessionState>
    with IrfanQuizJokerMixin {
  final Ref? _ref;
  final IrfanRepository? _overrideRepo;
  final IrfanWalletPort? _overrideWallet;
  final String Function()? _sessionIdResolver;
  final VoidCallback? _onDashboardChanged;
  @override
  final Random rng;

  IrfanQuizNotifier(
    Ref ref, {
    Random? rng,
  })  : _ref = ref,
        _overrideRepo = null,
        _overrideWallet = null,
        _sessionIdResolver = null,
        _onDashboardChanged = null,
        rng = rng ?? Random(),
        super(IrfanQuizSessionState.initial());

  /// Deterministic constructor for unit tests without a Riverpod container.
  IrfanQuizNotifier.forTesting({
    required IrfanRepository repository,
    required IrfanWalletPort wallet,
    String sessionId = 'test_session',
    VoidCallback? onDashboardChanged,
    Random? rng,
  })  : _ref = null,
        _overrideRepo = repository,
        _overrideWallet = wallet,
        _sessionIdResolver = (() => sessionId),
        _onDashboardChanged = onDashboardChanged,
        rng = rng ?? Random(),
        super(IrfanQuizSessionState.initial());

  @override
  Ref? get containerRef => _ref;

  @override
  String get sessionId =>
      _sessionIdResolver?.call() ?? _ref!.read(activeSessionProvider).id;

  @override
  IrfanRepository get repo =>
      _overrideRepo ?? _ref!.read(irfanRepositoryProvider);

  @override
  IrfanWalletPort get wallet =>
      _overrideWallet ?? RiverpodIrfanWalletAdapter(_ref!);

  /// Starts today's 5-question Daily Wisdom session.
  Future<bool> startDailyFive({DateTime? now}) async {
    final alreadyCompleted = await repo.isDailyCompletedToday(
      sessionId: sessionId,
      now: now,
    );
    int spentDiamonds = 0;
    if (alreadyCompleted) {
      const fee = IrfanEconomyConfig.extraDailyOrSm2DiamondCost;
      if (!await wallet.spendDiamonds(fee)) return false;
      spentDiamonds = fee;
    }

    final questions = await repo.selectDailyFive(
      sessionId: sessionId,
      now: now,
      forceFresh: alreadyCompleted,
    );
    if (questions.isEmpty) {
      if (spentDiamonds > 0) await wallet.addDiamonds(spentDiamonds);
      return false;
    }

    state = _createFreshSessionState(
      mode: IrfanSessionMode.dailyFive,
      questions: questions,
      spentDiamonds: spentDiamonds,
    );
    return true;
  }

  /// Starts a topic & tier quiz session, charging the tier's Gold or Diamond entry fee.
  Future<bool> startTopicQuiz(
    IrfanTopic topic,
    IrfanTier tier, {
    int? farzId,
    bool useDiamonds = false,
  }) async {
    int spentGold = 0;
    int spentDiamonds = 0;

    if (useDiamonds && tier == IrfanTier.irfan) {
      const fee = IrfanEconomyConfig.irfanTierDiamondEntryCost;
      if (!await wallet.spendDiamonds(fee)) return false;
      spentDiamonds = fee;
    } else {
      final fee = IrfanEconomyConfig.goldEntryCostForTier(tier);
      if (!await wallet.spendGold(fee)) return false;
      spentGold = fee;
    }

    final questions = await repo.selectTopicQuiz(
      sessionId: sessionId,
      topic: topic,
      tier: tier,
      farzId: farzId,
    );
    if (questions.isEmpty) {
      if (spentGold > 0) await wallet.addGold(spentGold);
      if (spentDiamonds > 0) await wallet.addDiamonds(spentDiamonds);
      return false;
    }

    state = _createFreshSessionState(
      mode: IrfanSessionMode.topicTier,
      activeTopic: topic,
      activeTier: tier,
      questions: questions,
      spentGold: spentGold,
      spentDiamonds: spentDiamonds,
    );
    return true;
  }

  /// Starts an SM-2 spaced repetition review session.
  Future<bool> startSm2Review({DateTime? now}) async {
    final freeUsedToday = await repo.isSm2FreeUsedToday(
      sessionId: sessionId,
      now: now,
    );
    int spentDiamonds = 0;
    if (freeUsedToday) {
      const fee = IrfanEconomyConfig.extraDailyOrSm2DiamondCost;
      if (!await wallet.spendDiamonds(fee)) return false;
      spentDiamonds = fee;
    }

    final questions = await repo.selectSm2Review(
      sessionId: sessionId,
      now: now,
    );
    if (questions.isEmpty) {
      if (spentDiamonds > 0) await wallet.addDiamonds(spentDiamonds);
      return false;
    }

    state = _createFreshSessionState(
      mode: IrfanSessionMode.sm2Review,
      questions: questions,
      spentDiamonds: spentDiamonds,
    );
    return true;
  }

  IrfanQuizSessionState _createFreshSessionState({
    required IrfanSessionMode mode,
    IrfanTopic? activeTopic,
    IrfanTier? activeTier,
    required List<IrfanQuestion> questions,
    int spentGold = 0,
    int spentDiamonds = 0,
  }) {
    return IrfanQuizSessionState(
      mode: mode,
      activeTopic: activeTopic,
      activeTier: activeTier,
      questions: questions,
      currentIndex: 0,
      isAnswered: false,
      eliminatedOptionIndices: const {},
      isHintRevealed: false,
      correctCount: 0,
      earnedGold: 0,
      earnedDiamonds: 0,
      spentGold: spentGold,
      spentDiamonds: spentDiamonds,
      remainingSeconds: IrfanEconomyConfig.initialSessionSeconds,
      isQuestionSwapped: false,
      isShieldUsedOnCurrent: false,
      isFinished: false,
    );
  }

  /// Submits a multiple-choice option index for the current question.
  Future<void> submitChoice(int index) async {
    if (state.isAnswered || state.isFinished || state.isTimeUp) return;
    final question = state.currentQuestion;
    if (question == null) return;
    final payload = question.payload;
    if (payload is! MultipleChoicePayload) return;
    if (index < 0 || index >= payload.options.length) return;
    if (state.eliminatedOptionIndices.contains(index)) return;

    final isCorrect = index == payload.correctIndex;
    await _finalizeQuestionSubmission(
      question: question,
      isCorrect: isCorrect,
      selectedChoiceIndex: index,
      selectedBoolAnswer: null,
      mistakesCount: isCorrect ? 0 : 1,
    );
  }

  /// Submits a True/False answer for the current question.
  Future<void> submitTrueFalse(bool val) async {
    if (state.isAnswered || state.isFinished || state.isTimeUp) return;
    final question = state.currentQuestion;
    if (question == null) return;
    final payload = question.payload;
    if (payload is! TrueFalsePayload) return;

    final isCorrect = val == payload.correctAnswer;
    await _finalizeQuestionSubmission(
      question: question,
      isCorrect: isCorrect,
      selectedChoiceIndex: null,
      selectedBoolAnswer: val,
      mistakesCount: isCorrect ? 0 : 1,
    );
  }

  /// Submits completion of a Matching question with the number of wrong pair attempts.
  Future<void> submitMatching({required int mistakesCount}) async {
    if (state.isAnswered || state.isFinished || state.isTimeUp) return;
    final question = state.currentQuestion;
    if (question == null || question.payload is! MatchingPayload) return;

    final safeMistakes = max(0, mistakesCount);
    await _finalizeQuestionSubmission(
      question: question,
      isCorrect: safeMistakes <= 1,
      selectedChoiceIndex: null,
      selectedBoolAnswer: null,
      mistakesCount: safeMistakes,
    );
  }

  /// Advances to the next question or finalizes the session.
  Future<void> nextQuestion() async {
    if (!state.isAnswered || state.isFinished) return;
    final nextIdx = state.currentIndex + 1;
    if (nextIdx < state.questions.length) {
      state = state.copyWith(
        currentIndex: nextIdx,
        isAnswered: false,
        isCurrentCorrect: null,
        selectedChoiceIndex: null,
        selectedBoolAnswer: null,
        eliminatedOptionIndices: const {},
        isHintRevealed: false,
        isQuestionSwapped: false,
        isShieldUsedOnCurrent: false,
      );
      return;
    }

    int bonusGold = 0;
    int bonusDiamonds = 0;
    if (state.mode == IrfanSessionMode.dailyFive) {
      final dailyOutcome = await repo.completeDailyFive(
        sessionId: sessionId,
        correctCount: state.correctCount,
      );
      if (dailyOutcome.bonusAwardedNow) {
        bonusGold = IrfanEconomyConfig.dailyCompleteGoldBonus;
        bonusDiamonds = IrfanEconomyConfig.dailyCompleteDiamondBonus;
        await wallet.addGold(bonusGold);
        await wallet.addDiamonds(bonusDiamonds);
      }
      await unlockEligibleBadges(dailyOutcome.newlyEligibleBadgeIds);
    }

    await wallet.recordDailyStreakActivity();
    state = state.copyWith(
      isFinished: true,
      earnedGold: state.earnedGold + bonusGold,
      earnedDiamonds: state.earnedDiamonds + bonusDiamonds,
    );
    notifyDashboardRefresh();
  }

  Future<void> _finalizeQuestionSubmission({
    required IrfanQuestion question,
    required bool isCorrect,
    required int? selectedChoiceIndex,
    required bool? selectedBoolAnswer,
    required int mistakesCount,
  }) async {
    final rewardGold = isCorrect ? IrfanEconomyConfig.correctGoldReward : 0;
    if (rewardGold > 0) await wallet.addGold(rewardGold);

    state = state.copyWith(
      isAnswered: true,
      isCurrentCorrect: isCorrect,
      selectedChoiceIndex: selectedChoiceIndex,
      selectedBoolAnswer: selectedBoolAnswer,
      correctCount: state.correctCount + (isCorrect ? 1 : 0),
      earnedGold: state.earnedGold + rewardGold,
    );

    final outcome = await repo.recordQuestionAttempt(
      sessionId: sessionId,
      question: question,
      mode: state.mode,
      isCorrect: isCorrect,
      usedHint: state.isHintRevealed,
      mistakesCount: mistakesCount,
    );
    await unlockEligibleBadges(outcome.newlyEligibleBadgeIds);
    notifyDashboardRefresh();
  }

  @override
  Future<void> unlockEligibleBadges(Set<String> badgeIds) async {
    for (final badgeId in badgeIds) {
      await wallet.unlockBadgeById(badgeId, 'Irfan');
    }
  }

  @override
  void notifyDashboardRefresh() {
    if (_onDashboardChanged != null) {
      _onDashboardChanged();
      return;
    }
    _ref?.read(irfanRefreshTriggerProvider.notifier).state++;
  }
}
