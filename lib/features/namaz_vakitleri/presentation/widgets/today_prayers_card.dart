import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/services/prayer_times_service.dart';
import '../../../../core/services/prayer_tracking_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../zikir/presentation/widgets/zikir_share_card_widget.dart';
import '../../../zikir/presentation/widgets/zikir_share_preview_modal.dart';
import '../../providers/prayer_providers.dart';
import 'today_prayer_item_tile.dart';

class TodayPrayersCard extends ConsumerWidget {
  final bool showCountdownHeader;

  const TodayPrayersCard({
    super.key,
    this.showCountdownHeader = false,
  });

  String _getPrayerTime(PrayerTimings? timings, String prayerName) {
    if (timings == null) return '';
    switch (prayerName) {
      case 'Sabah':
        return timings.fajr;
      case 'Öğle':
        return timings.dhuhr;
      case 'İkindi':
        return timings.asr;
      case 'Akşam':
        return timings.maghrib;
      case 'Yatsı':
        return timings.isha;
      default:
        return '';
    }
  }

  bool _isUpcoming(String prayerName, String? nextName) {
    if (nextName == null) return false;
    if (prayerName == 'Sabah' && (nextName == 'İmsak' || nextName == 'Güneş')) return true;
    return prayerName == nextName;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayPrayersAsync = ref.watch(todayPrayersProvider);
    final timingsAsync = ref.watch(prayerTimingsProvider);
    final selectedCity = ref.watch(selectedCityProvider);
    final nextPrayerName = ref.watch(nextPrayerInfoProvider.select((i) => i?.name));
    // Vakit değişiminde kartın anında yeniden değerlendirilmesi için aktif vakit indeksini izle
    ref.watch(nextPrayerInfoProvider.select((i) => i?.activePrayerIndex));
    final nextPrayerTime = showCountdownHeader
        ? ref.watch(nextPrayerInfoProvider.select((i) => i?.time))
        : null;

    final timings = timingsAsync.valueOrNull ??
        PrayerTimesService.calculateOfflinePrayerTimes(selectedCity, DateTime.now());
    final rawPrayers = todayPrayersAsync.valueOrNull ?? [];
    
    // Asla boş kart kalmaması için 5 vakit garantisi
    const fallbackPrayers = [
      TodayPrayerStatusItem(prayerName: 'Sabah', isCompleted: false, kazaCount: 0, icon: '🌅', badgeColorHex: '#4A90E2'),
      TodayPrayerStatusItem(prayerName: 'Öğle', isCompleted: false, kazaCount: 0, icon: '☀️', badgeColorHex: '#F5A623'),
      TodayPrayerStatusItem(prayerName: 'İkindi', isCompleted: false, kazaCount: 0, icon: '🌤️', badgeColorHex: '#F8E71C'),
      TodayPrayerStatusItem(prayerName: 'Akşam', isCompleted: false, kazaCount: 0, icon: '🌇', badgeColorHex: '#BD10E0'),
      TodayPrayerStatusItem(prayerName: 'Yatsı', isCompleted: false, kazaCount: 0, icon: '🌙', badgeColorHex: '#9013FE'),
    ];
    final prayers = rawPrayers.isNotEmpty ? rawPrayers : fallbackPrayers;

    final completedCount = prayers.where((p) => p.isCompleted).length;
    final isAllCompleted = completedCount == 5;

    final String titleText;
    final String subtitleText;

    if (showCountdownHeader && nextPrayerName != null && nextPrayerTime != null) {
      titleText = l10n.isTurkish
          ? '$nextPrayerName Vaktine Kalan'
          : 'Until $nextPrayerName';
      subtitleText = l10n.isTurkish
          ? 'Sonraki Vakit: $nextPrayerTime'
          : 'Next: $nextPrayerTime';
    } else {
      titleText = l10n.isTurkish ? 'Günün 5 Vakit Namazı' : '5 Daily Prayers';
      subtitleText = l10n.isTurkish
          ? '$completedCount / 5 Vakit Tamamlandı'
          : '$completedCount / 5 Completed';
    }


    return Container(
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isAllCompleted
              ? const Color(0xFF10B981).withValues(alpha: 0.35)
              : colors.borderStroke,
          width: isAllCompleted ? 1.2 : 0.8,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.04),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _TodayPrayersCardHeader(
            isAllCompleted: isAllCompleted,
            titleText: titleText,
            subtitleText: subtitleText,
            showCountdownHeader: showCountdownHeader,
            completedCount: completedCount,
            isTurkish: l10n.isTurkish,
            colors: colors,
            isDark: isDark,
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: prayers.map((item) {
              final timeStr = _getPrayerTime(timings, item.prayerName);
              final isUpcoming = _isUpcoming(item.prayerName, nextPrayerName);
              final isTimeEntered = PrayerTrackingService.isPrayerTimeEntered(
                item.prayerName,
                timings,
              );
              return TodayPrayerItemTile(
                item: item,
                timeStr: timeStr,
                isUpcoming: isUpcoming,
                isTimeEntered: isTimeEntered,
                completedCount: completedCount,
                colors: colors,
                isDark: isDark,
              );
            }).toList(),
          ),
        ],
      ),
    );
  }
}

class _TodayPrayersCardHeader extends StatelessWidget {
  final bool isAllCompleted;
  final String titleText;
  final String subtitleText;
  final bool showCountdownHeader;
  final int completedCount;
  final bool isTurkish;
  final AppThemeColors colors;
  final bool isDark;

  const _TodayPrayersCardHeader({
    required this.isAllCompleted,
    required this.titleText,
    required this.subtitleText,
    required this.showCountdownHeader,
    required this.completedCount,
    required this.isTurkish,
    required this.colors,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: (isAllCompleted ? const Color(0xFF10B981) : colors.accent)
                .withValues(alpha: isDark ? 0.2 : 0.12),
            borderRadius: BorderRadius.circular(10),
          ),
          alignment: Alignment.center,
          child: Text(isAllCompleted ? '🎉' : '🕌', style: const TextStyle(fontSize: 17)),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                titleText,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                  letterSpacing: -0.2,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                subtitleText,
                style: TextStyle(
                  fontSize: 11.5,
                  color: colors.secondaryTextAlt,
                  fontWeight: FontWeight.w500,
                ),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        if (showCountdownHeader) ...[
          const SizedBox(width: 8),
          ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 108),
            child: const FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: _PrayerCountdownTickerText(),
            ),
          ),
        ],
        const SizedBox(width: 6),
        InkWell(
          onTap: () {
            HapticService.selectionClick();
            ZikirSharePreviewModal.show(
              context: context,
              zikirName: isTurkish
                  ? '5 Vakit Namaz & Secde Huzuru'
                  : '5 Daily Prayers & Prostration',
              category: 'Namaz',
              currentCount: completedCount,
              targetCount: 5,
              totalCount: completedCount,
              initialTheme: ZikirShareCardTheme.turquoiseDome,
              initialShowCounterStats: false,
            );
          },
          borderRadius: BorderRadius.circular(10),
          child: Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: colors.accent.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(Icons.share_rounded, size: 16, color: colors.accent),
          ),
        ),
      ],
    );
  }
}

class _PrayerCountdownTickerText extends ConsumerWidget {
  const _PrayerCountdownTickerText();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final remainingText = ref.watch(nextPrayerInfoProvider.select((i) => i?.formattedRemaining ?? ''));

    return Text(
      remainingText,
      style: TextStyle(
        fontSize: 22,
        fontWeight: FontWeight.bold,
        color: colors.primaryText,
        letterSpacing: -0.5,
        fontFeatures: const [FontFeature.tabularFigures()],
      ),
    );
  }
}
