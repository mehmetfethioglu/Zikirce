import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lugat/features/daily_streak/models/daily_streak_model.dart';
import 'package:lugat/features/daily_streak/providers/daily_streak_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Daily Streak - Model & Logic Tests', () {
    test('Standard 7-day cycle has 7 rewards with day 7 chest', () {
      expect(StreakRewardItem.standardCycle.length, 7);
      expect(StreakRewardItem.standardCycle.last.isSpecialChest, isTrue);
      expect(StreakRewardItem.standardCycle.last.coinReward, 500);
      expect(StreakRewardItem.standardCycle.last.seedReward, 150);
    });

    test('dayInCycle maps correctly across multiple weeks', () {
      const state0 = DailyStreakState(currentStreak: 0);
      expect(state0.dayInCycle, 1);

      const state1 = DailyStreakState(currentStreak: 1);
      expect(state1.dayInCycle, 1);

      const state5 = DailyStreakState(currentStreak: 5);
      expect(state5.dayInCycle, 5);

      const state7 = DailyStreakState(currentStreak: 7);
      expect(state7.dayInCycle, 7);

      const state8 = DailyStreakState(currentStreak: 8);
      expect(state8.dayInCycle, 1);

      const state14 = DailyStreakState(currentStreak: 14);
      expect(state14.dayInCycle, 7);

      const state25 = DailyStreakState(currentStreak: 25);
      expect(state25.dayInCycle, 4); // 25 % 7 = 4
    });

    test('isPlayedToday and isClaimedToday check current date string', () {
      final now = DateTime.now();
      final todayStr =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final statePlayed = DailyStreakState(
        currentStreak: 3,
        lastPlayedDate: todayStr,
      );
      expect(statePlayed.isPlayedToday, isTrue);
      expect(statePlayed.isClaimedToday, isFalse);

      final stateClaimed = statePlayed.copyWith(lastClaimedDate: todayStr);
      expect(stateClaimed.isClaimedToday, isTrue);

      const stateYesterday = DailyStreakState(
        currentStreak: 3,
        lastPlayedDate: '2026-01-01',
      );
      expect(stateYesterday.isPlayedToday, isFalse);
    });
  });

  group('Daily Streak - Notifier State Flow Tests', () {
    test('recordPuzzleSolved extends streak and updates maxStreak', () async {
      SharedPreferences.setMockInitialValues({});
      final notifier = DailyStreakNotifier();

      // Wait for initial load
      await Future.delayed(const Duration(milliseconds: 50));
      expect(notifier.state.currentStreak, 0);

      final extendedFirstTime = await notifier.recordPuzzleSolved();
      expect(extendedFirstTime, isTrue);
      expect(notifier.state.currentStreak, 1);
      expect(notifier.state.maxStreak, 1);
      expect(notifier.state.isPlayedToday, isTrue);

      // Solving again on the same day must not increment
      final extendedSecondTime = await notifier.recordPuzzleSolved();
      expect(extendedSecondTime, isFalse);
      expect(notifier.state.currentStreak, 1);
    });

    test('claimTodayReward grants rewards and updates claimed status', () async {
      SharedPreferences.setMockInitialValues({});
      final notifier = DailyStreakNotifier();
      await Future.delayed(const Duration(milliseconds: 50));

      // Cannot claim before playing
      final rewardBeforePlay = await notifier.claimTodayReward();
      expect(rewardBeforePlay, isNull);

      // Play today's puzzle
      await notifier.recordPuzzleSolved();
      expect(notifier.state.isClaimedToday, isFalse);

      // Claim reward
      final claimed = await notifier.claimTodayReward();
      expect(claimed, isNotNull);
      expect(claimed!.day, 1);
      expect(claimed.coinReward, 50);
      expect(notifier.state.isClaimedToday, isTrue);

      // Cannot claim twice on the same day
      final claimAgain = await notifier.claimTodayReward();
      expect(claimAgain, isNull);
    });

    test('Repairing broken streak restores previous streak count', () async {
      SharedPreferences.setMockInitialValues({});
      final notifier = DailyStreakNotifier();
      await Future.delayed(const Duration(milliseconds: 50));

      // Set broken state
      notifier.state = notifier.state.copyWith(
        isBroken: true,
        brokenStreakCount: 12,
        currentStreak: 0,
      );

      final repaired = await notifier.repairStreak();
      expect(repaired, isTrue);
      expect(notifier.state.isBroken, isFalse);
      expect(notifier.state.currentStreak, 13);
      expect(notifier.state.brokenStreakCount, 0);
    });

    test('Freeze shield addition increments count', () async {
      SharedPreferences.setMockInitialValues({});
      final notifier = DailyStreakNotifier();
      await Future.delayed(const Duration(milliseconds: 50));

      final initialShields = notifier.state.streakFreezeCount;
      await notifier.addFreezeShield();
      expect(notifier.state.streakFreezeCount, initialShields + 1);
    });
  });
}
