import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/database/hasibu_database.dart';
import '../../../../core/database/hasibu_kiosk_face_dao.dart';
import '../../../../core/database/hasibu_terminals_dao.dart';
import '../../../../core/security/hasibu_security_service.dart';
import '../../../../core/services/branch_command_queue_service.dart';
import '../../data/terminal_protocol_adapter.dart';
import '../../data/zk_protocol_codec.dart';
import '../../domain/branch_terminal_models.dart';
import '../../domain/kiosk_biometric_engine.dart';
import '../../domain/pdks_models.dart';
import 'pdks_providers.dart';

final branchCommandQueueGatewayProvider = Provider<BranchCommandQueueGateway>((ref) {
  final driveSync = ref.watch(googleDriveSyncServiceProvider);
  return DriveBranchCommandQueueService(driveSync);
});

@immutable
class BranchTerminalsState {
  final List<BranchTerminal> terminals;
  final bool isBusy;
  final String statusMessage;

  const BranchTerminalsState({
    this.terminals = const <BranchTerminal>[],
    this.isBusy = false,
    this.statusMessage = '',
  });

  List<BranchTerminal> terminalsForBranch(int branchId) =>
      terminals.where((t) => t.branchId == branchId).toList(growable: false);

  BranchTerminalsState copyWith({
    List<BranchTerminal>? terminals,
    bool? isBusy,
    String? statusMessage,
  }) {
    return BranchTerminalsState(
      terminals: terminals ?? this.terminals,
      isBusy: isBusy ?? this.isBusy,
      statusMessage: statusMessage ?? this.statusMessage,
    );
  }
}

class BranchTerminalsController extends StateNotifier<BranchTerminalsState> {
  final HasibuDatabase _db;
  final BranchCommandQueueGateway _commandQueue;
  final String Function() _actorName;

  BranchTerminalsController(
    this._db,
    this._commandQueue,
    this._actorName,
  ) : super(BranchTerminalsState(terminals: _db.getAllBranchTerminals()));

  void reload() {
    state = state.copyWith(terminals: _db.getAllBranchTerminals());
  }

  void saveTerminal(BranchTerminal terminal) {
    _db.upsertBranchTerminal(terminal);
    _db.appendAuditLog(
      actorEmployeeId: _actorName(),
      actionType: 'BRANCH_TERMINAL_SAVED',
      targetRecordId: terminal.id,
      oldValue: '${terminal.branchId}',
      newValue: '${terminal.name} (${terminal.protocolType.name})',
    );
    reload();
  }

  void deleteTerminal(String terminalId) {
    _db.deleteBranchTerminal(terminalId);
    _db.appendAuditLog(
      actorEmployeeId: _actorName(),
      actionType: 'BRANCH_TERMINAL_DELETED',
      targetRecordId: terminalId,
      oldValue: terminalId,
      newValue: 'deleted',
    );
    reload();
  }

  Future<String> checkTerminalHealth(BranchTerminal terminal) async {
    if (!TerminalProtocolRegistry.supportsDirectConnection(terminal.protocolType) ||
        terminal.ipAddress.trim().isEmpty) {
      return '${terminal.name} için doğrudan IP/sağlık sorgusu desteklenmiyor.';
    }
    state = state.copyWith(isBusy: true, statusMessage: 'Sağlık sorgulanıyor...');
    final adapter = TerminalProtocolRegistry.resolve(terminal);
    try {
      final health = await adapter.fetchDeviceHealth();
      if (health == null) {
        state = state.copyWith(isBusy: false, statusMessage: 'Cihaz sağlık yanıtı alınamadı.');
        return '${terminal.name}: Sağlık bilgisi okunamadı.';
      }
      _db.updateBranchTerminalHealth(terminal.id, health);
      reload();
      final msg =
          '${terminal.name}: ${health.logCount}/${health.logCapacityMax} log (%${health.memoryUsagePercent.toStringAsFixed(1)}), ${health.userCount} kişi.';
      state = state.copyWith(isBusy: false, statusMessage: msg);
      return msg;
    } catch (e) {
      final msg = '${terminal.name} sağlık kontrolü hatası: $e';
      state = state.copyWith(isBusy: false, statusMessage: msg);
      return msg;
    } finally {
      await adapter.dispose();
    }
  }

  Future<String> clearTerminalLogsAfterBackup(BranchTerminal terminal) async {
    if (!TerminalProtocolRegistry.supportsDirectConnection(terminal.protocolType)) {
      return '${terminal.name} yerel TCP log temizlemeyi desteklemiyor.';
    }
    state = state.copyWith(isBusy: true);
    final adapter = TerminalProtocolRegistry.resolve(terminal);
    try {
      final ok = await adapter.clearAttendanceLogs();
      if (ok) {
        _db.appendAuditLog(
          actorEmployeeId: _actorName(),
          actionType: 'TERMINAL_LOGS_CLEARED',
          targetRecordId: terminal.id,
          oldValue: '${terminal.health?.logCount ?? 0}',
          newValue: '0',
        );
      }
      final msg = ok
          ? '${terminal.name} terminal hareket hafızası güvenli şekilde temizlendi.'
          : '${terminal.name} hafıza temizleme reddedildi.';
      state = state.copyWith(isBusy: false, statusMessage: msg);
      return msg;
    } catch (e) {
      final msg = '${terminal.name} temizleme hatası: $e';
      state = state.copyWith(isBusy: false, statusMessage: msg);
      return msg;
    } finally {
      await adapter.dispose();
    }
  }

  Future<String> dispatchRemoteCommand(
    BranchTerminal terminal,
    BranchCommandAction action, {
    Map<String, dynamic> payload = const <String, dynamic>{},
  }) async {
    final nowUtc = DateTime.now().toUtc();
    final slug = terminal.deviceSlug.trim().isEmpty
        ? 'sube_${terminal.branchId}_m${terminal.machineNo}'
        : terminal.deviceSlug.trim();
    final cmd = RemoteBranchCommand(
      commandId: 'cmd_${nowUtc.microsecondsSinceEpoch}_${action.wireKey}',
      branchId: terminal.branchId,
      deviceSlug: slug,
      action: action,
      payload: payload,
      createdAtUtc: nowUtc,
      expiresAtUtc: nowUtc.add(const Duration(hours: 24)),
    );
    state = state.copyWith(isBusy: true);
    try {
      final res = await _commandQueue.enqueueCommand(cmd);
      _db.appendAuditLog(
        actorEmployeeId: _actorName(),
        actionType: 'REMOTE_TERMINAL_COMMAND_QUEUED',
        targetRecordId: slug,
        oldValue: action.wireKey,
        newValue: res.fileName,
      );
      state = state.copyWith(isBusy: false, statusMessage: res.message);
      return res.message;
    } catch (e) {
      final msg = 'Uzaktan komut kuyruklama hatası: $e';
      state = state.copyWith(isBusy: false, statusMessage: msg);
      return msg;
    }
  }
}

final branchTerminalsProvider =
    StateNotifierProvider<BranchTerminalsController, BranchTerminalsState>((ref) {
  final db = ref.watch(hasibuDatabaseProvider);
  final queue = ref.watch(branchCommandQueueGatewayProvider);
  return BranchTerminalsController(
    db,
    queue,
    () => ref.read(pdksDashboardProvider).authSession.username.isEmpty
        ? 'admin'
        : ref.read(pdksDashboardProvider).authSession.username,
  );
});

@immutable
class KioskPunchOutcome {
  final bool success;
  final String message;
  final Employee? employee;

  const KioskPunchOutcome({
    required this.success,
    required this.message,
    this.employee,
  });
}

class KioskAttendanceController {
  final HasibuDatabase _db;
  final Ref _ref;

  const KioskAttendanceController(this._db, this._ref);

  List<int> listEnrolledEmployeeIds() => _db.listEnrolledFaceEmployeeIds();

  Future<KioskPunchOutcome> submitKioskPunch({
    required int branchId,
    required String cardNo,
    required String pin,
    required bool isCheckIn,
    DateTime? timestamp,
  }) async {
    final normalizedCard = cardNo.trim().padLeft(5, '0');
    final emp = _db
        .getEmployees()
        .where((e) => e.cardNo == normalizedCard && !e.isSeparatedNow)
        .firstOrNull;
    if (emp == null) {
      return KioskPunchOutcome(
        success: false,
        message: 'Kart numarası ($normalizedCard) aktif kadroda bulunamadı.',
      );
    }

    final expected = emp.password.trim().isNotEmpty
        ? emp.password.trim()
        : _db.getCompanySettings().defaultEmployeePin;
    if (!HasibuSecurityService.verifyPassword(pin.trim(), expected)) {
      return const KioskPunchOutcome(
        success: false,
        message: 'PIN doğrulaması başarısız.',
      );
    }

    final ts = timestamp ?? DateTime.now();
    final log = AttendanceLog(
      id: '${ZkProtocolCodec.buildDeterministicLogId(branchId, emp.cardNo, ts)}${isCheckIn ? '' : '_OUT'}',
      cardNo: emp.cardNo,
      branchId: branchId,
      deviceNo: 99,
      timestamp: ts,
      isCheckIn: isCheckIn,
      source: AttendanceSource.kiosk,
      verifyMethod: VerifyMethod.password,
      integrityHash: HasibuSecurityService.computeAttendanceIntegrityHash(
        cardNo: emp.cardNo,
        timestamp: ts,
        isCheckIn: isCheckIn,
        verifyMethod: VerifyMethod.password.name,
      ),
    );
    _db.upsertAttendanceLog(log);
    _db.appendAuditLog(
      actorEmployeeId: 'KIOSK:${emp.cardNo}',
      actionType: isCheckIn ? 'KIOSK_CHECK_IN' : 'KIOSK_CHECK_OUT',
      targetRecordId: log.id,
      oldValue: '',
      newValue: ts.toIso8601String(),
    );
    _ref.read(pdksDashboardProvider.notifier).refreshDashboard();
    return KioskPunchOutcome(
      success: true,
      employee: emp,
      message:
          '${emp.fullName} — ${isCheckIn ? "Giriş" : "Çıkış"} kaydedildi (${log.timeFormatted}).',
    );
  }

  Future<void> enrollEncryptedFaceTemplate({
    required int employeeId,
    required List<double> vector,
  }) async {
    final docs = _db.getAllPersonnelDocuments();
    KioskKvkkConsentGuard.requireConsent(employeeId, docs);
    final normalized = FaceEmbeddingMatcher.normalizeL2(vector);
    if (normalized.isEmpty) {
      throw ArgumentError('Geçersiz yüz vektörü.');
    }
    final encrypted = await HasibuSecurityService.encryptSyncJsonPayload(
      <String, dynamic>{'employeeId': employeeId, 'vector': normalized},
      vaultRole: 'kiosk_face_template',
    );
    _db.upsertEncryptedFaceEmbedding(
      employeeId: employeeId,
      encryptedVectorPayload: encrypted,
      kvkkConsentVerified: true,
    );
    _db.appendAuditLog(
      actorEmployeeId: 'ADMIN:kiosk',
      actionType: 'KIOSK_FACE_TEMPLATE_ENROLLED',
      targetRecordId: 'emp_$employeeId',
      oldValue: '',
      newValue: 'AES-256-GCM',
    );
  }

  bool revokeFaceTemplate(int employeeId) {
    final deleted = _db.deleteFaceEmbedding(employeeId);
    if (deleted) {
      _db.appendAuditLog(
        actorEmployeeId: 'ADMIN:kiosk',
        actionType: 'KIOSK_FACE_TEMPLATE_WIPED',
        targetRecordId: 'emp_$employeeId',
        oldValue: 'enrolled',
        newValue: 'kvkk_wiped',
      );
    }
    return deleted;
  }
}

final kioskAttendanceControllerProvider = Provider<KioskAttendanceController>((ref) {
  final db = ref.watch(hasibuDatabaseProvider);
  return KioskAttendanceController(db, ref);
});
