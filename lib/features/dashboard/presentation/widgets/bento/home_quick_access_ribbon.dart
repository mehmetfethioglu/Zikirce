import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../../../core/database/app_database.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../../ezber/presentation/screens/memorization_screen.dart';
import '../../../../gamification/providers/gamification_providers.dart';
import '../../../../hatim/presentation/widgets/hatim_duasi_modal.dart';
import '../../../../kuran/presentation/widgets/tilavet_secdesi_guide_sheet.dart';
import '../../../../kuran/providers/tilavet_secdesi_provider.dart';
import '../../../../namaz_vakitleri/presentation/screens/fiqh_library_screen.dart';
import '../../../../namaz_vakitleri/presentation/screens/qibla_compass_screen.dart';
import '../../../../namaz_vakitleri/presentation/widgets/prayer_notification_settings_sheet.dart';
import '../../../../namaz_vakitleri/providers/prayer_providers.dart';
import '../../../providers/dashboard_providers.dart';
import '../daily_goals_sheet.dart';
import 'home_kaza_tasks_sheet.dart';
import 'home_quick_access_tile.dart';

class HomeQuickAccessRibbon extends ConsumerWidget {
  final bool compact;

  const HomeQuickAccessRibbon({super.key, this.compact = false});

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

  QuickAccessIconTile _kazaAndGoalsTile({
    required Key key,
    required double size,
    required String tooltip,
    required IconData iconData,
    required String badgeText,
    required bool highlighted,
    required AppThemeColors colors,
    required Color highlightBg,
    required Color amberColor,
    required VoidCallback onTap,
  }) =>
      QuickAccessIconTile(
        key: key,
        size: size,
        tooltip: tooltip,
        iconWidget: Icon(
          iconData,
          size: compact ? 20 : 22,
          color: highlighted ? amberColor : colors.accent,
        ),
        badgeText: badgeText,
        badgeColor: highlighted ? amberColor : colors.accent,
        isHighlighted: highlighted,
        cardBg: highlighted ? highlightBg : colors.cardBackground,
        borderColor: highlighted
            ? amberColor.withValues(alpha: 0.6)
            : colors.borderStroke,
        shadowColor: highlighted ? amberColor.withValues(alpha: 0.2) : null,
        onTap: onTap,
      );

  QuickAccessIconTile _tilavetTile({
    required BuildContext context,
    required double tileSize,
    required bool isTr,
    required int tilavetDebt,
    required Color amberColor,
    required AppThemeColors colors,
    required Color highlightBg,
  }) =>
      QuickAccessIconTile(
        key: const Key('home_quick_access_tilavet'),
        size: tileSize,
        tooltip: tilavetDebt > 0
            ? (isTr
                ? '$tilavetDebt Tilâvet Secdesi Borcu'
                : '$tilavetDebt Sajdah Tilawah Pending')
            : (isTr ? 'Tilâvet Secdesi Rehberi' : 'Sajdah Tilawah Guide'),
        iconWidget: SvgPicture.asset(
          'assets/images/ic_tilavet_secde.svg',
          width: compact ? 20 : 22,
          height: compact ? 20 : 22,
          colorFilter: ColorFilter.mode(
            tilavetDebt > 0 ? amberColor : colors.accent,
            BlendMode.srcIn,
          ),
          placeholderBuilder: (_) => Icon(
            Icons.mosque_rounded,
            size: compact ? 18 : 20,
            color: tilavetDebt > 0 ? amberColor : colors.accent,
          ),
        ),
        badgeText:
            tilavetDebt > 0 ? '$tilavetDebt' : (isTr ? 'Secde' : 'Sajdah'),
        badgeColor: tilavetDebt > 0 ? amberColor : colors.accent,
        isHighlighted: tilavetDebt > 0,
        cardBg: tilavetDebt > 0 ? highlightBg : colors.cardBackground,
        borderColor: tilavetDebt > 0
            ? amberColor.withValues(alpha: 0.6)
            : colors.borderStroke,
        shadowColor:
            tilavetDebt > 0 ? amberColor.withValues(alpha: 0.2) : null,
        onTap: () => TilavetSecdesiGuideSheet.show(
          context,
          onNavigateToPage: (page) {
            GoRouter.maybeOf(context)?.push('/mushaf?page=$page');
          },
        ),
      );

  List<Widget> _primaryTiles({
    required BuildContext context,
    required AppThemeColors colors,
    required bool isDark,
    required bool isTr,
    required double tileSize,
    required Color amberColor,
    required int totalKaza,
    required ({int completed, int total, bool isGold}) goalsSlice,
    required int tilavetDebt,
  }) {
    final highlightBg =
        isDark ? const Color(0xFF2D2012) : const Color(0xFFFFF9ED);
    return [
      _kazaAndGoalsTile(
        key: const Key('home_quick_access_kaza'),
        size: tileSize,
        tooltip: isTr
            ? 'Telafi Görevleri (Kaza Namazı & Oruç)'
            : 'Make-up Tasks (Qada Prayer & Fasting)',
        iconData: Icons.fact_check_rounded,
        badgeText: totalKaza > 0
            ? formatCompactNumber(totalKaza)
            : (isTr ? 'Kaza' : 'Qada'),
        highlighted: totalKaza > 0,
        colors: colors,
        highlightBg: highlightBg,
        amberColor: amberColor,
        onTap: () => HomeKazaTasksSheet.show(context),
      ),
      QuickAccessIconTile(
        key: const Key('home_quick_access_qibla'),
        size: tileSize,
        tooltip: isTr ? 'Kıble Bulucu' : 'Qibla Finder',
        iconWidget: Icon(
          Icons.explore_rounded,
          size: compact ? 20 : 22,
          color: colors.accent,
        ),
        badgeText: isTr ? 'Kıble' : 'Qibla',
        badgeColor: colors.accent,
        cardBg: colors.cardBackground,
        borderColor: colors.borderStroke,
        onTap: () => _pushRoute(
          context,
          route: '/qibla',
          fallbackBuilder: (_) => const QiblaCompassScreen(),
        ),
      ),
      _kazaAndGoalsTile(
        key: const Key('home_quick_access_goals'),
        size: tileSize,
        tooltip:
            isTr ? 'Günlük Hedefler & Altın Gün' : 'Daily Goals & Golden Day',
        iconData: Icons.workspace_premium_rounded,
        badgeText: goalsSlice.total > 0
            ? '${goalsSlice.completed}/${goalsSlice.total}'
            : (isTr ? 'Hedef' : 'Goals'),
        highlighted: goalsSlice.isGold,
        colors: colors,
        highlightBg: highlightBg,
        amberColor: amberColor,
        onTap: () => DailyGoalsSheet.show(context),
      ),
      _tilavetTile(
        context: context,
        tileSize: tileSize,
        isTr: isTr,
        tilavetDebt: tilavetDebt,
        amberColor: amberColor,
        colors: colors,
        highlightBg: highlightBg,
      ),
    ];
  }

  List<Widget> _secondaryTiles({
    required BuildContext context,
    required AppThemeColors colors,
    required bool isDark,
    required bool isTr,
    required double tileSize,
  }) =>
      [
        QuickAccessIconTile(
          key: const Key('home_quick_access_prayer_alerts'),
          size: tileSize,
          tooltip: isTr
              ? 'Ezan & Namaz Bildirim Ayarları'
              : 'Adhan & Prayer Notification Settings',
          iconWidget: Icon(
            Icons.notifications_active_outlined,
            size: compact ? 20 : 22,
            color: colors.accent,
          ),
          badgeText: isTr ? 'Ezan' : 'Adhan',
          badgeColor: colors.accent,
          cardBg: colors.cardBackground,
          borderColor: colors.borderStroke,
          onTap: () => PrayerNotificationSettingsSheet.show(context),
        ),
        QuickAccessIconTile(
          key: const Key('home_quick_access_hatim_duasi'),
          size: tileSize,
          tooltip: isTr ? 'Hatim Duası Oku' : 'Read Khatam Dua',
          iconWidget:
              Text('🤲', style: TextStyle(fontSize: compact ? 18 : 20)),
          badgeText: 'Dua',
          badgeColor: const Color(0xFFB57D15),
          cardBg: isDark ? const Color(0xFF282218) : const Color(0xFFFDF8EB),
          borderColor: const Color(0xFFD4AF37).withValues(alpha: 0.5),
          onTap: () => HatimDuasiModal.show(context),
        ),
        QuickAccessIconTile(
          key: const Key('home_quick_access_fiqh'),
          size: tileSize,
          tooltip: isTr ? 'Fıkıh & İlmihal Rehberi' : 'Fiqh & Ilmihal Guide',
          iconWidget: Icon(
            Icons.menu_book_rounded,
            size: compact ? 20 : 22,
            color: colors.accent,
          ),
          badgeText: isTr ? 'Fıkıh' : 'Fiqh',
          badgeColor: colors.accent,
          cardBg: colors.cardBackground,
          borderColor: colors.borderStroke,
          onTap: () => _pushRoute(
            context,
            route: '/fiqh',
            fallbackBuilder: (_) => const FiqhLibraryScreen(),
          ),
        ),
        QuickAccessIconTile(
          key: const Key('home_quick_access_ezber'),
          size: tileSize,
          tooltip: isTr ? 'Ezber & Hafızlık' : 'Memorization & Hifz',
          iconWidget: Icon(
            Icons.school_rounded,
            size: compact ? 20 : 22,
            color: colors.accent,
          ),
          badgeText: isTr ? 'Ezber' : 'Hifz',
          badgeColor: colors.accent,
          cardBg: colors.cardBackground,
          borderColor: colors.borderStroke,
          onTap: () => _pushRoute(
            context,
            route: '/ezber',
            fallbackBuilder: (_) => const MemorizationScreen(),
          ),
        ),
      ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isTr = context.l10n.isTurkish;
    final totalKaza = ref.watch(
      kazaPrayersStreamProvider.select(
        (a) => (a.valueOrNull ?? const <KazaPrayer>[])
            .fold<int>(0, (sum, k) => sum + k.totalCount),
      ),
    );
    final goalsSlice = ref.watch(
      dailyGoalsStatusProvider.select(
        (a) => (
          completed: a.valueOrNull?.completedGoalsCount ?? 0,
          total: a.valueOrNull?.totalActiveGoals ?? 0,
          isGold: a.valueOrNull?.isGoldCompleted ?? false,
        ),
      ),
    );
    final tilavetDebt = ref.watch(tilavetSecdesiDebtProvider);
    final amberColor =
        isDark ? const Color(0xFFFFB300) : const Color(0xFFD97706);
    final tileSize = compact ? 46.0 : 50.0;
    final items = <Widget>[
      ..._primaryTiles(
        context: context,
        colors: colors,
        isDark: isDark,
        isTr: isTr,
        tileSize: tileSize,
        amberColor: amberColor,
        totalKaza: totalKaza,
        goalsSlice: goalsSlice,
        tilavetDebt: tilavetDebt,
      ),
      ..._secondaryTiles(
        context: context,
        colors: colors,
        isDark: isDark,
        isTr: isTr,
        tileSize: tileSize,
      ),
    ];

    return SizedBox(
      height: compact ? 54.0 : 58.0,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.symmetric(vertical: 4),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, index) => items[index],
      ),
    );
  }
}
