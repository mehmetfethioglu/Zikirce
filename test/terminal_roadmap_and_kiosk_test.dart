import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hasibu/core/database/hasibu_database.dart';
import 'package:hasibu/core/database/hasibu_kiosk_face_dao.dart';
import 'package:hasibu/core/database/hasibu_terminals_dao.dart';
import 'package:hasibu/core/security/hasibu_security_service.dart';
import 'package:hasibu/core/security/license_guard_service.dart';
import 'package:hasibu/core/services/branch_command_queue_service.dart';
import 'package:hasibu/core/services/google_drive_sync_service.dart';
import 'package:hasibu/features/pdks/data/zk_protocol_codec.dart';
import 'package:hasibu/features/pdks/domain/attendance_evaluation_engine.dart';
import 'package:hasibu/features/pdks/domain/branch_terminal_models.dart';
import 'package:hasibu/features/pdks/domain/kiosk_biometric_engine.dart';
import 'package:hasibu/features/pdks/domain/pdks_models.dart';
import 'package:hasibu/features/pdks/presentation/providers/pdks_providers.dart';
import 'package:hasibu/features/pdks/presentation/providers/terminal_management_controller.dart';
import 'package:hasibu/features/pdks/presentation/screens/kiosk_attendance_view.dart';
import 'package:hasibu/features/pdks/presentation/widgets/branch_terminals_editor_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

Uint8List _make40ByteAttLog(String pin, DateTime dt, {int status = 0, int verify = 15}) {
  final rec = Uint8List(40);
  final pinBytes = ascii.encode(pin);
  rec.setRange(2, 2 + pinBytes.length, pinBytes);
  rec[26] = verify;
  ByteData.sublistView(rec).setUint32(27, ZkProtocolCodec.encodeZkTime(dt), Endian.little);
  rec[31] = status;
  return rec;
}

Uint8List _make16ByteAttLog(int uid, DateTime dt, {int status = 0, int verify = 15}) {
  final rec = Uint8List(16);
  final bd = ByteData.sublistView(rec);
  bd.setUint16(0, uid, Endian.little);
  rec[2] = verify;
  rec[3] = status;
  bd.setUint32(4, ZkProtocolCodec.encodeZkTime(dt), Endian.little);
  return rec;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  group('ZkProtocolCodec & Legacy/4-Punch Decoding', () {
    test('decodes 40-byte 4-punch lunch-break day alternately as IN/OUT/IN/OUT', () {
      final b = BytesBuilder();
      b.add(_make40ByteAttLog('105', DateTime(2026, 12, 7, 8, 15)));
      b.add(_make40ByteAttLog('105', DateTime(2026, 12, 7, 12, 0)));
      b.add(_make40ByteAttLog('105', DateTime(2026, 12, 7, 13, 0)));
      b.add(_make40ByteAttLog('105', DateTime(2026, 12, 7, 18, 5)));

      final logs = ZkProtocolCodec.decodeAttendanceBuffer(b.toBytes(), branchId: 1);
      expect(logs.length, 4);
      expect(logs.map((l) => l.isCheckIn).toList(), <bool>[true, false, true, false]);
    });

    test('auto-detects and decodes 16-byte legacy AttLog & 28-byte User records', () {
      final attBytes = BytesBuilder()
        ..add(_make16ByteAttLog(77, DateTime(2026, 12, 7, 8, 30)))
        ..add(_make16ByteAttLog(77, DateTime(2026, 12, 7, 17, 30)));
      final logs = ZkProtocolCodec.decodeAttendanceBuffer(attBytes.toBytes(), branchId: 2);
      expect(logs.length, 2);
      expect(logs[0].cardNo, '00077');
      expect(logs[0].isCheckIn, isTrue);
      expect(logs[1].isCheckIn, isFalse);

      final user28 = Uint8List(28);
      ByteData.sublistView(user28).setUint16(0, 77, Endian.little);
      user28.setRange(8, 16, ZkProtocolCodec.encodeCp1254('AHMET', 8));
      ByteData.sublistView(user28).setUint32(24, 77, Endian.little);
      final users = ZkProtocolCodec.decodeUserBuffer(user28);
      expect(users.length, 1);
      expect(users.single.cardNo, '00077');
      expect(users.single.fullName, 'AHMET');
    });

    test('parseFreeSizesPayload detects 85%+ capacity warning & parseOptionValue strips key', () {
      final raw = Uint8List(80);
      final bd = ByteData.sublistView(raw);
      bd.setInt32(16, 120, Endian.little);
      bd.setInt32(32, 8800, Endian.little);
      bd.setInt32(64, 10000, Endian.little);
      bd.setInt32(72, 118, Endian.little);

      final health = ZkProtocolCodec.parseFreeSizesPayload(
        raw,
        firmwareVersion: 'Ver 8.0',
        serialNumber: 'SN123',
      );
      expect(health.userCount, 120);
      expect(health.logCount, 8800);
      expect(health.logCapacityMax, 10000);
      expect(health.faceCount, 118);
      expect(health.memoryUsagePercent, closeTo(88.0, 0.01));
      expect(health.isCapacityWarning, isTrue);

      final opt = ZkProtocolCodec.parseOptionValue(
        Uint8List.fromList('~SerialNumber=ZK-4370\x00'.codeUnits),
      );
      expect(opt, 'ZK-4370');
    });
  });

  group('AttendanceEvaluationEngine Night Shift & 4-Punch', () {
    test('evaluates night shift spillover (status=0 next morning) without treating morning exit as new entry', () {
      const nightShift = ShiftPlan(
        id: 2,
        name: 'Gece',
        startTime: '23:00',
        endTime: '07:00',
        breakMinutes: 30,
      );
      final prevIn = AttendanceLog(
        id: 'p1',
        cardNo: '00010',
        branchId: 1,
        deviceNo: 1,
        timestamp: DateTime(2026, 12, 6, 23, 0),
        isCheckIn: true,
        source: AttendanceSource.tenfeiD35,
        verifyMethod: VerifyMethod.face,
      );
      final nextOut = AttendanceLog(
        id: 'p2',
        cardNo: '00010',
        branchId: 1,
        deviceNo: 1,
        timestamp: DateTime(2026, 12, 7, 7, 15),
        isCheckIn: true, // status=0 cihazdan yönsüz geldi
        source: AttendanceSource.tenfeiD35,
        verifyMethod: VerifyMethod.face,
      );

      final day6 = AttendanceEvaluationEngine.evaluateDay(
        rawDayLogs: [prevIn],
        nextDayLogs: [nextOut],
        shift: nightShift,
        leave: null,
        dateKey: '2026-12-06',
      );
      expect(day6.firstIn?.id, 'p1');
      expect(day6.lastOut?.id, 'p2');
      expect(day6.hasMissingCheckOut, isFalse);

      final day7 = AttendanceEvaluationEngine.evaluateDay(
        rawDayLogs: [nextOut],
        previousDayLogs: [prevIn],
        shift: nightShift,
        leave: null,
        dateKey: '2026-12-07',
      );
      expect(day7.state, DailyAttendanceState.absent);
    });

    test('evaluates 4-punch day net worked minutes excluding lunch break', () {
      const shift = ShiftPlan(id: 1, name: 'Gündüz', startTime: '08:00', endTime: '18:00');
      final logs = <AttendanceLog>[
        AttendanceLog(
          id: 'l1',
          cardNo: '00011',
          branchId: 1,
          deviceNo: 1,
          timestamp: DateTime(2026, 12, 7, 8, 0),
          isCheckIn: true,
          source: AttendanceSource.tenfeiD35,
          verifyMethod: VerifyMethod.face,
        ),
        AttendanceLog(
          id: 'l2',
          cardNo: '00011',
          branchId: 1,
          deviceNo: 1,
          timestamp: DateTime(2026, 12, 7, 12, 0),
          isCheckIn: false,
          source: AttendanceSource.tenfeiD35,
          verifyMethod: VerifyMethod.face,
        ),
        AttendanceLog(
          id: 'l3',
          cardNo: '00011',
          branchId: 1,
          deviceNo: 1,
          timestamp: DateTime(2026, 12, 7, 13, 0),
          isCheckIn: true,
          source: AttendanceSource.tenfeiD35,
          verifyMethod: VerifyMethod.face,
        ),
        AttendanceLog(
          id: 'l4',
          cardNo: '00011',
          branchId: 1,
          deviceNo: 1,
          timestamp: DateTime(2026, 12, 7, 18, 0),
          isCheckIn: false,
          source: AttendanceSource.tenfeiD35,
          verifyMethod: VerifyMethod.face,
        ),
      ];

      final res = AttendanceEvaluationEngine.evaluateDay(
        rawDayLogs: logs,
        shift: shift,
        leave: null,
        dateKey: '2026-12-07',
      );
      expect(res.workedMinutes, 540);
      expect(res.lastOut?.id, 'l4');
    });
  });

  group('HasibuTerminalsDao, KioskBiometricEngine, DriveCommandQueue & License', () {
    test('migrates 1-1 branch terminal to 1-N table and supports multi-terminal CRUD + health', () {
      final db = HasibuDatabase.inMemory();
      addTearDown(db.dispose);

      db.upsertBranch(
        const Branch(
          id: 50,
          code: 'FAB',
          name: 'Fabrika',
          hasTerminal: true,
          terminalIp: '10.0.0.10',
          terminalPort: 4370,
          machineNo: 1,
          latitude: 37.1674,
          longitude: 38.7955,
        ),
      );
      expect(db.migrateLegacyBranchTerminalsIfNeeded(), greaterThanOrEqualTo(1));
      expect(db.migrateLegacyBranchTerminalsIfNeeded(), 0); // idempotent

      db.upsertBranchTerminal(
        const BranchTerminal(
          id: 'fab_yemekhane',
          branchId: 50,
          name: 'Yemekhane',
          protocolType: TerminalProtocolType.zktecoTcp,
          ipAddress: '10.0.0.11',
          machineNo: 2,
        ),
      );
      final list = db.getTerminalsForBranch(50);
      expect(list.length, 2);

      db.updateBranchTerminalHealth(
        'fab_yemekhane',
        TerminalHealthSnapshot(
          logCount: 900,
          logCapacityMax: 1000,
          checkedAtUtc: DateTime.utc(2026, 12, 7),
        ),
      );
      final updated = db.getTerminalsForBranch(50).firstWhere((t) => t.id == 'fab_yemekhane');
      expect(updated.health?.isCapacityWarning, isTrue);
    });

    test('FaceEmbeddingMatcher, LivenessChallengeController & KVKK consent guard + one-click wipe', () async {
      final match = FaceEmbeddingMatcher.findBestMatch(
        queryVector: const <double>[1, 0, 0, 0],
        enrolledVectors: <int, List<double>>{
          1: FaceEmbeddingMatcher.normalizeL2(const <double>[0.99, 0.05, 0, 0]),
          2: FaceEmbeddingMatcher.normalizeL2(const <double>[0, 1, 0, 0]),
        },
      );
      expect(match.passedThreshold, isTrue);
      expect(match.employeeId, 1);

      final ambiguous = FaceEmbeddingMatcher.findBestMatch(
        queryVector: const <double>[1, 0, 0, 0],
        enrolledVectors: <int, List<double>>{
          1: FaceEmbeddingMatcher.normalizeL2(const <double>[0.95, 0.3, 0, 0]),
          2: FaceEmbeddingMatcher.normalizeL2(const <double>[0.94, 0.34, 0, 0]),
        },
      );
      expect(ambiguous.passedThreshold, isFalse);

      final liveness = LivenessChallengeController();
      final t0 = DateTime.utc(2026, 12, 7, 10, 0, 0);
      var sess = liveness.createChallenge(stepCount: 2, nowUtc: t0, seed: 42);
      sess = liveness.verifyStep(sess, sess.steps[0], nowUtc: t0.add(const Duration(seconds: 2)));
      sess = liveness.verifyStep(sess, sess.steps[1], nowUtc: t0.add(const Duration(seconds: 4)));
      expect(sess.isPassed, isTrue);
      expect(
        () => liveness.verifyStep(sess, sess.steps[0], nowUtc: t0.add(const Duration(seconds: 5))),
        throwsStateError,
      );

      final db = HasibuDatabase.inMemory();
      addTearDown(db.dispose);
      expect(
        () => KioskKvkkConsentGuard.requireConsent(99, db.getAllPersonnelDocuments()),
        throwsA(isA<KvkkConsentRequiredException>()),
      );
      expect(
        () => db.upsertEncryptedFaceEmbedding(
          employeeId: 99,
          encryptedVectorPayload: 'cipher',
          kvkkConsentVerified: false,
        ),
        throwsStateError,
      );

      db.upsertEncryptedFaceEmbedding(
        employeeId: 99,
        encryptedVectorPayload: 'cipher_v1',
        kvkkConsentVerified: true,
      );
      expect(db.listEnrolledFaceEmployeeIds(), contains(99));
      expect(db.deleteFaceEmbedding(99), isTrue);
      expect(db.getEncryptedFaceEmbedding(99), isNull);
    });

    test('DriveBranchCommandQueueService writes AES-256-GCM branch_commands envelope with TTL', () async {
      final db = HasibuDatabase.inMemory();
      addTearDown(db.dispose);
      final syncDir = await Directory.systemTemp.createTemp('hasibu_cmdq_');
      addTearDown(() => syncDir.delete(recursive: true));

      db.saveCompanySettings(
        db.getCompanySettings().copyWith(
              syncGmailAccount: 'patron@gmail.com',
              syncFolderPath: syncDir.path,
            ),
      );
      final drive = GoogleDriveSyncService(
        db: db,
        secureStorage: const FlutterSecureStorage(),
      );
      await drive.saveWorkspaceKey('test-queue-key-2026');
      final queue = DriveBranchCommandQueueService(drive);

      final now = DateTime.now().toUtc();
      final res = await queue.enqueueCommand(
        RemoteBranchCommand(
          commandId: 'cmd_test_1',
          branchId: 1,
          deviceSlug: 'merkez_d35',
          action: BranchCommandAction.syncClock,
          createdAtUtc: now,
          expiresAtUtc: now.add(const Duration(hours: 24)),
        ),
      );
      expect(res.savedLocally, isTrue);
      final pending = await queue.loadPendingCommands(deviceSlug: 'merkez_d35');
      expect(pending.length, 1);
      expect(pending.single.commandId, 'cmd_test_1');
      expect(pending.single.action, BranchCommandAction.syncClock);
    });

    test('LicenseGuardService supports ad-free free_core tier while enforcing commercial expiry', () {
      final freeCheck = LicenseGuardService.verifyLicenseTokenSync(
        LicenseGuardService.freeCoreTier,
      );
      expect(freeCheck.isValid, isTrue);
      expect(freeCheck.isReadOnlyLocked, isFalse);

      final expiredToken = LicenseGuardService.createBootstrapLicenseTokenSync(
        company: 'COMMERCIAL CO',
        hwId: HardwareFingerprintService.getDeviceHardwareFingerprint(),
        expiresAt: DateTime.utc(2020, 1, 1),
      );
      final expiredCheck = LicenseGuardService.verifyLicenseTokenSync(expiredToken);
      expect(expiredCheck.isValid, isFalse);
      expect(expiredCheck.isReadOnlyLocked, isTrue);
    });
  });

  group('KioskAttendanceView & BranchTerminalsEditorSheet Widget Tests', () {
    testWidgets('KioskAttendanceView records PIN punch & BranchTerminalsEditorSheet adds terminal',
        (tester) async {
      final db = HasibuDatabase.inMemory();
      addTearDown(db.dispose);
      db.upsertBranch(
        const Branch(
          id: 1,
          code: 'MRK',
          name: 'Merkez Şube',
          hasTerminal: true,
          latitude: 37.1674,
          longitude: 38.7955,
        ),
      );
      db.upsertEmployee(
        Employee(
          id: 701,
          cardNo: '00701',
          fullName: 'ZEYNEP KAYA',
          title: 'Uzman',
          departmentId: 1,
          branchId: 1,
          hireDate: '2024-01-01',
          password: HasibuSecurityService.hashPassword('4321'),
        ),
      );

      final sync = GoogleDriveSyncService(
        db: db,
        secureStorage: const FlutterSecureStorage(),
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            hasibuDatabaseProvider.overrideWithValue(db),
            googleDriveSyncServiceProvider.overrideWithValue(sync),
          ],
          child: MaterialApp(
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => Column(
                  children: [
                    ElevatedButton(
                      key: const ValueKey('open_terminals_sheet'),
                      onPressed: () => showBranchTerminalsEditorSheet(
                        context,
                        ref,
                        const Branch(
                          id: 1,
                          code: 'MRK',
                          name: 'Merkez Şube',
                          hasTerminal: true,
                          latitude: 37.1674,
                          longitude: 38.7955,
                        ),
                      ),
                      child: const Text('Terminaller'),
                    ),
                    const Expanded(child: KioskAttendanceView()),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.enterText(find.byKey(const ValueKey('kiosk_card_field')), '701');
      await tester.enterText(find.byKey(const ValueKey('kiosk_pin_field')), '4321');
      await tester.tap(find.byKey(const ValueKey('kiosk_checkin_button')));
      await tester.pumpAndSettle();

      expect(find.textContaining('ZEYNEP KAYA'), findsOneWidget);
      final today = AttendanceEvaluationEngine.formatDateKey(DateTime.now());
      final kioskLogs = db
          .getAttendanceLogsForDate(today)
          .where((l) => l.cardNo == '00701' && l.source == AttendanceSource.kiosk);
      expect(kioskLogs.length, 1);
      final kl = kioskLogs.single;
      expect(
        kl.integrityHash,
        HasibuSecurityService.computeAttendanceIntegrityHash(
          cardNo: kl.cardNo,
          timestamp: kl.timestamp,
          isCheckIn: kl.isCheckIn,
          verifyMethod: kl.verifyMethod.name,
        ),
      );

      // KVKK Açık Rıza belge kaydı + AES-256-GCM yüz vektörü kaydı + tek tık imha
      final container = ProviderScope.containerOf(
        tester.element(find.byType(KioskAttendanceView)),
      );
      final kioskCtrl = container.read(kioskAttendanceControllerProvider);
      await expectLater(
        () => kioskCtrl.enrollEncryptedFaceTemplate(
          employeeId: 701,
          vector: const <double>[0.5, 0.5, 0.5, 0.5],
        ),
        throwsA(isA<KvkkConsentRequiredException>()),
      );
      db.upsertPersonnelDocument(
        PersonnelDocument(
          id: 'doc_kvkk_701',
          employeeId: 701,
          category: PersonnelDocumentCategory.kvkkBiyometrikRiza,
          title: 'KVKK Açık Rıza',
          filePath: 'kvkk_701.hasibu_doc',
          uploadDate: '2026-12-07',
        ),
      );
      await kioskCtrl.enrollEncryptedFaceTemplate(
        employeeId: 701,
        vector: const <double>[0.5, 0.5, 0.5, 0.5],
      );
      expect(kioskCtrl.listEnrolledEmployeeIds(), contains(701));
      expect(kioskCtrl.revokeFaceTemplate(701), isTrue);
      expect(kioskCtrl.listEnrolledEmployeeIds(), isNot(contains(701)));

      await tester.tap(find.byKey(const ValueKey('open_terminals_sheet')));
      await tester.pumpAndSettle();
      await tester.enterText(find.byKey(const ValueKey('terminal_name_field')), 'Arka Kapı');
      await tester.enterText(find.byKey(const ValueKey('terminal_ip_field')), '192.168.1.90');
      await tester.tap(find.byKey(const ValueKey('terminal_save_button')));
      await tester.pumpAndSettle();

      expect(db.getTerminalsForBranch(1).any((t) => t.name == 'Arka Kapı'), isTrue);
    });
  });
}
