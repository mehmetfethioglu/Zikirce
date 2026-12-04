import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/services/reminder_notification_service.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/utils/turkish_text.dart';
import '../../../data/models/player_progress.dart';
import '../../../data/models/shop_item.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../data/repositories/level_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../puzzle/state/daily_quest_model.dart';
import '../../release_notes/domain/release_notes_catalog.dart';
import 'retention_engine.dart';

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

final progressControllerProvider =
    StateNotifierProvider<ProgressController, ProgressState>((ref) {
  return ProgressController(
    levelRepository: ref.watch(levelRepositoryProvider),
    dictionaryRepository: ref.watch(dictionaryRepositoryProvider),
    progressRepository: ref.watch(progressRepositoryProvider),
    soundService: ref.watch(soundServiceProvider),
    reminderService: ref.watch(reminderNotificationServiceProvider),
  );
});

class ProgressController extends StateNotifier<ProgressState> {
  ProgressController({
    required LevelRepository levelRepository,
    required DictionaryRepository dictionaryRepository,
    required ProgressRepository progressRepository,
    SoundService soundService = const NoopSoundService(),
    ReminderNotificationService reminderService =
        const NoopReminderNotificationService(),
  })  : _levelRepo = levelRepository,
        _dictRepo = dictionaryRepository,
        _progressRepo = progressRepository,
        _sound = soundService,
        _reminder = reminderService,
        super(ProgressState.initial(progressRepository.loadProgress()));

  static const int recallBonusCoins = 15;

  final LevelRepository _levelRepo;
  final DictionaryRepository _dictRepo;
  final ProgressRepository _progressRepo;
  final SoundService _sound;
  final ReminderNotificationService _reminder;

  void _playSound(GameSound sound) {
    if (state.progress.soundEnabled) {
      unawaited(_sound.play(sound));
    }
  }

  Future<void> init() async {
    state = state.copyWith(isLoading: true, clearErrorMessage: true);
    try {
      await Future.wait([
        _levelRepo.ensureLoaded(),
        _dictRepo.ensureLoaded(),
      ]);
      final loaded = _progressRepo.loadProgress();
      var normalized =
          _normalizeDailyQuests(loaded, TurkishText.dateKey(DateTime.now()));
      if (_levelRepo.packs.isNotEmpty &&
          _levelRepo.packById(normalized.selectedPackId) == null) {
        normalized = normalized.copyWith(
          selectedPackId: _levelRepo.packs.first.id,
        );
      }
      state = state.copyWith(
        progress: normalized,
        isLoading: false,
        isInitialized: true,
      );
      if (normalized.dailyReminderEnabled) {
        unawaited(
          _reminder.syncDailyReminder(
            enabled: true,
            hour: normalized.dailyReminderHour,
          ),
        );
      }
    } on Exception catch (error) {
      debugPrint('Failed to initialize progress controller: $error');
      state = state.copyWith(
        isLoading: false,
        isInitialized: true,
        errorMessage: 'Oyun verileri yüklenemedi.',
      );
    }
  }

  Future<void> applyExternalProgress(PlayerProgress updated) async {
    final todayKey = TurkishText.dateKey(DateTime.now());
    final normalized = _normalizeDailyQuests(updated, todayKey);
    final claimed = _claimCompletedQuests(normalized, todayKey);
    state = state.copyWith(progress: claimed);
    await _progressRepo.saveProgress(claimed);
  }

  Future<void> setSessionQuoteCount(int count) async {
    final next = count.clamp(3, 6);
    if (state.progress.selectedSessionQuoteCount == next) return;
    final updated = state.progress.copyWith(selectedSessionQuoteCount: next);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<bool> purchasePack(String packId) async {
    await _levelRepo.ensureLoaded();
    final pack = _levelRepo.packById(packId);
    if (pack == null) return false;

    if (state.progress.unlockedPackIds.contains(packId)) {
      await selectPack(packId);
      return true;
    }
    if (state.progress.coins < pack.price) return false;

    final updated = state.progress.copyWith(
      coins: state.progress.coins - pack.price,
      unlockedPackIds: Set<String>.unmodifiable(
        {...state.progress.unlockedPackIds, packId},
      ),
      selectedPackId: packId,
    );
    _playSound(GameSound.victory);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
    return true;
  }

  Future<void> selectPack(String packId, {bool bypassLock = false}) async {
    if (!bypassLock && !state.progress.unlockedPackIds.contains(packId)) return;
    final updated = state.progress.copyWith(selectedPackId: packId);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<bool> purchaseStreakFreeze() async {
    if (state.progress.coins < ShopCatalog.streakFreezePrice) return false;
    final updated = state.progress.copyWith(
      coins: state.progress.coins - ShopCatalog.streakFreezePrice,
      streakFreezeCount: state.progress.streakFreezeCount + 1,
    );
    _playSound(GameSound.bonus);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
    return true;
  }

  Future<bool> purchaseShopItem(String itemId) async {
    final meta = ShopCatalog.metaForItem(itemId);
    if (meta == null) return false;
    final (category, price) = meta;

    if (state.progress.ownedShopItemIds.contains(itemId)) {
      await equipShopItem(itemId);
      return true;
    }
    if (state.progress.coins < price) return false;

    var updated = state.progress.copyWith(
      coins: state.progress.coins - price,
      ownedShopItemIds: Set<String>.unmodifiable(
        {...state.progress.ownedShopItemIds, itemId},
      ),
    );
    updated = _applyEquip(updated, category, itemId);
    _playSound(GameSound.bonus);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
    return true;
  }

  Future<void> equipShopItem(String itemId, {bool bypassLock = false}) async {
    if (!bypassLock && !state.progress.ownedShopItemIds.contains(itemId)) return;
    final meta = ShopCatalog.metaForItem(itemId);
    if (meta == null) return;
    final updated = _applyEquip(state.progress, meta.$1, itemId);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  PlayerProgress _applyEquip(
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

  Future<void> setSoundEnabled(bool enabled) async {
    final updated = state.progress.copyWith(soundEnabled: enabled);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> setVoiceNarrationEnabled(bool enabled) async {
    final updated = state.progress.copyWith(voiceNarrationEnabled: enabled);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> setMusicEnabled(bool enabled) async {
    final updated = state.progress.copyWith(musicEnabled: enabled);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> setHapticsEnabled(bool enabled) async {
    final updated = state.progress.copyWith(hapticsEnabled: enabled);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> completeOnboarding() async {
    if (state.progress.hasSeenOnboarding) return;
    final updated = state.progress.copyWith(
      hasSeenOnboarding: true,
      lastSeenReleaseVersion: kCurrentAppVersion,
    );
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> markReleaseNotesSeen(String version) async {
    if (state.progress.lastSeenReleaseVersion == version) return;
    final updated = state.progress.copyWith(lastSeenReleaseVersion: version);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> setAvatar({
    String? filePath,
    String? presetId,
    bool clearPhoto = false,
  }) async {
    final updated = state.progress.copyWith(
      avatarPath: filePath,
      clearAvatarPath: clearPhoto || (presetId != null && filePath == null),
      avatarPresetId: presetId,
      clearAvatarPreset: clearPhoto || filePath != null,
    );
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> setLargeTextEnabled(bool enabled) async {
    final updated = state.progress.copyWith(largeTextEnabled: enabled);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> setAutoMeaningEcho(bool enabled) async {
    final updated = state.progress.copyWith(autoMeaningEcho: enabled);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<DailyChestReward?> claimDailyChest() async {
    final todayKey = TurkishText.dateKey(DateTime.now());
    final res = RetentionEngine.claimDailyChest(state.progress, todayKey);
    if (res == null) return null;
    final (updated, reward) = res;
    _playSound(GameSound.victory);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
    return reward;
  }

  Future<void> completeDailySingleQuote({
    required Set<String> solvedWordKeys,
    int rewardCoins = 30,
  }) async {
    final todayKey = TurkishText.dateKey(DateTime.now());
    var updated = _normalizeDailyQuests(state.progress, todayKey);
    updated = RetentionEngine.completeDailySingleQuote(
      progress: updated,
      todayKey: todayKey,
      solvedWordKeys: solvedWordKeys,
      rewardCoins: rewardCoins,
    );
    updated = _claimCompletedQuests(updated, todayKey);
    _playSound(GameSound.victory);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> setDailyReminder({bool? enabled, int? hour}) async {
    final nextEnabled = enabled ?? state.progress.dailyReminderEnabled;
    final nextHour = (hour ?? state.progress.dailyReminderHour).clamp(0, 23);
    final updated = state.progress.copyWith(
      dailyReminderEnabled: nextEnabled,
      dailyReminderHour: nextHour,
    );
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
    await _reminder.syncDailyReminder(enabled: nextEnabled, hour: nextHour);
  }

  Future<bool> claimWeeklyLeagueBonus({
    required String weekKey,
    required int rewardCoins,
  }) async {
    if (rewardCoins <= 0 ||
        state.progress.lastClaimedLeagueWeekKey == weekKey) {
      return false;
    }
    final updated = state.progress.copyWith(
      coins: state.progress.coins + rewardCoins,
      lastClaimedLeagueWeekKey: weekKey,
    );
    _playSound(GameSound.victory);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
    return true;
  }

  Future<void> grantPurchasedCoins(int amount) async {
    if (amount <= 0) return;
    final updated = state.progress.copyWith(coins: state.progress.coins + amount);
    _playSound(GameSound.victory);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> toggleSavedWord(String rawWord) async {
    final key = TurkishText.normalize(rawWord);
    if (key.isEmpty) return;
    final updatedSaved = Set<String>.from(state.progress.savedWords);
    if (!updatedSaved.add(key)) {
      updatedSaved.remove(key);
    }
    final updated = state.progress.copyWith(savedWords: updatedSaved);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> recordRecallAnswer({
    required String wordKey,
    required bool correct,
    bool isLevelBonus = false,
  }) async {
    final norm = TurkishText.normalize(wordKey);
    if (norm.isEmpty) return;

    final todayKey = TurkishText.dateKey(DateTime.now());
    var updated = _normalizeDailyQuests(state.progress, todayKey);
    if (correct) {
      final nextMastery = (updated.masteryOf(norm) + 1).clamp(1, 3);
      final masteryMap = Map<String, int>.from(updated.wordMastery)
        ..[norm] = nextMastery;
      updated = updated.copyWith(
        discoveredWords: {...updated.discoveredWords, norm},
        wordMastery: Map<String, int>.unmodifiable(masteryMap),
        coins: updated.coins + (isLevelBonus ? recallBonusCoins : 0),
        dailyEnrichmentCount: updated.dailyEnrichmentCount + 1,
      );
      updated = _claimCompletedQuests(updated, todayKey);
      _playSound(GameSound.bonus);
    } else {
      _playSound(GameSound.invalid);
    }

    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> completeQuickReview({required int correctCount}) async {
    if (correctCount < 3) return;
    final todayKey = TurkishText.dateKey(DateTime.now());
    var updated = _normalizeDailyQuests(state.progress, todayKey);
    if (updated.lastQuickReviewBonusDate != todayKey) {
      updated = updated.copyWith(
        coins: updated.coins + recallBonusCoins,
        lastQuickReviewBonusDate: todayKey,
      );
      updated = _claimCompletedQuests(updated, todayKey);
    }
    _playSound(GameSound.victory);
    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  String exportProgressJson() => jsonEncode(state.progress.toJson());

  Future<bool> importProgressJson(String rawJson) async {
    try {
      final decoded = jsonDecode(rawJson.trim());
      if (decoded is! Map<String, dynamic>) return false;
      if (!decoded.containsKey('coins') &&
          !decoded.containsKey('currentLevelId')) {
        return false;
      }
      final imported = PlayerProgress.fromJson(decoded);
      state = state.copyWith(progress: imported);
      await _progressRepo.saveProgress(imported);
      return true;
    } on Exception catch (error) {
      debugPrint('Failed to import progress JSON: $error');
      return false;
    }
  }

  Future<void> resetProgress() async {
    final fresh = PlayerProgress.initial().copyWith(
      hasSeenOnboarding: state.progress.hasSeenOnboarding,
      lastSeenReleaseVersion: state.progress.lastSeenReleaseVersion,
    );
    state = ProgressState(
      progress: fresh,
      isLoading: false,
      isInitialized: true,
    );
    await _progressRepo.saveProgress(fresh);
  }

  PlayerProgress _normalizeDailyQuests(PlayerProgress progress, String todayKey) {
    if (progress.dailyQuestDate == todayKey) return progress;
    return progress.copyWith(
      dailyQuestDate: todayKey,
      dailyQuotesCompleted: 0,
      dailySemanticSolves: 0,
      dailyEnrichmentCount: 0,
      claimedDailyQuestIds: const <String>{},
    );
  }

  PlayerProgress _claimCompletedQuests(PlayerProgress progress, String todayKey) {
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
}
