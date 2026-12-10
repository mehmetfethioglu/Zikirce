import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/spiritual_calendar_providers.dart';
import 'three_months_phase_cards.dart';

/// Recep · Şaban · Ramazan 90 günlük manevi yolculuk, kandil durakları ve nafile oruç çetelesi.
class ThreeMonthsJourneyTab extends ConsumerWidget {
  const ThreeMonthsJourneyTab({super.key});

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final status = ref.watch(
      spiritualCalendarOverviewProvider.select((o) => o.threeMonthsStatus),
    );
    final fastDates = ref.watch(
      spiritualSeasonProvider.select((s) => s.voluntaryFastDates),
    );
    final checklistIds = ref.watch(
      spiritualSeasonProvider.select((s) => s.threeMonthsChecklistIds),
    );
    final notifier = ref.read(spiritualSeasonProvider.notifier);
    final todayKey = _todayKey();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ThreeMonthsPhaseStepperCard(status: status, isTr: isTr, colors: colors),
        const SizedBox(height: 12),
        ThreeMonthsDuaBox(isTr: isTr, colors: colors),
        const SizedBox(height: 12),
        KandilMilestonesStrip(
          milestones: status.milestones,
          isTr: isTr,
          colors: colors,
        ),
        const SizedBox(height: 12),
        _VoluntaryFastCard(
          isTr: isTr,
          isTodayFasted: fastDates.contains(todayKey),
          totalCount: fastDates.length,
          colors: colors,
          onToggle: () {
            HapticService.selectionClick();
            notifier.toggleVoluntaryFast(todayKey);
          },
        ),
        const SizedBox(height: 12),
        _ThreeMonthsChecklistSection(
          todayKey: todayKey,
          isTr: isTr,
          colors: colors,
          checkedIds: checklistIds,
          onToggle: (id) {
            HapticService.selectionClick();
            notifier.toggleThreeMonthsChecklist(id);
          },
        ),
      ],
    );
  }
}

class _ThreeMonthsChecklistSection extends StatelessWidget {
  final String todayKey;
  final bool isTr;
  final AppThemeColors colors;
  final Set<String> checkedIds;
  final ValueChanged<String> onToggle;

  const _ThreeMonthsChecklistSection({
    required this.todayKey,
    required this.isTr,
    required this.colors,
    required this.checkedIds,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    final items = [
      (
        id: 'tm_dua',
        label: isTr ? 'Üç Aylar duasını okumak' : 'Recite Three Months du\'a',
      ),
      (
        id: 'tm_salavat',
        label: isTr
            ? 'Günlük en az 100 Salavat & İstiğfar'
            : 'Daily Salawat & Istighfar (100x)',
      ),
      (
        id: 'tm_quran',
        label: isTr
            ? 'Kur\'an-ı Kerim günlük okuma virdi'
            : 'Daily Qur\'an reading routine',
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTr ? 'Günlük Manevi Hedefler' : 'Daily Spiritual Checklist',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.bold,
            color: colors.primaryText,
          ),
        ),
        const SizedBox(height: 4),
        for (final item in items) ...[
          Builder(
            builder: (_) {
              final scopedId = '${todayKey}_${item.id}';
              return Material(
                type: MaterialType.transparency,
                child: CheckboxListTile(
                  value: checkedIds.contains(scopedId),
                  onChanged: (_) => onToggle(scopedId),
                  contentPadding: EdgeInsets.zero,
                  dense: true,
                  controlAffinity: ListTileControlAffinity.leading,
                  activeColor: colors.accent,
                  title: Text(
                    item.label,
                    style: TextStyle(fontSize: 12.5, color: colors.primaryText),
                  ),
                ),
              );
            },
          ),
        ],
        const SizedBox(height: 6),
        SizedBox(
          width: double.infinity,
          child: OutlinedButton.icon(
            onPressed: () {
              HapticService.selectionClick();
              GoRouter.maybeOf(context)?.go('/zikir');
            },
            icon: const Icon(Icons.fingerprint_rounded, size: 18),
            label: Text(
              isTr ? 'Üç Aylar Tesbihatına Git' : 'Open Dhikr Counter',
            ),
            style: OutlinedButton.styleFrom(
              foregroundColor: colors.accent,
              side: BorderSide(color: colors.accent.withValues(alpha: 0.45)),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _VoluntaryFastCard extends StatelessWidget {
  final bool isTr;
  final bool isTodayFasted;
  final int totalCount;
  final AppThemeColors colors;
  final VoidCallback onToggle;

  const _VoluntaryFastCard({
    required this.isTr,
    required this.isTodayFasted,
    required this.totalCount,
    required this.colors,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onToggle,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: isTodayFasted
              ? const Color(0xFF10B981).withValues(alpha: 0.12)
              : colors.pageBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isTodayFasted
                ? const Color(0xFF10B981)
                : colors.borderStroke,
          ),
        ),
        child: Row(
          children: [
            Icon(
              isTodayFasted
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_unchecked_rounded,
              color: isTodayFasted
                  ? const Color(0xFF10B981)
                  : colors.secondaryTextAlt,
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isTr
                    ? 'Bugün Nafile Oruç Tuttum'
                    : 'Fasted Voluntary Fast Today',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                isTr ? '$totalCount gün' : '${totalCount}d',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.bold,
                  color: colors.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
