import 'package:flutter/foundation.dart';

import 'shop_item.dart';

/// Persistent player state stored locally via `SharedPreferences`.
@immutable
class PlayerProgress {
  const PlayerProgress({
    required this.currentLevelId,
    required this.coins,
    required this.completedLevelIds,
    required this.completedDailyDates,
    required this.streakDays,
    required this.lastDailyDate,
    required this.discoveredWords,
    required this.savedWords,
    required this.wordMastery,
    required this.totalBonusWords,
    required this.dailyQuestDate,
    required this.dailyQuotesCompleted,
    required this.dailySemanticSolves,
    required this.dailyEnrichmentCount,
    required this.claimedDailyQuestIds,
    required this.activeLevelId,
    required this.activeFoundWords,
    required this.activeBonusWords,
    required this.activeRevealedCells,
    this.ownedShopItemIds = ShopCatalog.defaultOwnedIds,
    this.selectedShareThemeId = ShopCatalog.defaultShareThemeId,
    this.selectedBoardThemeId = ShopCatalog.defaultBoardThemeId,
    this.selectedSealId = ShopCatalog.defaultSealId,
    this.totalStarsEarned = 0,
    this.sessionsCompleted = 0,
    this.bestCombo = 0,
    this.unlockedPackIds = ShopCatalog.defaultUnlockedPackIds,
    this.selectedPackId = ShopCatalog.defaultPackId,
    this.streakFreezeCount = 0,
    this.soundEnabled = true,
    this.voiceNarrationEnabled = true,
    this.musicEnabled = true,
    this.hapticsEnabled = true,
    this.hasSeenOnboarding = false,
    this.rewardedCompletedPackIds = const <String>{},
    this.lastQuickReviewBonusDate,
    this.selectedSessionQuoteCount = 4,
    this.dailyChallengeScores = const <String, int>{},
    this.avatarPath,
    this.avatarPresetId,
    this.largeTextEnabled = false,
    this.autoMeaningEcho = true,
    this.completedDailyQuoteDates = const <String>{},
    this.dailyChestStreak = 0,
    this.lastChestClaimDate,
    this.bonusJarCount = 0,
    this.selectedCompanionAccessoryId =
        ShopCatalog.defaultCompanionAccessoryId,
    this.dailyReminderEnabled = true,
    this.dailyReminderHour = 20,
    this.sessionStars = const <String, int>{},
    this.lastClaimedLeagueWeekKey,
    this.lastSeenReleaseVersion = '',
  });

  factory PlayerProgress.initial() {
    return const PlayerProgress(
      currentLevelId: 1,
      coins: 150,
      completedLevelIds: <int>{},
      completedDailyDates: <String>{},
      streakDays: 0,
      lastDailyDate: null,
      discoveredWords: <String>{},
      savedWords: <String>{},
      wordMastery: <String, int>{},
      totalBonusWords: 0,
      dailyQuestDate: null,
      dailyQuotesCompleted: 0,
      dailySemanticSolves: 0,
      dailyEnrichmentCount: 0,
      claimedDailyQuestIds: <String>{},
      activeLevelId: null,
      activeFoundWords: <String>{},
      activeBonusWords: <String>{},
      activeRevealedCells: <String>{},
      ownedShopItemIds: ShopCatalog.defaultOwnedIds,
      selectedShareThemeId: ShopCatalog.defaultShareThemeId,
      selectedBoardThemeId: ShopCatalog.defaultBoardThemeId,
      selectedSealId: ShopCatalog.defaultSealId,
      totalStarsEarned: 0,
      sessionsCompleted: 0,
      bestCombo: 0,
      unlockedPackIds: ShopCatalog.defaultUnlockedPackIds,
      selectedPackId: ShopCatalog.defaultPackId,
      streakFreezeCount: 0,
      soundEnabled: true,
      voiceNarrationEnabled: true,
      musicEnabled: true,
      hapticsEnabled: true,
      hasSeenOnboarding: false,
      rewardedCompletedPackIds: <String>{},
      lastQuickReviewBonusDate: null,
      selectedSessionQuoteCount: 4,
      dailyChallengeScores: <String, int>{},
      avatarPath: null,
      avatarPresetId: null,
      largeTextEnabled: false,
      autoMeaningEcho: true,
      completedDailyQuoteDates: <String>{},
      dailyChestStreak: 0,
      lastChestClaimDate: null,
      bonusJarCount: 0,
      selectedCompanionAccessoryId: ShopCatalog.defaultCompanionAccessoryId,
      dailyReminderEnabled: true,
      dailyReminderHour: 20,
      sessionStars: <String, int>{},
      lastClaimedLeagueWeekKey: null,
      lastSeenReleaseVersion: '',
    );
  }

  factory PlayerProgress.fromJson(Map<String, dynamic> json) {
    final discovered = ((json['discoveredWords'] as List<dynamic>?) ?? const [])
        .map((e) => e as String)
        .toSet();
    final rawMastery = (json['wordMastery'] as Map<String, dynamic>?) ?? const {};
    final parsedMastery = <String, int>{
      for (final w in discovered) w: 1,
      for (final entry in rawMastery.entries)
        entry.key: (entry.value as int? ?? 1).clamp(1, 3),
    };
    final owned = <String>{
      ...ShopCatalog.defaultOwnedIds,
      ...((json['ownedShopItemIds'] as List<dynamic>?) ?? const [])
          .map((e) => e as String),
    };
    final unlockedPacks = <String>{
      ...ShopCatalog.defaultUnlockedPackIds,
      ...((json['unlockedPackIds'] as List<dynamic>?) ?? const [])
          .map((e) => e as String),
    };
    final rawSelectedPack =
        (json['selectedPackId'] as String?) ?? ShopCatalog.defaultPackId;
    final selectedPack = rawSelectedPack.startsWith('pack_')
        ? ShopCatalog.defaultPackId
        : rawSelectedPack;
    final rawScores =
        (json['dailyChallengeScores'] as Map<String, dynamic>?) ?? const {};
    final parsedScores = <String, int>{
      for (final entry in rawScores.entries)
        entry.key: (entry.value as int? ?? 0).clamp(0, 27),
    };
    final rawSessionStars =
        (json['sessionStars'] as Map<String, dynamic>?) ?? const {};
    final parsedSessionStars = <String, int>{
      for (final entry in rawSessionStars.entries)
        entry.key: (entry.value as int? ?? 0).clamp(0, 3),
    };

    return PlayerProgress(
      currentLevelId: (json['currentLevelId'] as int?) ?? 1,
      coins: (json['coins'] as int?) ?? 150,
      completedLevelIds:
          ((json['completedLevelIds'] as List<dynamic>?) ?? const [])
              .map((e) => e as int)
              .toSet(),
      completedDailyDates:
          ((json['completedDailyDates'] as List<dynamic>?) ?? const [])
              .map((e) => e as String)
              .toSet(),
      streakDays: (json['streakDays'] as int?) ?? 0,
      lastDailyDate: json['lastDailyDate'] as String?,
      discoveredWords: discovered,
      savedWords: ((json['savedWords'] as List<dynamic>?) ?? const [])
          .map((e) => e as String)
          .toSet(),
      wordMastery: Map<String, int>.unmodifiable(parsedMastery),
      totalBonusWords: (json['totalBonusWords'] as int?) ?? 0,
      dailyQuestDate: json['dailyQuestDate'] as String?,
      dailyQuotesCompleted: (json['dailyQuotesCompleted'] as int?) ?? 0,
      dailySemanticSolves: (json['dailySemanticSolves'] as int?) ?? 0,
      dailyEnrichmentCount: (json['dailyEnrichmentCount'] as int?) ?? 0,
      claimedDailyQuestIds:
          ((json['claimedDailyQuestIds'] as List<dynamic>?) ?? const [])
              .map((e) => e as String)
              .toSet(),
      activeLevelId: json['activeLevelId'] as int?,
      activeFoundWords:
          ((json['activeFoundWords'] as List<dynamic>?) ?? const [])
              .map((e) => e as String)
              .toSet(),
      activeBonusWords:
          ((json['activeBonusWords'] as List<dynamic>?) ?? const [])
              .map((e) => e as String)
              .toSet(),
      activeRevealedCells:
          ((json['activeRevealedCells'] as List<dynamic>?) ?? const [])
              .map((e) => e as String)
              .toSet(),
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
          ((json['rewardedCompletedPackIds'] as List<dynamic>?) ?? const [])
              .map((e) => e as String)
              .toSet(),
      lastQuickReviewBonusDate: json['lastQuickReviewBonusDate'] as String?,
      selectedSessionQuoteCount:
          ((json['selectedSessionQuoteCount'] as int?) ?? 4).clamp(3, 6),
      dailyChallengeScores: Map<String, int>.unmodifiable(parsedScores),
      avatarPath: json['avatarPath'] as String?,
      avatarPresetId: json['avatarPresetId'] as String?,
      largeTextEnabled: (json['largeTextEnabled'] as bool?) ?? false,
      autoMeaningEcho: (json['autoMeaningEcho'] as bool?) ?? true,
      completedDailyQuoteDates:
          ((json['completedDailyQuoteDates'] as List<dynamic>?) ?? const [])
              .map((e) => e as String)
              .toSet(),
      dailyChestStreak: ((json['dailyChestStreak'] as int?) ?? 0).clamp(0, 7),
      lastChestClaimDate: json['lastChestClaimDate'] as String?,
      bonusJarCount: ((json['bonusJarCount'] as int?) ?? 0).clamp(0, 4),
      selectedCompanionAccessoryId:
          (json['selectedCompanionAccessoryId'] as String?) ??
              ShopCatalog.defaultCompanionAccessoryId,
      dailyReminderEnabled: (json['dailyReminderEnabled'] as bool?) ?? true,
      dailyReminderHour: ((json['dailyReminderHour'] as int?) ?? 20).clamp(0, 23),
      sessionStars: Map<String, int>.unmodifiable(parsedSessionStars),
      lastClaimedLeagueWeekKey: json['lastClaimedLeagueWeekKey'] as String?,
      lastSeenReleaseVersion:
          (json['lastSeenReleaseVersion'] as String?) ?? '',
    );
  }

  final int currentLevelId;
  final int coins;
  final Set<int> completedLevelIds;
  final Set<String> completedDailyDates;
  final int streakDays;
  final String? lastDailyDate;
  final Set<String> discoveredWords;
  final Set<String> savedWords;
  final Map<String, int> wordMastery;
  final int totalBonusWords;
  final String? dailyQuestDate;
  final int dailyQuotesCompleted;
  final int dailySemanticSolves;
  final int dailyEnrichmentCount;
  final Set<String> claimedDailyQuestIds;
  final int? activeLevelId;
  final Set<String> activeFoundWords;
  final Set<String> activeBonusWords;
  final Set<String> activeRevealedCells;
  final Set<String> ownedShopItemIds;
  final String selectedShareThemeId;
  final String selectedBoardThemeId;
  final String selectedSealId;
  final int totalStarsEarned;
  final int sessionsCompleted;
  final int bestCombo;
  final Set<String> unlockedPackIds;
  final String selectedPackId;
  final int streakFreezeCount;
  final bool soundEnabled;
  final bool voiceNarrationEnabled;
  final bool musicEnabled;
  final bool hapticsEnabled;
  final bool hasSeenOnboarding;
  final Set<String> rewardedCompletedPackIds;
  final String? lastQuickReviewBonusDate;
  final int selectedSessionQuoteCount;
  final Map<String, int> dailyChallengeScores;
  final String? avatarPath;
  final String? avatarPresetId;
  final bool largeTextEnabled;
  final bool autoMeaningEcho;
  final Set<String> completedDailyQuoteDates;
  final int dailyChestStreak;
  final String? lastChestClaimDate;
  final int bonusJarCount;
  final String selectedCompanionAccessoryId;
  final bool dailyReminderEnabled;
  final int dailyReminderHour;
  final Map<String, int> sessionStars;
  final String? lastClaimedLeagueWeekKey;
  final String lastSeenReleaseVersion;

  int starsForSession(String sessionKey) => sessionStars[sessionKey] ?? 0;

  int get masteredWordCount => wordMastery.values.where((v) => v >= 3).length;

  int masteryOf(String wordKey) {
    final level = wordMastery[wordKey];
    if (level != null) return level;
    return discoveredWords.contains(wordKey) ? 1 : 0;
  }

  static String cellKey(int row, int col) => '$row:$col';

  PlayerProgress copyWith({
    int? currentLevelId,
    int? coins,
    Set<int>? completedLevelIds,
    Set<String>? completedDailyDates,
    int? streakDays,
    String? lastDailyDate,
    bool clearLastDailyDate = false,
    Set<String>? discoveredWords,
    Set<String>? savedWords,
    Map<String, int>? wordMastery,
    int? totalBonusWords,
    String? dailyQuestDate,
    int? dailyQuotesCompleted,
    int? dailySemanticSolves,
    int? dailyEnrichmentCount,
    Set<String>? claimedDailyQuestIds,
    int? activeLevelId,
    bool clearActiveLevel = false,
    Set<String>? activeFoundWords,
    Set<String>? activeBonusWords,
    Set<String>? activeRevealedCells,
    Set<String>? ownedShopItemIds,
    String? selectedShareThemeId,
    String? selectedBoardThemeId,
    String? selectedSealId,
    int? totalStarsEarned,
    int? sessionsCompleted,
    int? bestCombo,
    Set<String>? unlockedPackIds,
    String? selectedPackId,
    int? streakFreezeCount,
    bool? soundEnabled,
    bool? voiceNarrationEnabled,
    bool? musicEnabled,
    bool? hapticsEnabled,
    bool? hasSeenOnboarding,
    Set<String>? rewardedCompletedPackIds,
    String? lastQuickReviewBonusDate,
    int? selectedSessionQuoteCount,
    Map<String, int>? dailyChallengeScores,
    String? avatarPath,
    bool clearAvatarPath = false,
    String? avatarPresetId,
    bool clearAvatarPreset = false,
    bool? largeTextEnabled,
    bool? autoMeaningEcho,
    Set<String>? completedDailyQuoteDates,
    int? dailyChestStreak,
    String? lastChestClaimDate,
    int? bonusJarCount,
    String? selectedCompanionAccessoryId,
    bool? dailyReminderEnabled,
    int? dailyReminderHour,
    Map<String, int>? sessionStars,
    String? lastClaimedLeagueWeekKey,
    String? lastSeenReleaseVersion,
  }) {
    return PlayerProgress(
      currentLevelId: currentLevelId ?? this.currentLevelId,
      coins: coins ?? this.coins,
      completedLevelIds: completedLevelIds ?? this.completedLevelIds,
      completedDailyDates: completedDailyDates ?? this.completedDailyDates,
      streakDays: streakDays ?? this.streakDays,
      lastDailyDate:
          clearLastDailyDate ? null : (lastDailyDate ?? this.lastDailyDate),
      discoveredWords: discoveredWords ?? this.discoveredWords,
      savedWords: savedWords ?? this.savedWords,
      wordMastery: wordMastery ?? this.wordMastery,
      totalBonusWords: totalBonusWords ?? this.totalBonusWords,
      dailyQuestDate: dailyQuestDate ?? this.dailyQuestDate,
      dailyQuotesCompleted: dailyQuotesCompleted ?? this.dailyQuotesCompleted,
      dailySemanticSolves: dailySemanticSolves ?? this.dailySemanticSolves,
      dailyEnrichmentCount: dailyEnrichmentCount ?? this.dailyEnrichmentCount,
      claimedDailyQuestIds: claimedDailyQuestIds ?? this.claimedDailyQuestIds,
      activeLevelId:
          clearActiveLevel ? null : (activeLevelId ?? this.activeLevelId),
      activeFoundWords: activeFoundWords ?? this.activeFoundWords,
      activeBonusWords: activeBonusWords ?? this.activeBonusWords,
      activeRevealedCells: activeRevealedCells ?? this.activeRevealedCells,
      ownedShopItemIds: ownedShopItemIds ?? this.ownedShopItemIds,
      selectedShareThemeId: selectedShareThemeId ?? this.selectedShareThemeId,
      selectedBoardThemeId: selectedBoardThemeId ?? this.selectedBoardThemeId,
      selectedSealId: selectedSealId ?? this.selectedSealId,
      totalStarsEarned: totalStarsEarned ?? this.totalStarsEarned,
      sessionsCompleted: sessionsCompleted ?? this.sessionsCompleted,
      bestCombo: bestCombo ?? this.bestCombo,
      unlockedPackIds: unlockedPackIds ?? this.unlockedPackIds,
      selectedPackId: selectedPackId ?? this.selectedPackId,
      streakFreezeCount: streakFreezeCount ?? this.streakFreezeCount,
      soundEnabled: soundEnabled ?? this.soundEnabled,
      voiceNarrationEnabled:
          voiceNarrationEnabled ?? this.voiceNarrationEnabled,
      musicEnabled: musicEnabled ?? this.musicEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      hasSeenOnboarding: hasSeenOnboarding ?? this.hasSeenOnboarding,
      rewardedCompletedPackIds:
          rewardedCompletedPackIds ?? this.rewardedCompletedPackIds,
      lastQuickReviewBonusDate:
          lastQuickReviewBonusDate ?? this.lastQuickReviewBonusDate,
      selectedSessionQuoteCount:
          (selectedSessionQuoteCount ?? this.selectedSessionQuoteCount)
              .clamp(3, 6),
      dailyChallengeScores: dailyChallengeScores ?? this.dailyChallengeScores,
      avatarPath: clearAvatarPath ? null : (avatarPath ?? this.avatarPath),
      avatarPresetId:
          clearAvatarPreset ? null : (avatarPresetId ?? this.avatarPresetId),
      largeTextEnabled: largeTextEnabled ?? this.largeTextEnabled,
      autoMeaningEcho: autoMeaningEcho ?? this.autoMeaningEcho,
      completedDailyQuoteDates:
          completedDailyQuoteDates ?? this.completedDailyQuoteDates,
      dailyChestStreak: dailyChestStreak ?? this.dailyChestStreak,
      lastChestClaimDate: lastChestClaimDate ?? this.lastChestClaimDate,
      bonusJarCount: bonusJarCount ?? this.bonusJarCount,
      selectedCompanionAccessoryId:
          selectedCompanionAccessoryId ?? this.selectedCompanionAccessoryId,
      dailyReminderEnabled: dailyReminderEnabled ?? this.dailyReminderEnabled,
      dailyReminderHour: dailyReminderHour ?? this.dailyReminderHour,
      sessionStars: sessionStars ?? this.sessionStars,
      lastClaimedLeagueWeekKey:
          lastClaimedLeagueWeekKey ?? this.lastClaimedLeagueWeekKey,
      lastSeenReleaseVersion:
          lastSeenReleaseVersion ?? this.lastSeenReleaseVersion,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'currentLevelId': currentLevelId,
      'coins': coins,
      'completedLevelIds': completedLevelIds.toList()..sort(),
      'completedDailyDates': completedDailyDates.toList()..sort(),
      'streakDays': streakDays,
      'lastDailyDate': lastDailyDate,
      'discoveredWords': discoveredWords.toList()..sort(),
      'savedWords': savedWords.toList()..sort(),
      'wordMastery': wordMastery,
      'totalBonusWords': totalBonusWords,
      'dailyQuestDate': dailyQuestDate,
      'dailyQuotesCompleted': dailyQuotesCompleted,
      'dailySemanticSolves': dailySemanticSolves,
      'dailyEnrichmentCount': dailyEnrichmentCount,
      'claimedDailyQuestIds': claimedDailyQuestIds.toList()..sort(),
      'activeLevelId': activeLevelId,
      'activeFoundWords': activeFoundWords.toList()..sort(),
      'activeBonusWords': activeBonusWords.toList()..sort(),
      'activeRevealedCells': activeRevealedCells.toList()..sort(),
      'ownedShopItemIds': ownedShopItemIds.toList()..sort(),
      'selectedShareThemeId': selectedShareThemeId,
      'selectedBoardThemeId': selectedBoardThemeId,
      'selectedSealId': selectedSealId,
      'totalStarsEarned': totalStarsEarned,
      'sessionsCompleted': sessionsCompleted,
      'bestCombo': bestCombo,
      'unlockedPackIds': unlockedPackIds.toList()..sort(),
      'selectedPackId': selectedPackId,
      'streakFreezeCount': streakFreezeCount,
      'soundEnabled': soundEnabled,
      'voiceNarrationEnabled': voiceNarrationEnabled,
      'musicEnabled': musicEnabled,
      'hapticsEnabled': hapticsEnabled,
      'hasSeenOnboarding': hasSeenOnboarding,
      'rewardedCompletedPackIds': rewardedCompletedPackIds.toList()..sort(),
      'lastQuickReviewBonusDate': lastQuickReviewBonusDate,
      'selectedSessionQuoteCount': selectedSessionQuoteCount,
      'dailyChallengeScores': dailyChallengeScores,
      'avatarPath': avatarPath,
      'avatarPresetId': avatarPresetId,
      'largeTextEnabled': largeTextEnabled,
      'autoMeaningEcho': autoMeaningEcho,
      'completedDailyQuoteDates': completedDailyQuoteDates.toList()..sort(),
      'dailyChestStreak': dailyChestStreak,
      'lastChestClaimDate': lastChestClaimDate,
      'bonusJarCount': bonusJarCount,
      'selectedCompanionAccessoryId': selectedCompanionAccessoryId,
      'dailyReminderEnabled': dailyReminderEnabled,
      'dailyReminderHour': dailyReminderHour,
      'sessionStars': sessionStars,
      'lastClaimedLeagueWeekKey': lastClaimedLeagueWeekKey,
      'lastSeenReleaseVersion': lastSeenReleaseVersion,
    };
  }
}
