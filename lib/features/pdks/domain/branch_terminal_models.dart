import 'package:flutter/foundation.dart';

/// Desteklenen PDKS terminal protokolleri (OCP kayıt anahtarı).
enum TerminalProtocolType {
  zktecoTcp('ZKTeco / Tenfei TCP'),
  admsPush('ADMS / HTTP PUSH'),
  kioskMode('Tablet Kiosk');

  final String label;
  const TerminalProtocolType(this.label);

  static TerminalProtocolType fromKey(String? raw) {
    final key = (raw ?? '').trim();
    for (final item in TerminalProtocolType.values) {
      if (item.name == key) return item;
    }
    return TerminalProtocolType.zktecoTcp;
  }
}

/// Uzak şube köprüsüne (`HasibuBranchBridge`) iletilebilen şifreli komut türleri.
enum BranchCommandAction {
  syncClock('sync_clock', 'Saat Eşitle'),
  syncStaff('sync_staff', 'Kadro Gönder'),
  deleteUser('delete_user', 'Personel Sil'),
  healthCheck('health_check', 'Sağlık Kontrolü'),
  clearAttLog('clear_attlog', 'Hafıza Temizle');

  final String wireKey;
  final String label;
  const BranchCommandAction(this.wireKey, this.label);

  static BranchCommandAction fromWireKey(String? raw) {
    final key = (raw ?? '').trim();
    for (final item in BranchCommandAction.values) {
      if (item.wireKey == key || item.name == key) return item;
    }
    return BranchCommandAction.healthCheck;
  }
}

/// Fiziksel PDKS terminalinin kapasite ve firmware sağlık özeti.
@immutable
class TerminalHealthSnapshot {
  final String firmwareVersion;
  final String serialNumber;
  final int userCount;
  final int faceCount;
  final int logCount;
  final int logCapacityMax;
  final DateTime checkedAtUtc;

  const TerminalHealthSnapshot({
    this.firmwareVersion = '',
    this.serialNumber = '',
    this.userCount = 0,
    this.faceCount = 0,
    this.logCount = 0,
    this.logCapacityMax = 0,
    required this.checkedAtUtc,
  });

  double get memoryUsagePercent {
    if (logCapacityMax <= 0) return 0;
    return ((logCount / logCapacityMax) * 100.0).clamp(0.0, 100.0);
  }

  bool get isCapacityWarning => memoryUsagePercent >= 85.0;

  Map<String, dynamic> toJson() => <String, dynamic>{
        'firmwareVersion': firmwareVersion,
        'serialNumber': serialNumber,
        'userCount': userCount,
        'faceCount': faceCount,
        'logCount': logCount,
        'logCapacityMax': logCapacityMax,
        'checkedAtUtc': checkedAtUtc.toUtc().toIso8601String(),
      };

  factory TerminalHealthSnapshot.fromJson(Map<String, dynamic> json) {
    return TerminalHealthSnapshot(
      firmwareVersion: (json['firmwareVersion'] ?? '').toString(),
      serialNumber: (json['serialNumber'] ?? '').toString(),
      userCount: (json['userCount'] as num?)?.toInt() ?? 0,
      faceCount: (json['faceCount'] as num?)?.toInt() ?? 0,
      logCount: (json['logCount'] as num?)?.toInt() ?? 0,
      logCapacityMax: (json['logCapacityMax'] as num?)?.toInt() ?? 0,
      checkedAtUtc: DateTime.tryParse(
            (json['checkedAtUtc'] ?? '').toString(),
          )?.toUtc() ??
          DateTime.now().toUtc(),
    );
  }
}

/// Şube başına 1-N tanımlanabilen PDKS terminal cihazı.
@immutable
class BranchTerminal {
  final String id;
  final int branchId;
  final String name;
  final TerminalProtocolType protocolType;
  final String ipAddress;
  final int port;
  final int machineNo;
  final int commKey;
  final String deviceSlug;
  final bool isActive;
  final TerminalHealthSnapshot? health;

  const BranchTerminal({
    required this.id,
    required this.branchId,
    required this.name,
    this.protocolType = TerminalProtocolType.zktecoTcp,
    this.ipAddress = '',
    this.port = 4370,
    this.machineNo = 1,
    this.commKey = 0,
    this.deviceSlug = '',
    this.isActive = true,
    this.health,
  });

  BranchTerminal copyWith({
    String? id,
    int? branchId,
    String? name,
    TerminalProtocolType? protocolType,
    String? ipAddress,
    int? port,
    int? machineNo,
    int? commKey,
    String? deviceSlug,
    bool? isActive,
    TerminalHealthSnapshot? Function()? health,
  }) {
    return BranchTerminal(
      id: id ?? this.id,
      branchId: branchId ?? this.branchId,
      name: name ?? this.name,
      protocolType: protocolType ?? this.protocolType,
      ipAddress: ipAddress ?? this.ipAddress,
      port: port ?? this.port,
      machineNo: machineNo ?? this.machineNo,
      commKey: commKey ?? this.commKey,
      deviceSlug: deviceSlug ?? this.deviceSlug,
      isActive: isActive ?? this.isActive,
      health: health != null ? health() : this.health,
    );
  }

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'branchId': branchId,
        'name': name,
        'protocolType': protocolType.name,
        'ipAddress': ipAddress,
        'port': port,
        'machineNo': machineNo,
        'commKey': commKey,
        'deviceSlug': deviceSlug,
        'isActive': isActive,
        if (health != null) 'health': health!.toJson(),
      };

  factory BranchTerminal.fromJson(Map<String, dynamic> json) {
    final healthMap = json['health'];
    return BranchTerminal(
      id: (json['id'] ?? '').toString(),
      branchId: (json['branchId'] as num?)?.toInt() ?? 1,
      name: (json['name'] ?? 'Terminal').toString(),
      protocolType: TerminalProtocolType.fromKey(
        json['protocolType']?.toString(),
      ),
      ipAddress: (json['ipAddress'] ?? '').toString(),
      port: (json['port'] as num?)?.toInt() ?? 4370,
      machineNo: (json['machineNo'] as num?)?.toInt() ?? 1,
      commKey: (json['commKey'] as num?)?.toInt() ?? 0,
      deviceSlug: (json['deviceSlug'] ?? '').toString(),
      isActive: json['isActive'] != false,
      health: healthMap is Map
          ? TerminalHealthSnapshot.fromJson(
              Map<String, dynamic>.from(healthMap),
            )
          : null,
    );
  }
}

/// Uzak şube köprüsüne iletilen replay/TTL korumalı tekil komut kaydı.
@immutable
class RemoteBranchCommand {
  final String commandId;
  final int branchId;
  final String deviceSlug;
  final BranchCommandAction action;
  final Map<String, dynamic> payload;
  final DateTime createdAtUtc;
  final DateTime expiresAtUtc;

  const RemoteBranchCommand({
    required this.commandId,
    required this.branchId,
    required this.deviceSlug,
    required this.action,
    this.payload = const <String, dynamic>{},
    required this.createdAtUtc,
    required this.expiresAtUtc,
  });

  bool isExpiredAt(DateTime nowUtc) => !nowUtc.isBefore(expiresAtUtc);

  Map<String, dynamic> toJson() => <String, dynamic>{
        'commandId': commandId,
        'branchId': branchId,
        'deviceSlug': deviceSlug,
        'action': action.wireKey,
        'payload': payload,
        'createdAtUtc': createdAtUtc.toUtc().toIso8601String(),
        'expiresAtUtc': expiresAtUtc.toUtc().toIso8601String(),
      };

  factory RemoteBranchCommand.fromJson(Map<String, dynamic> json) {
    final rawPayload = json['payload'];
    return RemoteBranchCommand(
      commandId: (json['commandId'] ?? '').toString(),
      branchId: (json['branchId'] as num?)?.toInt() ?? 1,
      deviceSlug: (json['deviceSlug'] ?? '').toString(),
      action: BranchCommandAction.fromWireKey(json['action']?.toString()),
      payload: rawPayload is Map
          ? Map<String, dynamic>.from(rawPayload)
          : const <String, dynamic>{},
      createdAtUtc: DateTime.tryParse(
            (json['createdAtUtc'] ?? '').toString(),
          )?.toUtc() ??
          DateTime.now().toUtc(),
      expiresAtUtc: DateTime.tryParse(
            (json['expiresAtUtc'] ?? '').toString(),
          )?.toUtc() ??
          DateTime.now().toUtc().add(const Duration(hours: 24)),
    );
  }
}

/// Şube köprüsünün yürüttüğü komutun geri bildirim sonucu.
@immutable
class BranchCommandResult {
  final String commandId;
  final BranchCommandAction action;
  final bool success;
  final String message;
  final DateTime executedAtUtc;
  final TerminalHealthSnapshot? deviceHealth;

  const BranchCommandResult({
    required this.commandId,
    required this.action,
    required this.success,
    required this.message,
    required this.executedAtUtc,
    this.deviceHealth,
  });

  factory BranchCommandResult.fromJson(Map<String, dynamic> json) {
    final healthMap = json['deviceHealth'];
    return BranchCommandResult(
      commandId: (json['commandId'] ?? '').toString(),
      action: BranchCommandAction.fromWireKey(json['action']?.toString()),
      success: json['success'] == true,
      message: (json['message'] ?? '').toString(),
      executedAtUtc: DateTime.tryParse(
            (json['executedAtUtc'] ?? '').toString(),
          )?.toUtc() ??
          DateTime.now().toUtc(),
      deviceHealth: healthMap is Map
          ? TerminalHealthSnapshot.fromJson(
              Map<String, dynamic>.from(healthMap),
            )
          : null,
    );
  }
}

@immutable
class BranchCommandEnqueueResult {
  final bool queuedRemotely;
  final bool savedLocally;
  final String fileName;
  final String message;

  const BranchCommandEnqueueResult({
    required this.queuedRemotely,
    required this.savedLocally,
    required this.fileName,
    required this.message,
  });
}

/// Çift yönlü şifreli şube komut kuyruğu soyutlaması (DIP).
abstract interface class BranchCommandQueueGateway {
  Future<BranchCommandEnqueueResult> enqueueCommand(RemoteBranchCommand command);

  Future<List<RemoteBranchCommand>> loadPendingCommands({
    required String deviceSlug,
  });

  Future<List<BranchCommandResult>> loadLatestResults({
    required int branchId,
  });
}
