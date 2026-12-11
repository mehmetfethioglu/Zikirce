import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/providers/core_providers.dart';
import '../../../core/services/push_notification_service.dart';
import '../../../core/services/reminder_notification_service.dart';
import '../../../core/services/sound_service.dart';
import '../../../core/utils/turkish_text.dart';
import '../../../data/models/player_progress.dart';
import '../../../data/models/shop_item.dart';
import '../../../data/repositories/dictionary_repository.dart';
import '../../../data/repositories/level_repository.dart';
import '../../../data/repositories/progress_repository.dart';
import '../../release_notes/domain/release_notes_catalog.dart';
import 'progress_shop_ops.dart';
import 'retention_engine.dart';

export 'progress_shop_ops.dart' show ProgressState;

final progressControllerProvider =
    StateNotifierProvider<ProgressController, ProgressState>((ref) {
  return ProgressController(
    levelRepository: ref.watch(levelRepositoryProvider),
    dictionaryRepository: ref.watch(dictionaryRepositoryProvider),
    progressRepository: ref.watch(progressRepositoryProvider),
    soundService: ref.watch(soundServiceProvider),
    reminderService: ref.watch(reminderNotificationServiceProvider),
    pushService: ref.watch(pushNotificationServiceProvider),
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
    PushNotificationService pushService = const NoopPushNotificationService(),
  })  : _levelRepo = levelRepository,
        _dictRepo = dictionaryRepository,
        _progressRepo = progressRepository,
        _sound = soundService,
        _reminder = reminderService,
        _push = pushService,
        super(ProgressState.initial(progressRepository.loadProgress()));

  static const int recallBonusCoins = 15;

  final LevelRepository _levelRepo;
  final DictionaryRepository _dictRepo;
  final ProgressRepository _progressRepo;
  final SoundService _sound;
  final ReminderNotificationService _reminder;
  final PushNotificationService _push;
  ({bool sound, bool music, bool voice})? _preMuteAudio;

  bool get isAudioMuted =>
      !state.progress.soundEnabled && !state.progress.musicEnabled;

  static ProgressState _commit(ProgressState state, PlayerProgress updated) =>
      state.copyWith(progress: updated);

  Future<void> _saveAndCommit(PlayerProgress updated) async {
    state = _commit(state, updated);
    await _progressRepo.saveProgress(updated);
  }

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
      var normalized = ProgressShopOps.normalizeDailyQuests(
        loaded,
        TurkishText.dateKey(DateTime.now()),
      );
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
    final normalized = ProgressShopOps.normalizeDailyQuests(updated, todayKey);
    final claimed = ProgressShopOps.claimCompletedQuests(normalized, todayKey);
    await _saveAndCommit(claimed);
  }

  Future<void> setSessionQuoteCount(int count) async {
    final next = count.clamp(3, 6);
    if (state.progress.selectedSessionQuoteCount == next) return;
    await _saveAndCommit(
      state.progress.copyWith(selectedSessionQuoteCount: next),
    );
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
    await _saveAndCommit(updated);
    return true;
  }

  Future<void> selectPack(String packId, {bool bypassLock = false}) async {
    if (!bypassLock && !state.progress.unlockedPackIds.contains(packId)) return;
    await _saveAndCommit(state.progress.copyWith(selectedPackId: packId));
  }

  Future<bool> purchaseStreakFreeze() async {
    if (state.progress.coins < ShopCatalog.streakFreezePrice) return false;
    final updated = state.progress.copyWith(
      coins: state.progress.coins - ShopCatalog.streakFreezePrice,
      streakFreezeCount: state.progress.streakFreezeCount + 1,
    );
    _playSound(GameSound.bonus);
    await _saveAndCommit(updated);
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
    updated = ProgressShopOps.applyEquipItem(updated, category, itemId);
    _playSound(GameSound.bonus);
    await _saveAndCommit(updated);
    return true;
  }

  Future<void> equipShopItem(String itemId, {bool bypassLock = false}) async {
    if (!bypassLock && !state.progress.ownedShopItemIds.contains(itemId)) return;
    final meta = ShopCatalog.metaForItem(itemId);
    if (meta == null) return;
    await _saveAndCommit(
      ProgressShopOps.applyEquipItem(state.progress, meta.$1, itemId),
    );
  }

  Future<void> setSoundEnabled(bool enabled) =>
      _saveAndCommit(state.progress.copyWith(soundEnabled: enabled));

  Future<void> setVoiceNarrationEnabled(bool enabled) =>
      _saveAndCommit(state.progress.copyWith(voiceNarrationEnabled: enabled));

  Future<void> setMusicEnabled(bool enabled) =>
      _saveAndCommit(state.progress.copyWith(musicEnabled: enabled));

  Future<void> toggleMuteAll() async {
    final p = state.progress;
    if (p.soundEnabled || p.musicEnabled) {
      _preMuteAudio = (
        sound: p.soundEnabled,
        music: p.musicEnabled,
        voice: p.voiceNarrationEnabled,
      );
      await _saveAndCommit(p.copyWith(soundEnabled: false, musicEnabled: false));
      return;
    }

    final prev = _preMuteAudio;
    _preMuteAudio = null;
    final restoreSound = prev != null && (prev.sound || prev.music) ? prev.sound : true;
    final restoreMusic = prev != null && (prev.sound || prev.music) ? prev.music : true;
    final restoreVoice = prev?.voice ?? p.voiceNarrationEnabled;
    await _saveAndCommit(
      p.copyWith(
        soundEnabled: restoreSound,
        musicEnabled: restoreMusic,
        voiceNarrationEnabled: restoreVoice,
      ),
    );
  }

  Future<void> setHapticsEnabled(bool enabled) =>
      _saveAndCommit(state.progress.copyWith(hapticsEnabled: enabled));

  Future<void> completeOnboarding() async {
    if (state.progress.hasSeenOnboarding) return;
    await _saveAndCommit(
      state.progress.copyWith(
        hasSeenOnboarding: true,
        lastSeenReleaseVersion: kCurrentAppVersion,
      ),
    );
  }

  Future<void> markReleaseNotesSeen(String version) async {
    if (state.progress.lastSeenReleaseVersion == version) return;
    await _saveAndCommit(
      state.progress.copyWith(lastSeenReleaseVersion: version),
    );
  }

  Future<void> setAvatar({
    String? filePath,
    String? presetId,
    bool clearPhoto = false,
  }) =>
      _saveAndCommit(
        state.progress.copyWith(
          avatarPath: filePath,
          clearAvatarPath: clearPhoto || (presetId != null && filePath == null),
          avatarPresetId: presetId,
          clearAvatarPreset: clearPhoto || filePath != null,
        ),
      );

  Future<void> setLargeTextEnabled(bool enabled) =>
      _saveAndCommit(state.progress.copyWith(largeTextEnabled: enabled));

  Future<void> setAutoMeaningEcho(bool enabled) =>
      _saveAndCommit(state.progress.copyWith(autoMeaningEcho: enabled));

  Future<DailyChestReward?> claimDailyChest() async {
    final todayKey = TurkishText.dateKey(DateTime.now());
    final res = RetentionEngine.claimDailyChest(state.progress, todayKey);
    if (res == null) return null;
    _playSound(GameSound.victory);
    await _saveAndCommit(res.$1);
    return res.$2;
  }

  Future<void> completeDailySingleQuote({
    required Set<String> solvedWordKeys,
    int rewardCoins = 30,
  }) async {
    final todayKey = TurkishText.dateKey(DateTime.now());
    var updated = ProgressShopOps.normalizeDailyQuests(state.progress, todayKey);
    updated = RetentionEngine.completeDailySingleQuote(
      progress: updated,
      todayKey: todayKey,
      solvedWordKeys: solvedWordKeys,
      rewardCoins: rewardCoins,
    );
    updated = ProgressShopOps.claimCompletedQuests(updated, todayKey);
    _playSound(GameSound.victory);
    await _saveAndCommit(updated);
  }

  Future<void> setDailyReminder({bool? enabled, int? hour}) async {
    final nextEnabled = enabled ?? state.progress.dailyReminderEnabled;
    final nextHour = (hour ?? state.progress.dailyReminderHour).clamp(0, 23);
    await _saveAndCommit(
      state.progress.copyWith(
        dailyReminderEnabled: nextEnabled,
        dailyReminderHour: nextHour,
      ),
    );
    await _reminder.syncDailyReminder(enabled: nextEnabled, hour: nextHour);
  }

  Future<void> setRankAlertsEnabled(bool enabled) async {
    await _saveAndCommit(
      state.progress.copyWith(rankAlertsEnabled: enabled),
    );
    await _push.syncRankAlertsPreference(enabled);
  }

  Future<bool> claimWeeklyLeagueBonus({
    required String weekKey,
    required int rewardCoins,
  }) async {
    if (rewardCoins <= 0 || state.progress.lastClaimedLeagueWeekKey == weekKey) {
      return false;
    }
    _playSound(GameSound.victory);
    await _saveAndCommit(
      state.progress.copyWith(
        coins: state.progress.coins + rewardCoins,
        lastClaimedLeagueWeekKey: weekKey,
      ),
    );
    return true;
  }

  Future<void> grantPurchasedCoins(int amount) async {
    if (amount <= 0) return;
    _playSound(GameSound.victory);
    await _saveAndCommit(
      state.progress.copyWith(coins: state.progress.coins + amount),
    );
  }

  Future<void> grantHarvestCoins(int amount) async {
    if (amount <= 0) return;
    await _saveAndCommit(
      state.progress.copyWith(coins: state.progress.coins + amount),
    );
  }

  Future<void> toggleSavedWord(String rawWord) async {
    final key = TurkishText.normalize(rawWord);
    if (key.isEmpty) return;
    final updatedSaved = Set<String>.from(state.progress.savedWords);
    if (!updatedSaved.add(key)) updatedSaved.remove(key);
    await _saveAndCommit(state.progress.copyWith(savedWords: updatedSaved));
  }

  Future<void> recordRecallAnswer({
    required String wordKey,
    required bool correct,
    bool isLevelBonus = false,
  }) async {
    final norm = TurkishText.normalize(wordKey);
    if (norm.isEmpty) return;

    final todayKey = TurkishText.dateKey(DateTime.now());
    final updated = ProgressShopOps.applyRecallAnswer(
      progress: state.progress,
      normWordKey: norm,
      todayKey: todayKey,
      correct: correct,
      isLevelBonus: isLevelBonus,
      recallBonusCoins: recallBonusCoins,
    );
    _playSound(correct ? GameSound.bonus : GameSound.invalid);

    state = state.copyWith(progress: updated);
    await _progressRepo.saveProgress(updated);
  }

  Future<void> completeQuickReview({required int correctCount}) async {
    if (correctCount < 3) return;
    final todayKey = TurkishText.dateKey(DateTime.now());
    var updated = ProgressShopOps.normalizeDailyQuests(state.progress, todayKey);
    if (updated.lastQuickReviewBonusDate != todayKey) {
      updated = updated.copyWith(
        coins: updated.coins + recallBonusCoins,
        lastQuickReviewBonusDate: todayKey,
      );
      updated = ProgressShopOps.claimCompletedQuests(updated, todayKey);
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
}
