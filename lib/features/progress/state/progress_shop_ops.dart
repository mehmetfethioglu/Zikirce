import 'package:flutter/foundation.dart';

import '../../../data/models/player_progress.dart';
import '../../../data/models/shop_item.dart';
import '../../puzzle/state/daily_quest_model.dart';

@immutable
class ProgressState {
  const ProgressState({
    required this.progress,
    required this.isLoading,
    required this.isInitialized,
    this.errorMessage,
  });

  factory ProgressState.initial(PlayerProgress progress) {
    return ProgressState(
      progress: progress,
      isLoading: true,
      isInitialized: false,
      errorMessage: null,
    );
  }

  final PlayerProgress progress;
  final bool isLoading;
  final bool isInitialized;
  final String? errorMessage;

  ProgressState copyWith({
    PlayerProgress? progress,
    bool? isLoading,
    bool? isInitialized,
    String? errorMessage,
    bool clearErrorMessage = false,
  }) {
    return ProgressState(
      progress: progress ?? this.progress,
      isLoading: isLoading ?? this.isLoading,
      isInitialized: isInitialized ?? this.isInitialized,
      errorMessage:
          clearErrorMessage ? null : (errorMessage ?? this.errorMessage),
    );
  }
}

/// Pure shop, quest, and recall mutations extracted from [ProgressController].
abstract final class ProgressShopOps {
  static PlayerProgress applyEquipItem(
    PlayerProgress progress,
    ShopCategory category,
    String itemId,
  ) {
    return switch (category) {
      ShopCategory.shareTheme => progress.copyWith(selectedShareThemeId: itemId),
      ShopCategory.boardTheme => progress.copyWith(selectedBoardThemeId: itemId),
      ShopCategory.sealBadge => progress.copyWith(selectedSealId: itemId),
      ShopCategory.companionAccessory =>
        progress.copyWith(selectedCompanionAccessoryId: itemId),
      ShopCategory.quotePack || ShopCategory.streakFreeze => progress,
    };
  }

  static PlayerProgress normalizeDailyQuests(
    PlayerProgress progress,
    String todayKey,
  ) {
    if (progress.dailyQuestDate == todayKey) return progress;
    return progress.copyWith(
      dailyQuestDate: todayKey,
      dailyQuotesCompleted: 0,
      dailySemanticSolves: 0,
      dailyEnrichmentCount: 0,
      claimedDailyQuestIds: const <String>{},
    );
  }

  static PlayerProgress claimCompletedQuests(
    PlayerProgress progress,
    String todayKey,
  ) {
    final quests = DailyQuestItem.fromProgress(progress, todayKey);
    final claimed = Set<String>.from(progress.claimedDailyQuestIds);
    var bonusCoins = 0;
    for (final quest in quests) {
      if (quest.isCompleted && claimed.add(quest.id)) {
        bonusCoins += quest.rewardCoins;
      }
    }
    if (bonusCoins == 0) return progress;
    return progress.copyWith(
      coins: progress.coins + bonusCoins,
      claimedDailyQuestIds: claimed,
    );
  }

  static PlayerProgress applyRecallAnswer({
    required PlayerProgress progress,
    required String normWordKey,
    required String todayKey,
    required bool correct,
    required bool isLevelBonus,
    required int recallBonusCoins,
  }) {
    var updated = normalizeDailyQuests(progress, todayKey);
    if (!correct) return updated;

    final nextMastery = (updated.masteryOf(normWordKey) + 1).clamp(1, 3);
    final masteryMap = Map<String, int>.from(updated.wordMastery)
      ..[normWordKey] = nextMastery;
    updated = updated.copyWith(
      discoveredWords: {...updated.discoveredWords, normWordKey},
      wordMastery: Map<String, int>.unmodifiable(masteryMap),
      coins: updated.coins + (isLevelBonus ? recallBonusCoins : 0),
      dailyEnrichmentCount: updated.dailyEnrichmentCount + 1,
    );
    return claimCompletedQuests(updated, todayKey);
  }
}
