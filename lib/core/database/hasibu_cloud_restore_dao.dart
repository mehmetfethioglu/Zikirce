import 'dart:io';

import 'package:sqlite3/sqlite3.dart';

import '../../features/pdks/domain/accounting_models.dart';
import '../../features/pdks/domain/pdks_models.dart';

/// Bulut geri yükleme (`restoreCloudSnapshot`, `reconcileCloudSnapshot`) ve
/// bulut hesap değişimi sıfırlama (`resetForCloudAccountSwitch`) işlemleri için DAO.
class HasibuCloudRestoreDao {
  final Database _db;
  final CompanySettings Function() getCompanySettings;
  final void Function(CompanySettings) saveCompanySettings;
  final void Function(Branch) upsertBranch;
  final void Function(ShiftPlan) upsertShift;
  final void Function(Department) upsertDepartment;
  final void Function(Employee) upsertEmployee;
  final void Function(AppUserAccount) upsertAppUser;
  final bool Function(AttendanceLog) upsertAttendanceLog;
  final void Function(LeaveRecord) upsertLeaveRecord;
  final void Function(PublicHoliday) upsertPublicHoliday;
  final void Function(ShiftAssignment) upsertShiftAssignment;
  final void Function(PersonnelDocument) upsertPersonnelDocument;
  final void Function(HrRequest) upsertHrRequest;
  final void Function(AccountingAccount) upsertAccountingAccount;
  final void Function(AccountingTransaction) upsertAccountingTransaction;
  final void Function(ContainerMovement) upsertContainerMovement;
  final void Function(StockBurnItem) upsertStockBurnItem;
  final void Function(CheckOrAlertNote) upsertCheckOrNote;
  final AuditLogEntry Function({
    required String actorEmployeeId,
    required String actionType,
    required String targetRecordId,
    required String oldValue,
    required String newValue,
  }) appendAuditLog;

  const HasibuCloudRestoreDao(
    this._db, {
    required this.getCompanySettings,
    required this.saveCompanySettings,
    required this.upsertBranch,
    required this.upsertShift,
    required this.upsertDepartment,
    required this.upsertEmployee,
    required this.upsertAppUser,
    required this.upsertAttendanceLog,
    required this.upsertLeaveRecord,
    required this.upsertPublicHoliday,
    required this.upsertShiftAssignment,
    required this.upsertPersonnelDocument,
    required this.upsertHrRequest,
    required this.upsertAccountingAccount,
    required this.upsertAccountingTransaction,
    required this.upsertContainerMovement,
    required this.upsertStockBurnItem,
    required this.upsertCheckOrNote,
    required this.appendAuditLog,
  });

  // [AUD-01] Güvenlik: audit_logs tablosuna ASLA DELETE çalıştırılmaz (trigger korumalı).
  static const List<String> _resettableTables = <String>[
    'attendance_logs',
    'leave_records',
    'public_holidays',
    'employee_shift_assignments',
    'employee_documents',
    'hr_requests',
    'employees',
    'departments',
    'shifts',
    'branches',
    'app_users',
    'accounting_accounts',
    'accounting_transactions',
    'container_movements',
    'stock_burn_items',
    'checks_and_notes',
  ];

  void _clearOperationalTables() {
    for (final table in _resettableTables) {
      _db.execute('DELETE FROM $table;');
    }
  }

  String _mergeCompanySettings(
    Object? rawCompany,
    CloudRestoreMode mode,
    String resolvedProfileId,
  ) {
    if (rawCompany is! Map) return resolvedProfileId;
    final incoming = CompanySettings.fromJson(
      Map<String, dynamic>.from(rawCompany),
    );
    final existing = getCompanySettings();
    final incomingFolder = incoming.syncFolderPath.trim();
    final isIncomingWindowsPath =
        RegExp(r'^[a-zA-Z]:[\\/]').hasMatch(incomingFolder) ||
            incomingFolder.startsWith(r'\\');
    final preserveFolder = incomingFolder.isEmpty ||
        (!Platform.isWindows && isIncomingWindowsPath);
    final effectiveProfileId = incoming.cloudProfileId.trim().isEmpty
        ? existing.cloudProfileId
        : incoming.cloudProfileId.trim();
    final nextProfileId =
        resolvedProfileId.isEmpty ? effectiveProfileId : resolvedProfileId;
    final mergedSettings = incoming.copyWith(
      adminPasswordUpdated: incoming.adminPasswordUpdated ||
          !incoming.isUsingDefaultAdminPassword,
      logoDataBase64: () => (incoming.logoDataBase64?.trim().isNotEmpty == true)
          ? incoming.logoDataBase64
          : existing.logoDataBase64,
      hardwareFingerprint: existing.hardwareFingerprint.trim().isNotEmpty
          ? existing.hardwareFingerprint.trim()
          : incoming.hardwareFingerprint,
      licenseToken: existing.licenseToken.trim().isNotEmpty
          ? existing.licenseToken.trim()
          : incoming.licenseToken,
      syncGmailAccount: incoming.syncGmailAccount.trim().isEmpty
          ? existing.syncGmailAccount
          : incoming.syncGmailAccount,
      syncFolderPath: preserveFolder ? existing.syncFolderPath : incomingFolder,
      autoCloudBackupEnabled: mode == CloudRestoreMode.merge
          ? existing.autoCloudBackupEnabled
          : incoming.autoCloudBackupEnabled,
      autoCloudBackupMinutes: mode == CloudRestoreMode.merge
          ? existing.autoCloudBackupMinutes
          : incoming.autoCloudBackupMinutes,
      autoCloudBackupOnChange: mode == CloudRestoreMode.merge
          ? existing.autoCloudBackupOnChange
          : incoming.autoCloudBackupOnChange,
      cloudProfileId: effectiveProfileId,
    );
    saveCompanySettings(mergedSettings);
    return nextProfileId;
  }

  int _applyList<T>(
    Object? rawList,
    T Function(Map<String, dynamic>) fromJson,
    void Function(T) upsert,
  ) {
    if (rawList is! List) return 0;
    int count = 0;
    for (final item in rawList) {
      if (item is Map) {
        upsert(fromJson(Map<String, dynamic>.from(item)));
        count++;
      }
    }
    return count;
  }

  int _applyAttendanceLogs(Object? rawLogs) {
    if (rawLogs is! List) return 0;
    int count = 0;
    for (final item in rawLogs) {
      if (item is Map) {
        final log = AttendanceLog.fromJson(Map<String, dynamic>.from(item));
        if (upsertAttendanceLog(log)) {
          count++;
        }
      }
    }
    return count;
  }

  CloudRestoreSummary _applySnapshotEntities(
    Map<String, dynamic> snapshot,
    CloudRestoreMode mode,
  ) {
    final sourceDeviceName =
        (snapshot['deviceName'] as String? ?? 'Bulut Yedeği').trim();
    final exportedAtIso = snapshot['exportedAt'] as String?;
    String resolvedProfileId =
        (snapshot['cloudProfileId'] as String? ?? '').trim();

    if (mode == CloudRestoreMode.replace) {
      _clearOperationalTables();
    }
    resolvedProfileId = _mergeCompanySettings(
      snapshot['companySettings'],
      mode,
      resolvedProfileId,
    );
    final branchesCount =
        _applyList(snapshot['branches'], Branch.fromJson, upsertBranch);
    final shiftsCount =
        _applyList(snapshot['shifts'], ShiftPlan.fromJson, upsertShift);
    final departmentsCount = _applyList(
        snapshot['departments'], Department.fromJson, upsertDepartment);
    final employeesCount =
        _applyList(snapshot['employees'], Employee.fromJson, upsertEmployee);
    final appUsersCount = _applyList(
        snapshot['appUsers'], AppUserAccount.fromJson, upsertAppUser);
    final attendanceLogsCount = _applyAttendanceLogs(snapshot['attendanceLogs']);
    final leaveRecordsCount = _applyList(
        snapshot['leaveRecords'], LeaveRecord.fromJson, upsertLeaveRecord);
    _applyList(snapshot['publicHolidays'], PublicHoliday.fromJson,
        upsertPublicHoliday);
    _applyList(snapshot['shiftAssignments'], ShiftAssignment.fromJson,
        upsertShiftAssignment);
    final documentsCount = _applyList(snapshot['personnelDocuments'],
        PersonnelDocument.fromJson, upsertPersonnelDocument);
    final hrRequestsCount = _applyList(
        snapshot['hrRequests'], HrRequest.fromJson, upsertHrRequest);
    final accountingCount = _applyList(snapshot['accountingAccounts'],
            AccountingAccount.fromJson, upsertAccountingAccount) +
        _applyList(snapshot['accountingTransactions'],
            AccountingTransaction.fromJson, upsertAccountingTransaction) +
        _applyList(snapshot['containerMovements'], ContainerMovement.fromJson,
            upsertContainerMovement) +
        _applyList(snapshot['stockBurnItems'], StockBurnItem.fromJson,
            upsertStockBurnItem) +
        _applyList(snapshot['checksAndNotes'], CheckOrAlertNote.fromJson,
            upsertCheckOrNote);

    final totalApplied = branchesCount +
        shiftsCount +
        departmentsCount +
        employeesCount +
        appUsersCount +
        attendanceLogsCount +
        leaveRecordsCount +
        documentsCount +
        hrRequestsCount +
        accountingCount;
    final finalProfileId = resolvedProfileId.isEmpty
        ? getCompanySettings().cloudProfileId
        : resolvedProfileId;
    return CloudRestoreSummary(
      mode: mode,
      totalAppliedRecords: totalApplied,
      branchesCount: branchesCount,
      shiftsCount: shiftsCount,
      departmentsCount: departmentsCount,
      employeesCount: employeesCount,
      attendanceLogsCount: attendanceLogsCount,
      leaveRecordsCount: leaveRecordsCount,
      hrRequestsCount: hrRequestsCount,
      documentsCount: documentsCount,
      appUsersCount: appUsersCount,
      accountingCount: accountingCount,
      sourceDeviceName: sourceDeviceName,
      cloudProfileId: finalProfileId,
      exportedAtIso: exportedAtIso,
    );
  }

  /// Google Drive'dan gelen bulut yedeğini yerel veritabanı ile birleştirir (`merge`)
  /// veya eksiksiz Yönetici yedeği ile birebir geri yükler (`replace`).
  CloudRestoreSummary restoreCloudSnapshot(
    Map<String, dynamic> snapshot, {
    CloudRestoreMode mode = CloudRestoreMode.merge,
  }) {
    if (mode == CloudRestoreMode.replace &&
        (snapshot['vaultRole'] == 'portal_queue' ||
            (!snapshot.containsKey('companySettings') &&
                !snapshot.containsKey('branches') &&
                !snapshot.containsKey('employees')))) {
      throw StateError(
        'Tam geri yükleme yalnızca eksiksiz Yönetici (master_vault) bulut yedeği ile yapılabilir.',
      );
    }

    late final CloudRestoreSummary summary;
    _db.execute('BEGIN TRANSACTION;');
    try {
      summary = _applySnapshotEntities(snapshot, mode);
      _db.execute('COMMIT;');
    } catch (_) {
      _db.execute('ROLLBACK;');
      rethrow;
    }

    appendAuditLog(
      actorEmployeeId: 'CLOUD_SYNC',
      actionType: mode == CloudRestoreMode.replace
          ? 'CLOUD_RESTORE_REPLACE'
          : 'CLOUD_RESTORE_MERGE',
      targetRecordId: summary.cloudProfileId,
      oldValue: 'device=${summary.sourceDeviceName}',
      newValue: summary.toTurkishSummary(),
    );

    return summary;
  }

  /// Google Drive'dan gelen bulut yedeğini yerel veritabanı ile kayıpsız (Union Merge) uzlaştırır.
  int reconcileCloudSnapshot(Map<String, dynamic> snapshot) {
    return restoreCloudSnapshot(snapshot, mode: CloudRestoreMode.merge)
        .totalAppliedRecords;
  }

  /// Farklı bir Google (Gmail) hesabına geçildiğinde önceki hesabın yerel verilerini,
  /// yetkili kullanıcılarını ve yönetici parolasını yeni hesaptan izole etmek için
  /// tüm yerel çalışma tablolarını sıfırlar (denetim izi logları `[AUD-01]` korunur).
  void resetForCloudAccountSwitch({
    required String newGmailAccount,
    required String syncFolderPath,
    String previousGmailAccount = '',
  }) {
    final existing = getCompanySettings();
    _db.execute('BEGIN TRANSACTION;');
    try {
      _clearOperationalTables();
      _db.execute('COMMIT;');
    } catch (_) {
      _db.execute('ROLLBACK;');
      rethrow;
    }

    saveCompanySettings(
      const CompanySettings().copyWith(
        hardwareFingerprint: existing.hardwareFingerprint,
        licenseToken: existing.licenseToken,
        lastVerifiedTimestamp: existing.lastVerifiedTimestamp,
        adminThemeMode: existing.adminThemeMode,
        syncGmailAccount: newGmailAccount.trim(),
        syncFolderPath: syncFolderPath.trim(),
      ),
    );

    appendAuditLog(
      actorEmployeeId: 'CLOUD_SYNC',
      actionType: 'CLOUD_ACCOUNT_SWITCH_RESET',
      targetRecordId: newGmailAccount.trim(),
      oldValue: previousGmailAccount.trim(),
      newValue: newGmailAccount.trim(),
    );
  }
}
