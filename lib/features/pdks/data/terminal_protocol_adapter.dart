import 'package:flutter/foundation.dart';

import '../domain/branch_terminal_models.dart';
import '../domain/pdks_models.dart';
import 'tenfei_zk_client.dart';

@immutable
class TerminalProbeResult {
  final bool isReachable;
  final int latencyMs;
  final int recordCount;
  final String message;
  final TerminalHealthSnapshot? health;

  const TerminalProbeResult({
    required this.isReachable,
    required this.latencyMs,
    this.recordCount = 0,
    required this.message,
    this.health,
  });
}

@immutable
class TerminalUserEntry {
  final int uid;
  final String cardNo;
  final String fullName;

  const TerminalUserEntry({
    required this.uid,
    required this.cardNo,
    required this.fullName,
  });
}

/// Fiziksel veya ağ tabanlı PDKS terminalleri için ortak protokol adaptörü (DIP).
abstract interface class TerminalProtocolAdapter {
  bool get isConnected;

  Future<void> connect();
  Future<void> disconnect();
  Future<void> dispose();

  Future<TerminalProbeResult> probeConnection({bool checkRecordCount = true});
  Future<List<AttendanceLog>> fetchAttendanceLogs();
  Future<List<TerminalUserEntry>> fetchUsers();
  Future<bool> syncDeviceTime([DateTime? targetTime]);
  Future<bool> upsertUser({
    required int uid,
    required String cardNo,
    required String fullName,
    int role = 0,
  });
  Future<bool> deleteUserByUid(int uid);
  Future<TerminalHealthSnapshot?> fetchDeviceHealth();
  Future<bool> clearAttendanceLogs();
}

typedef TerminalAdapterFactory = TerminalProtocolAdapter Function(
  BranchTerminal terminal,
);

/// Desteklenen terminal protokollerini eşleyen OCP kayıt defteri.
class TerminalProtocolRegistry {
  TerminalProtocolRegistry._();

  static final Map<TerminalProtocolType, TerminalAdapterFactory> _factories =
      <TerminalProtocolType, TerminalAdapterFactory>{
    TerminalProtocolType.zktecoTcp: (terminal) =>
        TenfeiZkClient.forTerminal(terminal),
  };

  static void register(
    TerminalProtocolType protocol,
    TerminalAdapterFactory factory,
  ) {
    _factories[protocol] = factory;
  }

  static bool supportsDirectConnection(TerminalProtocolType protocol) =>
      _factories.containsKey(protocol);

  static TerminalProtocolAdapter resolve(BranchTerminal terminal) {
    final factory = _factories[terminal.protocolType];
    if (factory == null) {
      throw UnsupportedError(
        '${terminal.protocolType.label} doğrudan TCP bağlantısı desteklemiyor; köprü veya Kiosk modunu kullanın.',
      );
    }
    return factory(terminal);
  }
}
