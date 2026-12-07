import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/pdks/domain/pdks_models.dart';
import '../features/pdks/presentation/providers/pdks_providers.dart';
import '../features/pdks/presentation/screens/hasibu_settings_view.dart';

/// Mobil Ekrana Tam Uyum Sağlayan 2x3 Responsive KPI Izgarası.
class MobileResponsiveKpiCards extends ConsumerWidget {
  const MobileResponsiveKpiCards({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final total = ref.watch(pdksDashboardProvider.select((s) => s.totalCount));
    final present =
        ref.watch(pdksDashboardProvider.select((s) => s.presentCount));
    final lateCount =
        ref.watch(pdksDashboardProvider.select((s) => s.lateCount));
    final absent =
        ref.watch(pdksDashboardProvider.select((s) => s.absentCount));
    final onLeave =
        ref.watch(pdksDashboardProvider.select((s) => s.onLeaveCount));
    final sick =
        ref.watch(pdksDashboardProvider.select((s) => s.sickReportCount));
    final activeFilter =
        ref.watch(pdksDashboardProvider.select((s) => s.selectedStateFilter));

    final items = <_KpiData>[
      _KpiData('Toplam Kadro', total, const Color(0xFF0284C7), Icons.people_alt_rounded, null),
      _KpiData('Zamanında', present, const Color(0xFF059669), Icons.check_circle_rounded, DailyAttendanceState.present),
      _KpiData('Geç Kalan', lateCount, const Color(0xFFD97706), Icons.access_time_filled_rounded, DailyAttendanceState.late),
      _KpiData('Devamsız', absent, const Color(0xFFDC2626), Icons.cancel_rounded, DailyAttendanceState.absent),
      _KpiData('İzinli', onLeave, const Color(0xFF0EA5E9), Icons.beach_access_rounded, DailyAttendanceState.onLeave),
      _KpiData('Raporlu', sick, const Color(0xFF7C3AED), Icons.medical_services_rounded, DailyAttendanceState.sickReport),
    ];

    return LayoutBuilder(
      builder: (context, constraints) {
        final cardWidth = (constraints.maxWidth - 8) / 2;
        return Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final item in items)
              _MobileKpiTile(
                data: item,
                width: cardWidth,
                isSelected: activeFilter == item.filter,
                onTap: () => ref
                    .read(pdksDashboardProvider.notifier)
                    .setStateFilter(item.filter),
              ),
          ],
        );
      },
    );
  }
}

class _KpiData {
  final String title;
  final int count;
  final Color color;
  final IconData icon;
  final DailyAttendanceState? filter;

  const _KpiData(this.title, this.count, this.color, this.icon, this.filter);
}

class _MobileKpiTile extends StatelessWidget {
  final _KpiData data;
  final double width;
  final bool isSelected;
  final VoidCallback onTap;

  const _MobileKpiTile({
    required this.data,
    required this.width,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 140),
        width: width,
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? data.color.withValues(alpha: 0.12) : pal.card,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: isSelected ? data.color : pal.border,
            width: isSelected ? 1.5 : 1,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: data.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Icon(data.icon, color: data.color, size: 16),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    '${data.count}',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      color: data.color,
                    ),
                  ),
                  Text(
                    data.title,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: pal.textSecondary,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
