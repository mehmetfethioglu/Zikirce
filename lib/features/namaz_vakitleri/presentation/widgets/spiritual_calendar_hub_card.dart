import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/models/religious_calendar_models.dart';
import '../../providers/spiritual_calendar_providers.dart';
import 'ramadan_hub_tab.dart';
import 'religious_days_timeline_tab.dart';
import 'three_months_journey_tab.dart';

/// Dini Günler, Üç Aylar ve Ramazan modüllerini tek kartta sunan etkileşimli hub.
class SpiritualCalendarHubCard extends ConsumerWidget {
  final Widget? ramadanTabBuilder;

  const SpiritualCalendarHubCard({
    super.key,
    this.ramadanTabBuilder,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final seasonKind = ref.watch(
      spiritualCalendarOverviewProvider.select((o) => o.seasonKind),
    );
    final selectedOverride = ref.watch(selectedSpiritualTabProvider);
    final autoIndex = switch (seasonKind) {
      SpiritualSeasonKind.ramadan => 2,
      SpiritualSeasonKind.threeMonths => 1,
      SpiritualSeasonKind.regular => 0,
    };
    final activeIndex = (selectedOverride ?? autoIndex).clamp(0, 2);

    final tabs = [
      (idx: 0, label: isTr ? 'Dini Günler' : 'Sacred Days', icon: '🗓️'),
      (idx: 1, label: isTr ? 'Üç Aylar' : '3 Months', icon: '💫'),
      (idx: 2, label: isTr ? 'Ramazan' : 'Ramadan', icon: '🌙'),
    ];

    return Container(
      key: const Key('spiritual_calendar_hub'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.borderStroke, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: colors.pageBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.borderStroke, width: 0.7),
            ),
            child: Row(
              children: [
                for (final tab in tabs)
                  Expanded(
                    child: _HubSegmentButton(
                      label: '${tab.icon} ${tab.label}',
                      selected: activeIndex == tab.idx,
                      colors: colors,
                      onTap: () {
                        HapticService.selectionClick();
                        ref.read(selectedSpiritualTabProvider.notifier).state =
                            tab.idx;
                      },
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          if (activeIndex == 0)
            const ReligiousDaysTimelineTab()
          else if (activeIndex == 1)
            const ThreeMonthsJourneyTab()
          else
            ramadanTabBuilder ?? const RamadanHubTab(),
        ],
      ),
    );
  }
}

class _HubSegmentButton extends StatelessWidget {
  final String label;
  final bool selected;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const _HubSegmentButton({
    required this.label,
    required this.selected,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 4),
        decoration: BoxDecoration(
          color: selected ? colors.accent : Colors.transparent,
          borderRadius: BorderRadius.circular(10),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.bold,
            color: selected ? Colors.white : colors.secondaryTextAlt,
          ),
        ),
      ),
    );
  }
}
