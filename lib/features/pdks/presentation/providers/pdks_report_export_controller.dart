import '../../../../core/database/hasibu_database.dart';
import '../../../../core/database/hasibu_pdks_schedule_dao.dart';
import '../../data/workplace_seed_data.dart';
import '../../domain/attendance_evaluation_engine.dart';
import '../../domain/attendance_report_engine.dart';
import '../../domain/pdks_models.dart';
import 'pdks_dashboard_state.dart';

/// PDKS günlük/dönemlik/aylık puantaj raporları ve Excel uyumlu CSV üretimini yönetir.
class PdksReportExportController {
  final HasibuDatabase _db;
  final PdksDashboardState Function() _readState;
  final bool Function(int branchId) _isBranchAllowed;
  final List<int> Function() _scopedBranchIds;
  final String Function(DateTime dt) _formatDateKey;
  final String Function(String dateKey, {bool includeTodayBadge}) _formatDisplayDate;

  PdksReportExportController({
    required HasibuDatabase db,
    required PdksDashboardState Function() readState,
    required bool Function(int branchId) isBranchAllowed,
    required List<int> Function() scopedBranchIds,
    required String Function(DateTime dt) formatDateKey,
    required String Function(String dateKey, {bool includeTodayBadge}) formatDisplayDate,
  })  : _db = db,
        _readState = readState,
        _isBranchAllowed = isBranchAllowed,
        _scopedBranchIds = scopedBranchIds,
        _formatDateKey = formatDateKey,
        _formatDisplayDate = formatDisplayDate;

  /// Seçili tarihteki resmi PDKS & Puantaj çizelgesini Excel uyumlu (; ayraçlı) CSV metni olarak üretir.
  String generateDailyPuantajCsv({bool onlyVisible = false}) {
    final current = _readState();
    // [LIC-05] Salt-Okunur (Read-Only) Abonelik Sonu Modunda resmi Excel/CSV Puantaj dışa aktarımını kilitle
    if (current.isCommercialWriteLocked) return '';
    final rows = onlyVisible ? current.visibleStatuses : current.filteredByBranch;
    return AttendanceReportEngine.generateDailyPuantajCsv(
      selectedDate: current.selectedDate,
      rows: rows,
    );
  }

  /// Seçili tarih aralığı için tüm personellerin devam, geç kalma, izin, rapor ve devamsızlık özetini hesaplar.
  List<EmployeeAttendancePeriodSummary> buildAttendancePeriodReport({
    required String startDateKey,
    required String endDateKey,
    int? branchId,
    int? departmentId,
    String searchQuery = '',
    bool onlyWithAbsences = false,
    bool onlyWithLates = false,
    bool excludeSundays = false,
  }) {
    final parsedStart = DateTime.tryParse(startDateKey) ??
        DateTime.tryParse(_readState().selectedDate) ??
        DateTime.now();
    final parsedEnd = DateTime.tryParse(endDateKey) ?? parsedStart;
    var rangeStart = DateTime(parsedStart.year, parsedStart.month, parsedStart.day);
    var rangeEnd = DateTime(parsedEnd.year, parsedEnd.month, parsedEnd.day);
    if (rangeStart.isAfter(rangeEnd)) {
      final tmp = rangeStart;
      rangeStart = rangeEnd;
      rangeEnd = tmp;
    }
    if (rangeEnd.difference(rangeStart).inDays > 365) {
      rangeStart = rangeEnd.subtract(const Duration(days: 365));
    }

    final startKey = _formatDateKey(rangeStart);
    final endKey = _formatDateKey(rangeEnd);
    final inputs = _loadReportInputs(startKey, endKey, branchId);
    return AttendanceReportEngine.buildAttendancePeriodReport(
      startDateKey: startKey,
      endDateKey: endKey,
      employees: inputs.employees,
      branchMap: inputs.branchMap,
      deptMap: inputs.deptMap,
      shiftMap: inputs.shiftMap,
      fallbackBranch: inputs.fallbackBranch,
      fallbackShift: inputs.fallbackShift,
      logsWithBoundaryDays: inputs.logs,
      leaves: inputs.leaves,
      holidayByDate: inputs.holidayByDate,
      shiftAssignments: inputs.shiftAssignments,
      filterBranchId: inputs.effectiveFilterBranchId,
      departmentId: departmentId,
      searchQuery: searchQuery,
      onlyWithAbsences: onlyWithAbsences,
      onlyWithLates: onlyWithLates,
      excludeSundays: excludeSundays,
    );
  }

  /// Seçili ay için 1–31 günlük PDKS puantaj matrisini üretir.
  List<MonthlyPuantajRow> buildMonthlyPuantajMatrix({
    required int year,
    required int month,
    int? branchId,
    int? departmentId,
    String searchQuery = '',
  }) {
    final daysInMonth = DateTime(year, month + 1, 0).day;
    final startKey = _formatDateKey(DateTime(year, month, 1));
    final endKey = _formatDateKey(DateTime(year, month, daysInMonth));
    final inputs = _loadReportInputs(startKey, endKey, branchId);
    return AttendanceReportEngine.buildMonthlyPuantajMatrix(
      year: year,
      month: month,
      employees: inputs.employees,
      branchMap: inputs.branchMap,
      deptMap: inputs.deptMap,
      shiftMap: inputs.shiftMap,
      fallbackBranch: inputs.fallbackBranch,
      fallbackShift: inputs.fallbackShift,
      logsWithBoundaryDays: inputs.logs,
      leaves: inputs.leaves,
      holidayByDate: inputs.holidayByDate,
      shiftAssignments: inputs.shiftAssignments,
      filterBranchId: inputs.effectiveFilterBranchId,
      departmentId: departmentId,
      searchQuery: searchQuery,
    );
  }

  /// Seçili ayın 1–31 günlük puantaj matrisini Excel uyumlu (; ayraçlı) CSV metni olarak üretir.
  String generateMonthlyPuantajCsv({
    required int year,
    required int month,
    int? branchId,
    int? departmentId,
    String searchQuery = '',
  }) {
    if (_readState().isCommercialWriteLocked) return '';
    final rows = buildMonthlyPuantajMatrix(
      year: year,
      month: month,
      branchId: branchId,
      departmentId: departmentId,
      searchQuery: searchQuery,
    );
    return AttendanceReportEngine.generateMonthlyPuantajCsv(rows, year: year, month: month);
  }

  /// Seçili tarih aralığındaki Devam / Devamsızlık Raporunu Excel uyumlu (; ayraçlı) CSV olarak üretir.
  String generatePeriodAttendanceReportCsv({
    required String startDateKey,
    required String endDateKey,
    int? branchId,
    int? departmentId,
    String searchQuery = '',
    bool onlyWithAbsences = false,
    bool onlyWithLates = false,
    bool excludeSundays = false,
  }) {
    if (_readState().isCommercialWriteLocked) return '';
    final rows = buildAttendancePeriodReport(
      startDateKey: startDateKey,
      endDateKey: endDateKey,
      branchId: branchId,
      departmentId: departmentId,
      searchQuery: searchQuery,
      onlyWithAbsences: onlyWithAbsences,
      onlyWithLates: onlyWithLates,
      excludeSundays: excludeSundays,
    );
    final rangeLabel =
        '${_formatDisplayDate(startDateKey, includeTodayBadge: false)} - ${_formatDisplayDate(endDateKey, includeTodayBadge: false)}';
    final buf = StringBuffer();
    buf.writeln(
      'Tarih Aralığı;Kart No;Ad Soyad;Şube;Bölüm;Toplam Gün;Devam (Gün);Zamanında;Geç Kalma (Gün);Toplam Gecikme (Dk);Devamsızlık (Gün);İzinli (Gün);Raporlu (Gün);Eksik Çıkış (Gün);Net Çalışma (Saat);Fazla Mesai (Dk);Devam Oranı (%);Devamsız Tarihler',
    );
    for (final row in rows) {
      final workedHours = (row.totalWorkedMinutes / 60.0).toStringAsFixed(1);
      final rateStr = row.attendanceRatePercent.toStringAsFixed(1);
      final absentDatesStr = row.absentDateKeys.isEmpty
          ? '-'
          : row.absentDateKeys
              .map((d) => _formatDisplayDate(d, includeTodayBadge: false))
              .join(', ');
      buf.writeln(
        '${AttendanceReportEngine.sanitizeCsvCell(rangeLabel)};'
        '${AttendanceReportEngine.sanitizeCsvCell(row.employee.cardNo)};'
        '${AttendanceReportEngine.sanitizeCsvCell(row.employee.fullName)};'
        '${AttendanceReportEngine.sanitizeCsvCell(row.branch.name)};'
        '${AttendanceReportEngine.sanitizeCsvCell(row.department.name)};'
        '${row.totalDays};${row.presentDays};${row.onTimeDays};${row.lateDays};'
        '${row.totalLateMinutes};${row.absentDays};${row.onLeaveDays};${row.sickReportDays};'
        '${row.missingCheckOutDays};$workedHours;${row.totalOvertimeMinutes};%$rateStr;'
        '${AttendanceReportEngine.sanitizeCsvCell(absentDatesStr)}',
      );
    }
    return buf.toString();
  }

  _ReportInputBundle _loadReportInputs(String startKey, String endKey, int? branchId) {
    final prevStartKey = AttendanceEvaluationEngine.previousDateKey(startKey);
    final nextEndKey = AttendanceEvaluationEngine.nextDateKey(endKey);
    final employees = _db
        .getEmployees()
        .where((e) => _isBranchAllowed(e.branchId))
        .toList(growable: false);
    final branches = _db.getBranches();
    final departments = _db.getDepartments();
    final shifts = _db.getShifts();
    final scoped = _scopedBranchIds();
    final int? effectiveBranchId = (branchId != null && _isBranchAllowed(branchId))
        ? branchId
        : (scoped.length == 1 ? scoped.first : null);
    return _ReportInputBundle(
      employees: employees,
      branchMap: {for (final b in branches) b.id: b},
      deptMap: {for (final d in departments) d.id: d},
      shiftMap: {for (final s in shifts) s.id: s},
      fallbackBranch: branches.isNotEmpty ? branches.first : WorkplaceSeedData.branches.first,
      fallbackShift: shifts.isNotEmpty ? shifts.first : WorkplaceSeedData.shifts.first,
      logs: _db.getAttendanceLogsInDateRange(prevStartKey, nextEndKey),
      leaves: _db.getLeaveRecordsInDateRange(startKey, endKey),
      holidayByDate: {
        for (final h in _db.getPublicHolidaysInDateRange(startKey, endKey)) h.dateKey: h,
      },
      shiftAssignments: _db.getShiftAssignments(),
      effectiveFilterBranchId: effectiveBranchId,
    );
  }
}

class _ReportInputBundle {
  final List<Employee> employees;
  final Map<int, Branch> branchMap;
  final Map<int, Department> deptMap;
  final Map<int, ShiftPlan> shiftMap;
  final Branch fallbackBranch;
  final ShiftPlan fallbackShift;
  final List<AttendanceLog> logs;
  final List<LeaveRecord> leaves;
  final Map<String, PublicHoliday> holidayByDate;
  final List<ShiftAssignment> shiftAssignments;
  final int? effectiveFilterBranchId;
  const _ReportInputBundle({
    required this.employees,
    required this.branchMap,
    required this.deptMap,
    required this.shiftMap,
    required this.fallbackBranch,
    required this.fallbackShift,
    required this.logs,
    required this.leaves,
    required this.holidayByDate,
    required this.shiftAssignments,
    required this.effectiveFilterBranchId,
  });
}
