import 'package:flutter/material.dart';
import '../../../../core/layout/foldable_two_pane.dart';
import 'bento/bento_daily_zikir_card.dart';
import 'bento/bento_home_action_cards.dart';
import 'bento/bento_streak_rhythm_card.dart';
import 'bento/home_quick_access_ribbon.dart';
import 'bento/last_7_days_activity_trend_card.dart';
import 'bento/minimal_five_prayers_card.dart';
import 'bento/minimal_home_header.dart';
import 'pending_past_prayers_banner.dart';

class BismillahDashboardTwoPaneBody extends StatelessWidget {
  final bool fitsTwoPane;
  final int recentPendingDaysCount;
  final bool hasShareBadge;
  final Color badgePrimaryColor;
  final Color badgeSecondaryColor;
  final double twoPaneCanvasHeight;
  final double topPad;
  final double bottomClearance;
  final double gap;
  final VoidCallback onTriggerPastDaysFlow;
  final VoidCallback onOpenShareReminder;

  const BismillahDashboardTwoPaneBody({
    super.key,
    required this.fitsTwoPane,
    required this.recentPendingDaysCount,
    required this.hasShareBadge,
    required this.badgePrimaryColor,
    required this.badgeSecondaryColor,
    required this.twoPaneCanvasHeight,
    required this.topPad,
    required this.bottomClearance,
    required this.gap,
    required this.onTriggerPastDaysFlow,
    required this.onOpenShareReminder,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: fitsTwoPane
          ? const ClampingScrollPhysics()
          : const BouncingScrollPhysics(),
      child: SizedBox(
        height: twoPaneCanvasHeight + topPad + bottomClearance,
        child: FoldableTwoPane(
          key: const Key('dashboard_two_pane'),
          axis: FoldableSplitAxis.horizontal,
          paneProportion: 0.48,
          paneSpacing: 16.0,
          padding: EdgeInsets.fromLTRB(16, topPad, 16, bottomClearance),
          startPane: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (recentPendingDaysCount > 0) ...[
                PendingPastPrayersBanner(
                  count: recentPendingDaysCount,
                  onTap: onTriggerPastDaysFlow,
                ),
                SizedBox(height: gap),
              ],
              Expanded(
                flex: 28,
                child: MinimalHomeHeader(
                  hasShareBadge: hasShareBadge,
                  badgePrimaryColor: badgePrimaryColor,
                  badgeSecondaryColor: badgeSecondaryColor,
                  onOpenShareReminder: onOpenShareReminder,
                ),
              ),
              SizedBox(height: gap),
              HomeQuickAccessRibbon(compact: twoPaneCanvasHeight < 520),
              SizedBox(height: gap),
              const Expanded(flex: 34, child: MinimalFivePrayersCard()),
              SizedBox(height: gap),
              const Expanded(
                flex: 30,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(child: BentoDailyZikirCard()),
                    SizedBox(width: 10),
                    Expanded(child: BentoStreakRhythmCard()),
                  ],
                ),
              ),
            ],
          ),
          endPane: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Expanded(
                flex: 52,
                child: FavoriteZikirsCarouselCard(),
              ),
              SizedBox(height: gap),
              const Expanded(
                flex: 48,
                child: Last7DaysActivityTrendCard(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class BismillahDashboardCompactBody extends StatelessWidget {
  final bool fitsViewport;
  final int recentPendingDaysCount;
  final bool hasShareBadge;
  final Color badgePrimaryColor;
  final Color badgeSecondaryColor;
  final double canvasHeight;
  final double compactHorizontalPad;
  final double topPad;
  final double bottomClearance;
  final double gap;
  final VoidCallback onTriggerPastDaysFlow;
  final VoidCallback onOpenShareReminder;

  const BismillahDashboardCompactBody({
    super.key,
    required this.fitsViewport,
    required this.recentPendingDaysCount,
    required this.hasShareBadge,
    required this.badgePrimaryColor,
    required this.badgeSecondaryColor,
    required this.canvasHeight,
    required this.compactHorizontalPad,
    required this.topPad,
    required this.bottomClearance,
    required this.gap,
    required this.onTriggerPastDaysFlow,
    required this.onOpenShareReminder,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: fitsViewport
          ? const ClampingScrollPhysics()
          : const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(
        compactHorizontalPad,
        topPad,
        compactHorizontalPad,
        bottomClearance,
      ),
      child: SizedBox(
        height: canvasHeight,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (recentPendingDaysCount > 0) ...[
              PendingPastPrayersBanner(
                count: recentPendingDaysCount,
                onTap: onTriggerPastDaysFlow,
              ),
              SizedBox(height: gap),
            ],
            Expanded(
              flex: 14,
              child: MinimalHomeHeader(
                hasShareBadge: hasShareBadge,
                badgePrimaryColor: badgePrimaryColor,
                badgeSecondaryColor: badgeSecondaryColor,
                onOpenShareReminder: onOpenShareReminder,
              ),
            ),
            SizedBox(height: gap),
            HomeQuickAccessRibbon(compact: canvasHeight < 660),
            SizedBox(height: gap),
            const Expanded(flex: 17, child: MinimalFivePrayersCard()),
            SizedBox(height: gap),
            const Expanded(
              flex: 15,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(child: BentoDailyZikirCard()),
                  SizedBox(width: 10),
                  Expanded(child: BentoStreakRhythmCard()),
                ],
              ),
            ),
            SizedBox(height: gap),
            const Expanded(flex: 29, child: FavoriteZikirsCarouselCard()),
            SizedBox(height: gap),
            const Expanded(flex: 25, child: Last7DaysActivityTrendCard()),
          ],
        ),
      ),
    );
  }
}
