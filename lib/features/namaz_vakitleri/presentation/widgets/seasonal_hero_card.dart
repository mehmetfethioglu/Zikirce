import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/models/religious_calendar_models.dart';
import '../../providers/prayer_providers.dart';
import '../../providers/spiritual_calendar_providers.dart';
import 'seasonal_hero_actions.dart';

/// Döneme göre (Normal / Üç Aylar / Ramazan) otomatik şekillenen mevsimsel Hero kartı.
class SeasonalHeroCard extends ConsumerWidget {
  final VoidCallback? onOpenImsakiye;
  final VoidCallback? onJumpToRamadanTab;

  const SeasonalHeroCard({
    super.key,
    this.onOpenImsakiye,
    this.onJumpToRamadanTab,
  });

  static String formatShortDate(DateTime d, bool isTr) {
    const tr = [
      '', 'Oca', 'Şub', 'Mar', 'Nis', 'May', 'Haz',
      'Tem', 'Ağu', 'Eyl', 'Eki', 'Kas', 'Ara',
    ];
    const en = [
      '', 'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${d.day} ${isTr ? tr[d.month] : en[d.month]} ${d.year}';
  }

  ({String pill, String headline, String subline, Color badgeColor})
      _resolveHeroCopy({
    required SpiritualCalendarOverview overview,
    required String? fajr,
    required String? maghrib,
    required String? nextName,
    required String? nextRemaining,
    required bool isTr,
    required Color defaultAccent,
  }) {
    final isRamadan = overview.seasonKind == SpiritualSeasonKind.ramadan;
    final isThreeMonths =
        overview.seasonKind == SpiritualSeasonKind.threeMonths;
    final nextDay = overview.nextReligiousDay;
    final daysLeft = overview.daysUntilNextReligiousDay;

    if (isRamadan) {
      final ram = overview.ramadanStatus;
      return (
        pill: isTr
            ? 'RAMAZAN • ${ram.currentDay}. GÜN'
            : 'RAMADAN • DAY ${ram.currentDay}',
        headline: isTr
            ? 'İmsak ${fajr ?? "--:--"}  •  İftar ${maghrib ?? "--:--"}'
            : 'Suhoor ${fajr ?? "--:--"}  •  Iftar ${maghrib ?? "--:--"}',
        subline: (nextName != null && nextRemaining != null)
            ? (isTr
                ? '$nextName vaktine $nextRemaining'
                : '$nextName in $nextRemaining')
            : overview.hijriDate.format(isTurkish: isTr),
        badgeColor: const Color(0xFF10B981),
      );
    }

    if (isThreeMonths) {
      final tm = overview.threeMonthsStatus;
      final mName = switch (tm.currentMonthIndex) {
        1 => isTr ? 'Recep Ayı' : 'Month of Rajab',
        2 => isTr ? 'Şaban Ayı' : 'Month of Sha\'ban',
        _ => isTr ? 'Üç Aylar' : 'Three Months',
      };
      final displayTitle = overview.combinedNextTitle(isTr);
      final tonightSuffix = overview.isSpecialDayTonight
          ? (isTr ? ' • BU GECE' : ' • TONIGHT')
          : '';
      return (
        pill: isTr
            ? '$mName • ${tm.dayInSeason}/${tm.totalSeasonDays}. Gün$tonightSuffix'
            : '$mName • Day ${tm.dayInSeason}/${tm.totalSeasonDays}$tonightSuffix',
        headline: daysLeft == 0
            ? (isTr
                ? '${nextDay.emoji} Bugün $displayTitle'
                : '${nextDay.emoji} Today: $displayTitle')
            : (isTr
                ? '${nextDay.emoji} $displayTitle — $daysLeft Gün Kaldı'
                : '${nextDay.emoji} $displayTitle in $daysLeft Days'),
        subline:
            '${formatShortDate(nextDay.date, isTr)} • ${nextDay.hijriLabel(isTr)}',
        badgeColor: const Color(0xFFD4A574),
      );
    }

    final displayTitle = overview.combinedNextTitle(isTr);
    return (
      pill: overview.isSpecialDayTonight
          ? (isTr ? 'BU GECE MÜBAREK' : 'BLESSED TONIGHT')
          : (isTr ? 'YAKLAŞAN MÜBAREK GÜN' : 'UPCOMING SACRED DAY'),
      headline: daysLeft == 0
          ? (isTr
              ? '${nextDay.emoji} Bugün $displayTitle'
              : '${nextDay.emoji} Today: $displayTitle')
          : (isTr
              ? '${nextDay.emoji} $displayTitle — $daysLeft Gün Kaldı'
              : '${nextDay.emoji} $displayTitle in $daysLeft Days'),
      subline:
          '${formatShortDate(nextDay.date, isTr)} • ${nextDay.hijriLabel(isTr)}',
      badgeColor: defaultAccent,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final overview = ref.watch(spiritualCalendarOverviewProvider);
    final fajr =
        ref.watch(prayerTimingsProvider.select((a) => a.valueOrNull?.fajr));
    final maghrib =
        ref.watch(prayerTimingsProvider.select((a) => a.valueOrNull?.maghrib));
    final nextName = ref.watch(nextPrayerInfoProvider.select((i) => i?.name));
    final nextRemaining =
        ref.watch(nextPrayerInfoProvider.select((i) => i?.formattedRemaining));

    final copy = _resolveHeroCopy(
      overview: overview,
      fajr: fajr,
      maghrib: maghrib,
      nextName: nextName,
      nextRemaining: nextRemaining,
      isTr: isTr,
      defaultAccent: colors.accent,
    );

    final isRamadan = overview.seasonKind == SpiritualSeasonKind.ramadan;
    final isThreeMonths =
        overview.seasonKind == SpiritualSeasonKind.threeMonths;

    return Container(
      key: const Key('seasonal_hero_card'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            colors.cardBackground,
            copy.badgeColor.withValues(alpha: 0.12),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: copy.badgeColor.withValues(alpha: 0.35),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroStatusBadge(label: copy.pill, color: copy.badgeColor),
          const SizedBox(height: 10),
          Text(
            copy.headline,
            style: TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
              height: 1.25,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            copy.subline,
            style: TextStyle(
              fontSize: 12.5,
              color: colors.secondaryTextAlt,
              fontWeight: FontWeight.w500,
            ),
          ),
          if (isThreeMonths) ...[
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: overview.threeMonthsStatus.progress,
                minHeight: 6,
                backgroundColor: colors.borderStroke.withValues(alpha: 0.4),
                valueColor: AlwaysStoppedAnimation<Color>(copy.badgeColor),
              ),
            ),
          ],
          const SizedBox(height: 12),
          SeasonalHeroActions(
            isRamadan: isRamadan,
            isTr: isTr,
            badgeColor: copy.badgeColor,
            nextDay: overview.nextReligiousDay,
            onOpenImsakiye: onOpenImsakiye,
            onJumpToRamadanTab: onJumpToRamadanTab,
          ),
        ],
      ),
    );
  }
}

class _HeroStatusBadge extends StatelessWidget {
  final String label;
  final Color color;

  const _HeroStatusBadge({required this.label, required this.color});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w800,
          letterSpacing: 0.4,
          color: color,
        ),
      ),
    );
  }
}
