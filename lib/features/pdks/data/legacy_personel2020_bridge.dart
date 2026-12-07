import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/foundation.dart';
import 'package:hasibu/core/security/hasibu_security_service.dart';

import '../domain/pdks_models.dart';
import 'zk_protocol_codec.dart';

/// Eski yerel MySQL 4.0 (`personel2020`) veritabanından isteğe bağlı (opt-in) veri göç köprüsü.
/// Üretim PDKS çekimlerinde otomatik çalıştırılmaz; yalnızca açık host/kimlik bilgisi verilince bağlanır.
class LegacyPersonel2020Bridge {
  final String mysqlHost;
  final int port;
  final String username;
  final String password;
  final String database;
  final int branchId;
  final int machineNo;

  const LegacyPersonel2020Bridge({
    required this.mysqlHost,
    this.port = 3306,
    this.username = 'root',
    this.password = '',
    this.database = 'personel2020',
    this.branchId = 1,
    this.machineNo = 1,
  });

  Future<List<AttendanceLog>> fetchLogs({int daysBack = 7}) async {
    final cleanHost = mysqlHost.trim();
    if (cleanHost.isEmpty) return const <AttendanceLog>[];

    final cutoffDt = DateTime.now().subtract(Duration(days: daysBack.clamp(1, 60)));
    final cutoffKey =
        '${cutoffDt.year.toString().padLeft(4, '0')}-${cutoffDt.month.toString().padLeft(2, '0')}-${cutoffDt.day.toString().padLeft(2, '0')}';

    final sql =
        "SELECT p.KartNo, DATE_FORMAT(h.Tarih, '%Y-%m-%d'), "
        "TIME_FORMAT(h.GirisSaat, '%H:%i:%s'), h.GirisMudahale, "
        "TIME_FORMAT(h.CikisSaat, '%H:%i:%s'), h.CikisMudahale "
        'FROM hareketler h JOIN personel p ON p.ID = h.PersonelID '
        "WHERE h.Tarih >= '$cutoffKey' "
        'ORDER BY h.Tarih ASC, h.GirisSaat ASC';

    final rows = await _queryMysql40Rows(sql: sql);
    final result = <AttendanceLog>[];
    for (final cols in rows) {
      if (cols.length < 6) continue;
      final rawCard = (cols[0] ?? '').trim();
      final dateStr = (cols[1] ?? '').trim();
      if (rawCard.isEmpty || dateStr.length < 10) continue;

      final cardNo = rawCard.padLeft(5, '0');
      final dp = dateStr.split('-');
      if (dp.length < 3) continue;
      final y = int.tryParse(dp[0]) ?? 2026;
      final m = int.tryParse(dp[1]) ?? 10;
      final d = int.tryParse(dp[2]) ?? 1;

      final girisSaat = (cols[2] ?? '').trim();
      if (girisSaat.isNotEmpty && girisSaat != '00:00:00') {
        result.add(_buildLog(cardNo, y, m, d, girisSaat, true));
      }

      final cikisSaat = (cols[4] ?? '').trim();
      final cikisMudahale = (cols[5] ?? '0').trim();
      if (cikisSaat.isNotEmpty &&
          cikisSaat != '00:00:00' &&
          !(cikisMudahale == '1' && cikisSaat == '11:11:00')) {
        result.add(_buildLog(cardNo, y, m, d, cikisSaat, false));
      }
    }
    return result;
  }

  Future<({
    List<Department> departments,
    List<Employee> employees,
    Map<String, String> exitedCardDates,
  })> fetchDirectory() async {
    final cleanHost = mysqlHost.trim();
    if (cleanHost.isEmpty) {
      return (
        departments: const <Department>[],
        employees: const <Employee>[],
        exitedCardDates: const <String, String>{},
      );
    }

    final deptRows = await _queryMysql40Rows(
      sql: 'SELECT ID, Adi FROM bolumler',
      decodeTurkish: true,
    );
    final empRows = await _queryMysql40Rows(
      sql:
          'SELECT ID, KartNo, Adi, Soyadi, Unvani, Bolum, GirisTarihi '
          'FROM personel '
          "WHERE (CikisTarihi IS NULL OR CikisTarihi = '0000-00-00') "
          "AND KartNo IS NOT NULL AND KartNo != '' "
          'ORDER BY Adi ASC, Soyadi ASC',
      decodeTurkish: true,
    );
    final exitedRows = await _queryMysql40Rows(
      sql:
          'SELECT KartNo, CikisTarihi FROM personel '
          "WHERE CikisTarihi IS NOT NULL AND CikisTarihi != '' "
          "AND CikisTarihi != '0000-00-00' "
          "AND KartNo IS NOT NULL AND KartNo != ''",
    );

    final exitedCardDates = <String, String>{};
    for (final cols in exitedRows) {
      if (cols.length < 2) continue;
      final rawCard = (cols[0] ?? '').trim();
      final normExit = Employee.normalizeDateKey(cols[1]);
      if (rawCard.isNotEmpty && normExit != null) {
        exitedCardDates[rawCard.padLeft(5, '0')] = normExit;
      }
    }

    final departments = <Department>[];
    for (final cols in deptRows) {
      if (cols.length < 2) continue;
      final id = int.tryParse((cols[0] ?? '').trim());
      final name = (cols[1] ?? '').trim();
      if (id == null || name.isEmpty) continue;
      departments.add(
        Department(
          id: id,
          name: name,
          branchId: branchId,
          isProductionLine: false,
        ),
      );
    }

    final now = DateTime.now();
    final todayIso =
        '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
    final employees = <Employee>[];
    final seenCards = <String>{};
    for (final cols in empRows) {
      if (cols.length < 7) continue;
      final rawCard = (cols[1] ?? '').trim();
      if (rawCard.isEmpty) continue;
      final cardNo = rawCard.padLeft(5, '0');
      if (!seenCards.add(cardNo)) continue;
      final id = int.tryParse((cols[0] ?? '').trim()) ?? (10000 + employees.length);
      final joined = '${(cols[2] ?? '').trim()} ${(cols[3] ?? '').trim()}'.trim();
      final rawHire = (cols[6] ?? '').trim();
      final hireDate = (rawHire.length >= 10 && rawHire != '0000-00-00')
          ? rawHire.substring(0, 10)
          : todayIso;

      employees.add(
        Employee(
          id: id,
          cardNo: cardNo,
          fullName: joined.isNotEmpty ? joined : 'PERSONEL #$cardNo',
          title: (cols[4] ?? '').trim().isNotEmpty ? (cols[4] ?? '').trim() : 'PERSONEL',
          departmentId: int.tryParse((cols[5] ?? '').trim()) ?? 1,
          branchId: branchId,
          shiftId: 1,
          hireDate: hireDate,
        ),
      );
    }

    return (
      departments: departments,
      employees: employees,
      exitedCardDates: exitedCardDates,
    );
  }

  AttendanceLog _buildLog(
    String cardNo,
    int y,
    int m,
    int d,
    String timeStr,
    bool isCheckIn,
  ) {
    final tp = timeStr.split(':');
    final dt = DateTime(
      y,
      m,
      d,
      tp.isNotEmpty ? (int.tryParse(tp[0]) ?? 0) : 0,
      tp.length > 1 ? (int.tryParse(tp[1]) ?? 0) : 0,
      tp.length > 2 ? (int.tryParse(tp[2]) ?? 0) : 0,
    );
    final suffix = isCheckIn ? '' : '_OUT';
    return AttendanceLog(
      id: '${ZkProtocolCodec.buildDeterministicLogId(branchId, cardNo, dt)}$suffix',
      cardNo: cardNo,
      branchId: branchId,
      deviceNo: machineNo,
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

  Future<List<List<String?>>> _queryMysql40Rows({
    required String sql,
    bool decodeTurkish = false,
  }) async {
    Socket? sock;
    StreamSubscription<Uint8List>? sub;
    try {
      sock = await Socket.connect(
        mysqlHost,
        port,
        timeout: const Duration(milliseconds: 1800),
      );
      final rx = BytesBuilder(copy: false);
      final packetQueue = <(int, Uint8List)>[];
      final waiters = <Completer<(int, Uint8List)>>[];

      void onData(Uint8List chunk) {
        rx.add(chunk);
        while (true) {
          final bytes = rx.toBytes();
          if (bytes.length < 4) return;
          final plen = bytes[0] | (bytes[1] << 8) | (bytes[2] << 16);
          final seq = bytes[3];
          if (bytes.length < 4 + plen) return;
          final payload = Uint8List.fromList(Uint8List.sublistView(bytes, 4, 4 + plen));
          final rem = Uint8List.sublistView(bytes, 4 + plen);
          rx.clear();
          if (rem.isNotEmpty) rx.add(rem);
          if (waiters.isNotEmpty) {
            final w = waiters.removeAt(0);
            if (!w.isCompleted) w.complete((seq, payload));
          } else {
            packetQueue.add((seq, payload));
          }
        }
      }

      Future<(int, Uint8List)> nextMysqlPacket() {
        if (packetQueue.isNotEmpty) {
          return Future<(int, Uint8List)>.value(packetQueue.removeAt(0));
        }
        final c = Completer<(int, Uint8List)>();
        waiters.add(c);
        return c.future.timeout(
          const Duration(milliseconds: 2200),
          onTimeout: () {
            waiters.remove(c);
            throw TimeoutException('MySQL 4.0 yanıt süresi aşıldı');
          },
        );
      }

      sub = sock.listen(onData, cancelOnError: false);
      final (greetSeq, greet) = await nextMysqlPacket();
      final nullIdx = greet.indexOf(0, 1);
      if (nullIdx < 0 || greet.length < nullIdx + 13) {
        return const <List<String?>>[];
      }
      final scrambleSeed = String.fromCharCodes(
        greet.sublist(nullIdx + 5, nullIdx + 13),
      );
      final scrambledPass = _scramble323(scrambleSeed, password);
      final authBody = BytesBuilder(copy: false)
        ..add(const <int>[0x09, 0x00, 0xFF, 0xFF, 0xFF])
        ..add(ascii.encode(username))
        ..addByte(0)
        ..add(scrambledPass)
        ..add(ascii.encode(database))
        ..addByte(0);
      sock.add(_frameMysqlPacket(authBody.toBytes(), greetSeq + 1));

      final (_, authResp) = await nextMysqlPacket();
      if (authResp.isEmpty || authResp[0] != 0x00) {
        return const <List<String?>>[];
      }

      final sqlBytes = ascii.encode(sql);
      final qPayload = Uint8List(1 + sqlBytes.length)
        ..[0] = 0x03
        ..setRange(1, 1 + sqlBytes.length, sqlBytes);
      sock.add(_frameMysqlPacket(qPayload, 0));

      final (_, colPkt) = await nextMysqlPacket();
      if (colPkt.isEmpty || colPkt[0] == 0xFF) return const <List<String?>>[];
      final numCols = colPkt[0];

      while (true) {
        final (_, pkt) = await nextMysqlPacket();
        if (pkt.isNotEmpty && pkt[0] == 0xFE && pkt.length < 9) break;
      }

      final rows = <List<String?>>[];
      while (true) {
        final (_, pkt) = await nextMysqlPacket();
        if (pkt.isNotEmpty && pkt[0] == 0xFE && pkt.length < 9) break;
        rows.add(_decodeMysqlRow(pkt, numCols, decodeTurkish));
      }
      return rows;
    } catch (e) {
      debugPrint('Legacy MySQL göç köprüsü hatası ($mysqlHost): $e');
      return const <List<String?>>[];
    } finally {
      await sub?.cancel();
      await sock?.close();
    }
  }

  static Uint8List _frameMysqlPacket(Uint8List body, int seq) {
    final frame = Uint8List(4 + body.length);
    frame[0] = body.length & 0xFF;
    frame[1] = (body.length >> 8) & 0xFF;
    frame[2] = (body.length >> 16) & 0xFF;
    frame[3] = seq & 0xFF;
    frame.setRange(4, 4 + body.length, body);
    return frame;
  }

  static List<String?> _decodeMysqlRow(
    Uint8List pkt,
    int numCols,
    bool decodeTurkish,
  ) {
    int idx = 0;
    final cols = <String?>[];
    for (int c = 0; c < numCols && idx < pkt.length; c++) {
      final first = pkt[idx++];
      if (first == 251) {
        cols.add(null);
        continue;
      }
      int ln = first;
      if (first == 252 && idx + 2 <= pkt.length) {
        ln = pkt[idx] | (pkt[idx + 1] << 8);
        idx += 2;
      }
      if (idx + ln <= pkt.length) {
        final slice = pkt.sublist(idx, idx + ln);
        cols.add(
          decodeTurkish
              ? ZkProtocolCodec.decodeCp1254(slice, stopAtNull: false)
              : ascii.decode(slice, allowInvalid: true),
        );
        idx += ln;
      } else {
        cols.add(null);
      }
    }
    return cols;
  }

  static (int, int) _hashPassword323(String password) {
    int nr = 1345345333;
    int add = 7;
    int nr2 = 0x12345671;
    for (int i = 0; i < password.length; i++) {
      final tmp = password.codeUnitAt(i);
      if (tmp == 0x20 || tmp == 0x09) continue;
      nr ^= (((nr & 63) + add) * tmp + ((nr << 8) & 0xFFFFFFFF)) & 0xFFFFFFFF;
      nr &= 0x7FFFFFFF;
      nr2 = (nr2 + (((nr2 << 8) & 0xFFFFFFFF) ^ nr)) & 0x7FFFFFFF;
      add = (add + tmp) & 0xFFFFFFFF;
    }
    return (nr, nr2);
  }

  static Uint8List _scramble323(String seed, String password) {
    if (password.isEmpty) return Uint8List.fromList(const <int>[0]);
    final (hp1, hp2) = _hashPassword323(password);
    final seed8 = seed.length >= 8 ? seed.substring(0, 8) : seed;
    final (hm1, hm2) = _hashPassword323(seed8);
    const maxVal = 0x3FFFFFFF;
    int seed1 = (hp1 ^ hm1) % maxVal;
    int seed2 = (hp2 ^ hm2) % maxVal;
    final out = List<int>.filled(9, 0);
    for (int i = 0; i < 8; i++) {
      seed1 = (seed1 * 3 + seed2) % maxVal;
      seed2 = (seed1 + seed2 + 33) % maxVal;
      out[i] = ((seed1 / maxVal) * 31).floor() + 64;
    }
    seed1 = (seed1 * 3 + seed2) % maxVal;
    seed2 = (seed1 + seed2 + 33) % maxVal;
    final b = ((seed1 / maxVal) * 31).floor();
    for (int i = 0; i < 8; i++) {
      out[i] ^= b;
    }
    out[8] = 0;
    return Uint8List.fromList(out);
  }
}
