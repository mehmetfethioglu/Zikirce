import 'dart:io';
import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/providers/tv_mode_provider.dart';
import '../../../../core/services/battery_optimization_service.dart';
import '../../../../core/services/changelog_service.dart';
import '../../../../core/services/prayer_tracking_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../gamification/services/golden_day_service.dart';
import '../../../namaz_vakitleri/presentation/widgets/bulk_kaza_prompt_dialog.dart';
import '../../../namaz_vakitleri/presentation/widgets/exact_alarm_prompt_sheet.dart';
import '../../../namaz_vakitleri/presentation/widgets/past_days_prayer_dialog.dart';
import '../../../namaz_vakitleri/presentation/widgets/pending_prayer_dialog.dart';
import '../../../namaz_vakitleri/providers/prayer_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../providers/share_reminder_provider.dart';
import '../widgets/bismillah_dashboard_body.dart';
import '../widgets/dashboard_share_reminder_launcher.dart';
import '../widgets/friday_greeting_dialog.dart';
import '../widgets/whats_new_bottom_sheet.dart';

class BismillahDashboardScreen extends ConsumerStatefulWidget {
  const BismillahDashboardScreen({super.key});

  @override
  ConsumerState<BismillahDashboardScreen> createState() =>
      _BismillahDashboardScreenState();
}

class _BismillahDashboardScreenState
    extends ConsumerState<BismillahDashboardScreen> {
  bool _hasCheckedPendingPrayers = false;

  @override
  void initState() {
    super.initState();
    _initPrayerTrackingAndNotifications();
  }

  void _initPrayerTrackingAndNotifications() {
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted || _hasCheckedPendingPrayers) return;
      _hasCheckedPendingPrayers = true;

      try {
        final shouldShowChangelog = await ChangelogService.shouldShowWhatsNew();
        if (shouldShowChangelog && mounted) {
          await WhatsNewBottomSheet.show(context);
        }
      } catch (e) {
        debugPrint('[BismillahDashboard] Error checking changelog: $e');
      }

      if (mounted &&
          !TvModeService.isHardwareTv &&
          !ref.read(isTvModeProvider)) {
        try {
          final openedFeedback = await FridayGreetingDialog.showIfNeeded(context);
          if (openedFeedback) return;
        } catch (e) {
          debugPrint('[BismillahDashboard] Error showing Friday greeting: $e');
        }
      }

      if (mounted) {
        await _triggerPastDaysConfirmationFlow();
        if (mounted) {
          await _checkExactAlarmPermissionIfNeeded();
        }
      }
    });
  }

  Future<void> _triggerPastDaysConfirmationFlow() async {
    try {
      final db = ref.read(databaseProvider);
      final checkResult = await PrayerTrackingService.getPastUnansweredDays(db);

      if (!mounted) return;

      if (checkResult.recentDays.isNotEmpty) {
        for (final pastDay in checkResult.recentDays) {
          if (!mounted) break;
          final saved = await PastDaysPrayerDialog.show(context, day: pastDay);
          if (saved == false) {
            break;
          }
        }
      }

      if (mounted) {
        final recheck = await PrayerTrackingService.getPastUnansweredDays(db);
        if (recheck.olderDates.isNotEmpty && mounted) {
          await BulkKazaPromptDialog.show(
            context,
            olderDates: recheck.olderDates,
          );
        }
      }

      if (mounted) {
        final timings = await ref.read(prayerTimingsProvider.future);
        if (mounted) {
          final unansweredToday =
              await PrayerTrackingService.checkUnansweredPrayerForToday(
            db,
            timings,
          );
          if (unansweredToday != null && mounted) {
            PendingPrayerDialog.show(
              context,
              prayerName: unansweredToday.prayerName,
              dateStr: unansweredToday.dateStr,
            );
          }
        }
      }

      ref.invalidate(pendingPastDaysProvider);
      ref.invalidate(todayPrayersProvider);
      ref.invalidate(kazaPrayersStreamProvider);
      ref.invalidate(kazaSummaryProvider);
      ref.invalidate(namazStreakProvider);
    } catch (e) {
      debugPrint(
        '[BismillahDashboard] Error in past days confirmation flow: $e',
      );
    }
  }

  Future<void> _checkExactAlarmPermissionIfNeeded() async {
    if (!Platform.isAndroid) return;
    try {
      final prefs = await SharedPreferences.getInstance();
      final alreadyPrompted = prefs.getBool('ExactAlarmPromptShown') ?? false;
      if (alreadyPrompted) return;

      final canExact = await BatteryOptimizationService.canScheduleExactAlarms();
      if (!canExact) {
        await prefs.setBool('ExactAlarmPromptShown', true);
        if (mounted) {
          await ExactAlarmPromptSheet.show(context);
        }
      }
    } catch (e) {
      debugPrint(
        '[BismillahDashboard] Error checking exact alarm permission: $e',
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final goalsStatus = ref.watch(
      dailyGoalsStatusProvider.select((a) => a.valueOrNull),
    );
    final pendingPastResult = ref.watch(
      pendingPastDaysProvider.select((a) => a.valueOrNull),
    );

    ref.listen<AsyncValue<DailyGoalsStatus>>(
      dailyGoalsStatusProvider,
      (prev, next) {
        final status = next.valueOrNull;
        if (status != null) {
          ref.read(shareReminderProvider.notifier).syncWithDailyGoals(status);
        }
      },
    );

    final shareReminder = ref.watch(shareReminderProvider);
    final isShareCardsEnabled = ref.watch(
      userSettingsProvider.select((s) => s.isShareCardsEnabled),
    );
    final hasCompletedAnyGoal = (goalsStatus?.completedGoalsCount ?? 0) > 0;
    final hasShareBadge =
        (shareReminder.hasPendingReminder || hasCompletedAnyGoal) &&
            isShareCardsEnabled;
    final isGoldGoalState = (goalsStatus?.isGoldCompleted ?? false) ||
        (shareReminder.hasPendingReminder &&
            shareReminder.type == ShareReminderType.goldenDay);
    final badgePrimaryColor =
        isGoldGoalState ? const Color(0xFFF59E0B) : colors.accent;
    final badgeSecondaryColor =
        isGoldGoalState ? const Color(0xFFD97706) : const Color(0xFF0D9488);

    final layout = FoldableLayoutInfo.of(context);
    final rawBottomInset = MediaQuery.paddingOf(context).bottom;
    final bottomClearance = layout.useNavigationRail
        ? (rawBottomInset + 16.0)
        : (rawBottomInset > 0 ? (rawBottomInset + 10.0) : 12.0);
    const topPad = 8.0;
    final recentPendingCount =
        pendingPastResult?.hasRecent == true
            ? pendingPastResult!.recentDays.length
            : 0;
    final hasPendingBanner = recentPendingCount > 0;
    final textScale = MediaQuery.textScalerOf(context).scale(1.0).clamp(1.0, 1.35);
    final minCanvasHeight = (hasPendingBanner ? 640.0 : 584.0) * textScale;
    final maxCanvasHeight = math.max(minCanvasHeight, 840.0);
    final compactHorizontalPad = layout.isNarrowCoverScreen ? 12.0 : 16.0;

    return Scaffold(
      backgroundColor: colors.pageBackground,
      body: SafeArea(
        bottom: false,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final availableHeight =
                constraints.maxHeight - topPad - bottomClearance;

            if (layout.supportsTwoPaneHorizontal) {
              final minTwoPaneHeight =
                  (hasPendingBanner ? 520.0 : 470.0) * textScale;
              final maxTwoPaneHeight = math.max(minTwoPaneHeight, 900.0);
              final fitsTwoPane = availableHeight >= minTwoPaneHeight;
              final twoPaneCanvasHeight = fitsTwoPane
                  ? availableHeight.clamp(minTwoPaneHeight, maxTwoPaneHeight)
                  : minTwoPaneHeight;

              return BismillahDashboardTwoPaneBody(
                fitsTwoPane: fitsTwoPane,
                recentPendingDaysCount: recentPendingCount,
                hasShareBadge: hasShareBadge,
                badgePrimaryColor: badgePrimaryColor,
                badgeSecondaryColor: badgeSecondaryColor,
                twoPaneCanvasHeight: twoPaneCanvasHeight,
                topPad: topPad,
                bottomClearance: bottomClearance,
                gap: (twoPaneCanvasHeight * 0.015).clamp(6.0, 12.0),
                onTriggerPastDaysFlow: _triggerPastDaysConfirmationFlow,
                onOpenShareReminder: () => DashboardShareReminderLauncher.open(
                  context,
                  ref,
                  shareReminder,
                ),
              );
            }

            final fitsViewport = availableHeight >= minCanvasHeight;
            final canvasHeight = fitsViewport
                ? availableHeight.clamp(minCanvasHeight, maxCanvasHeight)
                : minCanvasHeight;

            return BismillahDashboardCompactBody(
              fitsViewport: fitsViewport,
              recentPendingDaysCount: recentPendingCount,
              hasShareBadge: hasShareBadge,
              badgePrimaryColor: badgePrimaryColor,
              badgeSecondaryColor: badgeSecondaryColor,
              canvasHeight: canvasHeight,
              compactHorizontalPad: compactHorizontalPad,
              topPad: topPad,
              bottomClearance: bottomClearance,
              gap: (canvasHeight * 0.012).clamp(6.0, 10.0),
              onTriggerPastDaysFlow: _triggerPastDaysConfirmationFlow,
              onOpenShareReminder: () => DashboardShareReminderLauncher.open(
                context,
                ref,
                shareReminder,
              ),
            );
          },
        ),
      ),
    );
  }
}
