import 'player_progress.dart';
import 'shop_item.dart';

/// Serialization codec for [PlayerProgress] JSON persistence and cloud sync.
abstract final class PlayerProgressCodec {
  static Set<String> _parseStringSet(Object? raw) {
    return ((raw as List<dynamic>?) ?? const [])
        .map((e) => e as String)
        .toSet();
  }

  static Set<int> _parseIntSet(Object? raw) {
    return ((raw as List<dynamic>?) ?? const [])
        .map((e) => e as int)
        .toSet();
  }

  static Map<String, int> _parseClampedIntMap(
    Object? raw, {
    required int minVal,
    required int maxVal,
  }) {
    final map = (raw as Map<String, dynamic>?) ?? const {};
    return {
      for (final entry in map.entries)
        entry.key: (entry.value as int? ?? minVal).clamp(minVal, maxVal),
    };
  }

  static PlayerProgress fromJson(Map<String, dynamic> json) {
    final discovered = _parseStringSet(json['discoveredWords']);
    final rawMastery = (json['wordMastery'] as Map<String, dynamic>?) ?? const {};
    final parsedMastery = <String, int>{
      for (final w in discovered) w: 1,
      for (final entry in rawMastery.entries)
        entry.key: (entry.value as int? ?? 1).clamp(1, 3),
    };
    final owned = <String>{
      ...ShopCatalog.defaultOwnedIds,
      ..._parseStringSet(json['ownedShopItemIds']),
    };
    final unlockedPacks = <String>{
      ...ShopCatalog.defaultUnlockedPackIds,
      ..._parseStringSet(json['unlockedPackIds']),
    };
    final rawSelectedPack =
        (json['selectedPackId'] as String?) ?? ShopCatalog.defaultPackId;
    final selectedPack = rawSelectedPack.startsWith('pack_')
        ? ShopCatalog.defaultPackId
        : rawSelectedPack;
    final parsedScores = _parseClampedIntMap(
      json['dailyChallengeScores'],
      minVal: 0,
      maxVal: 27,
    );
    final parsedSessionStars = _parseClampedIntMap(
      json['sessionStars'],
      minVal: 0,
      maxVal: 3,
    );

    return PlayerProgress(
      currentLevelId: (json['currentLevelId'] as int?) ?? 1,
      coins: (json['coins'] as int?) ?? 150,
      completedLevelIds: _parseIntSet(json['completedLevelIds']),
      completedDailyDates: _parseStringSet(json['completedDailyDates']),
      streakDays: (json['streakDays'] as int?) ?? 0,
      lastDailyDate: json['lastDailyDate'] as String?,
      discoveredWords: discovered,
      savedWords: _parseStringSet(json['savedWords']),
      wordMastery: Map<String, int>.unmodifiable(parsedMastery),
      totalBonusWords: (json['totalBonusWords'] as int?) ?? 0,
      dailyQuestDate: json['dailyQuestDate'] as String?,
      dailyQuotesCompleted: (json['dailyQuotesCompleted'] as int?) ?? 0,
      dailySemanticSolves: (json['dailySemanticSolves'] as int?) ?? 0,
      dailyEnrichmentCount: (json['dailyEnrichmentCount'] as int?) ?? 0,
      claimedDailyQuestIds: _parseStringSet(json['claimedDailyQuestIds']),
      activeLevelId: json['activeLevelId'] as int?,
      activeFoundWords: _parseStringSet(json['activeFoundWords']),
      activeBonusWords: _parseStringSet(json['activeBonusWords']),
      activeRevealedCells: _parseStringSet(json['activeRevealedCells']),
      ownedShopItemIds: Set<String>.unmodifiable(owned),
      selectedShareThemeId: (json['selectedShareThemeId'] as String?) ??
          ShopCatalog.defaultShareThemeId,
      selectedBoardThemeId: (json['selectedBoardThemeId'] as String?) ??
          ShopCatalog.defaultBoardThemeId,
      selectedSealId:
          (json['selectedSealId'] as String?) ?? ShopCatalog.defaultSealId,
      totalStarsEarned: (json['totalStarsEarned'] as int?) ?? 0,
      sessionsCompleted: (json['sessionsCompleted'] as int?) ?? 0,
      bestCombo: (json['bestCombo'] as int?) ?? 0,
      unlockedPackIds: Set<String>.unmodifiable(unlockedPacks),
      selectedPackId: selectedPack,
      streakFreezeCount: (json['streakFreezeCount'] as int?) ?? 0,
      soundEnabled: (json['soundEnabled'] as bool?) ?? true,
      voiceNarrationEnabled: (json['voiceNarrationEnabled'] as bool?) ?? true,
      musicEnabled: (json['musicEnabled'] as bool?) ?? true,
      hapticsEnabled: (json['hapticsEnabled'] as bool?) ?? true,
      hasSeenOnboarding: (json['hasSeenOnboarding'] as bool?) ?? false,
      rewardedCompletedPackIds:
          _parseStringSet(json['rewardedCompletedPackIds']),
      lastQuickReviewBonusDate: json['lastQuickReviewBonusDate'] as String?,
      selectedSessionQuoteCount:
          ((json['selectedSessionQuoteCount'] as int?) ?? 4).clamp(3, 6),
      dailyChallengeScores: Map<String, int>.unmodifiable(parsedScores),
      avatarPath: json['avatarPath'] as String?,
      avatarPresetId: json['avatarPresetId'] as String?,
      largeTextEnabled: (json['largeTextEnabled'] as bool?) ?? false,
      autoMeaningEcho: (json['autoMeaningEcho'] as bool?) ?? true,
      completedDailyQuoteDates:
          _parseStringSet(json['completedDailyQuoteDates']),
      dailyChestStreak: ((json['dailyChestStreak'] as int?) ?? 0).clamp(0, 7),
      lastChestClaimDate: json['lastChestClaimDate'] as String?,
      bonusJarCount: ((json['bonusJarCount'] as int?) ?? 0).clamp(0, 4),
      selectedCompanionAccessoryId:
          (json['selectedCompanionAccessoryId'] as String?) ??
              ShopCatalog.defaultCompanionAccessoryId,
      dailyReminderEnabled: (json['dailyReminderEnabled'] as bool?) ?? true,
      dailyReminderHour:
          ((json['dailyReminderHour'] as int?) ?? 20).clamp(0, 23),
      rankAlertsEnabled: (json['rankAlertsEnabled'] as bool?) ?? true,
      sessionStars: Map<String, int>.unmodifiable(parsedSessionStars),
      lastClaimedLeagueWeekKey: json['lastClaimedLeagueWeekKey'] as String?,
      lastSeenReleaseVersion:
          (json['lastSeenReleaseVersion'] as String?) ?? '',
    );
  }

  static Map<String, dynamic> toJson(PlayerProgress p) {
    return {
      'currentLevelId': p.currentLevelId,
      'coins': p.coins,
      'completedLevelIds': p.completedLevelIds.toList()..sort(),
      'completedDailyDates': p.completedDailyDates.toList()..sort(),
      'streakDays': p.streakDays,
      'lastDailyDate': p.lastDailyDate,
      'discoveredWords': p.discoveredWords.toList()..sort(),
      'savedWords': p.savedWords.toList()..sort(),
      'wordMastery': p.wordMastery,
      'totalBonusWords': p.totalBonusWords,
      'dailyQuestDate': p.dailyQuestDate,
      'dailyQuotesCompleted': p.dailyQuotesCompleted,
      'dailySemanticSolves': p.dailySemanticSolves,
      'dailyEnrichmentCount': p.dailyEnrichmentCount,
      'claimedDailyQuestIds': p.claimedDailyQuestIds.toList()..sort(),
      'activeLevelId': p.activeLevelId,
      'activeFoundWords': p.activeFoundWords.toList()..sort(),
      'activeBonusWords': p.activeBonusWords.toList()..sort(),
      'activeRevealedCells': p.activeRevealedCells.toList()..sort(),
      'ownedShopItemIds': p.ownedShopItemIds.toList()..sort(),
      'selectedShareThemeId': p.selectedShareThemeId,
      'selectedBoardThemeId': p.selectedBoardThemeId,
      'selectedSealId': p.selectedSealId,
      'totalStarsEarned': p.totalStarsEarned,
      'sessionsCompleted': p.sessionsCompleted,
      'bestCombo': p.bestCombo,
      'unlockedPackIds': p.unlockedPackIds.toList()..sort(),
      'selectedPackId': p.selectedPackId,
      'streakFreezeCount': p.streakFreezeCount,
      'soundEnabled': p.soundEnabled,
      'voiceNarrationEnabled': p.voiceNarrationEnabled,
      'musicEnabled': p.musicEnabled,
      'hapticsEnabled': p.hapticsEnabled,
      'hasSeenOnboarding': p.hasSeenOnboarding,
      'rewardedCompletedPackIds':
          p.rewardedCompletedPackIds.toList()..sort(),
      'lastQuickReviewBonusDate': p.lastQuickReviewBonusDate,
      'selectedSessionQuoteCount': p.selectedSessionQuoteCount,
      'dailyChallengeScores': p.dailyChallengeScores,
      'avatarPath': p.avatarPath,
      'avatarPresetId': p.avatarPresetId,
      'largeTextEnabled': p.largeTextEnabled,
      'autoMeaningEcho': p.autoMeaningEcho,
      'completedDailyQuoteDates':
          p.completedDailyQuoteDates.toList()..sort(),
      'dailyChestStreak': p.dailyChestStreak,
      'lastChestClaimDate': p.lastChestClaimDate,
      'bonusJarCount': p.bonusJarCount,
      'selectedCompanionAccessoryId': p.selectedCompanionAccessoryId,
      'dailyReminderEnabled': p.dailyReminderEnabled,
      'dailyReminderHour': p.dailyReminderHour,
      'rankAlertsEnabled': p.rankAlertsEnabled,
      'sessionStars': p.sessionStars,
      'lastClaimedLeagueWeekKey': p.lastClaimedLeagueWeekKey,
      'lastSeenReleaseVersion': p.lastSeenReleaseVersion,
    };
  }
}
