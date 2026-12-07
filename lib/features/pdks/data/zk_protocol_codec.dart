import 'dart:convert';
import 'dart:typed_data';

import 'package:hasibu/core/security/hasibu_security_service.dart';

import '../domain/branch_terminal_models.dart';
import '../domain/pdks_models.dart';

/// ZKTeco / Tenfei TCP (Port 4370) protokolünün saf ikili kodlayıcı ve çözücüsü.
class ZkProtocolCodec {
  const ZkProtocolCodec._();

  static const int cmdConnect = 1000;
  static const int cmdExit = 1001;
  static const int cmdEnableDevice = 1002;
  static const int cmdDisableDevice = 1003;
  static const int cmdSetUser = 8;
  static const int cmdUserTempRrq = 9;
  static const int cmdOptionsRrq = 11;
  static const int cmdAttLogRrq = 13;
  static const int cmdClearAttLog = 15;
  static const int cmdDeleteUser = 18;
  static const int cmdGetFreeSizes = 50;
  static const int cmdAuth = 1102;
  static const int cmdSetTime = 202;
  static const int cmdAckOk = 2000;
  static const int cmdAckUnauth = 2005;
  static const int cmdPrepareData = 1500;
  static const int cmdData = 1501;
  static const int cmdFreeData = 1502;
  static const int cmdRegEvent = 500;
  static const int fctUser = 5;
  static const int efAttLog = 1;

  static const List<int> tcpMagic = <int>[0x50, 0x50, 0x82, 0x7D];

  static String buildDeterministicLogId(
    int branchId,
    String cardNo,
    DateTime timestamp,
  ) {
    final m = timestamp.month.toString().padLeft(2, '0');
    final d = timestamp.day.toString().padLeft(2, '0');
    final hh = timestamp.hour.toString().padLeft(2, '0');
    final mm = timestamp.minute.toString().padLeft(2, '0');
    return '${branchId}_${cardNo}_${timestamp.year}$m${d}_$hh$mm';
  }

  static Uint8List makeCommKey(int key, int sessionId, {int ticks = 50}) {
    int k = 0;
    for (int i = 0; i < 32; i++) {
      k = ((key & (1 << i)) != 0)
          ? (((k << 1) | 1) & 0xFFFFFFFF)
          : ((k << 1) & 0xFFFFFFFF);
    }
    k = (k + sessionId) & 0xFFFFFFFF;
    final b1 = ((k >> 8) & 0xFF) ^ 0x4B;
    final b2 = ((k >> 16) & 0xFF) ^ 0x53;
    final b3 = ((k >> 24) & 0xFF) ^ 0x4F;
    final b = ticks & 0xFF;
    return Uint8List.fromList(<int>[b2 ^ b, b3 ^ b, b, b1 ^ b]);
  }

  static Uint8List buildTcpFrame({
    required int command,
    required int sessionId,
    required int replyId,
    required Uint8List payload,
  }) {
    final int zkLength = 8 + payload.length;
    final buffer = Uint8List(8 + zkLength);
    final bd = ByteData.sublistView(buffer);
    buffer.setRange(0, 4, tcpMagic);
    bd.setUint32(4, zkLength, Endian.little);
    bd.setUint16(8, command, Endian.little);
    bd.setUint16(10, 0, Endian.little);
    bd.setUint16(12, sessionId, Endian.little);
    bd.setUint16(14, replyId, Endian.little);
    if (payload.isNotEmpty) {
      buffer.setRange(16, 16 + payload.length, payload);
    }
    bd.setUint16(10, computeChecksum(Uint8List.sublistView(buffer, 8)), Endian.little);
    return buffer;
  }

  static int computeChecksum(Uint8List data) {
    int sum = 0;
    int i = 0;
    while (i + 1 < data.length) {
      sum += data[i] | (data[i + 1] << 8);
      while (sum > 0xFFFF) {
        sum = (sum & 0xFFFF) + (sum >> 16);
      }
      i += 2;
    }
    if (i < data.length) {
      sum += data[i];
      while (sum > 0xFFFF) {
        sum = (sum & 0xFFFF) + (sum >> 16);
      }
    }
    return (~sum) & 0xFFFF;
  }

  static DateTime decodeZkTime(int packedTime) {
    int t = packedTime;
    final int second = t % 60;
    t ~/= 60;
    final int minute = t % 60;
    t ~/= 60;
    final int hour = t % 24;
    t ~/= 24;
    final int day = (t % 31) + 1;
    t ~/= 31;
    final int month = (t % 12) + 1;
    t ~/= 12;
    return DateTime(t + 2000, month, day, hour, minute, second);
  }

  static int encodeZkTime(DateTime dt) {
    return (((((dt.year - 2000) * 12 + (dt.month - 1)) * 31 + (dt.day - 1)) *
                        24 +
                    dt.hour) *
                60 +
            dt.minute) *
        60 +
        dt.second;
  }

  static Uint8List stripLengthPrefixIfPresent(Uint8List raw, int recordSize) {
    if (raw.length < recordSize + 4) return raw;
    final innerLen = ByteData.sublistView(raw, 0, 4).getUint32(0, Endian.little);
    if (innerLen == raw.length - 4 || (raw.length % recordSize == 4)) {
      return Uint8List.sublistView(raw, 4);
    }
    return raw;
  }

  /// 40-bayt (modern) ve 16-bayt (legacy) hareket kayıtlarını otomatik algılayıp çözer.
  static List<AttendanceLog> decodeAttendanceBuffer(
    Uint8List raw, {
    int branchId = 1,
    int deviceNo = 1,
  }) {
    if (raw.isEmpty) return const <AttendanceLog>[];

    final isLegacy16 = _detectLegacy16ByteFormat(raw);
    final int recordSize = isLegacy16 ? 16 : 40;
    final recordsBytes = stripLengthPrefixIfPresent(raw, recordSize);

    final logs = <AttendanceLog>[];
    final lastScanByCard = <String, DateTime>{};
    final lastDayStateByCard = <String, ({DateTime ts, bool isIn})>{};

    for (int offset = 0; offset + recordSize <= recordsBytes.length; offset += recordSize) {
      final slice = Uint8List.sublistView(recordsBytes, offset, offset + recordSize);
      final bd = ByteData.sublistView(slice);

      final String cardNo;
      final int verifyType;
      final DateTime timestamp;
      final int status;

      if (isLegacy16) {
        final uid = bd.getUint16(0, Endian.little);
        if (uid <= 0) continue;
        cardNo = uid.toString().padLeft(5, '0');
        verifyType = slice[2];
        status = slice[3];
        timestamp = decodeZkTime(bd.getUint32(4, Endian.little));
      } else {
        final pinBytes = slice.sublist(2, 26);
        final int zeroPos = pinBytes.indexOf(0);
        final pinStr = ascii
            .decode(zeroPos >= 0 ? pinBytes.sublist(0, zeroPos) : pinBytes, allowInvalid: true)
            .trim();
        if (pinStr.isEmpty) continue;
        cardNo = pinStr.padLeft(5, '0');
        verifyType = slice[26];
        timestamp = decodeZkTime(bd.getUint32(27, Endian.little));
        status = slice[31];
      }

      final prevScan = lastScanByCard[cardNo];
      if (prevScan != null && timestamp.difference(prevScan).inSeconds.abs() < 120) {
        continue;
      }
      lastScanByCard[cardNo] = timestamp;

      final dayKey = '${cardNo}_${timestamp.year}-${timestamp.month}-${timestamp.day}';
      final prevDay = lastDayStateByCard[dayKey];
      final bool isCheckIn;
      if (status == 1 || status == 3 || status == 5) {
        isCheckIn = false;
      } else if (status == 2 || status == 4) {
        isCheckIn = true;
      } else if (prevDay != null && prevDay.isIn && timestamp.difference(prevDay.ts).inMinutes >= 30) {
        isCheckIn = false;
      } else if (prevDay != null && !prevDay.isIn && timestamp.difference(prevDay.ts).inMinutes >= 15) {
        isCheckIn = true;
      } else {
        isCheckIn = true;
      }
      lastDayStateByCard[dayKey] = (ts: timestamp, isIn: isCheckIn);

      final verifyMethod = mapVerifyMethod(verifyType);
      logs.add(
        AttendanceLog(
          id: buildDeterministicLogId(branchId, cardNo, timestamp),
          cardNo: cardNo,
          branchId: branchId,
          deviceNo: deviceNo,
          timestamp: timestamp,
          isCheckIn: isCheckIn,
          source: AttendanceSource.tenfeiD35,
          verifyMethod: verifyMethod,
          integrityHash: HasibuSecurityService.computeAttendanceIntegrityHash(
            cardNo: cardNo,
            timestamp: timestamp,
            isCheckIn: isCheckIn,
            verifyMethod: verifyMethod.name,
          ),
        ),
      );
    }
    return logs;
  }

  static bool _detectLegacy16ByteFormat(Uint8List raw) {
    if (raw.length >= 20) {
      final innerLen = ByteData.sublistView(raw, 0, 4).getUint32(0, Endian.little);
      if (innerLen == raw.length - 4 && innerLen % 16 == 0 && innerLen % 40 != 0) {
        return true;
      }
    }
    return raw.length % 16 == 0 && raw.length % 40 != 0 && (raw.length % 40 != 4);
  }

  static AttendanceLog? parseRealtimeEvent(
    Uint8List payload, {
    required int branchId,
    required int machineNo,
  }) {
    try {
      final int nullIdx = payload.indexOf(0);
      final int endIdx = (nullIdx > 0 && nullIdx <= 24) ? nullIdx : 9;
      final rawPin = ascii.decode(payload.sublist(0, endIdx), allowInvalid: true).trim();
      if (rawPin.isEmpty) return null;

      final cardNo = rawPin.padLeft(5, '0');
      final int verifyCode = payload.length > 24 ? payload[24] : 15;
      final int inOutState = payload.length > 25 ? payload[25] : 0;

      DateTime timestamp = DateTime.now();
      if (payload.length >= 32) {
        final bd = ByteData.sublistView(payload);
        timestamp = DateTime(
          2000 + bd.getUint8(26),
          bd.getUint8(27).clamp(1, 12),
          bd.getUint8(28).clamp(1, 31),
          bd.getUint8(29).clamp(0, 23),
          bd.getUint8(30).clamp(0, 59),
          bd.getUint8(31).clamp(0, 59),
        );
      }
      final isCheckIn = inOutState == 0 || inOutState == 4 || inOutState == 2;
      final verifyMethod = mapVerifyMethod(verifyCode);
      return AttendanceLog(
        id: buildDeterministicLogId(branchId, cardNo, timestamp),
        cardNo: cardNo,
        branchId: branchId,
        deviceNo: machineNo,
        timestamp: timestamp,
        isCheckIn: isCheckIn,
        source: AttendanceSource.tenfeiD35,
        verifyMethod: verifyMethod,
        integrityHash: HasibuSecurityService.computeAttendanceIntegrityHash(
          cardNo: cardNo,
          timestamp: timestamp,
          isCheckIn: isCheckIn,
          verifyMethod: verifyMethod.name,
        ),
      );
    } catch (_) {
      return null;
    }
  }

  static const Map<String, int> _trToCp1254 = <String, int>{
    'Ğ': 0xD0, 'İ': 0xDD, 'Ş': 0xDE, 'ğ': 0xF0, 'ı': 0xFD, 'ş': 0xFE,
  };
  static const Map<int, String> _cp1254ToTr = <int, String>{
    0xD0: 'Ğ', 0xDD: 'İ', 0xDE: 'Ş', 0xF0: 'ğ', 0xFD: 'ı', 0xFE: 'ş',
  };

  static Uint8List encodeCp1254(String text, int fixedLength) {
    final out = Uint8List(fixedLength);
    var idx = 0;
    for (final rune in text.runes) {
      if (idx >= fixedLength) break;
      out[idx++] = _trToCp1254[String.fromCharCode(rune)] ?? (rune <= 0xFF ? rune : 0x3F);
    }
    return out;
  }

  static String decodeCp1254(List<int> bytes, {bool stopAtNull = true}) {
    final buf = StringBuffer();
    for (final rawByte in bytes) {
      final b = rawByte & 0xFF;
      if (b == 0) {
        if (stopAtNull) break;
        continue;
      }
      final mapped = _cp1254ToTr[b];
      if (mapped != null) {
        buf.write(mapped);
      } else {
        buf.writeCharCode(b);
      }
    }
    return buf.toString();
  }

  /// 72-bayt (modern) ve 28-bayt (legacy) kullanıcı kayıtlarını çözer.
  static List<DeviceUserSummary> decodeUserBuffer(Uint8List raw) {
    if (raw.isEmpty) return const <DeviceUserSummary>[];
    final isLegacy28 =
        raw.length % 28 == 0 && raw.length % 72 != 0 && (raw.length % 72 != 4);
    final int recordSize = isLegacy28 ? 28 : 72;
    final recordsBytes = stripLengthPrefixIfPresent(raw, recordSize);

    final users = <DeviceUserSummary>[];
    final seenCards = <String>{};
    for (int offset = 0; offset + recordSize <= recordsBytes.length; offset += recordSize) {
      final slice = Uint8List.sublistView(recordsBytes, offset, offset + recordSize);
      final bd = ByteData.sublistView(slice);
      final int uid = bd.getUint16(0, Endian.little);
      final String name;
      final String effectivePin;
      if (isLegacy28) {
        name = decodeCp1254(slice.sublist(8, 16)).trim();
        final pinNum = bd.getUint32(24, Endian.little);
        effectivePin = pinNum > 0 ? pinNum.toString() : uid.toString();
      } else {
        name = decodeCp1254(slice.sublist(11, 35)).trim();
        final pinBytes = slice.sublist(48, 72);
        final pinNull = pinBytes.indexOf(0);
        final rawPin = ascii
            .decode(pinNull >= 0 ? pinBytes.sublist(0, pinNull) : pinBytes, allowInvalid: true)
            .trim();
        effectivePin = rawPin.isNotEmpty ? rawPin : uid.toString();
      }
      if (effectivePin.isEmpty || effectivePin == '0') continue;
      final cardNo = effectivePin.padLeft(5, '0');
      if (!seenCards.add(cardNo)) continue;
      users.add(DeviceUserSummary(
        uid: uid,
        cardNo: cardNo,
        fullName: name.isNotEmpty ? name : 'PERSONEL #$cardNo',
      ));
    }
    return users;
  }

  static TerminalHealthSnapshot parseFreeSizesPayload(
    Uint8List raw, {
    String firmwareVersion = '',
    String serialNumber = '',
    DateTime? checkedAtUtc,
  }) {
    int readInt32At(int idx) => (idx * 4 + 4 <= raw.length)
        ? ByteData.sublistView(raw, idx * 4, idx * 4 + 4).getInt32(0, Endian.little)
        : 0;
    final cap16 = readInt32At(16);
    final cap14 = readInt32At(14);
    return TerminalHealthSnapshot(
      firmwareVersion: firmwareVersion.trim(),
      serialNumber: serialNumber.trim(),
      userCount: readInt32At(4).clamp(0, 1000000),
      faceCount: raw.length >= 76 ? readInt32At(18).clamp(0, 1000000) : 0,
      logCount: readInt32At(8).clamp(0, 10000000),
      logCapacityMax: (cap16 > 0 ? cap16 : cap14).clamp(0, 10000000),
      checkedAtUtc: (checkedAtUtc ?? DateTime.now()).toUtc(),
    );
  }

  static String parseOptionValue(Uint8List raw) {
    final decoded = decodeCp1254(raw).trim();
    final eqIdx = decoded.indexOf('=');
    return (eqIdx >= 0 && eqIdx + 1 < decoded.length)
        ? decoded.substring(eqIdx + 1).trim()
        : decoded;
  }

  static AttendanceLog? parseFlatLogLine(String line, {int branchId = 1}) {
    final parts = line.trim().split(',');
    if (parts.length < 5) return null;
    final deviceNo = int.tryParse(parts[0].trim()) ?? 1;
    final cardNo = parts[1].trim().padLeft(5, '0');
    final ioFlag = int.tryParse(parts[2].trim()) ?? 1;
    final d = parts[3].trim().split('/');
    final t = parts[4].trim().split(':');
    if (d.length < 3 || t.length < 2) return null;
    final dt = DateTime(
      int.tryParse(d[0]) ?? 2026,
      int.tryParse(d[1]) ?? 1,
      int.tryParse(d[2]) ?? 1,
      int.tryParse(t[0]) ?? 0,
      int.tryParse(t[1]) ?? 0,
      t.length > 2 ? (int.tryParse(t[2]) ?? 0) : 0,
    );
    final isCheckIn = ioFlag == 1 || ioFlag == 0 || ioFlag == 4;
    final suffix = isCheckIn ? '' : '_OUT';
    return AttendanceLog(
      id: '${buildDeterministicLogId(branchId, cardNo, dt)}$suffix',
      cardNo: cardNo,
      branchId: branchId,
      deviceNo: deviceNo,
      timestamp: dt,
      isCheckIn: isCheckIn,
      source: AttendanceSource.tenfeiD35,
      verifyMethod: VerifyMethod.face,
      integrityHash: HasibuSecurityService.computeAttendanceIntegrityHash(
        cardNo: cardNo,
        timestamp: dt,
        isCheckIn: isCheckIn,
        verifyMethod: VerifyMethod.face.name,
      ),
    );
  }

  static VerifyMethod mapVerifyMethod(int code) {
    if (code >= 15) return VerifyMethod.face;
    if (code == 1) return VerifyMethod.fingerprint;
    if (code == 2 || code == 4) return VerifyMethod.card;
    if (code == 3) return VerifyMethod.password;
    return VerifyMethod.face;
  }
}

class DeviceUserSummary {
  final int uid;
  final String cardNo;
  final String fullName;

  const DeviceUserSummary({
    required this.uid,
    required this.cardNo,
    required this.fullName,
  });
}
