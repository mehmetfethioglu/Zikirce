import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/pdks_models.dart';
import 'attendance_absence_report_view.dart';
import 'attendance_correction_settings_view.dart';
import 'branch_qr_gps_checkin_view.dart';
import 'company_branches_settings_view.dart';
import 'employee_portal_view.dart';
import 'employees_management_settings_view.dart';
import 'hr_requests_compliance_view.dart';
import 'kiosk_attendance_view.dart';
import 'leaves_and_reports_view.dart';
import 'live_attendance_dashboard_view.dart';
import 'monthly_puantaj_matrix_view.dart';
import 'shift_tolerance_settings_view.dart';
import 'tenfei_terminals_sync_view.dart';

/// Ana kabuk sol menü ve alt gezinme çubuğu hedef tanımı.
class HasibuShellDestination {
  final String id;
  final String sectionTitle;
  final HasibuModule module;
  final IconData icon;
  final IconData selectedIcon;
  final String label;
  final String mobileShortLabel;
  final Widget view;
  final int badgeCount;

  const HasibuShellDestination({
    required this.id,
    required this.sectionTitle,
    required this.module,
    required this.icon,
    required this.selectedIcon,
    required this.label,
    required this.mobileShortLabel,
    required this.view,
    this.badgeCount = 0,
  });
}

/// Kullanıcının yetkili modüllerine göre görünür kabuk hedeflerini çözer.
List<HasibuShellDestination> resolveHasibuShellDestinations({
  required BuildContext context,
  required WidgetRef ref,
  required List<HasibuModule> allowedModules,
  required int pendingHrCount,
}) {
  final hasPdks = allowedModules.contains(HasibuModule.pdksHr);
  final hasPortal = allowedModules.contains(HasibuModule.employeePortal);
  final hasSettings = allowedModules.contains(HasibuModule.systemSettings);

  return <HasibuShellDestination>[
    if (hasPdks) ..._pdksCoreDestinations(context, ref, pendingHrCount),
    if (hasPdks) ..._pdksTerminalDestinations(),
    if (hasPortal) ..._portalDestinations(includeGpsShortcut: !hasPdks),
    if (hasSettings) ..._settingsDestinations(),
  ];
}

/// Mobil alt gezinti çubuğunda gösterilecek en fazla 4 ana hedefi seçer.
List<HasibuShellDestination> selectMobileBottomDestinations(
  List<HasibuShellDestination> all,
) {
  final byId = {for (final d in all) d.id: d};
  if (byId.containsKey('live_pdks')) {
    return [
      byId['live_pdks']!,
      if (byId.containsKey('attendance_report')) byId['attendance_report']!,
      if (byId.containsKey('leaves_reports')) byId['leaves_reports']!,
      if (byId.containsKey('company_branches'))
        byId['company_branches']!
      else if (byId.containsKey('employee_portal'))
        byId['employee_portal']!,
    ];
  }
  return all.take(4).toList(growable: false);
}

List<HasibuShellDestination> _pdksCoreDestinations(
  BuildContext context,
  WidgetRef ref,
  int pendingHrCount,
) {
  return <HasibuShellDestination>[
    HasibuShellDestination(
      id: 'live_pdks',
      sectionTitle: 'PERSONEL & PDKS',
      module: HasibuModule.pdksHr,
      icon: Icons.dashboard_outlined,
      selectedIcon: Icons.dashboard_rounded,
      label: 'Canlı Yoklama',
      mobileShortLabel: 'Yoklama',
      view: LiveAttendanceDashboardView(
        onOpenHrCompliance: () =>
            showHrRequestsAndComplianceDialog(context, ref),
        onOpenCriticalAlerts: () => showHrRequestsAndComplianceDialog(
          context,
          ref,
          initialCriticalOnly: true,
        ),
      ),
    ),
    const HasibuShellDestination(
      id: 'attendance_report',
      sectionTitle: 'PERSONEL & PDKS',
      module: HasibuModule.pdksHr,
      icon: Icons.assessment_outlined,
      selectedIcon: Icons.assessment_rounded,
      label: 'Devam / Devamsızlık Raporu',
      mobileShortLabel: 'Rapor',
      view: AttendanceAbsenceReportView(),
    ),
    const HasibuShellDestination(
      id: 'monthly_puantaj',
      sectionTitle: 'PERSONEL & PDKS',
      module: HasibuModule.pdksHr,
      icon: Icons.grid_on_outlined,
      selectedIcon: Icons.grid_on_rounded,
      label: 'Aylık Puantaj Cetveli',
      mobileShortLabel: 'Puantaj',
      view: MonthlyPuantajMatrixView(),
    ),
    const HasibuShellDestination(
      id: 'leaves_reports',
      sectionTitle: 'PERSONEL & PDKS',
      module: HasibuModule.pdksHr,
      icon: Icons.medical_information_outlined,
      selectedIcon: Icons.medical_information_rounded,
      label: 'İzin & Raporlar',
      mobileShortLabel: 'İzinler',
      view: LeavesAndReportsSettingsView(),
    ),
    const HasibuShellDestination(
      id: 'attendance_correction',
      sectionTitle: 'PERSONEL & PDKS',
      module: HasibuModule.pdksHr,
      icon: Icons.edit_calendar_outlined,
      selectedIcon: Icons.edit_calendar_rounded,
      label: 'Hareket Düzeltme',
      mobileShortLabel: 'Düzeltme',
      view: AttendanceCorrectionSettingsView(),
    ),
    HasibuShellDestination(
      id: 'hr_requests',
      sectionTitle: 'PERSONEL & PDKS',
      module: HasibuModule.pdksHr,
      icon: Icons.fact_check_outlined,
      selectedIcon: Icons.fact_check_rounded,
      label: 'İK Talepleri & Uyum',
      mobileShortLabel: 'Talepler',
      view: const HrRequestsAndComplianceView(),
      badgeCount: pendingHrCount,
    ),
  ];
}

List<HasibuShellDestination> _pdksTerminalDestinations() {
  return const <HasibuShellDestination>[
    HasibuShellDestination(
      id: 'face_terminals',
      sectionTitle: 'PERSONEL & PDKS',
      module: HasibuModule.pdksHr,
      icon: Icons.face_retouching_natural_outlined,
      selectedIcon: Icons.face_retouching_natural_rounded,
      label: 'Yüz Okutma Terminali',
      mobileShortLabel: 'Terminal',
      view: TenfeiTerminalsAndSyncView(),
    ),
    HasibuShellDestination(
      id: 'kiosk_mode',
      sectionTitle: 'PERSONEL & PDKS',
      module: HasibuModule.pdksHr,
      icon: Icons.tablet_mac_outlined,
      selectedIcon: Icons.tablet_mac_rounded,
      label: 'Kiosk Yoklama',
      mobileShortLabel: 'Kiosk',
      view: KioskAttendanceView(),
    ),
    HasibuShellDestination(
      id: 'branch_qr_gps',
      sectionTitle: 'PERSONEL & PDKS',
      module: HasibuModule.pdksHr,
      icon: Icons.location_on_outlined,
      selectedIcon: Icons.location_on_rounded,
      label: 'Şube GPS Yoklama',
      mobileShortLabel: 'GPS',
      view: BranchQrGpsCheckInView(),
    ),
  ];
}

List<HasibuShellDestination> _portalDestinations({
  required bool includeGpsShortcut,
}) {
  return <HasibuShellDestination>[
    const HasibuShellDestination(
      id: 'employee_portal',
      sectionTitle: 'PERSONEL PORTALI',
      module: HasibuModule.employeePortal,
      icon: Icons.badge_outlined,
      selectedIcon: Icons.badge_rounded,
      label: 'Personel Portalı',
      mobileShortLabel: 'Portalım',
      view: EmployeeSelfServicePortalView(),
    ),
    if (includeGpsShortcut)
      const HasibuShellDestination(
        id: 'branch_qr_gps',
        sectionTitle: 'PERSONEL PORTALI',
        module: HasibuModule.employeePortal,
        icon: Icons.location_on_outlined,
        selectedIcon: Icons.location_on_rounded,
        label: 'Şube GPS Yoklama',
        mobileShortLabel: 'GPS',
        view: BranchQrGpsCheckInView(),
      ),
  ];
}

List<HasibuShellDestination> _settingsDestinations() {
  return const <HasibuShellDestination>[
    HasibuShellDestination(
      id: 'employees_mgmt',
      sectionTitle: 'YÖNETİM & AYARLAR',
      module: HasibuModule.systemSettings,
      icon: Icons.manage_accounts_outlined,
      selectedIcon: Icons.manage_accounts_rounded,
      label: 'Personel & Bölüm',
      mobileShortLabel: 'Personel',
      view: EmployeesManagementSettingsView(),
    ),
    HasibuShellDestination(
      id: 'shifts_settings',
      sectionTitle: 'YÖNETİM & AYARLAR',
      module: HasibuModule.systemSettings,
      icon: Icons.schedule_outlined,
      selectedIcon: Icons.schedule_rounded,
      label: 'Mesai & Vardiya',
      mobileShortLabel: 'Vardiya',
      view: ShiftAndLateToleranceSettingsView(),
    ),
    HasibuShellDestination(
      id: 'company_branches',
      sectionTitle: 'YÖNETİM & AYARLAR',
      module: HasibuModule.systemSettings,
      icon: Icons.business_outlined,
      selectedIcon: Icons.business_rounded,
      label: 'Şirket, Şube & Cihazlar',
      mobileShortLabel: 'Ayarlar',
      view: CompanyAndBranchesSettingsView(),
    ),
  ];
}
