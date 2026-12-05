import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/utils/turkish_text.dart';
import '../../leaderboard/domain/irfan_score_policy.dart';
import '../../lobby/world_25d/town_loot_controller.dart';
import '../../progress/state/progress_controller.dart';
import 'session_quiz_builder.dart';
import 'session_state.dart';

@immutable
class SessionCompletionOutcome {
  const SessionCompletionOutcome({
    required this.earnedCoins,
    required this.earnedStars,
    required this.earnedIrfanPoints,
  });

  final int earnedCoins;
  final int earnedStars;
  final int earnedIrfanPoints;
}

/// Strangler Fig ayrıştırması: Oturum sonu ödül, İrfan Puanı, bulut ve değerlendirme
/// akışını SessionController dışına taşır.
abstract final class SessionCompletionCoordinator {
  static Future<SessionCompletionOutcome> completeSession({
    required Ref ref,
    required MultiQuoteSessionState state,
    required String? sessionKey,
    required int elapsedMs,
  }) async {
    final (stars, earnedCoins) = SessionQuizBuilder.calculateRewards(
      targetWordCount: state.session.targetWordCount,
      foundCount: state.foundWords.length,
      totalBlanks: state.totalBlanks,
      correctGuesses: state.totalCorrectGuesses,
      bonusWordsCount: state.bonusWords.length,
      bestCombo: state.sessionBestCombo,
    );

    final irfanPoints = IrfanScorePolicy.forMedreseSession(
      foundWords: state.foundWords.length,
      correctGuesses: state.totalCorrectGuesses,
      stars: stars,
      bonusWords: state.bonusWords.length,
      bestCombo: state.sessionBestCombo,
    );

    final updated = SessionQuizBuilder.applyCompletionToProgress(
      progress: ref.read(progressControllerProvider).progress,
      session: state.session,
      foundWords: state.foundWords,
      bonusWordsCount: state.bonusWords.length,
      stars: stars,
      earnedCoins: earnedCoins,
      bestCombo: state.sessionBestCombo,
      sessionKey: sessionKey,
    );

    await ref.read(progressControllerProvider.notifier).applyExternalProgress(updated);

    final todayKey = TurkishText.dateKey(DateTime.now());
    final ledgerResult = await ref
        .read(dailySessionLedgerProvider)
        .addBonusPoints(dateKey: todayKey, points: irfanPoints);

    unawaited(
      ref.read(townLootControllerProvider.notifier).spawnSessionHarvest(
            packId: state.session.pack.id,
            earnedCoins: earnedCoins,
            earnedIrfanPoints: irfanPoints,
            packs: ref.read(levelRepositoryProvider).packs,
          ),
    );

    unawaited(
      ref.read(cloudSyncServiceProvider).submitAndFetchDailyLeaderboard(
            dateKey: todayKey,
            score: ledgerResult.todayPoints,
            elapsedMs: elapsedMs.clamp(0, 3600000),
          ),
    );

    ref.read(telemetryServiceProvider).track('session_complete', {
      'packId': state.session.pack.id,
      'stars': stars,
      'coins': earnedCoins,
      'irfanPoints': irfanPoints,
    });

    unawaited(
      ref.read(reviewPromptServiceProvider).maybeRequestReview(
            sessionsCompleted: updated.sessionsCompleted,
            streakDays: updated.streakDays,
            earnedStars: stars,
          ),
    );

    return SessionCompletionOutcome(
      earnedCoins: earnedCoins,
      earnedStars: stars,
      earnedIrfanPoints: irfanPoints,
    );
  }
}
