import 'package:sqlite3/sqlite3.dart';

import '../../features/pdks/domain/accounting_models.dart';
import '../../features/pdks/domain/pdks_models.dart';

/// Bulut ve personel portalı yedek dışa aktarma (`exportPortalQueueSnapshot`,
/// `exportCloudSnapshot`) işlemleri için salt veri erişim katmanı (DAO).
class HasibuCloudExportDao {
  final Database _db;
  final AttendanceLog Function(Map<String, Object?>) mapAttendanceLogRow;
  final LeaveRecord Function(Map<String, Object?>) mapLeaveRecordRow;
  final CompanySettings Function() getCompanySettings;
  final List<Branch> Function() getBranches;
  final List<ShiftPlan> Function() getShifts;
  final List<Department> Function() getDepartments;
  final List<Employee> Function() getEmployees;
  final List<AppUserAccount> Function() getAppUsers;
  final List<PublicHoliday> Function() getPublicHolidays;
  final List<ShiftAssignment> Function() getShiftAssignments;
  final List<PersonnelDocument> Function() getAllPersonnelDocuments;
  final List<HrRequest> Function() getAllHrRequests;
  final List<AuditLogEntry> Function({int limit}) getAuditLogs;
  final List<AccountingAccount> Function() getAccountingAccounts;
  final List<AccountingTransaction> Function() getAccountingTransactions;
  final List<ContainerMovement> Function() getContainerMovements;
  final List<StockBurnItem> Function() getStockBurnItems;
  final List<CheckOrAlertNote> Function() getChecksAndNotes;

  const HasibuCloudExportDao(
    this._db, {
    required this.mapAttendanceLogRow,
    required this.mapLeaveRecordRow,
    required this.getCompanySettings,
    required this.getBranches,
    required this.getShifts,
    required this.getDepartments,
    required this.getEmployees,
    required this.getAppUsers,
    required this.getPublicHolidays,
    required this.getShiftAssignments,
    required this.getAllPersonnelDocuments,
    required this.getAllHrRequests,
    required this.getAuditLogs,
    required this.getAccountingAccounts,
    required this.getAccountingTransactions,
    required this.getContainerMovements,
    required this.getStockBurnItems,
    required this.getChecksAndNotes,
  });

  /// [SYNC-02] Personel Portalı (`hasibu_portal_queue.enc`) için yalnızca ilgili personelin
  /// kendi `hr_requests` kayıtlarını ve maskelenmiş vardiya bilgisini içeren kısıtlı paket.
  Map<String, dynamic> exportPortalQueueSnapshot({
    required String deviceName,
    String? employeeCardNo,
  }) {
    final normalizedCard = employeeCardNo?.trim().padLeft(5, '0');
    final allRequests = getAllHrRequests();
    final filteredRequests = (normalizedCard == null || normalizedCard.isEmpty)
        ? allRequests
        : allRequests
            .where((r) => r.employeeCardNo == normalizedCard)
            .toList(growable: false);

    final shiftsById = <int, ShiftPlan>{
      for (final s in getShifts()) s.id: s,
    };
    final employees = getEmployees();
    final targetEmployees = (normalizedCard == null || normalizedCard.isEmpty)
        ? employees
        : employees
            .where((e) => e.cardNo == normalizedCard)
            .toList(growable: false);

    final maskedShifts = targetEmployees.map((e) {
      final shift = shiftsById[e.shiftId];
      final parts = e.fullName.split(' ');
      final maskedName = parts
          .map((p) => p.isEmpty ? '' : '${p[0]}***')
          .join(' ');
      return <String, dynamic>{
        'employeeCardNo': e.cardNo,
        'maskedName': maskedName,
        'branchId': e.branchId,
        'shiftId': e.shiftId,
        'hireDate': e.hireDate,
        'exitDate': e.normalizedExitDate,
        'shiftWindow': shift != null
            ? '${shift.startTime} - ${shift.endTime}'
            : '08:00 - 18:00',
      };
    }).toList(growable: false);

    return <String, dynamic>{
      'schemaVersion': 4,
      'vaultRole': 'portal_queue',
      'exportedAt': DateTime.now().toIso8601String(),
      'deviceName': deviceName,
      'employeeCardNo': normalizedCard ?? '*',
      'hrRequests':
          filteredRequests.map((e) => e.toJson()).toList(growable: false),
      'maskedShifts': maskedShifts,
    };
  }

  /// Zikirce_ Bulut Senkronizasyon standardında tüm yerel durumu JSON paketi olarak dışa aktarır
  /// (`hasibu_master_vault.enc` / `hasibu_sync.enc`).
  Map<String, dynamic> exportCloudSnapshot({required String deviceName}) {
    final allLogsRows = _db.select(
      'SELECT * FROM attendance_logs ORDER BY timestamp_iso DESC LIMIT 5000',
    );
    final allLeavesRows = _db.select('SELECT * FROM leave_records');

    final logs = allLogsRows
        .map((r) => mapAttendanceLogRow(r).toJson())
        .toList(growable: false);

    final leaves = allLeavesRows
        .map((r) => mapLeaveRecordRow(r).toJson())
        .toList(growable: false);

    final companySettings = getCompanySettings();
    return <String, dynamic>{
      'schemaVersion': 6,
      'vaultRole': 'master_vault',
      'exportedAt': DateTime.now().toIso8601String(),
      'deviceName': deviceName,
      'cloudProfileId': companySettings.cloudProfileId,
      'cloudProfileLabel': companySettings.cloudProfileLabel,
      'companySettings': companySettings.toJson(),
      'branches': getBranches().map((e) => e.toJson()).toList(growable: false),
      'shifts': getShifts().map((e) => e.toJson()).toList(growable: false),
      'departments':
          getDepartments().map((e) => e.toJson()).toList(growable: false),
      'employees':
          getEmployees().map((e) => e.toJson()).toList(growable: false),
      'appUsers': getAppUsers().map((e) => e.toJson()).toList(growable: false),
      'attendanceLogs': logs,
      'leaveRecords': leaves,
      'publicHolidays':
          getPublicHolidays().map((e) => e.toJson()).toList(growable: false),
      'shiftAssignments':
          getShiftAssignments().map((e) => e.toJson()).toList(growable: false),
      'personnelDocuments': getAllPersonnelDocuments()
          .map((e) => e.toJson())
          .toList(growable: false),
      'hrRequests':
          getAllHrRequests().map((e) => e.toJson()).toList(growable: false),
      'auditLogs':
          getAuditLogs(limit: 500).map((e) => e.toJson()).toList(growable: false),
      'accountingAccounts': getAccountingAccounts()
          .map((e) => e.toJson())
          .toList(growable: false),
      'accountingTransactions': getAccountingTransactions()
          .map((e) => e.toJson())
          .toList(growable: false),
      'containerMovements': getContainerMovements()
          .map((e) => e.toJson())
          .toList(growable: false),
      'stockBurnItems':
          getStockBurnItems().map((e) => e.toJson()).toList(growable: false),
      'checksAndNotes':
          getChecksAndNotes().map((e) => e.toJson()).toList(growable: false),
    };
  }
}
