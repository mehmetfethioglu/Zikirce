import 'dart:math';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/database/app_database.dart';
import '../../../core/database/zikir_seed_data.dart';
import '../../../core/providers/database_provider.dart';
import '../../zikir/providers/zikir_providers.dart';
import '../data/irfan_repository.dart';
import '../domain/irfan_models.dart';
import 'irfan_wallet_port.dart';

/// Hourglass timer, joker purchases, mistake shield, and linked dhikr actions.
mixin IrfanQuizJokerMixin on StateNotifier<IrfanQuizSessionState> {
  Ref? get containerRef;
  String get sessionId;
  IrfanRepository get repo;
  IrfanWalletPort get wallet;
  Random get rng;

  Future<void> unlockEligibleBadges(Set<String> badgeIds);
  void notifyDashboardRefresh();

  /// Advances the Smart Hourglass by 1 second ONLY while actively thinking.
  void tickSecond() {
    if (state.isFinished ||
        state.isAnswered ||
        state.questions.isEmpty ||
        state.remainingSeconds <= 0) {
      return;
    }
    state = state.copyWith(remainingSeconds: state.remainingSeconds - 1);
  }

  /// Purchases +30 seconds on the Smart Hourglass using Gold or Diamonds.
  Future<bool> extendSessionTime({bool useDiamonds = false}) async {
    if (state.isFinished || state.questions.isEmpty) return false;
    final goldCost = useDiamonds ? 0 : IrfanEconomyConfig.timeExtensionGoldCost;
    final diamondCost =
        useDiamonds ? IrfanEconomyConfig.timeExtensionDiamondCost : 0;

    final paid = useDiamonds
        ? await wallet.spendDiamonds(diamondCost)
        : await wallet.spendGold(goldCost);
    if (!paid) return false;

    state = state.copyWith(
      remainingSeconds:
          state.remainingSeconds + IrfanEconomyConfig.timeExtensionSeconds,
      spentGold: state.spentGold + goldCost,
      spentDiamonds: state.spentDiamonds + diamondCost,
    );
    return true;
  }

  /// Concludes the current session gracefully.
  Future<void> finishSessionEarly() async {
    if (state.isFinished) return;
    if (state.correctCount > 0 || state.currentIndex > 0) {
      await wallet.recordDailyStreakActivity();
    }
    state = state.copyWith(isFinished: true);
    notifyDashboardRefresh();
  }

  /// Eliminates two wrong options on a multiple-choice question.
  Future<bool> useFiftyFiftyJoker({bool useDiamonds = false}) async {
    if (state.isAnswered || state.isFinished || state.isTimeUp) return false;
    if (state.eliminatedOptionIndices.isNotEmpty) return false;
    final payload = state.currentQuestion?.payload;
    if (payload is! MultipleChoicePayload || payload.options.length < 3) {
      return false;
    }

    final goldCost = useDiamonds ? 0 : IrfanEconomyConfig.fiftyFiftyGoldCost;
    final diamondCost =
        useDiamonds ? IrfanEconomyConfig.fiftyFiftyDiamondCost : 0;
    final paid = useDiamonds
        ? await wallet.spendDiamonds(diamondCost)
        : await wallet.spendGold(goldCost);
    if (!paid) return false;

    final wrongIndices = <int>[
      for (int i = 0; i < payload.options.length; i++)
        if (i != payload.correctIndex) i,
    ]..shuffle(rng);

    state = state.copyWith(
      eliminatedOptionIndices: wrongIndices.take(min(2, wrongIndices.length)).toSet(),
      spentGold: state.spentGold + goldCost,
      spentDiamonds: state.spentDiamonds + diamondCost,
    );
    return true;
  }

  /// Reveals the pedagogical hint for the current question.
  Future<bool> useHintJoker({bool useDiamonds = false}) async {
    if (state.isAnswered ||
        state.isFinished ||
        state.isTimeUp ||
        state.isHintRevealed ||
        state.currentQuestion == null) {
      return false;
    }

    final goldCost = useDiamonds ? 0 : IrfanEconomyConfig.hintGoldCost;
    final diamondCost = useDiamonds ? IrfanEconomyConfig.hintDiamondCost : 0;
    final paid = useDiamonds
        ? await wallet.spendDiamonds(diamondCost)
        : await wallet.spendGold(goldCost);
    if (!paid) return false;

    state = state.copyWith(
      isHintRevealed: true,
      spentGold: state.spentGold + goldCost,
      spentDiamonds: state.spentDiamonds + diamondCost,
    );
    return true;
  }

  /// Replaces the current unanswered question with a fresh one.
  Future<bool> useSwapQuestionJoker() async {
    if (state.isAnswered ||
        state.isFinished ||
        state.isTimeUp ||
        state.isQuestionSwapped) {
      return false;
    }
    final current = state.currentQuestion;
    if (current == null) return false;

    final excludedIds = {for (final q in state.questions) q.id};
    final replacement = repo.pickReplacementQuestion(
      current: current,
      excludedIds: excludedIds,
      rng: rng,
    );
    if (replacement == null) return false;

    const diamondCost = IrfanEconomyConfig.swapOrShieldDiamondCost;
    if (!await wallet.spendDiamonds(diamondCost)) return false;

    final updated = List<IrfanQuestion>.from(state.questions);
    updated[state.currentIndex] = replacement;
    state = state.copyWith(
      questions: updated,
      eliminatedOptionIndices: const {},
      isHintRevealed: false,
      isQuestionSwapped: true,
      spentDiamonds: state.spentDiamonds + diamondCost,
    );
    return true;
  }

  /// Uses the İrfan Shield to redeem a wrong answer on the current question.
  Future<bool> useMistakeShield({DateTime? now}) async {
    if (!state.isAnswered ||
        state.isCurrentCorrect != false ||
        state.isFinished ||
        state.isShieldUsedOnCurrent) {
      return false;
    }
    final question = state.currentQuestion;
    if (question == null) return false;

    const diamondCost = IrfanEconomyConfig.swapOrShieldDiamondCost;
    if (!await wallet.spendDiamonds(diamondCost)) return false;

    state = state.copyWith(
      isCurrentCorrect: true,
      correctCount: state.correctCount + 1,
      isShieldUsedOnCurrent: true,
      spentDiamonds: state.spentDiamonds + diamondCost,
    );

    final outcome = await repo.applyMistakeShield(
      sessionId: sessionId,
      question: question,
      mode: state.mode,
      now: now,
    );
    await unlockEligibleBadges(outcome.newlyEligibleBadgeIds);
    notifyDashboardRefresh();
    return true;
  }

  /// Activates a dhikr/esma/dua in the Zikir counter by matching [linkedZikirKey].
  Future<bool> activateLinkedZikir(String linkedZikirKey) async {
    final trimmed = linkedZikirKey.trim();
    final ref = containerRef;
    if (trimmed.isEmpty || ref == null) return false;

    try {
      final db = ref.read(databaseProvider);
      final allZikirs = await db.select(db.zikirs).get();
      final normTarget = _normalizeLookup(trimmed);

      final match = _findBestByNormalizedName(allZikirs, (z) => z.name, normTarget);
      if (match != null) {
        await ref.read(selectedZikirIdProvider.notifier).select(match.id);
        return true;
      }

      final seedMatch = _findBestByNormalizedName(
        ZikirSeedData.defaultZikirs,
        (s) => s.name,
        normTarget,
      );
      if (seedMatch != null) {
        final insertedId = await db.into(db.zikirs).insert(
          ZikirsCompanion.insert(
            name: seedMatch.name,
            arabic: Value(seedMatch.arabic),
            target: Value(seedMatch.target),
            category: Value(seedMatch.category),
            isFavorite: Value(seedMatch.isFavorite),
          ),
        );
        await ref.read(selectedZikirIdProvider.notifier).select(insertedId);
        return true;
      }
    } catch (e) {
      debugPrint('[IrfanQuizNotifier] activateLinkedZikir error: $e');
    }
    return false;
  }

  T? _findBestByNormalizedName<T>(
    List<T> items,
    String Function(T) nameOf,
    String normTarget,
  ) {
    for (final item in items) {
      if (_normalizeLookup(nameOf(item)) == normTarget) return item;
    }
    for (final item in items) {
      final norm = _normalizeLookup(nameOf(item));
      if (norm.contains(normTarget) || normTarget.contains(norm)) return item;
    }
    return null;
  }

  static String _normalizeLookup(String raw) {
    return raw
        .replaceAll('İ', 'i')
        .replaceAll('I', 'i')
        .toLowerCase()
        .replaceAll('\u0307', '')
        .replaceAll('â', 'a')
        .replaceAll('î', 'i')
        .replaceAll('û', 'u')
        .replaceAll('ı', 'i')
        .replaceAll('\'', '')
        .replaceAll('’', '')
        .replaceAll('‘', '')
        .trim();
  }
}
