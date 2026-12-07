import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/pdks/domain/pdks_models.dart';
import '../features/pdks/presentation/providers/pdks_providers.dart';
import '../features/pdks/presentation/screens/hasibu_settings_view.dart';
import '../providers/mobil_arayuz_iyilestirme_provider.dart';

/// Günlük devam durumuna göre ortak rozet rengini döndürür.
Color mobilAttendanceBadgeColor(DailyAttendanceState state) {
  return switch (state) {
    DailyAttendanceState.present => const Color(0xFF059669),
    DailyAttendanceState.late => const Color(0xFFD97706),
    DailyAttendanceState.onLeave => const Color(0xFF0284C7),
    DailyAttendanceState.sickReport => const Color(0xFF7C3AED),
    DailyAttendanceState.publicHoliday => const Color(0xFF0EA5E9),
    DailyAttendanceState.weeklyOff => const Color(0xFF6366F1),
    DailyAttendanceState.absent => const Color(0xFFDC2626),
    DailyAttendanceState.terminated => const Color(0xFF64748B),
    DailyAttendanceState.notYetHired => const Color(0xFF94A3B8),
  };
}

/// Personel Durum Listesi (Mobil Uyumlu Sliver).
class MobileEmployeeSliverList extends ConsumerWidget {
  const MobileEmployeeSliverList({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final items =
        ref.watch(pdksDashboardProvider.select((s) => s.visibleStatuses));
    final densityMode =
        ref.watch(mobileUiProvider.select((s) => s.densityMode));
    final isCompact = densityMode == MobileDensityMode.compact;

    if (items.isEmpty) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: EdgeInsets.all(32),
          child: Center(
            child: Text(
              'Aramaya veya filtreye uygun personel bulunamadı.',
              style: TextStyle(fontSize: 13),
            ),
          ),
        ),
      );
    }

    return SliverPadding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 20),
      sliver: SliverList.separated(
        itemCount: items.length,
        separatorBuilder: (_, __) => SizedBox(height: isCompact ? 4 : 8),
        itemBuilder: (context, index) {
          final item = items[index];
          return isCompact
              ? MobileCompactEmployeeTile(item: item)
              : MobileComfortableEmployeeCard(item: item);
        },
      ),
    );
  }
}

/// Ferah Görünüm Kartı (Sadeleştirilmiş Tek Satır — Detaylar Dokununca Açılan Pencerede).
class MobileComfortableEmployeeCard extends ConsumerWidget {
  final EmployeeDailyStatus item;

  const MobileComfortableEmployeeCard({super.key, required this.item});

  String _formatTimeBrief() {
    if (item.firstCheckIn != null) {
      if (item.lastCheckOut != null &&
          item.lastCheckOut!.id != item.firstCheckIn!.id) {
        return '${item.firstCheckIn!.timeFormatted} - ${item.lastCheckOut!.timeFormatted}';
      }
      return item.firstCheckIn!.timeFormatted;
    }
    if (item.state == DailyAttendanceState.terminated &&
        item.employee.hasExitDate) {
      final dateText = PdksDashboardNotifier.formatDisplayDate(
        item.employee.normalizedExitDate!,
        includeTodayBadge: false,
      );
      return 'Çıkış: $dateText';
    }
    if (item.state == DailyAttendanceState.notYetHired) {
      return 'İşe Başlamadı';
    }
    return item.leaveRecord?.note ?? 'Giriş Yok';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = HasibuPalette.of(context);
    final badgeColor = mobilAttendanceBadgeColor(item.state);
    final timeBrief = _formatTimeBrief();

    return Material(
      color: pal.card,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        key: ValueKey('employee_card_${item.employee.cardNo}'),
        borderRadius: BorderRadius.circular(12),
        onTap: () => showEmployeeHistoryAndDossierDialog(
          context,
          ref,
          item.employee,
          initialTabIndex: 0,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: pal.border),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.center,
            children: [
              EmployeeProfileAvatar(
                employee: item.employee,
                size: 40,
                borderColor: badgeColor.withValues(alpha: 0.4),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.employee.fullName,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 14,
                        color: pal.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      '${item.department.name} • $timeBrief',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        color: pal.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  item.state.label,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                size: 18,
                color: pal.textSecondary,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Kompakt Liste Satırı (Hızlı Tarama).
class MobileCompactEmployeeTile extends ConsumerWidget {
  final EmployeeDailyStatus item;

  const MobileCompactEmployeeTile({super.key, required this.item});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pal = HasibuPalette.of(context);
    final badgeColor = mobilAttendanceBadgeColor(item.state);
    final time = item.firstCheckIn?.timeFormatted ?? '-';

    return Material(
      color: pal.card,
      borderRadius: BorderRadius.circular(8),
      child: InkWell(
        key: ValueKey('employee_compact_${item.employee.cardNo}'),
        borderRadius: BorderRadius.circular(8),
        onTap: () => showEmployeeHistoryAndDossierDialog(
          context,
          ref,
          item.employee,
          initialTabIndex: 0,
        ),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: pal.border),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration:
                    BoxDecoration(color: badgeColor, shape: BoxShape.circle),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  item.employee.fullName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: pal.textPrimary,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Flexible(
                flex: 0,
                child: Text(
                  item.department.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 11, color: pal.textSecondary),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                decoration: BoxDecoration(
                  color: badgeColor.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  time,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: badgeColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
