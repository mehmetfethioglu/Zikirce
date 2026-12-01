import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/session/user_session.dart';
import '../../../../core/utils/pref_utils.dart';
import '../../gamification/services/daily_streak_service.dart';

class MushafFreeReadingSyncResult {
  final int newTodayPages;
  final int kuranGoal;
  final bool goalNewlyClaimed;

  const MushafFreeReadingSyncResult({
    required this.newTodayPages,
    required this.kuranGoal,
    required this.goalNewlyClaimed,
  });
}

class MushafSessionRepository {
  const MushafSessionRepository();

  Future<void> saveIndependentLastPage(int safePage) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt('mushaf_independent_last_page', safePage.clamp(1, 605));
    } catch (e) {
      debugPrint('[mushaf_session_repository.dart] suppressed error: $e');
    }
  }

  Future<MushafFreeReadingSyncResult> recordFreeReadingProgress({
    required int delta,
    required String sessionId,
    required AppDatabase db,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final isDefault = sessionId == UserSession.defaultSessionId;
    final sfx = isDefault ? '' : '_$sessionId';
    final now = DateTime.now();
    final todayStr =
        '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

    final curTodayKey = isDefault
        ? 'TodayReadPages_$todayStr'
        : 'TodayReadPages_${todayStr}_$sessionId';
    final curToday = prefs.getInt(curTodayKey) ?? 0;
    final newTodayPages = curToday + delta;
    await prefs.setInt(curTodayKey, newTodayPages);
    if (isDefault) {
      await prefs.setInt('TodayReadPages_$todayStr', newTodayPages);
    }

    final totalKey = isDefault
        ? 'TotalReadQuranPages'
        : 'TotalReadQuranPages_$sessionId';
    final curTotal = prefs.getInt(totalKey) ??
        (isDefault ? prefs.getInt('TotalReadQuranPages') ?? 0 : 0);
    await prefs.setInt(totalKey, curTotal + delta);
    if (isDefault) {
      await prefs.setInt('TotalReadQuranPages', curTotal + delta);
    }

    await prefs.setString('LastReadDate$sfx', todayStr);
    if (isDefault) {
      await prefs.setString('LastReadDate', todayStr);
      await prefs.setString('last_read_date', todayStr);
    }

    await DailyStreakService.recordDailyActivity(db);

    final kuranGoal = PrefUtils.getIntFromKeys(
      prefs,
      ['DailyQuranGoal$sfx', 'KuranDailyGoal$sfx', 'DailyQuranGoal', 'KuranDailyGoal'],
      5,
    );
    final claimedQuranGoalKey = 'DailyQuranRewardClaimed_$todayStr$sfx';
    final alreadyClaimedQuran = prefs.getBool(claimedQuranGoalKey) ??
        (isDefault ? prefs.getBool('DailyQuranRewardClaimed_$todayStr') ?? false : false);
    var goalNewlyClaimed = false;
    if (!alreadyClaimedQuran && newTodayPages >= kuranGoal) {
      await prefs.setBool(claimedQuranGoalKey, true);
      if (isDefault) {
        await prefs.setBool('DailyQuranRewardClaimed_$todayStr', true);
      }
      goalNewlyClaimed = true;
    }

    return MushafFreeReadingSyncResult(
      newTodayPages: newTodayPages,
      kuranGoal: kuranGoal,
      goalNewlyClaimed: goalNewlyClaimed,
    );
  }
}

final mushafSessionRepositoryProvider = Provider<MushafSessionRepository>((ref) {
  return const MushafSessionRepository();
});
