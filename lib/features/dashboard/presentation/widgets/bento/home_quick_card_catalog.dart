import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../../ezber/presentation/screens/memorization_screen.dart';
import '../../../../ezber/providers/ezber_providers.dart';
import '../../../../gamification/providers/gamification_providers.dart';
import '../../../../hatim/presentation/widgets/hatim_duasi_modal.dart';
import '../../../../kuran/presentation/widgets/tilavet_secdesi_guide_sheet.dart';
import '../../../../kuran/providers/tilavet_secdesi_provider.dart';
import '../../../../namaz_vakitleri/presentation/screens/fiqh_library_screen.dart';
import '../../../../namaz_vakitleri/presentation/screens/qibla_compass_screen.dart';
import '../../../../namaz_vakitleri/presentation/widgets/prayer_notification_settings_sheet.dart';
import '../../../../namaz_vakitleri/providers/prayer_providers.dart';
import '../../../domain/home_quick_card_id.dart';
import '../../../providers/dashboard_providers.dart';
import '../daily_goals_sheet.dart';
import 'home_kaza_tasks_sheet.dart';
import 'home_quick_access_tile.dart';
import 'home_quick_card_meta.dart';

export 'home_quick_card_meta.dart';

void _pushRoute(
  BuildContext context, {
  required String route,
  required WidgetBuilder fallbackBuilder,
}) {
  final router = GoRouter.maybeOf(context);
  if (router != null) {
    router.push(route);
  } else {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: fallbackBuilder),
    );
  }
}

/// Renders a single quick-access card, isolating Riverpod watches per card ID.
class HomeQuickAccessCardItem extends ConsumerWidget {
  final HomeQuickCardId id;
  final double? width;
  final double height;
  final bool compact;
  final VoidCallback? onLongPress;

  const HomeQuickAccessCardItem({
    super.key,
    required this.id,
    this.width,
    required this.height,
    this.compact = false,
    this.onLongPress,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTr = context.l10n.isTurkish;
    final meta = homeQuickCardMetaOf(id);
    final amberColor =
        isDark ? const Color(0xFFFFB300) : const Color(0xFFD97706);
    final highlightBg =
        isDark ? const Color(0xFF2D2012) : const Color(0xFFFFF9ED);

    final badgeState = _watchCardState(ref, isTr: isTr);
    final highlighted = badgeState.highlighted;
    final isGoldCard = meta.isGoldTinted && !highlighted;

    final Color cardBg;
    final Color borderColor;
    final Color iconColor;
    final Color iconBgColor;
    final Color badgeColor;

    if (highlighted) {
      cardBg = highlightBg;
      borderColor = amberColor.withValues(alpha: 0.6);
      iconColor = amberColor;
      iconBgColor = amberColor.withValues(alpha: 0.16);
      badgeColor = amberColor;
    } else if (isGoldCard) {
      const goldAccent = Color(0xFFB57D15);
      cardBg = isDark ? const Color(0xFF282218) : const Color(0xFFFDF8EB);
      borderColor = const Color(0xFFD4AF37).withValues(alpha: 0.5);
      iconColor = goldAccent;
      iconBgColor = const Color(0xFFD4AF37).withValues(alpha: 0.16);
      badgeColor = goldAccent;
    } else {
      cardBg = colors.cardBackground;
      borderColor = colors.borderStroke;
      iconColor = colors.accent;
      iconBgColor = colors.accent.withValues(alpha: 0.12);
      badgeColor = colors.accent;
    }

    final iconSize = compact ? 14.0 : 16.0;
    final Widget iconWidget = switch (id) {
      HomeQuickCardId.tilavet => SvgPicture.asset(
          'assets/images/ic_tilavet_secde.svg',
          width: iconSize,
          height: iconSize,
          colorFilter: ColorFilter.mode(iconColor, BlendMode.srcIn),
          placeholderBuilder: (_) =>
              Icon(meta.icon, size: iconSize, color: iconColor),
        ),
      HomeQuickCardId.hatimDuasi => Text(
          '🤲',
          style: TextStyle(fontSize: compact ? 13 : 14),
        ),
      _ => Icon(meta.icon, size: iconSize, color: iconColor),
    };

    return QuickAccessIconTile(
      key: meta.widgetKey,
      width: width,
      height: height,
      title: meta.shortTitle(isTr),
      tooltip: badgeState.tooltip,
      iconWidget: iconWidget,
      iconBgColor: iconBgColor,
      badgeText: badgeState.badgeText,
      badgeColor: badgeColor,
      isHighlighted: highlighted,
      compact: compact,
      cardBg: cardBg,
      borderColor: borderColor,
      titleColor: colors.primaryText,
      shadowColor: highlighted ? amberColor.withValues(alpha: 0.18) : null,
      onTap: () => _handleTap(context),
      onLongPress: onLongPress,
    );
  }

  ({String? badgeText, bool highlighted, String tooltip}) _watchCardState(
    WidgetRef ref, {
    required bool isTr,
  }) {
    final meta = homeQuickCardMetaOf(id);
    switch (id) {
      case HomeQuickCardId.kaza:
        final totalKaza = ref.watch(
          kazaPrayersStreamProvider.select(
            (a) => (a.valueOrNull ?? const <KazaPrayer>[])
                .fold<int>(0, (sum, k) => sum + k.totalCount),
          ),
        );
        return (
          badgeText: totalKaza > 0 ? formatCompactNumber(totalKaza) : null,
          highlighted: totalKaza > 0,
          tooltip: meta.fullTitle(isTr),
        );
      case HomeQuickCardId.goals:
        final goalsSlice = ref.watch(
          dailyGoalsStatusProvider.select(
            (a) => (
              completed: a.valueOrNull?.completedGoalsCount ?? 0,
              total: a.valueOrNull?.totalActiveGoals ?? 0,
              isGold: a.valueOrNull?.isGoldCompleted ?? false,
            ),
          ),
        );
        return (
          badgeText: goalsSlice.total > 0
              ? '${goalsSlice.completed}/${goalsSlice.total}'
              : null,
          highlighted: goalsSlice.isGold,
          tooltip: meta.fullTitle(isTr),
        );
      case HomeQuickCardId.hafizlik:
        final hifz = ref.watch(
          hifzDailyQueueProvider.select(
            (a) => (
              due: a.valueOrNull?.totalDueCount ?? 0,
              health: a.valueOrNull?.memoryHealthPercent ?? 0,
              tracked: a.valueOrNull?.totalTrackedPages ?? 0,
            ),
          ),
        );
        final badge = hifz.due > 0
            ? '${hifz.due}'
            : (hifz.tracked > 0
                ? '%${hifz.health}'
                : (isTr ? 'Başla' : 'Start'));
        return (
          badgeText: badge,
          highlighted: hifz.due > 0,
          tooltip: hifz.due > 0
              ? (isTr
                  ? '${hifz.due} Hafızlık Tekrarı Bekliyor'
                  : '${hifz.due} Hifz Reviews Due')
              : meta.fullTitle(isTr),
        );
      case HomeQuickCardId.tilavet:
        final debt = ref.watch(tilavetSecdesiDebtProvider);
        return (
          badgeText: debt > 0 ? '$debt' : null,
          highlighted: debt > 0,
          tooltip: debt > 0
              ? (isTr
                  ? '$debt Tilâvet Secdesi Borcu'
                  : '$debt Sajdah Tilawah Pending')
              : meta.fullTitle(isTr),
        );
      case HomeQuickCardId.qibla:
      case HomeQuickCardId.prayerAlerts:
      case HomeQuickCardId.hatimDuasi:
      case HomeQuickCardId.fiqh:
        return (
          badgeText: null,
          highlighted: false,
          tooltip: meta.fullTitle(isTr),
        );
    }
  }

  void _handleTap(BuildContext context) {
    switch (id) {
      case HomeQuickCardId.kaza:
        HomeKazaTasksSheet.show(context);
      case HomeQuickCardId.qibla:
        _pushRoute(
          context,
          route: '/qibla',
          fallbackBuilder: (_) => const QiblaCompassScreen(),
        );
      case HomeQuickCardId.goals:
        DailyGoalsSheet.show(context);
      case HomeQuickCardId.hafizlik:
        _pushRoute(
          context,
          route: '/ezber',
          fallbackBuilder: (_) => const MemorizationScreen(),
        );
      case HomeQuickCardId.tilavet:
        TilavetSecdesiGuideSheet.show(
          context,
          onNavigateToPage: (page) {
            GoRouter.maybeOf(context)?.push('/mushaf?page=$page');
          },
        );
      case HomeQuickCardId.prayerAlerts:
        PrayerNotificationSettingsSheet.show(context);
      case HomeQuickCardId.hatimDuasi:
        HatimDuasiModal.show(context);
      case HomeQuickCardId.fiqh:
        _pushRoute(
          context,
          route: '/fiqh',
          fallbackBuilder: (_) => const FiqhLibraryScreen(),
        );
    }
  }
}
