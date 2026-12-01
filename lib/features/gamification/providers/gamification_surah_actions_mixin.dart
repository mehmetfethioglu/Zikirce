import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/surah_data_provider.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/session/session_providers.dart';
import '../../../../core/session/user_session.dart';
import '../../dashboard/providers/share_reminder_provider.dart';
import '../models/surprise_chest_reward.dart';
import '../services/custom_badge_service.dart';
import '../services/daily_streak_service.dart';
import '../services/golden_day_service.dart';
import 'gamification_models.dart';
import 'gamification_refresh_triggers.dart';

/// Badge unlocks, surprise chests, and surah completion logic for [GamificationNotifier].
mixin GamificationSurahActionsMixin on StateNotifier<void> {
  Ref get ref;
  Future<void> addGold(int amount);

  Future<void> unlockBadgeById(String badgeId, String category) async {
    final db = ref.read(databaseProvider);
    await unlockBadgeIfNotExists(db, badgeId, category);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }

  Future<SurpriseChestReward?> openSurpriseChest({required bool isTurkish}) async {
    final db = ref.read(databaseProvider);
    final activeSession = ref.read(activeSessionProvider);
    final reward = await GoldenDayService.openDailySurpriseChest(
      db: db,
      isTurkish: isTurkish,
      sessionId: activeSession.id,
    );
    if (reward != null) {
      ref.read(badgeRefreshTriggerProvider.notifier).state++;
    }
    return reward;
  }

  Future<SurahCompletionResult> recordSurahReadingCompleted({
    required SureItem surah,
    String? streakKey,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final db = ref.read(databaseProvider);
    final todayStr = GoldenDayService.getTodayStr();
    final activeSession = ref.read(activeSessionProvider);
    final isDefault = activeSession.id == UserSession.defaultSessionId;
    final sfx = isDefault ? '' : '_${activeSession.id}';

    final spec = SurahStreakSpec.resolve(surah.id, streakKey);
    int newStreak = 0;
    int newReadCount = 0;
    bool isBadgeUnlocked = false;

    if (spec != null) {
      final res = await _updateSurahStreak(
        db: db,
        prefs: prefs,
        spec: spec,
        todayStr: todayStr,
        isDefault: isDefault,
        sfx: sfx,
      );
      newStreak = res.$1;
      newReadCount = res.$2;
      isBadgeUnlocked = res.$3;
    }

    await CustomBadgeService.onSurahRead(surah.id, activeSession.id);

    const xpGained = 50;
    await addGold(xpGained);
    await db.into(db.userStreakHistories).insert(
      UserStreakHistoriesCompanion.insert(
        dateStr: todayStr,
        actionType: 'Kuran: ${surah.name} Sûresi',
        xpGained: xpGained,
      ),
    );

    final updatedTodayPages = await _recordSurahPagesAndBadges(
      db: db,
      prefs: prefs,
      surah: surah,
      todayStr: todayStr,
      isDefault: isDefault,
      sfx: sfx,
    );

    await DailyStreakService.recordDailyActivity(db);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
    _notifySurahShareReminder(surah, updatedTodayPages.$1, updatedTodayPages.$2);

    return SurahCompletionResult(
      surah: surah,
      xpGained: xpGained,
      currentStreak: newStreak,
      readCount: newReadCount,
      isStreakSurah: spec != null,
      isBadgeUnlocked: isBadgeUnlocked,
      unlockedBadgeName: spec?.badgeTitle,
    );
  }

  Future<(int, int, bool)> _updateSurahStreak({
    required AppDatabase db,
    required SharedPreferences prefs,
    required SurahStreakSpec spec,
    required String todayStr,
    required bool isDefault,
    required String sfx,
  }) async {
    final baseKey = spec.baseKey;
    final readCountKey = 'ReadCount_$baseKey$sfx';
    final curRead = prefs.getInt(readCountKey) ??
        (isDefault ? prefs.getInt('ReadCount_$baseKey') ?? 0 : 0);
    final newReadCount = curRead + 1;
    await prefs.setInt(readCountKey, newReadCount);
    if (isDefault) await prefs.setInt('ReadCount_$baseKey', newReadCount);

    final lastDateKey = 'LastDate_Streak_$baseKey$sfx';
    final lastDate = prefs.getString(lastDateKey) ??
        (isDefault ? prefs.getString('LastDate_Streak_$baseKey') : null);
    final curStreak = prefs.getInt('Streak_$baseKey$sfx') ??
        (isDefault ? prefs.getInt('Streak_$baseKey') ?? 0 : 0);

    int newStreak = curStreak;
    if (lastDate != todayStr) {
      final yesterday = DateTime.now().subtract(const Duration(days: 1));
      final yesterdayStr =
          '${yesterday.year}-${yesterday.month.toString().padLeft(2, '0')}-${yesterday.day.toString().padLeft(2, '0')}';
      newStreak = lastDate == yesterdayStr ? curStreak + 1 : 1;

      await prefs.setInt('Streak_$baseKey$sfx', newStreak);
      await prefs.setString(lastDateKey, todayStr);
      if (isDefault) {
        await prefs.setInt('Streak_$baseKey', newStreak);
        await prefs.setString('LastDate_Streak_$baseKey', todayStr);
      }
      final bestKey = 'BestStreak_$baseKey$sfx';
      final best = prefs.getInt(bestKey) ??
          (isDefault ? prefs.getInt('BestStreak_$baseKey') ?? 0 : 0);
      if (newStreak > best) {
        await prefs.setInt(bestKey, newStreak);
        if (isDefault) await prefs.setInt('BestStreak_$baseKey', newStreak);
      }
    }

    bool unlocked = false;
    if (newReadCount >= 40 || newStreak >= 40) {
      final existing = await (db.select(db.unlockedBadges)
            ..where((t) => t.badgeId.equals(spec.targetBadgeId)))
          .getSingleOrNull();
      if (existing == null) {
        await db.into(db.unlockedBadges).insert(
          UnlockedBadgesCompanion.insert(
            badgeId: spec.targetBadgeId,
            unlockedAt: Value(DateTime.now()),
            category: const Value('Kuran'),
          ),
        );
        unlocked = true;
      }
    }
    return (newStreak, newReadCount, unlocked);
  }

  Future<(int, int)> _recordSurahPagesAndBadges({
    required AppDatabase db,
    required SharedPreferences prefs,
    required SureItem surah,
    required String todayStr,
    required bool isDefault,
    required String sfx,
  }) async {
    final readPagesKey = 'TodayReadPages_$todayStr$sfx';
    final curPages = prefs.getInt(readPagesKey) ??
        (isDefault ? prefs.getInt('TodayReadPages_$todayStr') ?? 0 : 0);
    final int span =
        (SurahDataProvider.getSurahEndPage(surah.id) - surah.startPage + 1)
            .clamp(1, 604)
            .toInt();
    final updatedToday = curPages + span;
    await prefs.setInt(readPagesKey, updatedToday);
    if (isDefault) await prefs.setInt('TodayReadPages_$todayStr', updatedToday);

    final totalReadPages = (prefs.getInt('TotalReadQuranPages$sfx') ??
            (isDefault ? prefs.getInt('TotalReadQuranPages') ?? 0 : 0)) +
        span;
    await prefs.setInt('TotalReadQuranPages$sfx', totalReadPages);
    if (isDefault) await prefs.setInt('TotalReadQuranPages', totalReadPages);

    if (totalReadPages >= 1) {
      await unlockBadgeIfNotExists(db, 'quran_first_step', 'Kuran');
    }
    if (totalReadPages >= 10) {
      await unlockBadgeIfNotExists(db, 'quran_10_pages', 'Kuran');
    }
    if (totalReadPages >= 100) {
      await unlockBadgeIfNotExists(db, 'quran_100_pages', 'Kuran');
    }
    return (updatedToday, span);
  }

  void _notifySurahShareReminder(SureItem surah, int totalTodayPages, int span) {
    try {
      ref.read(shareReminderProvider.notifier).setReminder(
        title: '${surah.name} Sûresi Tilaveti',
        subtitle: '$totalTodayPages sayfa okundu 📖',
        type: ShareReminderType.kuran,
        metadata: {
          'name': '${surah.name} Sûresi Tilaveti',
          'category': 'Kur’an',
          'count': totalTodayPages,
          'target': span,
        },
      );
    } catch (e) {
      debugPrint('[gamification_surah_actions_mixin.dart] suppressed error: $e');
    }
  }

  Future<void> unlockBadgeIfNotExists(
    AppDatabase db,
    String badgeId,
    String category,
  ) async {
    final existing = await (db.select(db.unlockedBadges)
          ..where((t) => t.badgeId.equals(badgeId)))
        .getSingleOrNull();
    if (existing == null) {
      await db.into(db.unlockedBadges).insert(
        UnlockedBadgesCompanion.insert(
          badgeId: badgeId,
          unlockedAt: Value(DateTime.now()),
          category: Value(category),
        ),
      );
    }
  }

  Future<void> refreshBadges() async {
    ref.read(badgeRefreshTriggerProvider.notifier).state++;
  }
}
