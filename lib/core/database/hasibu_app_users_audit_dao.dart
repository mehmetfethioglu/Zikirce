import 'package:sqlite3/sqlite3.dart';

import '../../features/pdks/domain/pdks_models.dart';
import '../security/hasibu_security_service.dart';

/// Silinemez denetim izi (`audit_logs`) ve çoklu yetkili kullanıcı (`app_users`)
/// işlemleri için salt veri erişim katmanı (DAO).
class HasibuAppUsersAuditDao {
  final Database _db;
  static int _auditSeq = 0;

  const HasibuAppUsersAuditDao(this._db);

  // ---------------------------------------------------------------------------
  // [AUD-01] & [AUD-02] Silinemez Denetim İzi (`audit_logs`) Yöntemleri
  // ---------------------------------------------------------------------------

  AuditLogEntry appendAuditLog({
    required String actorEmployeeId,
    required String actionType,
    required String targetRecordId,
    required String oldValue,
    required String newValue,
    DateTime? timestamp,
    String? customId,
  }) {
    final now = timestamp ?? DateTime.now();
    _auditSeq++;
    final id = customId ??
        'AUD-${now.microsecondsSinceEpoch}-$_auditSeq-${targetRecordId.hashCode.abs() % 10000}';
    final prevRows = _db.select(
      'SELECT hash FROM audit_logs ORDER BY timestamp_iso DESC, rowid DESC LIMIT 1',
    );
    final prevHash = prevRows.isNotEmpty
        ? ((prevRows.first['hash'] as String?) ?? 'GENESIS')
        : 'GENESIS';
    final hash = HasibuSecurityService.computeAuditLogHash(
      id: id,
      actorEmployeeId: actorEmployeeId.trim(),
      actionType: actionType.trim(),
      targetRecordId: targetRecordId.trim(),
      oldValue: oldValue,
      newValue: newValue,
      timestamp: now,
      previousHash: prevHash,
    );

    final stmt = _db.prepare('''
      INSERT INTO audit_logs
      (id, actor_employee_id, action_type, target_record_id, old_value, new_value, timestamp_iso, hash)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?)
    ''');
    try {
      stmt.execute([
        id,
        actorEmployeeId.trim(),
        actionType.trim(),
        targetRecordId.trim(),
        oldValue,
        newValue,
        now.toIso8601String(),
        hash,
      ]);
    } finally {
      stmt.dispose();
    }

    return AuditLogEntry(
      id: id,
      actorEmployeeId: actorEmployeeId.trim(),
      actionType: actionType.trim(),
      targetRecordId: targetRecordId.trim(),
      oldValue: oldValue,
      newValue: newValue,
      timestamp: now,
      hash: hash,
    );
  }

  List<AuditLogEntry> getAuditLogs({int limit = 200}) {
    final stmt = _db.prepare('''
      SELECT * FROM audit_logs
      ORDER BY timestamp_iso DESC, rowid DESC
      LIMIT ?
    ''');
    try {
      final rows = stmt.select([limit]);
      return rows
          .map(
            (r) => AuditLogEntry(
              id: r['id'] as String,
              actorEmployeeId: r['actor_employee_id'] as String,
              actionType: r['action_type'] as String,
              targetRecordId: r['target_record_id'] as String,
              oldValue: r['old_value'] as String? ?? '',
              newValue: r['new_value'] as String? ?? '',
              timestamp:
                  DateTime.tryParse(r['timestamp_iso'] as String? ?? '') ??
                      DateTime.now(),
              hash: r['hash'] as String? ?? '',
            ),
          )
          .toList(growable: false);
    } finally {
      stmt.dispose();
    }
  }

  // ---------------------------------------------------------------------------
  // Çoklu Yetkili Kullanıcı (`app_users`) CRUD İşlemleri
  // ---------------------------------------------------------------------------

  AppUserAccount _mapAppUserRow(Row r) {
    final role = AppUserRole.fromName(r['role'] as String?);
    final rawModules = r['allowed_modules'] as String?;
    final legacyBranchId = (r['allowed_branch_id'] as num?)?.toInt();
    final branchIds = AppUserAccount.parseBranchIdsCsv(
      r['allowed_branch_ids'] as String?,
      legacyBranchId: legacyBranchId,
    );
    return AppUserAccount(
      id: r['id'] as String,
      username: (r['username'] as String? ?? '').trim().toLowerCase(),
      displayName: r['display_name'] as String? ?? '',
      passwordHash: r['password_hash'] as String? ?? '',
      role: role,
      allowedModules: rawModules == null || rawModules.trim().isEmpty
          ? role.defaultModules
          : HasibuModule.parseCsv(rawModules),
      allowedBranchId: branchIds.isNotEmpty ? branchIds.first : null,
      allowedBranchIds: branchIds,
      linkedGmail: r['linked_gmail'] as String?,
      isActive: ((r['is_active'] as int?) ?? 1) == 1,
      themeMode: HasibuThemeMode.fromName(r['theme_mode'] as String?),
      createdAtIso: r['created_at'] as String? ?? '',
    );
  }

  List<AppUserAccount> getAppUsers() {
    final rows = _db.select(
      'SELECT * FROM app_users ORDER BY LOWER(display_name) ASC, LOWER(username) ASC',
    );
    return rows.map(_mapAppUserRow).toList(growable: false);
  }

  AppUserAccount? findAppUserByUsername(String username) {
    final clean = username.trim().toLowerCase();
    if (clean.isEmpty) return null;
    final stmt = _db.prepare(
      'SELECT * FROM app_users WHERE LOWER(username) = LOWER(?) LIMIT 1',
    );
    try {
      final rows = stmt.select([clean]);
      return rows.isEmpty ? null : _mapAppUserRow(rows.first);
    } finally {
      stmt.dispose();
    }
  }

  void upsertAppUser(AppUserAccount user) {
    final cleanUsername = user.username.trim().toLowerCase();
    final rawPass =
        user.passwordHash.trim().isEmpty ? '1234' : user.passwordHash.trim();
    final hashedPwd = HasibuSecurityService.hashPassword(rawPass);
    final cleanDisplay =
        user.displayName.trim().isEmpty ? cleanUsername : user.displayName.trim();
    final cleanModules =
        user.allowedModules.isEmpty ? user.role.defaultModules : user.allowedModules;
    final branchIds = user.effectiveAllowedBranchIds;

    final stmt = _db.prepare('''
      INSERT OR REPLACE INTO app_users
      (id, username, display_name, password_hash, role, allowed_modules, allowed_branch_id, allowed_branch_ids, linked_gmail, is_active, theme_mode, created_at)
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''');
    try {
      stmt.execute([
        user.id.trim(),
        cleanUsername,
        cleanDisplay,
        hashedPwd,
        user.role.name,
        HasibuModule.toCsv(cleanModules),
        branchIds.isNotEmpty ? branchIds.first : null,
        AppUserAccount.toBranchIdsCsv(branchIds),
        user.linkedGmail?.trim().isEmpty == true
            ? null
            : user.linkedGmail?.trim(),
        user.isActive ? 1 : 0,
        user.themeMode.name,
        user.createdAtIso.trim().isEmpty
            ? DateTime.now().toIso8601String()
            : user.createdAtIso.trim(),
      ]);
    } finally {
      stmt.dispose();
    }
  }

  void deleteAppUser(String userId) {
    final stmt = _db.prepare('DELETE FROM app_users WHERE id = ?');
    try {
      stmt.execute([userId.trim()]);
    } finally {
      stmt.dispose();
    }
  }

  void updateAppUserThemeMode(String userId, HasibuThemeMode mode) {
    final stmt = _db.prepare('UPDATE app_users SET theme_mode = ? WHERE id = ?');
    try {
      stmt.execute([mode.name, userId.trim()]);
    } finally {
      stmt.dispose();
    }
  }
}
