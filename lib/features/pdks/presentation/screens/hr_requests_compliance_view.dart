import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/guide/hasibu_user_guide_models.dart';
import '../../domain/pdks_models.dart';
import '../providers/pdks_providers.dart';
import '../widgets/employee_profile_avatar.dart';
import '../widgets/hasibu_full_page_scaffold.dart';
import '../widgets/hasibu_theme_palette.dart';
import 'employee_directory_picker.dart';
import 'employee_history_dossier_dialog.dart';
import 'live_attendance_punch_dialog.dart';
import 'pdks_operational_dialogs.dart';

// ============================================================================
// İK TALEP ONAY MERKEZİ & 4857 UYUM RADARI
// ============================================================================
class _HrComplianceMetricTile extends StatelessWidget {
  final String label;
  final String value;
  final String subValue;

  const _HrComplianceMetricTile({
    required this.label,
    required this.value,
    required this.subValue,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    return Container(
      width: 210,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: pal.subtle,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: pal.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            label,
            style: TextStyle(color: pal.textSecondary, fontSize: 12),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: TextStyle(
              color: pal.textPrimary,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            subValue,
            style: TextStyle(color: pal.textMuted, fontSize: 11),
          ),
        ],
      ),
    );
  }
}

class HrRequestsAndComplianceView extends ConsumerStatefulWidget {
  final bool initialCriticalOnly;

  const HrRequestsAndComplianceView({
    super.key,
    this.initialCriticalOnly = false,
  });

  @override
  ConsumerState<HrRequestsAndComplianceView> createState() =>
      _HrRequestsAndComplianceViewState();
}

class _HrRequestsAndComplianceViewState
    extends ConsumerState<HrRequestsAndComplianceView> {
  String? _lastFeedback;
  String? _selectedCardNo;
  String? _selectedAlertId;
  late bool _criticalOnlyFilter;
  late final TextEditingController _directorySearchCtrl;
  EmployeeDirectoryFilter _directoryEmploymentFilter =
      EmployeeDirectoryFilter.active;
  int? _directoryBranchFilterId;

  @override
  void initState() {
    super.initState();
    _criticalOnlyFilter = widget.initialCriticalOnly;
    _directorySearchCtrl = TextEditingController();
  }

  @override
  void dispose() {
    _directorySearchCtrl.dispose();
    super.dispose();
  }

  void _selectEmployeeCard(String cardNo, {String? alertId}) {
    setState(() {
      _selectedCardNo = cardNo;
      _selectedAlertId = alertId;
    });
  }

  Future<void> _openEmployeePicker(PdksDashboardState state) async {
    await showEmployeeDirectoryBottomSheet(
      context: context,
      keyPrefix: 'hr_compliance_picker',
      allStatuses: state.dailyStatuses,
      branches: state.branches,
      currentCardNo: _selectedCardNo ?? '',
      scopedBranchIds: state.effectiveBranchScopeIds,
      initialEmploymentFilter: _directoryEmploymentFilter,
      initialBranchFilterId: _directoryBranchFilterId,
      searchController: _directorySearchCtrl,
      onEmploymentFilterChanged: (f) => _directoryEmploymentFilter = f,
      onBranchFilterChanged: (b) => _directoryBranchFilterId = b,
      onSelectEmployee: (item) => _selectEmployeeCard(item.employee.cardNo),
    );
  }

  Color _alertSeverityColor(PdksAlertSeverity severity) {
    return switch (severity) {
      PdksAlertSeverity.critical => const Color(0xFFDC2626),
      PdksAlertSeverity.warning => const Color(0xFFD97706),
      PdksAlertSeverity.info => const Color(0xFF0284C7),
    };
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pdksDashboardProvider);
    final notifier = ref.read(pdksDashboardProvider.notifier);
    final pal = HasibuPalette.of(context);
    final requests = state.allHrRequests;
    final pendingCount = state.pendingHrRequestsCount;
    final mismatchCount = state.statutoryLeaveMismatchCount;
    final missingOutCount = state.missingCheckOutCount;
    final missingDocsCount = state.missingDocsStaffCount;
    final tamperedLogs = state.tamperedAttendanceLogs;
    final proactiveAlerts = state.proactiveAlerts;
    final criticalAlertsCount = state.criticalProactiveAlertsCount;
    final auditLogs = state.auditLogs;

    final statusByCard = {
      for (final s in state.dailyStatuses) s.employee.cardNo: s,
    };
    final selectedStatus =
        _selectedCardNo != null ? statusByCard[_selectedCardNo] : null;
    final activeAlert = _selectedAlertId != null
        ? proactiveAlerts.where((a) => a.id == _selectedAlertId).firstOrNull
        : null;
    final displayedAlerts = _criticalOnlyFilter
        ? proactiveAlerts
            .where((a) => a.severity == PdksAlertSeverity.critical)
            .toList(growable: false)
        : proactiveAlerts;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        // [HW-04] MANİPÜLE EDİLMİŞ KAYIT (HMAC-SHA256 integrityHash) KIRMIZI ALARM KALKANI
        if (tamperedLogs.isNotEmpty)
          Container(
            key: const ValueKey('tampered_attendance_alarm_card'),
            margin: const EdgeInsets.only(bottom: 16),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: const Color(0xFFDC2626).withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: const Color(0xFFDC2626), width: 1.5),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    const Icon(
                      Icons.gpp_bad_rounded,
                      color: Color(0xFFDC2626),
                      size: 22,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'KIRMIZI ALARM — Manipüle Edilmiş Kayıt Tespit Edildi (${tamperedLogs.length} Kayıt)',
                        style: const TextStyle(
                          color: Color(0xFFDC2626),
                          fontWeight: FontWeight.w800,
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 6),
                const Text(
                  'Aşağıdaki puantaj kayıtlarının saati sonradan değiştirilmiş veya HMAC-SHA256 (integrityHash) imzasıyla uyuşmuyor:',
                  style: TextStyle(
                    color: Color(0xFFDC2626),
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 8),
                for (final tLog in tamperedLogs.take(5))
                  InkWell(
                    key: ValueKey('tampered_log_item_${tLog.id}'),
                    borderRadius: BorderRadius.circular(6),
                    onTap: () => _selectEmployeeCard(tLog.cardNo),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        vertical: 3,
                        horizontal: 4,
                      ),
                      child: Text(
                        '• Manipüle Edilmiş Kayıt: Kart #${tLog.cardNo} • Tarih/Saat: ${tLog.dateKey} ${tLog.timeFormatted} • ${tLog.manipulationReasonLabel} • ID: ${tLog.id}',
                        style: const TextStyle(
                          color: Color(0xFFB91C1C),
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: pal.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: pal.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Text(
                    'İK Talepleri & 4857 Uyum Radarı',
                    style: TextStyle(
                      fontSize: 15.5,
                      fontWeight: FontWeight.w800,
                      color: pal.textPrimary,
                    ),
                  ),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      OutlinedButton.icon(
                        key: const ValueKey('hr_radar_new_request_button'),
                        onPressed: () {
                          final activeStaff = state.filteredByBranch;
                          final defaultEmp = activeStaff.isNotEmpty
                              ? activeStaff.first.employee
                              : (state.dailyStatuses.isNotEmpty
                                  ? state.dailyStatuses.first.employee
                                  : null);
                          if (defaultEmp != null) {
                            showCreateHrRequestDialog(
                              context,
                              ref,
                              employee: defaultEmp,
                              allowEmployeeSwitch: true,
                            );
                          }
                        },
                        icon: const Icon(Icons.add_task_rounded, size: 16),
                        label: const Text('Yeni Talep'),
                      ),
                      FilledButton.tonalIcon(
                        key: const ValueKey('sync_4857_leave_button'),
                        onPressed: () async {
                          final updated = await ref
                              .read(pdksDashboardProvider.notifier)
                              .syncStatutoryLeaveEntitlements();
                          if (mounted) {
                            setState(() {
                              _lastFeedback = updated > 0
                                  ? '4857 İş Kanunu Md. 53 uyarınca $updated personelin yıllık izin hakedişi kıdem yılına göre güncellendi.'
                                  : 'Tüm personellerin yıllık izin hakedişleri 4857 İş Kanunu kıdem süreleriyle tam uyumlu.';
                            });
                          }
                        },
                        icon: const Icon(Icons.gavel_rounded, size: 16),
                        label: Text(
                          mismatchCount > 0
                              ? '4857 Eşitle ($mismatchCount)'
                              : '4857 Denetle',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  _HrComplianceMetricTile(
                    label: 'Onay Bekleyen Talepler',
                    value: '$pendingCount Talep',
                    subValue: 'Toplam Kayıt: ${requests.length}',
                  ),
                  _HrComplianceMetricTile(
                    label: 'Bugün Eksik Çıkış (Tek Okuma)',
                    value: '$missingOutCount Kişi',
                    subValue: 'Tarih: ${state.selectedDate}',
                  ),
                  _HrComplianceMetricTile(
                    label: 'Eksik Zorunlu Özlük Evrakı',
                    value: '$missingDocsCount Personel',
                    subValue: '6 zorunlu resmi evrak denetimi',
                  ),
                  _HrComplianceMetricTile(
                    label: '4857 Kıdem İzin Farkı',
                    value: '$mismatchCount Personel',
                    subValue: '1-5y: 14g • 5-15y: 20g • 15+y: 26g',
                  ),
                  _HrComplianceMetricTile(
                    label: 'Proaktif İhbar & Uyum',
                    value: '${proactiveAlerts.length} Uyarı',
                    subValue:
                        'Kritik: ${state.criticalProactiveAlertsCount} • Evrak/25-II-g',
                  ),
                  _HrComplianceMetricTile(
                    label: 'Bütünlük & Manipülasyon Denetimi',
                    value: tamperedLogs.isEmpty
                        ? 'Tam Bütünlük'
                        : '${tamperedLogs.length} Manipüle Kayıt!',
                    subValue: tamperedLogs.isEmpty
                        ? 'Tüm puantaj imzaları doğrulandı'
                        : 'Manipüle Edilmiş Kayıt Alarmı',
                  ),
                ],
              ),
              if (_lastFeedback != null) ...[
                const SizedBox(height: 12),
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: const Color(0xFF059669).withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    _lastFeedback!,
                    style: const TextStyle(
                      color: Color(0xFF059669),
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),
        // SEÇİLİ PERSONEL KARTI & HIZLI İŞLEM PANELİ
        _SelectedEmployeeActionPanel(
          selectedStatus: selectedStatus,
          isReadOnlyLocked: state.isCommercialWriteLocked,
          alertCount: selectedStatus == null
              ? 0
              : proactiveAlerts
                  .where(
                    (a) => a.employeeCardNo == selectedStatus.employee.cardNo,
                  )
                  .length,
          manipulatedCount: selectedStatus == null
              ? 0
              : tamperedLogs
                  .where((l) => l.cardNo == selectedStatus.employee.cardNo)
                  .length,
          onOpenPicker: () => _openEmployeePicker(state),
          onClearSelection: () => setState(() {
            _selectedCardNo = null;
            _selectedAlertId = null;
          }),
          onOpenDossier: (emp) => showEmployeeHistoryAndDossierDialog(
            context,
            ref,
            emp,
            initialTabIndex: 0,
          ),
          onOpenDocs: (emp) => showEmployeeHistoryAndDossierDialog(
            context,
            ref,
            emp,
            initialTabIndex: 1,
          ),
          onAddOrEditPunch: (emp) {
            final useAlertDate = activeAlert != null &&
                activeAlert.employeeCardNo == emp.cardNo &&
                activeAlert.category != PdksAlertCategory.documentExpiry &&
                activeAlert.category != PdksAlertCategory.probationEnding;
            showLiveAttendancePunchDialog(
              context,
              ref,
              initialEmployee: emp,
              initialDateKey:
                  useAlertDate ? activeAlert.dateKey : state.selectedDate,
            );
          },
          onCompleteMissingOut: (st) async {
            await notifier.quickCompleteMissingCheckOut(st);
            if (mounted) {
              setState(() {
                _lastFeedback =
                    '${st.employee.fullName} için eksik çıkış (${st.shift.endTime}) tamamlandı.';
              });
            }
          },
          onAssignLeave: (emp, leaveType) async {
            await notifier.assignLeaveOrReport(
              employeeId: emp.id,
              leaveType: leaveType,
              note: '${leaveType.label} (4857 Uyum Radarı)',
            );
            if (mounted) {
              setState(() {
                _lastFeedback =
                    '${emp.fullName} için ${state.selectedDate} tarihinde ${leaveType.label} işlendi.';
              });
            }
          },
          onCreateHrRequest: (emp) => showCreateHrRequestDialog(
            context,
            ref,
            employee: emp,
            allowEmployeeSwitch: false,
          ),
        ),
        const SizedBox(height: 16),
        // PROAKTİF UYUM & İHBAR RADARI (4857 25/II-g, Evrak Bitiş, Deneme Süresi, Eksik Çıkış)
        Container(
          key: const ValueKey('proactive_compliance_alerts_card'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pal.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: proactiveAlerts.any(
                (a) => a.severity == PdksAlertSeverity.critical,
              )
                  ? const Color(0xFFDC2626).withValues(alpha: 0.45)
                  : pal.border,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Wrap(
                spacing: 10,
                runSpacing: 8,
                alignment: WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: proactiveAlerts.isEmpty
                            ? const Color(0xFF059669)
                            : const Color(0xFFD97706),
                        size: 20,
                      ),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Text(
                          'Proaktif Uyum & İhbar Radarı (${proactiveAlerts.length} Bildirim)',
                          style: TextStyle(
                            fontSize: 14.5,
                            fontWeight: FontWeight.w800,
                            color: pal.textPrimary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [
                      ChoiceChip(
                        key: const ValueKey('hr_alerts_filter_all'),
                        visualDensity: VisualDensity.compact,
                        label: Text('Tümü (${proactiveAlerts.length})'),
                        selected: !_criticalOnlyFilter,
                        onSelected: (_) =>
                            setState(() => _criticalOnlyFilter = false),
                      ),
                      ChoiceChip(
                        key: const ValueKey('hr_alerts_filter_critical'),
                        visualDensity: VisualDensity.compact,
                        label: Text('Kritik ($criticalAlertsCount)'),
                        selected: _criticalOnlyFilter,
                        onSelected: (_) =>
                            setState(() => _criticalOnlyFilter = true),
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'İşlem yapmak için personel kartına dokunun: Ardışık 2+ gün devamsızlık (4857 Md. 25/II-g), süresi dolan/yaklaşan İSG ve sağlık raporları, deneme süresi bitişleri ve eksik çıkış kayıtları.',
                style: TextStyle(fontSize: 11.5, color: pal.textSecondary),
              ),
              const SizedBox(height: 10),
              if (proactiveAlerts.isEmpty)
                Text(
                  'Seçili tarih itibarıyla kritik İK veya mevzuat uyarısı bulunmuyor.',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: pal.textMuted,
                  ),
                )
              else if (displayedAlerts.isEmpty)
                Wrap(
                  spacing: 10,
                  runSpacing: 6,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      'Kritik seviyede uyarı bulunmuyor (${proactiveAlerts.length} diğer bildirim mevcut).',
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: pal.textMuted,
                      ),
                    ),
                    TextButton(
                      onPressed: () =>
                          setState(() => _criticalOnlyFilter = false),
                      child: const Text('Tümünü Göster'),
                    ),
                  ],
                )
              else
                for (final alert in displayedAlerts)
                  _ProactiveAlertEmployeeCard(
                    alert: alert,
                    status: statusByCard[alert.employeeCardNo],
                    severityColor: _alertSeverityColor(alert.severity),
                    isSelected: _selectedAlertId == alert.id ||
                        (_selectedAlertId == null &&
                            _selectedCardNo == alert.employeeCardNo),
                    onSelect: () => _selectEmployeeCard(
                      alert.employeeCardNo,
                      alertId: alert.id,
                    ),
                    onOpenDossier: statusByCard[alert.employeeCardNo] == null
                        ? null
                        : () => showEmployeeHistoryAndDossierDialog(
                              context,
                              ref,
                              statusByCard[alert.employeeCardNo]!.employee,
                              initialTabIndex:
                                  alert.category ==
                                          PdksAlertCategory.documentExpiry
                                      ? 1
                                      : 0,
                            ),
                    onOpenPunch: statusByCard[alert.employeeCardNo] == null
                        ? null
                        : () => showLiveAttendancePunchDialog(
                              context,
                              ref,
                              initialEmployee:
                                  statusByCard[alert.employeeCardNo]!.employee,
                              initialDateKey: alert.category !=
                                          PdksAlertCategory.documentExpiry &&
                                      alert.category !=
                                          PdksAlertCategory.probationEnding
                                  ? alert.dateKey
                                  : state.selectedDate,
                            ),
                  ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          'Personel İzin, Fazla Mesai & Hareket Düzeltme Talepleri (${requests.length})',
          style: TextStyle(
            fontSize: 14.5,
            fontWeight: FontWeight.w700,
            color: pal.textPrimary,
          ),
        ),
        const SizedBox(height: 8),
        for (final req in requests)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: pal.card,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: req.status == HrRequestStatus.pending
                    ? const Color(0xFFD97706).withValues(alpha: 0.45)
                    : pal.border,
              ),
            ),
            child: Wrap(
              spacing: 12,
              runSpacing: 8,
              alignment: WrapAlignment.spaceBetween,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 560),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Wrap(
                        spacing: 8,
                        runSpacing: 4,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          InkWell(
                            key: ValueKey('hr_request_select_emp_${req.id}'),
                            borderRadius: BorderRadius.circular(6),
                            onTap: () =>
                                _selectEmployeeCard(req.employeeCardNo),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                                vertical: 1,
                              ),
                              child: Text(
                                '${req.employeeName} (#${req.employeeCardNo})',
                                style: TextStyle(
                                  fontWeight: FontWeight.w800,
                                  fontSize: 13.5,
                                  color: pal.accent,
                                  decoration: TextDecoration.underline,
                                ),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: const Color(0xFF0284C7)
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              req.type.label,
                              style: const TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFF0284C7),
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: switch (req.status) {
                                HrRequestStatus.pending =>
                                  const Color(0xFFD97706).withValues(alpha: 0.15),
                                HrRequestStatus.approved =>
                                  const Color(0xFF059669).withValues(alpha: 0.15),
                                HrRequestStatus.rejected =>
                                  const Color(0xFFDC2626).withValues(alpha: 0.15),
                              },
                              borderRadius: BorderRadius.circular(6),
                            ),
                            child: Text(
                              req.status.label,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: switch (req.status) {
                                  HrRequestStatus.pending =>
                                    const Color(0xFFD97706),
                                  HrRequestStatus.approved =>
                                    const Color(0xFF059669),
                                  HrRequestStatus.rejected =>
                                    const Color(0xFFDC2626),
                                },
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        'Tarih: ${req.targetDate}${req.endDate != null ? " -> ${req.endDate}" : ""}'
                        '${req.requestedTime != null ? " • Saat: ${req.requestedTime}" : ""}'
                        '${req.overtimeMinutes > 0 ? " • Süre: +${req.overtimeMinutes} dk" : ""}'
                        ' • Açıklama: ${req.reason}',
                        style: TextStyle(
                          fontSize: 12,
                          color: pal.textSecondary,
                        ),
                      ),
                      if (req.reviewerNote != null &&
                          req.reviewerNote!.isNotEmpty) ...[
                        const SizedBox(height: 3),
                        Text(
                          'İK Notu: ${req.reviewerNote}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w600,
                            color: pal.textPrimary,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (req.status == HrRequestStatus.pending)
                  Wrap(
                    spacing: 8,
                    children: [
                      FilledButton.icon(
                        key: ValueKey('approve_hr_req_${req.id}'),
                        style: FilledButton.styleFrom(
                          backgroundColor: const Color(0xFF059669),
                          foregroundColor: Colors.white,
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: state.isCommercialWriteLocked
                            ? null
                            : () async {
                                final msg = await ref
                                    .read(pdksDashboardProvider.notifier)
                                    .reviewHrRequest(
                                      request: req,
                                      approve: true,
                                    );
                                if (mounted) {
                                  setState(() => _lastFeedback = msg);
                                }
                              },
                        icon: const Icon(Icons.check_rounded, size: 16),
                        label: Text(
                          state.isCommercialWriteLocked
                              ? 'Salt-Okunur Kilitli'
                              : 'Onayla & Puantaja İşle',
                        ),
                      ),
                      OutlinedButton.icon(
                        key: ValueKey('reject_hr_req_${req.id}'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: const Color(0xFFDC2626),
                          visualDensity: VisualDensity.compact,
                        ),
                        onPressed: state.isCommercialWriteLocked
                            ? null
                            : () async {
                                final msg = await ref
                                    .read(pdksDashboardProvider.notifier)
                                    .reviewHrRequest(
                                      request: req,
                                      approve: false,
                                    );
                                if (mounted) {
                                  setState(() => _lastFeedback = msg);
                                }
                              },
                        icon: const Icon(Icons.close_rounded, size: 16),
                        label: const Text('Reddet'),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        const SizedBox(height: 18),
        // [AUD-01] & [AUD-02] SİLİNEMEZ DENETİM İZİ (audit_logs) TABLOSU
        Container(
          key: const ValueKey('immutable_audit_logs_section'),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: pal.card,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: pal.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Icon(
                    Icons.verified_user_rounded,
                    color: Color(0xFF0284C7),
                    size: 19,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'Silinemez Denetim İzi — Audit Logs (${auditLogs.length} Kayıt)',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: pal.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                '1-Tıkla Eksik Çıkış Tamamlama, İK Talep Onaylama, Yıllık İzin Hakediş Eşitleme ve Sahte GPS engellemeleri HMAC-SHA256 zinciriyle değiştirilemez şekilde kaydedilir.',
                style: TextStyle(fontSize: 11.5, color: pal.textSecondary),
              ),
              const SizedBox(height: 8),
              if (auditLogs.isEmpty)
                Text(
                  'Henüz denetim izi kaydı oluşmadı.',
                  style: TextStyle(fontSize: 12, color: pal.textMuted),
                ),
              for (final entry in auditLogs.take(8))
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    '[${entry.timestamp.toIso8601String().substring(0, 16).replaceFirst('T', ' ')}] '
                    '${entry.actionType} • Aktör: ${entry.actorEmployeeId} • Hedef: ${entry.targetRecordId} '
                    '(${entry.oldValue} -> ${entry.newValue}) • Hash: #${entry.hash.substring(0, 10)}',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w600,
                      color: pal.textPrimary,
                    ),
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectedEmployeeActionPanel extends StatelessWidget {
  final EmployeeDailyStatus? selectedStatus;
  final bool isReadOnlyLocked;
  final int alertCount;
  final int manipulatedCount;
  final VoidCallback onOpenPicker;
  final VoidCallback onClearSelection;
  final ValueChanged<Employee> onOpenDossier;
  final ValueChanged<Employee> onOpenDocs;
  final ValueChanged<Employee> onAddOrEditPunch;
  final ValueChanged<EmployeeDailyStatus> onCompleteMissingOut;
  final void Function(Employee emp, LeaveType leaveType) onAssignLeave;
  final ValueChanged<Employee> onCreateHrRequest;

  const _SelectedEmployeeActionPanel({
    required this.selectedStatus,
    required this.isReadOnlyLocked,
    required this.alertCount,
    required this.manipulatedCount,
    required this.onOpenPicker,
    required this.onClearSelection,
    required this.onOpenDossier,
    required this.onOpenDocs,
    required this.onAddOrEditPunch,
    required this.onCompleteMissingOut,
    required this.onAssignLeave,
    required this.onCreateHrRequest,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final st = selectedStatus;

    return Container(
      key: const ValueKey('hr_selected_employee_action_panel'),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: pal.card,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: st != null ? pal.accent.withValues(alpha: 0.55) : pal.border,
          width: st != null ? 1.4 : 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 10,
            runSpacing: 8,
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: [
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    Icons.badge_outlined,
                    size: 19,
                    color: pal.accent,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: Text(
                      'Seçili Personel Kartı & Hızlı İşlemler',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w800,
                        color: pal.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
              Wrap(
                spacing: 4,
                runSpacing: 4,
                crossAxisAlignment: WrapCrossAlignment.center,
                children: [
                  OutlinedButton.icon(
                    key: const ValueKey('hr_select_employee_button'),
                    style: OutlinedButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                    ),
                    onPressed: onOpenPicker,
                    icon: const Icon(Icons.person_search_rounded, size: 16),
                    label: Text(
                      st == null ? 'Personel Seç' : 'Personel Değiştir',
                    ),
                  ),
                  if (st != null)
                    IconButton(
                      tooltip: 'Seçimi Temizle',
                      visualDensity: VisualDensity.compact,
                      onPressed: onClearSelection,
                      icon: const Icon(Icons.close_rounded, size: 18),
                    ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),
          if (st == null)
            Text(
              'İşlem yapmak için aşağıdaki uyarı veya talep listesinden bir personel kartına dokunun ya da "Personel Seç" butonunu kullanın.',
              style: TextStyle(fontSize: 12, color: pal.textSecondary),
            )
          else ...[
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: pal.subtle,
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: pal.border),
              ),
              child: Row(
                children: [
                  EmployeeProfileAvatar(
                    employee: st.employee,
                    size: 42,
                    borderColor: attendanceStateColor(st.state)
                        .withValues(alpha: 0.5),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Wrap(
                          spacing: 8,
                          runSpacing: 4,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            Text(
                              '${st.employee.fullName} (#${st.employee.cardNo})',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                                color: pal.textPrimary,
                              ),
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 7,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: attendanceStateColor(st.state)
                                    .withValues(alpha: 0.14),
                                borderRadius: BorderRadius.circular(6),
                              ),
                              child: Text(
                                st.state.label,
                                style: TextStyle(
                                  fontSize: 10.5,
                                  fontWeight: FontWeight.w800,
                                  color: attendanceStateColor(st.state),
                                ),
                              ),
                            ),
                            if (alertCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDC2626)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$alertCount Uyarı',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              ),
                            if (manipulatedCount > 0)
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFDC2626)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(6),
                                ),
                                child: Text(
                                  '$manipulatedCount Manipüle',
                                  style: const TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: Color(0xFFDC2626),
                                  ),
                                ),
                              ),
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '${st.branch.name} • ${st.department.name} • Vardiya: ${st.shift.startTime}-${st.shift.endTime}'
                          '${st.firstCheckIn != null ? " • Giriş: ${st.firstCheckIn!.timeFormatted}" : ""}'
                          '${st.lastCheckOut != null && st.lastCheckOut!.id != st.firstCheckIn?.id ? " • Çıkış: ${st.lastCheckOut!.timeFormatted}" : ""}',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: pal.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                OutlinedButton.icon(
                  key: ValueKey('hr_action_open_dossier_${st.employee.cardNo}'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => onOpenDossier(st.employee),
                  icon: const Icon(Icons.folder_shared_outlined, size: 15),
                  label: const Text('Özlük & Geçmiş'),
                ),
                OutlinedButton.icon(
                  key: ValueKey('hr_action_open_docs_${st.employee.cardNo}'),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: () => onOpenDocs(st.employee),
                  icon: const Icon(Icons.description_outlined, size: 15),
                  label: const Text('Evraklar'),
                ),
                FilledButton.tonalIcon(
                  key: ValueKey('hr_action_add_punch_${st.employee.cardNo}'),
                  style: FilledButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: isReadOnlyLocked
                      ? null
                      : () => onAddOrEditPunch(st.employee),
                  icon: const Icon(Icons.more_time_rounded, size: 15),
                  label: const Text('Giriş / Çıkış Ekle-Düzelt'),
                ),
                if (st.hasMissingCheckOut)
                  FilledButton.tonalIcon(
                    key: ValueKey(
                      'hr_action_complete_checkout_${st.employee.cardNo}',
                    ),
                    style: FilledButton.styleFrom(
                      visualDensity: VisualDensity.compact,
                      backgroundColor:
                          const Color(0xFFD97706).withValues(alpha: 0.16),
                      foregroundColor: const Color(0xFFB45309),
                    ),
                    onPressed: isReadOnlyLocked
                        ? null
                        : () => onCompleteMissingOut(st),
                    icon: const Icon(Icons.bolt_rounded, size: 15),
                    label: Text(
                      'Eksik Çıkışı Tamamla (${st.shift.endTime})',
                    ),
                  ),
                PopupMenuButton<LeaveType>(
                  key: ValueKey('hr_action_assign_leave_${st.employee.cardNo}'),
                  enabled: !isReadOnlyLocked,
                  tooltip: 'Seçili personele izin veya rapor ata',
                  onSelected: (leaveType) =>
                      onAssignLeave(st.employee, leaveType),
                  itemBuilder: (_) => [
                    for (final lt in LeaveType.values)
                      PopupMenuItem<LeaveType>(
                        value: lt,
                        child: Text(lt.label),
                      ),
                  ],
                  child: IgnorePointer(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(
                        visualDensity: VisualDensity.compact,
                      ),
                      onPressed: isReadOnlyLocked ? null : () {},
                      icon: const Icon(Icons.event_available_rounded, size: 15),
                      label: const Text('İzin / Rapor Ata'),
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  key: ValueKey(
                    'hr_action_create_request_${st.employee.cardNo}',
                  ),
                  style: OutlinedButton.styleFrom(
                    visualDensity: VisualDensity.compact,
                  ),
                  onPressed: isReadOnlyLocked
                      ? null
                      : () => onCreateHrRequest(st.employee),
                  icon: const Icon(Icons.add_task_rounded, size: 15),
                  label: const Text('Yeni İK Talebi'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}

class _ProactiveAlertEmployeeCard extends StatelessWidget {
  final PdksProactiveAlert alert;
  final EmployeeDailyStatus? status;
  final Color severityColor;
  final bool isSelected;
  final VoidCallback onSelect;
  final VoidCallback? onOpenDossier;
  final VoidCallback? onOpenPunch;

  const _ProactiveAlertEmployeeCard({
    required this.alert,
    required this.status,
    required this.severityColor,
    required this.isSelected,
    required this.onSelect,
    this.onOpenDossier,
    this.onOpenPunch,
  });

  @override
  Widget build(BuildContext context) {
    final pal = HasibuPalette.of(context);
    final st = status;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: isSelected
            ? severityColor.withValues(alpha: 0.14)
            : severityColor.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          key: ValueKey('proactive_alert_${alert.id}'),
          borderRadius: BorderRadius.circular(10),
          onTap: onSelect,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: isSelected
                    ? severityColor
                    : severityColor.withValues(alpha: 0.35),
                width: isSelected ? 1.6 : 1,
              ),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    if (st != null) ...[
                      EmployeeProfileAvatar(employee: st.employee, size: 34),
                      const SizedBox(width: 10),
                    ],
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Wrap(
                            spacing: 8,
                            runSpacing: 4,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 7,
                                  vertical: 2,
                                ),
                                decoration: BoxDecoration(
                                  color: severityColor.withValues(alpha: 0.16),
                                  borderRadius: BorderRadius.circular(5),
                                ),
                                child: Text(
                                  '${alert.severity.label.toUpperCase()} • ${alert.category.label}',
                                  style: TextStyle(
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: severityColor,
                                  ),
                                ),
                              ),
                              Text(
                                '${alert.employeeName} (#${alert.employeeCardNo})',
                                style: TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w800,
                                  color: pal.textPrimary,
                                ),
                              ),
                              Text(
                                alert.dateKey,
                                style: TextStyle(
                                  fontSize: 11,
                                  color: pal.textMuted,
                                ),
                              ),
                            ],
                          ),
                          if (st != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              '${st.branch.name} • ${st.department.name}',
                              style: TextStyle(
                                fontSize: 11,
                                color: pal.textSecondary,
                              ),
                            ),
                          ],
                          const SizedBox(height: 4),
                          Text(
                            alert.title,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: pal.textPrimary,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            alert.detail,
                            style: TextStyle(
                              fontSize: 11.5,
                              color: pal.textSecondary,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 6),
                    Icon(
                      isSelected
                          ? Icons.check_circle_rounded
                          : Icons.touch_app_outlined,
                      size: 18,
                      color: isSelected ? severityColor : pal.textMuted,
                    ),
                  ],
                ),
                if (isSelected && (onOpenDossier != null || onOpenPunch != null)) ...[
                  const SizedBox(height: 8),
                  Wrap(
                    key: ValueKey('alert_inline_actions_${alert.id}'),
                    spacing: 8,
                    runSpacing: 6,
                    children: [
                      if (onOpenDossier != null)
                        OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: onOpenDossier,
                          icon: Icon(
                            alert.category == PdksAlertCategory.documentExpiry
                                ? Icons.description_outlined
                                : Icons.folder_shared_outlined,
                            size: 14,
                          ),
                          label: Text(
                            alert.category == PdksAlertCategory.documentExpiry
                                ? 'Evrakları Aç'
                                : 'Personel Dosyası',
                            style: const TextStyle(fontSize: 11.5),
                          ),
                        ),
                      if (onOpenPunch != null)
                        FilledButton.tonalIcon(
                          style: FilledButton.styleFrom(
                            visualDensity: VisualDensity.compact,
                          ),
                          onPressed: onOpenPunch,
                          icon: const Icon(Icons.more_time_rounded, size: 14),
                          label: const Text(
                            'Hareket Ekle / Düzelt',
                            style: TextStyle(fontSize: 11.5),
                          ),
                        ),
                    ],
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

Future<void> showHrRequestsAndComplianceDialog(
  BuildContext context,
  WidgetRef ref, {
  bool initialCriticalOnly = false,
}) async {
  await Navigator.of(context).push<void>(
    MaterialPageRoute<void>(
      builder: (pageContext) {
        final pal = HasibuPalette.of(pageContext);
        return HasibuFullPageScaffold(
          maxWidth: 1080,
          useCloseIcon: false,
          guideTopicId: HasibuGuideTopicId.hrRequests,
          title: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: pal.accent.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.fact_check_rounded,
                  color: pal.accent,
                  size: 18,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'İK Talep Onay Merkezi & 4857 Uyum Radarı',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w800,
                        color: pal.textPrimary,
                      ),
                    ),
                    Text(
                      'Kritik Uyarılar, Personel Kartı İşlemleri ve Mevzuat Denetimi',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11.5,
                        color: pal.textSecondary,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          body: HrRequestsAndComplianceView(
            initialCriticalOnly: initialCriticalOnly,
          ),
        );
      },
    ),
  );
}
