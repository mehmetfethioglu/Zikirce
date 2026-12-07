import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:hasibu/core/security/hasibu_security_service.dart';

import '../domain/branch_terminal_models.dart';
import '../domain/pdks_models.dart';
import 'terminal_protocol_adapter.dart';
import 'zk_protocol_codec.dart';

/// Saf Dart ZKTeco / Tenfei TCP (Port 4370) Protokol İstemcisi (Facade).
/// İkili kodlama/çözme [ZkProtocolCodec]'e delege edilir; mevcut tüm dış imzalar korunur.
class TenfeiZkClient implements TerminalProtocolAdapter {
  static const int cmdConnect = ZkProtocolCodec.cmdConnect;
  static const int cmdExit = ZkProtocolCodec.cmdExit;
  static const int cmdEnableDevice = ZkProtocolCodec.cmdEnableDevice;
  static const int cmdDisableDevice = ZkProtocolCodec.cmdDisableDevice;
  static const int cmdSetUser = ZkProtocolCodec.cmdSetUser;
  static const int cmdUserTempRrq = ZkProtocolCodec.cmdUserTempRrq;
  static const int cmdOptionsRrq = ZkProtocolCodec.cmdOptionsRrq;
  static const int cmdAttLogRrq = ZkProtocolCodec.cmdAttLogRrq;
  static const int cmdClearAttLog = ZkProtocolCodec.cmdClearAttLog;
  static const int cmdDeleteUser = ZkProtocolCodec.cmdDeleteUser;
  static const int cmdGetFreeSizes = ZkProtocolCodec.cmdGetFreeSizes;
  static const int cmdAuth = ZkProtocolCodec.cmdAuth;
  static const int cmdSetTime = ZkProtocolCodec.cmdSetTime;
  static const int cmdAckOk = ZkProtocolCodec.cmdAckOk;
  static const int cmdAckUnauth = ZkProtocolCodec.cmdAckUnauth;
  static const int cmdPrepareData = ZkProtocolCodec.cmdPrepareData;
  static const int cmdData = ZkProtocolCodec.cmdData;
  static const int cmdFreeData = ZkProtocolCodec.cmdFreeData;
  static const int cmdRegEvent = ZkProtocolCodec.cmdRegEvent;
  static const int fctUser = ZkProtocolCodec.fctUser;
  static const int efAttLog = ZkProtocolCodec.efAttLog;

  final String host;
  final int port;
  final int branchId;
  final int machineNo;
  final int commKey;
  final Duration timeout;

  Socket? _socket;
  StreamSubscription<Uint8List>? _subscription;
  final StreamController<Uint8List> _packetController =
      StreamController<Uint8List>.broadcast();
  final StreamController<AttendanceLog> _realtimeLogController =
      StreamController<AttendanceLog>.broadcast();
  final List<Uint8List> _packetQueue = <Uint8List>[];
  final List<Completer<Uint8List>> _packetWaiters = <Completer<Uint8List>>[];
  final BytesBuilder _rxBuffer = BytesBuilder(copy: false);

  int _sessionId = 0;
  int _replyId = 0;
  bool _isConnected = false;
  String? _lastProtocolWarning;

  String? get lastProtocolWarning => _lastProtocolWarning;

  TenfeiZkClient({
    required this.host,
    this.port = 4370,
    this.branchId = 1,
    this.machineNo = 1,
    this.commKey = HasibuSecurityService.defaultTenfeiCommKey,
    this.timeout = const Duration(seconds: 5),
  });

  factory TenfeiZkClient.forBranch(
    Branch branch, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    return TenfeiZkClient(
      host: (branch.terminalIp ?? '').trim(),
      port: branch.terminalPort,
      branchId: branch.id,
      machineNo: branch.machineNo,
      commKey: branch.terminalCommKey <= 0
          ? HasibuSecurityService.defaultTenfeiCommKey
          : branch.terminalCommKey,
      timeout: timeout,
    );
  }

  factory TenfeiZkClient.forTerminal(
    BranchTerminal terminal, {
    Duration timeout = const Duration(seconds: 5),
  }) {
    return TenfeiZkClient(
      host: terminal.ipAddress.trim(),
      port: terminal.port,
      branchId: terminal.branchId,
      machineNo: terminal.machineNo,
      commKey: terminal.commKey,
      timeout: timeout,
    );
  }

  @override
  bool get isConnected => _isConnected;

  bool get isSocketAlive => _isConnected && _socket != null;

  Stream<AttendanceLog> get realtimeAttendanceStream =>
      _realtimeLogController.stream;

  Future<bool> sendKeepAlive() async {
    if (!isSocketAlive) return false;
    try {
      await _sendCommand(cmdEnableDevice).timeout(const Duration(seconds: 4));
      return true;
    } catch (e) {
      _lastProtocolWarning = e.toString();
      _isConnected = false;
      return false;
    }
  }

  @override
  Future<TerminalProbeResult> probeConnection({bool checkRecordCount = true}) async {
    final diag = await testConnection(checkRecordCount: checkRecordCount);
    return TerminalProbeResult(
      isReachable: diag.isReachable,
      latencyMs: diag.latencyMs,
      recordCount: diag.recordCount,
      message: diag.message,
    );
  }

  Future<TenfeiConnectionDiagnostics> testConnection({
    bool checkRecordCount = true,
  }) async {
    final sw = Stopwatch()..start();
    try {
      await connect();
      final handshakeMs = sw.elapsedMilliseconds;
      int recordCount = 0;
      if (checkRecordCount) {
        try {
          recordCount = (await fetchAttendanceLogs()).length;
        } catch (e) {
          _lastProtocolWarning = e.toString();
        }
      }
      sw.stop();
      await disconnect();
      return TenfeiConnectionDiagnostics(
        isReachable: true,
        latencyMs: handshakeMs,
        recordCount: recordCount,
        message: checkRecordCount
            ? 'Terminal ($host:$port) bağlantısı başarılı ($handshakeMs ms) • $recordCount hareket hazır.'
            : 'Terminal ($host:$port) bağlantısı başarılı ($handshakeMs ms).',
      );
    } catch (e) {
      sw.stop();
      return TenfeiConnectionDiagnostics(
        isReachable: false,
        latencyMs: sw.elapsedMilliseconds,
        recordCount: 0,
        message: 'Cihaza bağlanılamadı ($host:$port): $e',
      );
    }
  }

  @override
  Future<void> connect() async {
    if (_isConnected) return;
    _socket = await Socket.connect(host, port, timeout: timeout);
    _sessionId = 0;
    _replyId = 0;
    _rxBuffer.clear();
    _subscription = _socket!.listen(
      _onSocketData,
      onError: (_) => _isConnected = false,
      onDone: () => _isConnected = false,
      cancelOnError: false,
    );

    final resp = await _sendCommand(cmdConnect);
    if (resp.command == cmdAckUnauth) {
      _sessionId = resp.sessionId;
      final effectiveKey =
          commKey <= 0 ? HasibuSecurityService.defaultTenfeiCommKey : commKey;
      var authResp = await _sendCommand(
        cmdAuth,
        makeCommKey(effectiveKey, _sessionId),
      );
      if (authResp.command != cmdAckOk && effectiveKey != 0) {
        authResp = await _sendCommand(cmdAuth, makeCommKey(0, _sessionId));
      }
      if (authResp.command != cmdAckOk) {
        await disconnect();
        throw SocketException('Terminal parolası reddedildi (Kod: ${authResp.command})');
      }
      _isConnected = true;
      return;
    }
    if (resp.command != cmdAckOk) {
      await disconnect();
      throw SocketException('Terminal el sıkışması reddedildi (Kod: ${resp.command})');
    }
    _sessionId = resp.sessionId;
    _isConnected = true;
  }

  Future<void> enableRealtimeEvents() async {
    if (!_isConnected) await connect();
    final payload = ByteData(4)..setUint32(0, efAttLog, Endian.little);
    await _sendCommand(cmdRegEvent, payload.buffer.asUint8List());
  }

  Future<T> _withConnection<T>(Future<T> Function() action) async {
    final openedHere = !_isConnected;
    if (openedHere) await connect();
    try {
      return await action();
    } finally {
      if (openedHere) await disconnect();
    }
  }

  @override
  Future<List<AttendanceLog>> fetchAttendanceLogs({
    bool includeLanBridge = false,
  }) =>
      _withConnection(() async {
        await _safeToggleDevice(cmdDisableDevice);
        final rawLogs = await _readBulkPayload(await _sendCommand(cmdAttLogRrq));
        await _safeToggleDevice(cmdEnableDevice);
        return decodeAttendanceBuffer(rawLogs, branchId: branchId, deviceNo: machineNo);
      });

  @override
  Future<List<TerminalUserEntry>> fetchUsers() async => (await fetchDeviceUsers())
      .map((u) => TerminalUserEntry(uid: u.uid, cardNo: u.cardNo, fullName: u.fullName))
      .toList(growable: false);

  Future<List<TenfeiDeviceUser>> fetchDeviceUsers() => _withConnection(() async {
        await _safeToggleDevice(cmdDisableDevice);
        final resp = await _sendCommand(cmdUserTempRrq, Uint8List.fromList(const <int>[fctUser]));
        final rawUsers = await _readBulkPayload(resp);
        await _safeToggleDevice(cmdEnableDevice);
        return decodeUserBuffer(rawUsers);
      });

  @override
  Future<bool> syncDeviceTime([DateTime? targetTime]) => _withConnection(() async {
        final payload = Uint8List(4);
        ByteData.sublistView(payload)
            .setUint32(0, encodeZkTime(targetTime ?? DateTime.now()), Endian.little);
        return (await _sendCommand(cmdSetTime, payload)).command == cmdAckOk;
      });

  @override
  Future<bool> deleteUserByUid(int uid) => deleteDeviceUserByUid(uid);

  Future<bool> deleteDeviceUserByUid(int uid) async {
    if (uid <= 0) return false;
    return _withConnection(() async {
      final payload = Uint8List(2);
      ByteData.sublistView(payload).setUint16(0, uid, Endian.little);
      return (await _sendCommand(cmdDeleteUser, payload)).command == cmdAckOk;
    });
  }

  @override
  Future<bool> upsertUser({
    required int uid,
    required String cardNo,
    required String fullName,
    int role = 0,
  }) =>
      upsertDeviceUser(uid: uid, cardNo: cardNo, fullName: fullName, role: role);

  Future<bool> upsertDeviceUser({
    required int uid,
    required String cardNo,
    required String fullName,
    int role = 0,
  }) async {
    if (uid <= 0) return false;
    return _withConnection(() async {
      final frame = Uint8List(72);
      ByteData.sublistView(frame).setUint16(0, uid, Endian.little);
      frame[2] = role & 0xFF;
      frame.setRange(11, 35, encodeCp1254(fullName.trim().toUpperCase(), 24));
      frame.setRange(48, 72, encodeCp1254(cardNo.trim(), 24));
      return (await _sendCommand(cmdSetUser, frame)).command == cmdAckOk;
    });
  }

  @override
  Future<TerminalHealthSnapshot?> fetchDeviceHealth() => _withConnection(() async {
        try {
          final sizeResp = await _sendCommand(cmdGetFreeSizes);
          if (sizeResp.command != cmdAckOk && sizeResp.command != cmdData) return null;
          return ZkProtocolCodec.parseFreeSizesPayload(
            sizeResp.payload,
            firmwareVersion: await _readOptionSafe('~DeviceName'),
            serialNumber: await _readOptionSafe('~SerialNumber'),
          );
        } catch (e) {
          _lastProtocolWarning = e.toString();
          return null;
        }
      });

  @override
  Future<bool> clearAttendanceLogs() => _withConnection(() async =>
      (await _sendCommand(cmdClearAttLog)).command == cmdAckOk);

  Future<String> _readOptionSafe(String key) async {
    try {
      final keyBytes = Uint8List.fromList(<int>[...key.codeUnits, 0]);
      final resp = await _sendCommand(cmdOptionsRrq, keyBytes);
      return ZkProtocolCodec.parseOptionValue(resp.payload);
    } catch (_) {
      return '';
    }
  }

  Future<void> _safeToggleDevice(int cmd) async {
    try {
      await _sendCommand(cmd);
    } catch (e) {
      _lastProtocolWarning = e.toString();
    }
  }

  Future<Uint8List> _nextRawPacket({Duration? customTimeout}) {
    if (_packetQueue.isNotEmpty) {
      return Future<Uint8List>.value(_packetQueue.removeAt(0));
    }
    final completer = Completer<Uint8List>();
    _packetWaiters.add(completer);
    return completer.future.timeout(
      customTimeout ?? timeout,
      onTimeout: () {
        _packetWaiters.remove(completer);
        throw TimeoutException('Terminal paket yanıt süresi aşıldı', customTimeout ?? timeout);
      },
    );
  }

  Future<Uint8List> _readBulkPayload(_ZkPacket initialResp) async {
    if (initialResp.command == cmdData) return initialResp.payload;
    if (initialResp.command != cmdPrepareData || initialResp.payload.length < 4) {
      return Uint8List(0);
    }
    final totalBytes = ByteData.sublistView(initialResp.payload).getUint32(0, Endian.little);
    final builder = BytesBuilder(copy: false);
    while (builder.length < totalBytes) {
      final pkt = _ZkPacket.fromBytes(await _nextRawPacket());
      if (pkt.command == cmdData) {
        builder.add(pkt.payload);
      } else if (pkt.command == cmdAckOk) {
        break;
      }
    }
    try {
      await _nextRawPacket(customTimeout: const Duration(milliseconds: 350));
    } catch (_) {}
    try {
      await _sendCommand(cmdFreeData).timeout(const Duration(milliseconds: 800));
    } catch (_) {}
    return builder.takeBytes();
  }

  void _onSocketData(Uint8List chunk) {
    _rxBuffer.add(chunk);
    while (true) {
      final bytes = _rxBuffer.toBytes();
      if (bytes.length < 16) return;
      if (bytes[0] != ZkProtocolCodec.tcpMagic[0] ||
          bytes[1] != ZkProtocolCodec.tcpMagic[1] ||
          bytes[2] != ZkProtocolCodec.tcpMagic[2] ||
          bytes[3] != ZkProtocolCodec.tcpMagic[3]) {
        _rxBuffer.clear();
        return;
      }
      final payloadLength = ByteData.sublistView(bytes, 4, 8).getUint32(0, Endian.little);
      final totalPacketSize = 8 + payloadLength;
      if (bytes.length < totalPacketSize) return;
      final zkPayload = Uint8List.fromList(Uint8List.sublistView(bytes, 8, totalPacketSize));
      final remaining = Uint8List.sublistView(bytes, totalPacketSize);
      _rxBuffer.clear();
      if (remaining.isNotEmpty) _rxBuffer.add(remaining);

      final pkt = _ZkPacket.fromBytes(zkPayload);
      if (pkt.command == cmdRegEvent && pkt.payload.length >= 12) {
        final realtimeLog = ZkProtocolCodec.parseRealtimeEvent(
          pkt.payload,
          branchId: branchId,
          machineNo: machineNo,
        );
        if (realtimeLog != null && !_realtimeLogController.isClosed) {
          _realtimeLogController.add(realtimeLog);
        }
      } else {
        var delivered = false;
        while (_packetWaiters.isNotEmpty) {
          final waiter = _packetWaiters.removeAt(0);
          if (!waiter.isCompleted) {
            waiter.complete(zkPayload);
            delivered = true;
            break;
          }
        }
        if (!delivered) _packetQueue.add(zkPayload);
        if (!_packetController.isClosed) _packetController.add(zkPayload);
      }
    }
  }

  Future<_ZkPacket> _sendCommand(int command, [Uint8List? payload]) async {
    final sock = _socket;
    if (sock == null) throw const SocketException('Terminal soketi açık değil.');
    _packetQueue.clear();
    _replyId = (_replyId + 1) & 0xFFFF;
    final frame = buildTcpFrame(
      command: command,
      sessionId: _sessionId,
      replyId: _replyId,
      payload: payload ?? Uint8List(0),
    );
    final responseFuture = _nextRawPacket();
    sock.add(frame);
    return _ZkPacket.fromBytes(await responseFuture);
  }

  @override
  Future<void> disconnect() async {
    if (_isConnected && _socket != null) {
      try {
        await _sendCommand(cmdExit).timeout(const Duration(milliseconds: 600));
      } catch (_) {}
    }
    _isConnected = false;
    _packetQueue.clear();
    _packetWaiters.clear();
    await _subscription?.cancel();
    _subscription = null;
    await _socket?.close();
    _socket = null;
  }

  @override
  Future<void> dispose() async {
    await disconnect();
    await _packetController.close();
    await _realtimeLogController.close();
  }

  static String buildDeterministicLogId(int branchId, String cardNo, DateTime timestamp) =>
      ZkProtocolCodec.buildDeterministicLogId(branchId, cardNo, timestamp);
  static Uint8List makeCommKey(int key, int sessionId, {int ticks = 50}) =>
      ZkProtocolCodec.makeCommKey(key, sessionId, ticks: ticks);
  static Uint8List buildTcpFrame({
    required int command,
    required int sessionId,
    required int replyId,
    required Uint8List payload,
  }) =>
      ZkProtocolCodec.buildTcpFrame(
        command: command,
        sessionId: sessionId,
        replyId: replyId,
        payload: payload,
      );
  static int computeChecksum(Uint8List data) => ZkProtocolCodec.computeChecksum(data);
  static DateTime decodeZkTime(int packedTime) => ZkProtocolCodec.decodeZkTime(packedTime);
  static int encodeZkTime(DateTime dt) => ZkProtocolCodec.encodeZkTime(dt);
  static List<AttendanceLog> decodeAttendanceBuffer(Uint8List raw, {int branchId = 1, int deviceNo = 1}) =>
      ZkProtocolCodec.decodeAttendanceBuffer(raw, branchId: branchId, deviceNo: deviceNo);
  static Uint8List encodeCp1254(String text, int fixedLength) => ZkProtocolCodec.encodeCp1254(text, fixedLength);
  static String decodeCp1254(List<int> bytes, {bool stopAtNull = true}) => ZkProtocolCodec.decodeCp1254(bytes, stopAtNull: stopAtNull);
  static List<TenfeiDeviceUser> decodeUserBuffer(Uint8List raw) => ZkProtocolCodec.decodeUserBuffer(raw)
      .map((u) => TenfeiDeviceUser(uid: u.uid, cardNo: u.cardNo, fullName: u.fullName))
      .toList(growable: false);
  static AttendanceLog? parseFlatLogLine(String line, {int branchId = 1}) => ZkProtocolCodec.parseFlatLogLine(line, branchId: branchId);
}

class TenfeiDeviceUser {
  final int uid;
  final String cardNo;
  final String fullName;
  const TenfeiDeviceUser({required this.uid, required this.cardNo, required this.fullName});
}

class TenfeiConnectionDiagnostics {
  final bool isReachable;
  final int latencyMs;
  final int recordCount;
  final String message;
  const TenfeiConnectionDiagnostics({required this.isReachable, required this.latencyMs, this.recordCount = 0, required this.message});
}

class _ZkPacket {
  final int command;
  final int checksum;
  final int sessionId;
  final int replyId;
  final Uint8List payload;
  const _ZkPacket({required this.command, required this.checksum, required this.sessionId, required this.replyId, required this.payload});

  factory _ZkPacket.fromBytes(Uint8List bytes) {
    if (bytes.length < 8) {
      return _ZkPacket(command: 0, checksum: 0, sessionId: 0, replyId: 0, payload: Uint8List(0));
    }
    final bd = ByteData.sublistView(bytes);
    return _ZkPacket(
      command: bd.getUint16(0, Endian.little),
      checksum: bd.getUint16(2, Endian.little),
      sessionId: bd.getUint16(4, Endian.little),
      replyId: bd.getUint16(6, Endian.little),
      payload: bytes.length > 8 ? Uint8List.sublistView(bytes, 8) : Uint8List(0),
    );
  }
}
