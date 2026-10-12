import 'dart:math';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/daily_streak_model.dart';

final dailyStreakProvider =
    StateNotifierProvider<DailyStreakNotifier, DailyStreakState>((ref) {
  return DailyStreakNotifier();
});

class DailyStreakNotifier extends StateNotifier<DailyStreakState> {
  static const _keyCurrentStreak = 'daily_streak_current';
  static const _keyMaxStreak = 'daily_streak_max';
  static const _keyLastPlayed = 'daily_streak_last_played';
  static const _keyLastClaimed = 'daily_streak_last_claimed';
  static const _keyFreezes = 'daily_streak_freezes';
  static const _keyBrokenCount = 'daily_streak_broken_count';
  static const _keyIsBroken = 'daily_streak_is_broken';

  DailyStreakNotifier() : super(const DailyStreakState()) {
    _loadState();
  }

  static String _formatDate(DateTime dt) {
    return '${dt.year.toString().padLeft(4, '0')}-${dt.month.toString().padLeft(2, '0')}-${dt.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();

    final currentStreak = prefs.getInt(_keyCurrentStreak) ?? 0;
    final maxStreak = prefs.getInt(_keyMaxStreak) ?? 0;
    final lastPlayed = prefs.getString(_keyLastPlayed);
    final lastClaimed = prefs.getString(_keyLastClaimed);
    final freezes = prefs.getInt(_keyFreezes) ?? 1;
    final brokenCount = prefs.getInt(_keyBrokenCount) ?? 0;
    final isBroken = prefs.getBool(_keyIsBroken) ?? false;

    var newState = DailyStreakState(
      currentStreak: currentStreak,
      maxStreak: maxStreak,
      lastPlayedDate: lastPlayed,
      lastClaimedDate: lastClaimed,
      streakFreezeCount: freezes,
      brokenStreakCount: brokenCount,
      isBroken: isBroken,
    );

    // Evaluate date differences on launch
    if (lastPlayed != null && currentStreak > 0 && !isBroken) {
      final todayDt = DateTime.now();
      final todayDate = DateTime(todayDt.year, todayDt.month, todayDt.day);
      final lastParts = lastPlayed.split('-');
      if (lastParts.length == 3) {
        final lastDt = DateTime(
          int.parse(lastParts[0]),
          int.parse(lastParts[1]),
          int.parse(lastParts[2]),
        );
        final diffDays = todayDate.difference(lastDt).inDays;

        if (diffDays > 1) {
          // Missed at least 1 calendar day
          if (freezes > 0) {
            // Auto-consume 1 Freeze Shield
            final remainingFreezes = freezes - 1;
            final yesterday = todayDate.subtract(const Duration(days: 1));
            final yesterdayStr = _formatDate(yesterday);

            newState = newState.copyWith(
              streakFreezeCount: remainingFreezes,
              lastPlayedDate: yesterdayStr,
              wasFreezeUsedToday: true,
            );
            await prefs.setInt(_keyFreezes, remainingFreezes);
            await prefs.setString(_keyLastPlayed, yesterdayStr);
          } else {
            // Streak is broken
            newState = newState.copyWith(
              isBroken: true,
              brokenStreakCount: currentStreak,
              currentStreak: 0,
            );
            await prefs.setBool(_keyIsBroken, true);
            await prefs.setInt(_keyBrokenCount, currentStreak);
            await prefs.setInt(_keyCurrentStreak, 0);
          }
        }
      }
    }

    state = newState;
  }

  /// Call when player completes any word puzzle.
  /// Returns `true` if this was the first puzzle solved today and streak was extended.
  Future<bool> recordPuzzleSolved() async {
    final today = _formatDate(DateTime.now());

    if (state.lastPlayedDate == today) {
      // Already recorded for today
      return false;
    }

    final prefs = await SharedPreferences.getInstance();
    final newStreak = state.isBroken ? 1 : (state.currentStreak + 1);
    final newMax = max(newStreak, state.maxStreak);

    state = state.copyWith(
      currentStreak: newStreak,
      maxStreak: newMax,
      lastPlayedDate: today,
      isBroken: false,
      brokenStreakCount: 0,
      wasFreezeUsedToday: false,
    );

    await prefs.setInt(_keyCurrentStreak, newStreak);
    await prefs.setInt(_keyMaxStreak, newMax);
    await prefs.setString(_keyLastPlayed, today);
    await prefs.setBool(_keyIsBroken, false);
    await prefs.setInt(_keyBrokenCount, 0);

    return true;
  }

  /// Claim today's streak reward.
  /// Returns the reward item claimed, or null if cannot claim.
  Future<StreakRewardItem?> claimTodayReward() async {
    final today = _formatDate(DateTime.now());

    if (state.isClaimedToday || !state.isPlayedToday) {
      return null;
    }

    final reward = state.todayReward;
    final prefs = await SharedPreferences.getInstance();

    var newFreezes = state.streakFreezeCount;
    if (reward.hasShieldReward) {
      newFreezes += 1;
      await prefs.setInt(_keyFreezes, newFreezes);
    }

    state = state.copyWith(
      lastClaimedDate: today,
      streakFreezeCount: newFreezes,
    );

    await prefs.setString(_keyLastClaimed, today);
    return reward;
  }

  /// Restores a broken streak.
  Future<bool> repairStreak() async {
    if (!state.isBroken || state.brokenStreakCount <= 0) return false;

    final prefs = await SharedPreferences.getInstance();
    final today = _formatDate(DateTime.now());
    final restoredStreak = state.brokenStreakCount + 1;
    final newMax = max(restoredStreak, state.maxStreak);

    state = state.copyWith(
      currentStreak: restoredStreak,
      maxStreak: newMax,
      lastPlayedDate: today,
      isBroken: false,
      brokenStreakCount: 0,
    );

    await prefs.setInt(_keyCurrentStreak, restoredStreak);
    await prefs.setInt(_keyMaxStreak, newMax);
    await prefs.setString(_keyLastPlayed, today);
    await prefs.setBool(_keyIsBroken, false);
    await prefs.setInt(_keyBrokenCount, 0);

    return true;
  }

  /// Adds a freeze shield.
  Future<void> addFreezeShield() async {
    final prefs = await SharedPreferences.getInstance();
    final newCount = state.streakFreezeCount + 1;
    state = state.copyWith(streakFreezeCount: newCount);
    await prefs.setInt(_keyFreezes, newCount);
  }
}
