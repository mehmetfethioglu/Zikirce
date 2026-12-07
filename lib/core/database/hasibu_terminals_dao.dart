import 'dart:convert';

import '../../features/pdks/domain/branch_terminal_models.dart';
import '../../features/pdks/domain/pdks_models.dart';
import 'hasibu_database.dart';

/// Şube başına 1-N PDKS terminal cihazı yönetimi ve geriye uyumlu otomatik migrasyon DAO'su.
extension HasibuTerminalsDao on HasibuDatabase {
  void initTerminalsSchema() {
    rawDb.execute('''
      CREATE TABLE IF NOT EXISTS branch_terminals (
        id TEXT PRIMARY KEY,
        branch_id INTEGER NOT NULL,
        name TEXT NOT NULL,
        protocol_type TEXT NOT NULL DEFAULT 'zktecoTcp',
        ip_address TEXT NOT NULL DEFAULT '',
        port INTEGER NOT NULL DEFAULT 4370,
        machine_no INTEGER NOT NULL DEFAULT 1,
        comm_key INTEGER NOT NULL DEFAULT 0,
        device_slug TEXT NOT NULL DEFAULT '',
        is_active INTEGER NOT NULL DEFAULT 1,
        health_json TEXT,
        updated_at TEXT NOT NULL
      );
      CREATE INDEX IF NOT EXISTS idx_branch_terminals_branch
        ON branch_terminals(branch_id);
    ''');
    migrateLegacyBranchTerminalsIfNeeded();
  }

  /// Mevcut `branches` tablosundaki tekil (1-1) terminal ayarlarını idempotent biçimde 1-N tabloya taşır.
  int migrateLegacyBranchTerminalsIfNeeded() {
    final branches = getBranches();
    final existing = getAllBranchTerminals();
    final branchesWithTerminals = existing.map((t) => t.branchId).toSet();
    int migrated = 0;

    for (final b in branches) {
      final ip = (b.terminalIp ?? '').trim();
      if (!b.hasTerminal || ip.isEmpty) continue;
      if (branchesWithTerminals.contains(b.id)) continue;

      upsertBranchTerminal(
        BranchTerminal(
          id: 'legacy_branch_${b.id}',
          branchId: b.id,
          name: '${b.name} Ana Terminal',
          protocolType: TerminalProtocolType.zktecoTcp,
          ipAddress: ip,
          port: b.terminalPort,
          machineNo: b.machineNo,
          commKey: b.terminalCommKey,
          deviceSlug: _slugForBranch(b),
          isActive: true,
        ),
      );
      migrated++;
    }
    return migrated;
  }

  static String _slugForBranch(Branch b) {
    final code = b.code.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9]+'), '_');
    return code.isEmpty ? 'sube_${b.id}' : '${code}_t${b.machineNo}';
  }

  List<BranchTerminal> getAllBranchTerminals() {
    final rows = rawDb.select(
      'SELECT * FROM branch_terminals ORDER BY branch_id ASC, machine_no ASC, name ASC',
    );
    return rows.map(_mapRow).toList(growable: false);
  }

  List<BranchTerminal> getTerminalsForBranch(int branchId) {
    final stmt = rawDb.prepare(
      'SELECT * FROM branch_terminals WHERE branch_id = ? ORDER BY machine_no ASC, name ASC',
    );
    try {
      return stmt.select([branchId]).map(_mapRow).toList(growable: false);
    } finally {
      stmt.dispose();
    }
  }

  void upsertBranchTerminal(BranchTerminal terminal) {
    final id = terminal.id.trim().isEmpty
        ? 'term_${terminal.branchId}_${DateTime.now().microsecondsSinceEpoch}'
        : terminal.id.trim();
    final slug = terminal.deviceSlug.trim().isEmpty
        ? 'sube_${terminal.branchId}_m${terminal.machineNo}'
        : terminal.deviceSlug.trim();
    final healthJson =
        terminal.health != null ? jsonEncode(terminal.health!.toJson()) : null;

    final stmt = rawDb.prepare('''
      INSERT OR REPLACE INTO branch_terminals (
        id, branch_id, name, protocol_type, ip_address, port,
        machine_no, comm_key, device_slug, is_active, health_json, updated_at
      ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
    ''');
    try {
      stmt.execute([
        id,
        terminal.branchId,
        terminal.name.trim().isEmpty ? 'Terminal' : terminal.name.trim(),
        terminal.protocolType.name,
        terminal.ipAddress.trim(),
        terminal.port,
        terminal.machineNo,
        terminal.commKey,
        slug,
        terminal.isActive ? 1 : 0,
        healthJson,
        DateTime.now().toUtc().toIso8601String(),
      ]);
    } finally {
      stmt.dispose();
    }
  }

  void deleteBranchTerminal(String terminalId) {
    final stmt = rawDb.prepare('DELETE FROM branch_terminals WHERE id = ?');
    try {
      stmt.execute([terminalId.trim()]);
    } finally {
      stmt.dispose();
    }
  }

  void updateBranchTerminalHealth(
    String terminalId,
    TerminalHealthSnapshot health,
  ) {
    final stmt = rawDb.prepare('''
      UPDATE branch_terminals
      SET health_json = ?, updated_at = ?
      WHERE id = ?
    ''');
    try {
      stmt.execute([
        jsonEncode(health.toJson()),
        DateTime.now().toUtc().toIso8601String(),
        terminalId.trim(),
      ]);
    } finally {
      stmt.dispose();
    }
  }

  BranchTerminal _mapRow(Map<String, Object?> r) {
    TerminalHealthSnapshot? health;
    final rawHealth = r['health_json'] as String?;
    if (rawHealth != null && rawHealth.trim().isNotEmpty) {
      try {
        final decoded = jsonDecode(rawHealth);
        if (decoded is Map) {
          health = TerminalHealthSnapshot.fromJson(
            Map<String, dynamic>.from(decoded),
          );
        }
      } catch (_) {
        health = null;
      }
    }
    return BranchTerminal(
      id: r['id'] as String,
      branchId: (r['branch_id'] as int?) ?? 1,
      name: (r['name'] as String?) ?? 'Terminal',
      protocolType: TerminalProtocolType.fromKey(r['protocol_type'] as String?),
      ipAddress: (r['ip_address'] as String?) ?? '',
      port: (r['port'] as int?) ?? 4370,
      machineNo: (r['machine_no'] as int?) ?? 1,
      commKey: (r['comm_key'] as int?) ?? 0,
      deviceSlug: (r['device_slug'] as String?) ?? '',
      isActive: ((r['is_active'] as int?) ?? 1) == 1,
      health: health,
    );
  }
}
