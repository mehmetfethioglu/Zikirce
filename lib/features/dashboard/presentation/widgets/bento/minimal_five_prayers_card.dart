import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/providers/database_provider.dart';
import '../../../../../core/services/haptic_service.dart';
import '../../../../../core/services/prayer_times_service.dart';
import '../../../../../core/services/prayer_tracking_service.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../../gamification/providers/gamification_providers.dart';
import '../../../../gamification/services/golden_day_service.dart';
import '../../../../namaz_vakitleri/providers/prayer_providers.dart';
import '../../../providers/share_reminder_provider.dart';
import 'minimal_five_prayers_pills.dart';

class MinimalFivePrayersCard extends ConsumerWidget {
  const MinimalFivePrayersCard({super.key});

  static const List<TodayPrayerStatusItem> _fallbackPrayers = [
    TodayPrayerStatusItem(
      prayerName: 'Sabah',
      isCompleted: false,
      kazaCount: 0,
      icon: '🌅',
      badgeColorHex: '#4A90E2',
    ),
    TodayPrayerStatusItem(
      prayerName: 'Öğle',
      isCompleted: false,
      kazaCount: 0,
      icon: '☀️',
      badgeColorHex: '#F5A623',
    ),
    TodayPrayerStatusItem(
      prayerName: 'İkindi',
      isCompleted: false,
      kazaCount: 0,
      icon: '🌤️',
      badgeColorHex: '#F8E71C',
    ),
    TodayPrayerStatusItem(
      prayerName: 'Akşam',
      isCompleted: false,
      kazaCount: 0,
      icon: '🌇',
      badgeColorHex: '#BD10E0',
    ),
    TodayPrayerStatusItem(
      prayerName: 'Yatsı',
      isCompleted: false,
      kazaCount: 0,
      icon: '🌙',
      badgeColorHex: '#9013FE',
    ),
  ];

  String _getPrayerTime(PrayerTimings timings, String prayerName) => switch (prayerName) {
        'Sabah' => timings.fajr,
        'Öğle' => timings.dhuhr,
        'İkindi' => timings.asr,
        'Akşam' => timings.maghrib,
        'Yatsı' => timings.isha,
        _ => '',
      };

  String _localizedPrayerLabel(String prayerName, bool isTurkish) {
    if (isTurkish) return prayerName;
    return switch (prayerName) {
      'Sabah' => 'Fajr',
      'Öğle' => 'Dhuhr',
      'İkindi' => 'Asr',
      'Akşam' => 'Maghrib',
      'Yatsı' => 'Isha',
      _ => prayerName,
    };
  }

  bool _isUpcoming(String prayerName, String? nextName) {
    if (nextName == null) return false;
    if (prayerName == 'Sabah' && (nextName == 'İmsak' || nextName == 'Güneş')) {
      return true;
    }
    return prayerName == nextName;
  }

  void _showTimeNotEnteredSnack(
    BuildContext context,
    String prayerName,
    String timeStr,
    bool isTurkish,
    bool isDark,
  ) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        backgroundColor: isDark ? const Color(0xFF1E293B) : const Color(0xFF334155),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: [
            const Text('⏳', style: TextStyle(fontSize: 18)),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isTurkish
                    ? '$prayerName namazının vakti henüz girmedi${timeStr.isNotEmpty ? ' ($timeStr)' : ''}. Vakti girmeden kılındı olarak işaretlenemez.'
                    : '${_localizedPrayerLabel(prayerName, false)} prayer time has not entered yet${timeStr.isNotEmpty ? ' ($timeStr)' : ''}.',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 12.5),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showRewardSnack(
    BuildContext context, {
    required int transferredGold,
    required bool earnedDiamond,
  }) {
    if (!context.mounted) return;
    if (transferredGold > 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF854D0E),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: Row(
            children: [
              const Text('🪙', style: TextStyle(fontSize: 20)),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  "Tebrikler! Altın Gün'ü tamamladınız. +$transferredGold Altın hesabınıza aktarıldı!",
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    } else if (earnedDiamond) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          backgroundColor: const Color(0xFF065F46),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
          content: const Row(
            children: [
              Text('💎', style: TextStyle(fontSize: 20)),
              SizedBox(width: 10),
              Expanded(
                child: Text(
                  'Tebrikler! Günün 5 vakit namazını tamamlayarak 1 Elmas kazandınız!',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                ),
              ),
            ],
          ),
        ),
      );
    }
  }

  Future<void> _onTapPrayer(
    BuildContext context,
    WidgetRef ref, {
    required TodayPrayerStatusItem item,
    required String timeStr,
    required bool isTimeEntered,
    required bool isDone,
    required int completedCount,
    required bool isDark,
  }) async {
    HapticService.selectionClick();
    final l10n = context.l10n;
    if (!isTimeEntered) {
      _showTimeNotEnteredSnack(context, item.prayerName, timeStr, l10n.isTurkish, isDark);
      return;
    }

    try {
      final db = ref.read(databaseProvider);
      final earnedDiamond = await PrayerTrackingService.toggleTodayPrayer(db, item.prayerName);
      final transferredGold = await GoldenDayService.claimPendingRewardsIfAny(GoldenDayService.getTodayStr());

      ref.invalidate(todayPrayersProvider);
      ref.invalidate(kazaPrayersStreamProvider);
      ref.invalidate(kazaSummaryProvider);
      ref.invalidate(namazStreakProvider);
      ref.invalidate(dailyGoalsStatusProvider);
      ref.read(badgeRefreshTriggerProvider.notifier).state++;

      if (!isDone) {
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
          debugPrint('[MinimalFivePrayersCard] shareReminder error: $e');
        }
      }
      if (context.mounted) {
        _showRewardSnack(context, transferredGold: transferredGold, earnedDiamond: earnedDiamond);
      }
    } catch (e) {
      debugPrint('[MinimalFivePrayersCard] toggleTodayPrayer error: $e');
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final rawPrayers = ref.watch(todayPrayersProvider.select((a) => a.valueOrNull)) ??
        const <TodayPrayerStatusItem>[];
    final timingsVal = ref.watch(prayerTimingsProvider.select((a) => a.valueOrNull));
    final selectedCity = ref.watch(selectedCityProvider);
    final nextPrayerName = ref.watch(nextPrayerInfoProvider.select((i) => i?.name));
    ref.watch(nextPrayerInfoProvider.select((i) => i?.activePrayerIndex));

    final timings = timingsVal ?? PrayerTimesService.calculateOfflinePrayerTimes(selectedCity, DateTime.now());
    final prayers = rawPrayers.isNotEmpty ? rawPrayers : _fallbackPrayers;
    final completedCount = prayers.where((p) => p.isCompleted).length;
    final isAllCompleted = completedCount == 5;

    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAllCompleted
              ? const Color(0xFF10B981).withValues(alpha: 0.4)
              : colors.borderStroke,
          width: isAllCompleted ? 1.2 : 1.0,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.2 : 0.035),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final hasBoundedHeight = constraints.hasBoundedHeight;
          final isCompact = hasBoundedHeight && constraints.maxHeight < 86;
          final prayersRow = Row(
            crossAxisAlignment: hasBoundedHeight ? CrossAxisAlignment.stretch : CrossAxisAlignment.center,
            children: prayers.map((item) {
              final timeStr = _getPrayerTime(timings, item.prayerName);
              final isTimeEntered = PrayerTrackingService.isPrayerTimeEntered(item.prayerName, timings);
              final isDone = isTimeEntered && item.isCompleted;
              return Expanded(
                child: MinimalPrayerPill(
                  key: Key('minimal_prayer_${item.prayerName}'),
                  label: _localizedPrayerLabel(item.prayerName, isTr),
                  timeStr: timeStr,
                  isDone: isDone,
                  isUpcoming: _isUpcoming(item.prayerName, nextPrayerName),
                  isTimeEntered: isTimeEntered,
                  isCompact: isCompact,
                  colors: colors,
                  isDark: isDark,
                  onTap: () => _onTapPrayer(
                    context,
                    ref,
                    item: item,
                    timeStr: timeStr,
                    isTimeEntered: isTimeEntered,
                    isDone: isDone,
                    completedCount: completedCount,
                    isDark: isDark,
                  ),
                  onLongPress: () {
                    HapticService.selectionClick();
                    GoRouter.maybeOf(context)?.go('/namaz');
                  },
                ),
              );
            }).toList(),
          );
          return Padding(
            padding: EdgeInsets.symmetric(horizontal: 7, vertical: isCompact ? 4 : 6),
            child: Column(
              mainAxisSize: hasBoundedHeight ? MainAxisSize.max : MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                MinimalNextPrayerHeader(isCompact: isCompact),
                SizedBox(height: isCompact ? 3 : 4),
                if (hasBoundedHeight) Expanded(child: prayersRow) else prayersRow,
              ],
            ),
          );
        },
      ),
    );
  }
}
