import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/layout/foldable_two_pane.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/prayer_providers.dart';
import '../../providers/spiritual_calendar_providers.dart';
import '../widgets/city_selection_sheet.dart';
import '../widgets/kaza_manager_sheet.dart';
import '../widgets/prayer_times_header_and_banner.dart';
import '../widgets/prayer_times_kaza_and_library.dart';
import '../widgets/qibla_finder_card.dart';
import '../widgets/ramadan_imsakiye_sheet.dart';
import '../widgets/seasonal_hero_card.dart';
import '../widgets/spiritual_calendar_hub_card.dart';
import 'qibla_compass_screen.dart';

class PrayerTimesScreen extends ConsumerStatefulWidget {
  final int? initialTab;

  const PrayerTimesScreen({super.key, this.initialTab});

  @override
  ConsumerState<PrayerTimesScreen> createState() => _PrayerTimesScreenState();
}

class _PrayerTimesScreenState extends ConsumerState<PrayerTimesScreen> {
  @override
  void initState() {
    super.initState();
    if (widget.initialTab != null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(selectedSpiritualTabProvider.notifier).state =
              widget.initialTab!.clamp(0, 2);
        }
      });
    }
  }

  @override
  void didUpdateWidget(covariant PrayerTimesScreen oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.initialTab != null &&
        widget.initialTab != oldWidget.initialTab) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          ref.read(selectedSpiritualTabProvider.notifier).state =
              widget.initialTab!.clamp(0, 2);
        }
      });
    }
  }

  void _openCitySelection(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const CitySelectionSheet(),
    );
  }

  void _openKazaManager(BuildContext context) {
    showModalBottomSheet(
      context: context,
      useRootNavigator: true,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const KazaManagerSheet(),
    );
  }

  void _openQiblaFinder(BuildContext context) {
    HapticService.selectionClick();
    final router = GoRouter.maybeOf(context);
    if (router != null) {
      router.push('/qibla');
    } else {
      Navigator.of(context).push(
        MaterialPageRoute<void>(builder: (_) => const QiblaCompassScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final currentCity = ref.watch(selectedCityProvider);
    final kazaSummary = ref.watch(kazaSummaryProvider);
    final hijriLabel = ref.watch(
      spiritualCalendarOverviewProvider.select(
        (o) => o.hijriDate.format(isTurkish: isTr),
      ),
    );
    final nextSummary = ref.watch(
      nextPrayerInfoProvider.select(
        (info) => info == null
            ? null
            : (isTr
                ? 'Sonraki: ${info.name} ${info.time} (${info.formattedRemaining})'
                : 'Next: ${info.name} ${info.time} (${info.formattedRemaining})'),
      ),
    );

    final layout = FoldableLayoutInfo.of(context);
    final bottomPad = layout.useNavigationRail ? 28.0 : 110.0;

    final cityHeader = PrayerCityNotificationHeader(
      currentCity: currentCity,
      hijriDateLabel: hijriLabel,
      nextPrayerSummary: nextSummary,
      onOpenCitySelection: () => _openCitySelection(context),
      onOpenQiblaFinder: () => _openQiblaFinder(context),
    );
    final seasonalHero = SeasonalHeroCard(
      onOpenImsakiye: () => RamadanImsakiyeSheet.show(context),
      onJumpToRamadanTab: () =>
          ref.read(selectedSpiritualTabProvider.notifier).state = 2,
    );
    final kazaRow = PrayerKazaSummaryRow(
      summary: kazaSummary,
      onOpenKazaManager: () => _openKazaManager(context),
    );

    return Scaffold(
      backgroundColor: colors.pageBackground,
      body: SafeArea(
        bottom: false,
        child: layout.supportsTwoPaneHorizontal
            ? _PrayerTwoPaneBody(
                cityHeader: cityHeader,
                seasonalHero: seasonalHero,
                kazaRow: kazaRow,
                bottomPad: bottomPad,
              )
            : _PrayerSinglePaneBody(
                cityHeader: cityHeader,
                seasonalHero: seasonalHero,
                kazaRow: kazaRow,
                horizontalPad: layout.isNarrowCoverScreen ? 14 : 20,
                bottomPad: bottomPad,
              ),
      ),
    );
  }
}

class _PrayerTwoPaneBody extends StatelessWidget {
  final Widget cityHeader;
  final Widget seasonalHero;
  final Widget kazaRow;
  final double bottomPad;

  const _PrayerTwoPaneBody({
    required this.cityHeader,
    required this.seasonalHero,
    required this.kazaRow,
    required this.bottomPad,
  });

  @override
  Widget build(BuildContext context) {
    return FoldableTwoPane(
      key: const Key('prayer_times_two_pane'),
      axis: FoldableSplitAxis.horizontal,
      paneProportion: 0.48,
      paneSpacing: 16.0,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      startPane: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(4, 16, 4, bottomPad),
        children: [
          cityHeader,
          const SizedBox(height: 16),
          seasonalHero,
          const SizedBox(height: 16),
          const QiblaFinderCard(),
          const SizedBox(height: 16),
          kazaRow,
          const SizedBox(height: 18),
          const PrayerIrfanLibraryShortcutCard(),
        ],
      ),
      endPane: ListView(
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsets.fromLTRB(4, 16, 4, bottomPad),
        children: const [SpiritualCalendarHubCard()],
      ),
    );
  }
}

class _PrayerSinglePaneBody extends StatelessWidget {
  final Widget cityHeader;
  final Widget seasonalHero;
  final Widget kazaRow;
  final double horizontalPad;
  final double bottomPad;

  const _PrayerSinglePaneBody({
    required this.cityHeader,
    required this.seasonalHero,
    required this.kazaRow,
    required this.horizontalPad,
    required this.bottomPad,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const BouncingScrollPhysics(),
      padding: EdgeInsets.fromLTRB(horizontalPad, 16, horizontalPad, bottomPad),
      children: [
        cityHeader,
        const SizedBox(height: 16),
        seasonalHero,
        const SizedBox(height: 16),
        const SpiritualCalendarHubCard(),
        const SizedBox(height: 16),
        const QiblaFinderCard(),
        const SizedBox(height: 16),
        kazaRow,
        const SizedBox(height: 18),
        const PrayerIrfanLibraryShortcutCard(),
      ],
    );
  }
}
