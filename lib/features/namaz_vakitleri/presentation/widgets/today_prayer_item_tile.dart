import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/providers/database_provider.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/prayer_tracking_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../dashboard/providers/share_reminder_provider.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../gamification/services/golden_day_service.dart';
import '../../providers/prayer_providers.dart';

class TodayPrayerItemTile extends ConsumerWidget {
  final TodayPrayerStatusItem item;
  final String timeStr;
  final bool isUpcoming;
  final bool isTimeEntered;
  final int completedCount;
  final AppThemeColors colors;
  final bool isDark;

  const TodayPrayerItemTile({
    super.key,
    required this.item,
    required this.timeStr,
    required this.isUpcoming,
    required this.isTimeEntered,
    required this.completedCount,
    required this.colors,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isDone = isTimeEntered && item.isCompleted;

    return Expanded(
      child: GestureDetector(
        onTap: () => _onTap(context, ref, isDone),
        child: Container(
          margin: const EdgeInsets.symmetric(horizontal: 2.5),
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 3),
          decoration: BoxDecoration(
            color: isDone
                ? (isDark ? const Color(0xFF064E3B) : const Color(0xFFD1FAE5))
                    .withValues(alpha: 0.6)
                : (isUpcoming
                    ? colors.accent.withValues(alpha: isDark ? 0.12 : 0.08)
                    : colors.pageBackground),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: isDone
                  ? (isDark ? const Color(0xFF34D399) : const Color(0xFF10B981))
                  : (isUpcoming
                      ? colors.accent.withValues(alpha: 0.6)
                      : colors.borderStroke),
              width: isDone || isUpcoming ? 1.2 : 0.8,
            ),
          ),
          child: Column(
            children: [
              Opacity(
                opacity: isTimeEntered ? 1.0 : 0.48,
                child: Text(item.icon, style: const TextStyle(fontSize: 17)),
              ),
              const SizedBox(height: 4),
              Text(
                item.prayerName,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: isDone
                      ? (isDark
                          ? const Color(0xFF34D399)
                          : const Color(0xFF065F46))
                      : (isTimeEntered
                          ? colors.primaryText
                          : colors.secondaryTextAlt.withValues(alpha: 0.7)),
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              if (timeStr.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  timeStr,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: isUpcoming ? FontWeight.bold : FontWeight.w500,
                    color: isUpcoming ? colors.accent : colors.secondaryTextAlt,
                  ),
                ),
              ],
              const SizedBox(height: 6),
              _PrayerStatusCircle(
                isDone: isDone,
                isTimeEntered: isTimeEntered,
                isUpcoming: isUpcoming,
                isDark: isDark,
                colors: colors,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _onTap(BuildContext context, WidgetRef ref, bool isDone) async {
    HapticService.selectionClick();
    if (!isTimeEntered) {
      _showNotEnteredSnackBar(context);
      return;
    }

    final db = ref.read(databaseProvider);
    final earnedDiamond =
        await PrayerTrackingService.toggleTodayPrayer(db, item.prayerName);
    final todayStr = GoldenDayService.getTodayStr();
    final transferredGold =
        await GoldenDayService.claimPendingRewardsIfAny(todayStr);

    ref.invalidate(todayPrayersProvider);
    ref.invalidate(kazaPrayersStreamProvider);
    ref.invalidate(kazaSummaryProvider);
    ref.invalidate(namazStreakProvider);
    ref.invalidate(dailyGoalsStatusProvider);
    ref.read(badgeRefreshTriggerProvider.notifier).state++;

    if (!isDone) {
      _pushPrayerShareReminder(ref);
    }
    if (!context.mounted) return;
    _showRewardFeedbackIfNeeded(context, transferredGold, earnedDiamond);
  }

  void _showNotEnteredSnackBar(BuildContext context) {
    if (!context.mounted) return;
    final l10n = context.l10n;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor:
            isDark ? const Color(0xFF1E293B) : const Color(0xFF334155),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            const Text('⏳', style: TextStyle(fontSize: 20)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                l10n.isTurkish
                    ? '${item.prayerName} namazının vakti henüz girmedi${timeStr.isNotEmpty ? ' ($timeStr)' : ''}. Vakti girmeden kılındı olarak işaretlenemez.'
                    : '${item.prayerName} prayer time has not entered yet${timeStr.isNotEmpty ? ' ($timeStr)' : ''}. It cannot be marked as completed before its time.',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 12.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _pushPrayerShareReminder(WidgetRef ref) {
    try {
      ref.read(shareReminderProvider.notifier).setReminder(
            title: '${item.prayerName} Namazı & Secde Huzuru',
            subtitle: '${completedCount + 1} / 5 vakit kılındı 🕌',
            type: ShareReminderType.prayers,
            metadata: {
              'name': '5 Vakit Namaz & Secde Huzuru',
              'category': 'Namaz',
              'count': completedCount + 1,
              'target': 5,
            },
          );
    } catch (e) {
      debugPrint('[today_prayer_item_tile.dart] suppressed error: $e');
    }
  }

  void _showRewardFeedbackIfNeeded(
    BuildContext context,
    int transferredGold,
    bool earnedDiamond,
  ) {
    if (transferredGold > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF854D0E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              const Text('🪙', style: TextStyle(fontSize: 22)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tebrikler! Yatsı namazını kılarak Altın Gün\'ü tamamladınız. Sandıktan kazandığınız +$transferredGold Altın hesabınıza aktarıldı!',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
      return;
    }
    if (earnedDiamond) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF065F46),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: const Row(
            children: [
              Text('💎', style: TextStyle(fontSize: 22)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tebrikler! Günün 5 vakit namazını tamamlayarak 1 Elmas kazandınız!',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }
}

class _PrayerStatusCircle extends StatelessWidget {
  final bool isDone;
  final bool isTimeEntered;
  final bool isUpcoming;
  final bool isDark;
  final AppThemeColors colors;

  const _PrayerStatusCircle({
    required this.isDone,
    required this.isTimeEntered,
    required this.isUpcoming,
    required this.isDark,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 20,
      height: 20,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDone
            ? (isDark ? const Color(0xFF10B981) : const Color(0xFF059669))
            : (!isTimeEntered
                ? colors.secondaryTextAlt.withValues(alpha: 0.08)
                : Colors.transparent),
        border: Border.all(
          color: isDone
              ? Colors.transparent
              : (isUpcoming
                  ? colors.accent.withValues(alpha: 0.7)
                  : colors.secondaryTextAlt
                      .withValues(alpha: isTimeEntered ? 0.4 : 0.25)),
          width: 1.5,
        ),
      ),
      alignment: Alignment.center,
      child: isDone
          ? const Icon(Icons.check_rounded, size: 13, color: Colors.white)
          : (!isTimeEntered
              ? Icon(
                  Icons.schedule_rounded,
                  size: 11,
                  color: isUpcoming
                      ? colors.accent.withValues(alpha: 0.85)
                      : colors.secondaryTextAlt.withValues(alpha: 0.55),
                )
              : null),
    );
  }
}
