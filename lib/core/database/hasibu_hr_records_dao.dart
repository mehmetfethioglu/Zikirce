import 'package:sqlite3/sqlite3.dart';

import '../../features/pdks/domain/pdks_models.dart';
import '../security/hasibu_security_service.dart';

/// İzin kayıtları (`leave_records`), özlük evrakları (`employee_documents`)
/// ve İK talepleri (`hr_requests`) için salt veri erişim katmanı (DAO).
class HasibuHrRecordsDao {
  final Database _db;

  const HasibuHrRecordsDao(this._db);

  LeaveRecord mapLeaveRecordRow(Map<String, Object?> r) => LeaveRecord(
        id: r['id'] as String,
        employeeId: r['employee_id'] as int,
        date: r['date_key'] as String,
        leaveType: LeaveType.fromCode(r['leave_code'] as int),
        note: r['note'] as String,
        isHalfDay: (r['is_half_day'] as int? ?? 0) == 1,
        durationHours: (r['duration_hours'] as num?)?.toDouble(),
        startTime: r['start_time'] as String?,
        endTime: r['end_time'] as String?,
      );

  List<LeaveRecord> getLeaveRecordsForDate(String dateKey) {
    final stmt = _db.prepare('''
      SELECT * FROM leave_records WHERE date_key = ?
    ''');
    try {
      final rows = stmt.select([dateKey]);
      return rows.map(mapLeaveRecordRow).toList(growable: false);
    } finally {
      stmt.dispose();
    }
  }

  List<LeaveRecord> getLeaveRecordsInDateRange(
    String startDateKey,
    String endDateKey,
  ) {
    final stmt = _db.prepare('''
      SELECT * FROM leave_records
      WHERE date_key >= ? AND date_key <= ?
      ORDER BY date_key ASC
    ''');
    try {
      final rows = stmt.select([startDateKey, endDateKey]);
      return rows.map(mapLeaveRecordRow).toList(growable: false);
    } finally {
      stmt.dispose();
    }
  }

  List<LeaveRecord> getAllLeaveRecords({int? limit}) {
    if (limit != null && limit > 0) {
      final stmt = _db.prepare(
        'SELECT * FROM leave_records ORDER BY date_key DESC LIMIT ?',
      );
      try {
        final rows = stmt.select([limit]);
        return rows.map(mapLeaveRecordRow).toList(growable: false);
      } finally {
        stmt.dispose();
      }
    }
    final rows = _db.select(
      'SELECT * FROM leave_records ORDER BY date_key DESC',
    );
    return rows.map(mapLeaveRecordRow).toList(growable: false);
  }

  void upsertLeaveRecord(LeaveRecord record) {
    final stmt = _db.prepare('''
      INSERT OR REPLACE INTO leave_records
      (id, employee_id, date_key, leave_code, note, is_half_day, duration_hours, start_time, end_time)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''');
    try {
      stmt.execute([
        record.id,
        record.employeeId,
        record.date,
        record.leaveType.code,
        record.note,
        record.isHalfDay ? 1 : 0,
        record.durationHours,
        record.startTime?.trim().isEmpty == true
            ? null
            : record.startTime?.trim(),
        record.endTime?.trim().isEmpty == true ? null : record.endTime?.trim(),
      ]);
    } finally {
      stmt.dispose();
    }
  }

  void deleteLeaveRecord(String id) {
    final stmt = _db.prepare('DELETE FROM leave_records WHERE id = ?');
    try {
      stmt.execute([id]);
    } finally {
      stmt.dispose();
    }
  }

  List<LeaveRecord> getLeaveRecordsForEmployee(int employeeId, {int? limit}) {
    if (limit != null && limit > 0) {
      final stmt = _db.prepare(
        'SELECT * FROM leave_records WHERE employee_id = ? ORDER BY date_key DESC LIMIT ?',
      );
      try {
        final rows = stmt.select([employeeId, limit]);
        return rows.map(mapLeaveRecordRow).toList(growable: false);
      } finally {
        stmt.dispose();
      }
    }
    final stmt = _db.prepare(
      'SELECT * FROM leave_records WHERE employee_id = ? ORDER BY date_key DESC',
    );
    try {
      final rows = stmt.select([employeeId]);
      return rows.map(mapLeaveRecordRow).toList(growable: false);
    } finally {
      stmt.dispose();
    }
  }

  PersonnelDocument _mapPersonnelDocumentRow(Map<String, Object?> r) =>
      PersonnelDocument(
        id: r['id'] as String,
        employeeId: r['employee_id'] as int,
        category: PersonnelDocumentCategory.fromName(r['category'] as String?),
        title: r['title'] as String,
        filePath: r['file_path'] as String,
        uploadDate: r['upload_date'] as String,
        notes: r['notes'] as String? ?? '',
        expiryDate: Employee.normalizeDateKey(r['expiry_date'] as String?),
      );

  List<PersonnelDocument> getAllPersonnelDocuments() {
    final rows = _db.select(
      'SELECT * FROM employee_documents ORDER BY upload_date DESC, id DESC',
    );
    return rows.map(_mapPersonnelDocumentRow).toList(growable: false);
  }

  List<PersonnelDocument> getDocumentsForEmployee(int employeeId) {
    final stmt = _db.prepare('''
      SELECT * FROM employee_documents
      WHERE employee_id = ?
      ORDER BY upload_date DESC, id DESC
    ''');
    try {
      final rows = stmt.select([employeeId]);
      return rows.map(_mapPersonnelDocumentRow).toList(growable: false);
    } finally {
      stmt.dispose();
    }
  }

  void upsertPersonnelDocument(PersonnelDocument doc) {
    // [DB-05] Özlük evraklarını diske kaydederken AES ile şifrelenmiş .hasibu_doc formatında sakla
    final encryptedDocPath =
        HasibuSecurityService.normalizeAndEncryptDocumentOnDisk(doc.filePath);
    final stmt = _db.prepare('''
      INSERT OR REPLACE INTO employee_documents
      (id, employee_id, category, title, file_path, upload_date, notes, expiry_date)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    ''');
    try {
      stmt.execute([
        doc.id.trim(),
        doc.employeeId,
        doc.category.name,
        doc.title.trim(),
        encryptedDocPath,
        doc.uploadDate.trim(),
        doc.notes.trim(),
        Employee.normalizeDateKey(doc.expiryDate),
      ]);
    } finally {
      stmt.dispose();
    }
  }

  void deletePersonnelDocument(String id) {
    final stmt = _db.prepare('DELETE FROM employee_documents WHERE id = ?');
    try {
      stmt.execute([id]);
    } finally {
      stmt.dispose();
    }
  }

  List<HrRequest> getAllHrRequests() {
    final rows = _db.select(
      'SELECT * FROM hr_requests ORDER BY CASE WHEN status = \'pending\' THEN 0 ELSE 1 END, created_at DESC',
    );
    return rows
        .map(
          (r) => HrRequest(
            id: r['id'] as String,
            employeeId: r['employee_id'] as int,
            employeeCardNo: r['employee_card_no'] as String,
            employeeName: r['employee_name'] as String,
            type: HrRequestType.fromName(r['request_type'] as String?),
            status: HrRequestStatus.fromName(r['status'] as String?),
            targetDate: r['target_date'] as String,
            endDate: r['end_date'] as String?,
            requestedTime: r['requested_time'] as String?,
            isCheckInCorrection: (r['is_checkin_correction'] as int? ?? 0) == 1,
            overtimeMinutes: r['overtime_minutes'] as int? ?? 0,
            leaveType: LeaveType.fromCode(r['leave_code'] as int? ?? 5),
            reason: r['reason'] as String? ?? '',
            createdAt: r['created_at'] as String? ?? '',
            reviewerNote: r['reviewer_note'] as String?,
          ),
        )
        .toList(growable: false);
  }

  void upsertHrRequest(HrRequest req) {
    final stmt = _db.prepare('''
      INSERT OR REPLACE INTO hr_requests
      (id, employee_id, employee_card_no, employee_name, request_type, status, target_date, end_date, requested_time, is_checkin_correction, overtime_minutes, leave_code, reason, created_at, reviewer_note)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''');
    try {
      stmt.execute([
        req.id.trim(),
        req.employeeId,
        req.employeeCardNo.trim().padLeft(5, '0'),
        req.employeeName.trim().toUpperCase(),
        req.type.name,
        req.status.name,
        req.targetDate.trim(),
        req.endDate?.trim(),
        req.requestedTime?.trim(),
        req.isCheckInCorrection ? 1 : 0,
        req.overtimeMinutes,
        req.leaveType.code,
        req.reason.trim(),
        req.createdAt.trim(),
        req.reviewerNote?.trim(),
      ]);
    } finally {
      stmt.dispose();
    }
  }

  void deleteHrRequest(String id) {
    final stmt = _db.prepare('DELETE FROM hr_requests WHERE id = ?');
    try {
      stmt.execute([id]);
    } finally {
      stmt.dispose();
    }
  }
}
