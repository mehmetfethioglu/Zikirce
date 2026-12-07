import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../features/pdks/domain/pdks_models.dart';
import '../features/pdks/presentation/providers/pdks_providers.dart';
import '../features/pdks/presentation/screens/hasibu_settings_view.dart';
import 'mobil_gps_checkin_dialog.dart';
import 'mobil_kpi_cards.dart';

/// Mobil PDKS üst tarih, durum kapsülü, hızlı işlem çipleri ve KPI özeti.
class MobileTopHeaderSection extends ConsumerWidget {
  const MobileTopHeaderSection({super.key});

  /// [HW-06] Mobil konumda `position.isMocked` (Sahte GPS) kontrolü yapar.
  static Future<String> submitMobilePositionCheckIn({
    required WidgetRef ref,
    required Employee employee,
    required Branch branch,
    required bool isCheckIn,
    required MobileGpsPosition position,
  }) {
    return submitMobileGpsCheckIn(
      ref: ref,
      employee: employee,
      branch: branch,
      isCheckIn: isCheckIn,
      position: position,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final selectedDate =
        ref.watch(pdksDashboardProvider.select((s) => s.selectedDate));
    final terminalMsg =
        ref.watch(pdksDashboardProvider.select((s) => s.terminalStatusMessage));
    final isPolling =
        ref.watch(pdksDashboardProvider.select((s) => s.isPollingTerminal));
    final mockGpsCount =
        ref.watch(pdksDashboardProvider.select((s) => s.mockGpsAnomalyCount));

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _MobileLiveStatusCapsule(
            terminalMsg: terminalMsg,
            isPolling: isPolling,
          ),
          const SizedBox(height: 10),
          _MobileQuickActionStrip(
            selectedDate: selectedDate,
            isPolling: isPolling,
            mockGpsCount: mockGpsCount,
            onPickDate: () => pickPdksDateWithCalendar(context, ref),
            onResetToday: () => ref
                .read(pdksDashboardProvider.notifier)
                .setSelectedDate(PdksDashboardNotifier.todayDateKey()),
            onPullTerminal: () => pullTerminalAndShowPopup(context, ref),
            onOpenGpsCheckIn: () => showMobileGpsCheckInDialog(context, ref),
            onOpenMockAnomaly: () => ref
                .read(pdksDashboardProvider.notifier)
                .setAnomalyFilter(PdksAnomalyFilter.missingCheckOut),
          ),
          const SizedBox(height: 10),
          const MobileResponsiveKpiCards(),
        ],
      ),
    );
  }
}

class _MobileLiveStatusCapsule extends StatelessWidget {
  final String terminalMsg;
  final bool isPolling;

  const _MobileLiveStatusCapsule({
    required this.terminalMsg,
    required this.isPolling,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: pal.border),
      ),
      child: Row(
        children: [
          AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color:
                  isPolling ? const Color(0xFFF59E0B) : const Color(0xFF10B981),
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              terminalMsg,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: pal.textPrimary,
              ),
            ),
          ),
          if (isPolling)
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
        ],
      ),
    );
  }
}

class _MobileQuickActionStrip extends StatelessWidget {
  final String selectedDate;
  final bool isPolling;
  final int mockGpsCount;
  final VoidCallback onPickDate;
  final VoidCallback onResetToday;
  final VoidCallback onPullTerminal;
  final VoidCallback onOpenGpsCheckIn;
  final VoidCallback onOpenMockAnomaly;

  const _MobileQuickActionStrip({
    required this.selectedDate,
    required this.isPolling,
    required this.mockGpsCount,
    required this.onPickDate,
    required this.onResetToday,
    required this.onPullTerminal,
    required this.onOpenGpsCheckIn,
    required this.onOpenMockAnomaly,
  });

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _MobileDatePickerChip(selectedDate: selectedDate, onTap: onPickDate),
          if (selectedDate != PdksDashboardNotifier.todayDateKey()) ...[
            const SizedBox(width: 6),
            ActionChip(
              visualDensity: VisualDensity.compact,
              avatar: const Icon(
                Icons.today_rounded,
                size: 14,
                color: Color(0xFF10B981),
              ),
              label: const Text(
                'Bugüne Dön',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
              ),
              onPressed: onResetToday,
            ),
          ],
          const SizedBox(width: 6),
          ActionChip(
            key: const ValueKey('mobile_terminal_pull_button'),
            visualDensity: VisualDensity.compact,
            avatar: const Icon(
              Icons.sync_rounded,
              size: 15,
              color: Color(0xFF0284C7),
            ),
            label: const Text(
              'Veri Çek',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            onPressed: isPolling ? null : onPullTerminal,
          ),
          const SizedBox(width: 6),
          ActionChip(
            key: const ValueKey('mobile_qr_gps_checkin_button'),
            visualDensity: VisualDensity.compact,
            avatar: const Icon(
              Icons.my_location_rounded,
              size: 15,
              color: Color(0xFF10B981),
            ),
            label: const Text(
              'Saha GPS Giriş',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
            ),
            onPressed: onOpenGpsCheckIn,
          ),
          if (mockGpsCount > 0) ...[
            const SizedBox(width: 6),
            _MobileMockGpsAnomalyChip(
              count: mockGpsCount,
              onTap: onOpenMockAnomaly,
            ),
          ],
        ],
      ),
    );
  }
}

class _MobileDatePickerChip extends StatelessWidget {
  final String selectedDate;
  final VoidCallback onTap;

  const _MobileDatePickerChip({
    required this.selectedDate,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      key: const ValueKey('mobile_calendar_date_picker_button'),
      visualDensity: VisualDensity.compact,
      avatar: const Icon(
        Icons.calendar_month_rounded,
        size: 15,
        color: Color(0xFF0284C7),
      ),
      label: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            PdksDashboardNotifier.formatDisplayDate(selectedDate),
            style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(width: 4),
          const Icon(Icons.arrow_drop_down_rounded, size: 16),
        ],
      ),
      onPressed: onTap,
    );
  }
}

class _MobileMockGpsAnomalyChip extends StatelessWidget {
  final int count;
  final VoidCallback onTap;

  const _MobileMockGpsAnomalyChip({
    required this.count,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ActionChip(
      key: const ValueKey('mobile_mock_gps_anomaly_chip'),
      visualDensity: VisualDensity.compact,
      backgroundColor: const Color(0xFFDC2626).withValues(alpha: 0.16),
      avatar: const Icon(
        Icons.gps_off_rounded,
        size: 15,
        color: Color(0xFFDC2626),
      ),
      label: Text(
        'Sahte GPS Anomalisi ($count)',
        style: const TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w800,
          color: Color(0xFFDC2626),
        ),
      ),
      onPressed: onTap,
    );
  }
}
