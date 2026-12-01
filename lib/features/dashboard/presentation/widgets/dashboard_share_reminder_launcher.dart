import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../gamification/services/golden_day_service.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import '../../providers/dashboard_providers.dart';
import '../../providers/share_reminder_provider.dart';
import 'quick_stats_share_preview_modal.dart';
import 'streak_share_preview_modal.dart';

class _DashboardSharePayload {
  final String goalName;
  final String category;
  final String? arabic;
  final int count;
  final int target;
  final bool showCounter;
  final ZikirShareCardTheme theme;

  const _DashboardSharePayload({
    required this.goalName,
    required this.category,
    required this.arabic,
    required this.count,
    required this.target,
    required this.showCounter,
    required this.theme,
  });
}

/// Launches the appropriate share preview modal from the dashboard reminder badge.
abstract final class DashboardShareReminderLauncher {
  static void open(
    BuildContext context,
    WidgetRef ref,
    ShareReminderState reminder,
  ) {
    HapticService.selectionClick();
    if (reminder.hasPendingReminder) {
      ref.read(shareReminderProvider.notifier).clearReminder();
    }

    final streak = ref.read(userStreakStreamProvider).valueOrNull;
    final streakDays = streak?.currentStreak ?? 0;
    final userRank = ref.read(currentUserRankProvider);
    final goalsStatus = ref.read(dailyGoalsStatusProvider).valueOrNull;
    final totalZikirVal = ref.read(totalZikirCountProvider).valueOrNull ?? 0;
    final quickStats = ref.read(quickStatsProvider).valueOrNull;
    final l10n = context.l10n;

    if (reminder.hasPendingReminder &&
        reminder.type == ShareReminderType.streak) {
      StreakSharePreviewModal.show(
        context,
        currentStreak: streakDays,
        bestStreak: streak?.bestStreak ?? 0,
        totalDays: streak?.totalDays ?? 0,
        rankName: userRank.name,
        rankBadge: userRank.badge,
        isGoldCompleted: goalsStatus?.isGoldCompleted ?? false,
        initialTheme: reminder.theme,
      );
      return;
    }

    if (reminder.hasPendingReminder &&
        reminder.type == ShareReminderType.quickStats) {
      QuickStatsSharePreviewModal.show(
        context: context,
        todayZikir: quickStats?.formattedToday ?? '0',
        thisWeekZikir: quickStats?.formattedThisWeek ?? '0',
        dailyAvgZikir: quickStats?.formattedDailyAverage ?? '0',
        totalZikir:
            quickStats?.formattedTotal ?? formatCompactNumber(totalZikirVal),
        quranPages: quickStats?.formattedQuranToday ?? '0',
        rankName: userRank.name,
        rankBadge: userRank.badge,
        initialTheme: reminder.theme,
      );
      return;
    }

    final payload = _resolveZikirPayload(
      reminder: reminder,
      goalsStatus: goalsStatus,
      isTurkish: l10n.isTurkish,
    );

    ZikirSharePreviewModal.show(
      context: context,
      zikirName: payload.goalName,
      arabicText: payload.arabic,
      category: payload.category,
      currentCount: payload.count,
      targetCount: payload.target,
      totalCount: payload.count,
      initialTheme: payload.theme,
      initialShowCounterStats: payload.showCounter,
    );
  }

  static _DashboardSharePayload _resolveZikirPayload({
    required ShareReminderState reminder,
    required DailyGoalsStatus? goalsStatus,
    required bool isTurkish,
  }) {
    String goalName = isTurkish
        ? 'Günlük Zikir & Kalbin Huzuru'
        : 'Daily Dhikr & Peace of Heart';
    String category = 'Zikir';
    String? arabic;
    int count = 33;
    int target = 33;
    bool showCounter = false;
    ZikirShareCardTheme theme = ZikirShareCardTheme.emeraldSufi;

    if (reminder.hasPendingReminder) {
      goalName = reminder.metadata['name'] as String? ??
          (reminder.title.isNotEmpty ? reminder.title : goalName);
      category = reminder.metadata['category'] as String? ??
          categoryForReminderType(reminder.type);
      arabic = reminder.metadata['arabic'] as String?;
      target = reminder.metadata['target'] as int? ?? 33;
      count = reminder.metadata['count'] as int? ?? target;
      showCounter = reminder.type == ShareReminderType.zikir;
      theme = reminder.theme;
    } else if (goalsStatus != null) {
      if (goalsStatus.isGoldCompleted) {
        goalName = 'Altın Gün & İbadette İstikamet';
        category = 'Altın Gün';
        count = goalsStatus.completedGoalsCount;
        target = goalsStatus.totalActiveGoals;
        theme = ZikirShareCardTheme.midnightGold;
      } else if (goalsStatus.isZikirGoalEnabled &&
          goalsStatus.isZikirMet &&
          goalsStatus.todayZikirCount > 0) {
        goalName = 'Günlük Zikir & Kalbin Huzuru';
        category = 'Zikir';
        count = goalsStatus.todayZikirCount;
        target = goalsStatus.zikirGoal;
        showCounter = true;
        theme = ZikirShareCardTheme.emeraldSufi;
      } else if (goalsStatus.isKuranGoalEnabled &&
          goalsStatus.isKuranMet &&
          goalsStatus.todayKuranPages > 0) {
        goalName = 'Kur’an-ı Kerim Tilaveti';
        category = 'Kur’an';
        count = goalsStatus.todayKuranPages;
        target = goalsStatus.kuranGoal;
        theme = ZikirShareCardTheme.fajrDawn;
      } else if (goalsStatus.isPrayersMet) {
        goalName = '5 Vakit Namaz & Secde Huzuru';
        category = 'Namaz';
        count = goalsStatus.completedPrayersCount;
        target = 5;
        theme = ZikirShareCardTheme.turquoiseDome;
      } else if (goalsStatus.isEzberGoalEnabled &&
          goalsStatus.isEzberMet &&
          goalsStatus.todayEzberCount > 0) {
        goalName = 'Ezber & Hafızlık Gayreti';
        category = 'Ezber';
        count = goalsStatus.todayEzberCount;
        target = goalsStatus.ezberGoal;
        theme = ZikirShareCardTheme.royalAmethyst;
      } else if (goalsStatus.isKazaGoalEnabled &&
          goalsStatus.isKazaMet &&
          goalsStatus.todayKazaCount > 0) {
        goalName = 'Kaza Telafisi & İstiğfar';
        category = 'Kaza & Tövbe';
        count = goalsStatus.todayKazaCount;
        target = goalsStatus.kazaGoal;
        theme = ZikirShareCardTheme.roseAmber;
      }
    }

    return _DashboardSharePayload(
      goalName: goalName,
      category: category,
      arabic: arabic,
      count: count,
      target: target,
      showCounter: showCounter,
      theme: theme,
    );
  }

  static String categoryForReminderType(ShareReminderType type) {
    switch (type) {
      case ShareReminderType.prayers:
        return 'Namaz';
      case ShareReminderType.zikir:
        return 'Zikir';
      case ShareReminderType.kuran:
        return 'Kur’an';
      case ShareReminderType.ezber:
        return 'Ezber';
      case ShareReminderType.kaza:
        return 'Kaza & Tövbe';
      case ShareReminderType.goldenDay:
      case ShareReminderType.streak:
        return 'Altın Gün';
      case ShareReminderType.quickStats:
      case ShareReminderType.general:
        return 'Zikir';
    }
  }
}
