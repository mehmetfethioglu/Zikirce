import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hasibu/core/database/hasibu_database.dart';
import 'package:hasibu/core/security/hasibu_security_service.dart';
import 'package:hasibu/core/services/google_drive_sync_service.dart';
import 'package:hasibu/features/pdks/domain/pdks_models.dart';
import 'package:hasibu/features/pdks/presentation/providers/pdks_providers.dart';
import 'package:hasibu/features/pdks/presentation/screens/attendance_correction_settings_view.dart';
import 'package:hasibu/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

HasibuDatabase _buildManipulationTestDb() {
  final db = HasibuDatabase.inMemory();
  db.saveCompanySettings(
    db.getCompanySettings().copyWith(
          companyName: 'HASIBU MANİPÜLASYON TEST A.Ş.',
          adminPasswordUpdated: true,
          adminPassword: HasibuSecurityService.hashPassword('TestAdmin#2026'),
          autoCloudBackupEnabled: false,
          autoCloudBackupOnChange: false,
          autoPollEnabled: false,
        ),
  );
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
    const Employee(
      id: 951,
      cardNo: '99501',
      fullName: 'ALİ DEMİR',
      title: 'Operatör',
      departmentId: 1,
      branchId: 1,
      shiftId: 1,
      hireDate: '2023-01-10',
    ),
  );
  db.upsertEmployee(
    const Employee(
      id: 952,
      cardNo: '99502',
      fullName: 'FATMA YILMAZ',
      title: 'Teknisyen',
      departmentId: 1,
      branchId: 1,
      shiftId: 1,
      hireDate: '2023-02-15',
    ),
  );
  return db;
}

Future<ProviderContainer> _createLoggedInContainer(HasibuDatabase db) async {
  final sync = GoogleDriveSyncService(
    db: db,
    secureStorage: const FlutterSecureStorage(),
  );
  final container = ProviderContainer(
    overrides: [
      hasibuDatabaseProvider.overrideWithValue(db),
      googleDriveSyncServiceProvider.overrideWithValue(sync),
    ],
  );
  final notifier = container.read(pdksDashboardProvider.notifier);
  notifier.setSelectedDate('2026-10-19');
  final loggedIn = notifier.loginAsAdmin(
    username: 'admin',
    password: 'TestAdmin#2026',
  );
  expect(loggedIn, isTrue);
  return container;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  group('Puantaj Saat Manipülasyonu Kuralları', () {
    test(
      'Manual entry is normal initially, no-op save stays normal, and changing manual Giriş or Çıkış time flags manipulation',
      () async {
        final db = _buildManipulationTestDb();
        addTearDown(db.dispose);
        final container = await _createLoggedInContainer(db);
        addTearDown(container.dispose);

        final notifier = container.read(pdksDashboardProvider.notifier);
        final emp = db.getEmployees().firstWhere((e) => e.cardNo == '99501');

        // 1. İlk kez elle giriş ve çıkış ekle -> manipüle olmamalı
        expect(
          await notifier.saveOrUpdateAttendanceLog(
            employee: emp,
            dateKey: '2026-10-19',
            timeHhMm: '08:10',
            isCheckIn: true,
            source: AttendanceSource.manual,
            verifyMethod: VerifyMethod.manual,
          ),
          isTrue,
        );
        expect(
          await notifier.saveOrUpdateAttendanceLog(
            employee: emp,
            dateKey: '2026-10-19',
            timeHhMm: '18:05',
            isCheckIn: false,
            source: AttendanceSource.manual,
            verifyMethod: VerifyMethod.manual,
          ),
          isTrue,
        );

        var logs = notifier.getAttendanceLogsForEmployeeOnDate(
          '99501',
          '2026-10-19',
        );
        expect(logs.length, equals(2));
        expect(logs.every((l) => !l.isManipulated && !l.isTampered), isTrue);
        expect(db.getTamperedAttendanceLogs(), isEmpty);

        // 2. Aynı saatle (no-op) kaydet -> hala manipüle değil
        final inLog = logs.first;
        await notifier.saveOrUpdateAttendanceLog(
          existingLogId: inLog.id,
          employee: emp,
          dateKey: '2026-10-19',
          timeHhMm: '08:10',
          isCheckIn: true,
          source: inLog.source,
          verifyMethod: inLog.verifyMethod,
        );
        final afterNoOp = db.getAttendanceLogById(inLog.id)!;
        expect(afterNoOp.isManipulated, isFalse);
        expect(afterNoOp.timeChangeCount, equals(0));

        // 3. Elle eklenen giriş saati sonradan değiştirildi (08:10 -> 08:00) -> MANİPÜLE
        await notifier.saveOrUpdateAttendanceLog(
          existingLogId: inLog.id,
          employee: emp,
          dateKey: '2026-10-19',
          timeHhMm: '08:00',
          isCheckIn: true,
          source: inLog.source,
          verifyMethod: inLog.verifyMethod,
        );
        final afterEditIn = db.getAttendanceLogById(inLog.id)!;
        expect(afterEditIn.isManipulated, isTrue);
        expect(afterEditIn.isTampered, isTrue);
        expect(afterEditIn.timeChangeCount, equals(1));
        expect(afterEditIn.originalTimeFormatted, equals('08:10'));
        expect(afterEditIn.timeFormatted, equals('08:00'));
        expect(
          afterEditIn.manipulationReasonLabel,
          contains('Elle eklenen saat tekrar değiştirildi'),
        );
        expect(
          db.getTamperedAttendanceLogs().any((l) => l.id == inLog.id),
          isTrue,
        );

        // 4. Elle eklenen çıkış saati sonradan değiştirildi (18:05 -> 18:30) -> MANİPÜLE
        final outLog = logs.last;
        await notifier.saveOrUpdateAttendanceLog(
          existingLogId: outLog.id,
          employee: emp,
          dateKey: '2026-10-19',
          timeHhMm: '18:30',
          isCheckIn: false,
          source: outLog.source,
          verifyMethod: outLog.verifyMethod,
        );
        final afterEditOut = db.getAttendanceLogById(outLog.id)!;
        expect(afterEditOut.isManipulated, isTrue);
        expect(afterEditOut.originalTimeFormatted, equals('18:05'));
        expect(afterEditOut.timeFormatted, equals('18:30'));
      },
    );

    test(
      'Device face/mobile QR/GPS check-in & check-out time change flags manipulation immediately while same-minute save preserves seconds',
      () async {
        final db = _buildManipulationTestDb();
        addTearDown(db.dispose);
        final container = await _createLoggedInContainer(db);
        addTearDown(container.dispose);

        final notifier = container.read(pdksDashboardProvider.notifier);
        final emp1 = db.getEmployees().firstWhere((e) => e.cardNo == '99501');
        final emp2 = db.getEmployees().firstWhere((e) => e.cardNo == '99502');

        final faceIn = AttendanceLog(
          id: 'FACE-IN-99501',
          cardNo: '99501',
          branchId: 1,
          deviceNo: 1,
          timestamp: DateTime(2026, 10, 19, 8, 35, 42),
          isCheckIn: true,
          source: AttendanceSource.tenfeiD35,
          verifyMethod: VerifyMethod.face,
        );
        final faceOut = AttendanceLog(
          id: 'FACE-OUT-99501',
          cardNo: '99501',
          branchId: 1,
          deviceNo: 1,
          timestamp: DateTime(2026, 10, 19, 17, 45, 19),
          isCheckIn: false,
          source: AttendanceSource.tenfeiD35,
          verifyMethod: VerifyMethod.face,
        );
        final qrIn = AttendanceLog(
          id: 'QR-IN-99502',
          cardNo: '99502',
          branchId: 1,
          deviceNo: 2,
          timestamp: DateTime(2026, 10, 19, 8, 22, 11),
          isCheckIn: true,
          source: AttendanceSource.mobileQr,
          verifyMethod: VerifyMethod.mobileQr,
        );
        final gpsOut = AttendanceLog(
          id: 'GPS-OUT-99502',
          cardNo: '99502',
          branchId: 1,
          deviceNo: 2,
          timestamp: DateTime(2026, 10, 19, 18, 12, 5),
          isCheckIn: false,
          source: AttendanceSource.mobileGps,
          verifyMethod: VerifyMethod.mobileGps,
        );
        db.upsertAttendanceLogsBatch([faceIn, faceOut, qrIn, gpsOut]);

        // Aynı dakika ile kaydet -> saniye korunur ve manipüle olmaz
        await notifier.saveOrUpdateAttendanceLog(
          existingLogId: faceIn.id,
          employee: emp1,
          dateKey: '2026-10-19',
          timeHhMm: '08:35',
          isCheckIn: true,
          source: faceIn.source,
          verifyMethod: faceIn.verifyMethod,
        );
        final afterSameMin = db.getAttendanceLogById(faceIn.id)!;
        expect(afterSameMin.isManipulated, isFalse);
        expect(afterSameMin.timestamp.second, equals(42));

        // Yüz tanıma giriş saati değiştirildi (08:35 -> 07:55) -> MANİPÜLE & source/verifyMethod korunur
        await notifier.saveOrUpdateAttendanceLog(
          existingLogId: faceIn.id,
          employee: emp1,
          dateKey: '2026-10-19',
          timeHhMm: '07:55',
          isCheckIn: true,
          source: faceIn.source,
          verifyMethod: faceIn.verifyMethod,
        );
        final updatedFaceIn = db.getAttendanceLogById(faceIn.id)!;
        expect(updatedFaceIn.isManipulated, isTrue);
        expect(updatedFaceIn.source, equals(AttendanceSource.tenfeiD35));
        expect(updatedFaceIn.verifyMethod, equals(VerifyMethod.face));
        expect(updatedFaceIn.originalTimeFormatted, equals('08:35'));
        expect(updatedFaceIn.timeFormatted, equals('07:55'));
        expect(
          updatedFaceIn.manipulationReasonLabel,
          contains('Yüz Tanıma okutma saati değiştirildi'),
        );

        // Yüz tanıma çıkış saati değiştirildi (17:45 -> 18:15) -> MANİPÜLE
        await notifier.saveOrUpdateAttendanceLog(
          existingLogId: faceOut.id,
          employee: emp1,
          dateKey: '2026-10-19',
          timeHhMm: '18:15',
          isCheckIn: false,
          source: faceOut.source,
          verifyMethod: faceOut.verifyMethod,
        );
        expect(db.getAttendanceLogById(faceOut.id)!.isManipulated, isTrue);

        // Mobil QR giriş ve GPS çıkış saatleri değiştirildi -> MANİPÜLE
        await notifier.saveOrUpdateAttendanceLog(
          existingLogId: qrIn.id,
          employee: emp2,
          dateKey: '2026-10-19',
          timeHhMm: '08:00',
          isCheckIn: true,
          source: qrIn.source,
          verifyMethod: qrIn.verifyMethod,
        );
        await notifier.saveOrUpdateAttendanceLog(
          existingLogId: gpsOut.id,
          employee: emp2,
          dateKey: '2026-10-19',
          timeHhMm: '19:00',
          isCheckIn: false,
          source: gpsOut.source,
          verifyMethod: gpsOut.verifyMethod,
        );
        expect(db.getAttendanceLogById(qrIn.id)!.isManipulated, isTrue);
        expect(db.getAttendanceLogById(gpsOut.id)!.isManipulated, isTrue);

        // Cihaz tekrar aynı ID ile senkronize etse bile manipülasyon bayrağını silemez
        final reSynced = db.upsertAttendanceLog(faceIn);
        expect(reSynced, isFalse);
        final persisted = db.getAttendanceLogById(faceIn.id)!;
        expect(persisted.isManipulated, isTrue);
        expect(persisted.timeFormatted, equals('07:55'));
      },
    );

    test(
      'Bypass protections: delete+readd, unclosed duplicate same-direction manual punch, legitimate split shift, bulk replace, and cloud snapshot round-trip',
      () async {
        final db = _buildManipulationTestDb();
        addTearDown(db.dispose);
        final container = await _createLoggedInContainer(db);
        addTearDown(container.dispose);

        final notifier = container.read(pdksDashboardProvider.notifier);
        final emp1 = db.getEmployees().firstWhere((e) => e.cardNo == '99501');
        final emp2 = db.getEmployees().firstWhere((e) => e.cardNo == '99502');

        // A) Sil + farklı saatle yeniden ekle bypass koruması
        final faceLog = AttendanceLog(
          id: 'FACE-DEL-99501',
          cardNo: '99501',
          branchId: 1,
          deviceNo: 1,
          timestamp: DateTime(2026, 10, 19, 9, 15, 0),
          isCheckIn: true,
          source: AttendanceSource.tenfeiD35,
          verifyMethod: VerifyMethod.face,
        );
        db.upsertAttendanceLog(faceLog);
        await notifier.deleteAttendanceLog(faceLog.id);

        await notifier.saveOrUpdateAttendanceLog(
          employee: emp1,
          dateKey: '2026-10-19',
          timeHhMm: '08:00',
          isCheckIn: true,
          source: AttendanceSource.manual,
          verifyMethod: VerifyMethod.manual,
        );
        final readdedLogs = notifier.getAttendanceLogsForEmployeeOnDate(
          '99501',
          '2026-10-19',
        );
        expect(readdedLogs.single.isManipulated, isTrue);
        expect(readdedLogs.single.originalTimeFormatted, equals('09:15'));
        expect(readdedLogs.single.verifyMethod, equals(VerifyMethod.face));

        // B) Kapatılmamış aynı yönlü ikinci manuel kayıt bypass koruması (emp2 için)
        await notifier.saveOrUpdateAttendanceLog(
          employee: emp2,
          dateKey: '2026-10-20',
          timeHhMm: '08:40',
          isCheckIn: true,
        );
        await notifier.saveOrUpdateAttendanceLog(
          employee: emp2,
          dateKey: '2026-10-20',
          timeHhMm: '07:58',
          isCheckIn: true,
        );
        final dupLogs = notifier.getAttendanceLogsForEmployeeOnDate(
          '99502',
          '2026-10-20',
        );
        expect(dupLogs.first.isManipulated, isTrue);
        expect(dupLogs.first.originalTimeFormatted, equals('08:40'));

        // C) Meşru bölünmüş vardiya (IN -> OUT -> yeni IN) manipüle sayılmaz
        await notifier.saveOrUpdateAttendanceLog(
          employee: emp2,
          dateKey: '2026-10-21',
          timeHhMm: '08:00',
          isCheckIn: true,
        );
        await notifier.saveOrUpdateAttendanceLog(
          employee: emp2,
          dateKey: '2026-10-21',
          timeHhMm: '12:00',
          isCheckIn: false,
        );
        await notifier.saveOrUpdateAttendanceLog(
          employee: emp2,
          dateKey: '2026-10-21',
          timeHhMm: '13:00',
          isCheckIn: true,
        );
        final splitLogs = notifier.getAttendanceLogsForEmployeeOnDate(
          '99502',
          '2026-10-21',
        );
        expect(splitLogs.length, equals(3));
        expect(splitLogs.every((l) => !l.isManipulated), isTrue);

        // D) Toplu hareket düzenleme: boş güne ekleme normal, mevcut yüz okuma üstüne farklı saat yazma MANİPÜLE
        db.applyBulkManualAttendance(
          employees: [emp2],
          dateKey: '2026-10-22',
          checkInTime: '08:00',
          checkOutTime: '18:00',
        );
        expect(
          db
              .getAttendanceLogsForDate('2026-10-22')
              .where((l) => l.cardNo == '99502')
              .every((l) => !l.isManipulated),
          isTrue,
        );

        db.upsertAttendanceLog(
          AttendanceLog(
            id: 'FACE-BULK-99502',
            cardNo: '99502',
            branchId: 1,
            deviceNo: 1,
            timestamp: DateTime(2026, 10, 23, 8, 45),
            isCheckIn: true,
            source: AttendanceSource.tenfeiD35,
            verifyMethod: VerifyMethod.face,
          ),
        );
        db.applyBulkManualAttendance(
          employees: [emp2],
          dateKey: '2026-10-23',
          checkInTime: '08:00',
          replaceExistingForDay: true,
        );
        final bulkOverwritten = db
            .getAttendanceLogsForDate('2026-10-23')
            .where((l) => l.cardNo == '99502')
            .single;
        expect(bulkOverwritten.isManipulated, isTrue);
        expect(bulkOverwritten.originalTimeFormatted, equals('08:45'));
        expect(bulkOverwritten.verifyMethod, equals(VerifyMethod.face));

        // E) Bulut yedeği dışa/içe aktarımında manipülasyon alanları korunur
        final snapshot = db.exportCloudSnapshot(deviceName: 'TestPC');
        final restoredDb = HasibuDatabase.inMemory();
        addTearDown(restoredDb.dispose);
        restoredDb.restoreCloudSnapshot(
          snapshot,
          mode: CloudRestoreMode.replace,
        );
        final restoredTampered = restoredDb.getTamperedAttendanceLogs();
        expect(
          restoredTampered.any(
            (l) =>
                l.cardNo == '99502' &&
                l.dateKey == '2026-10-23' &&
                l.isManipulated &&
                l.originalTimeFormatted == '08:45',
          ),
          isTrue,
        );
      },
    );

    testWidgets(
      'UI shows red Manipüle badge on Live Attendance, alarm + chip on Attendance Correction, and alarm card on HR Compliance',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = _buildManipulationTestDb();
        addTearDown(db.dispose);
        final container = await _createLoggedInContainer(db);

        final notifier = container.read(pdksDashboardProvider.notifier);
        final emp = db.getEmployees().firstWhere((e) => e.cardNo == '99501');

        final faceIn = AttendanceLog(
          id: 'FACE-UI-99501',
          cardNo: '99501',
          branchId: 1,
          deviceNo: 1,
          timestamp: DateTime(2026, 10, 19, 8, 50),
          isCheckIn: true,
          source: AttendanceSource.tenfeiD35,
          verifyMethod: VerifyMethod.face,
        );
        db.upsertAttendanceLog(faceIn);
        await notifier.saveOrUpdateAttendanceLog(
          existingLogId: faceIn.id,
          employee: emp,
          dateKey: '2026-10-19',
          timeHhMm: '08:00',
          isCheckIn: true,
          source: faceIn.source,
          verifyMethod: faceIn.verifyMethod,
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const HasibuApp(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Canlı Yoklama kartında kırmızı "Manipüle" rozeti görünmeli
        expect(
          find.byKey(const ValueKey('manipulated_badge_99501')),
          findsOneWidget,
        );
        expect(tester.takeException(), isNull);

        // 2. Hareket Düzeltme ekranında alarm ve manipüle çipi görünmeli
        await tester.tap(find.byKey(const ValueKey('nav_attendance_correction')));
        await tester.pumpAndSettle();
        expect(
          find.textContaining('MANİPÜLE EDİLMİŞ KAYIT TESPİT EDİLDİ'),
          findsOneWidget,
        );
        final chipFinder =
            find.textContaining('⚠️ Manipüle (GİRİŞ: 08:00 ← 08:50)');
        await tester.scrollUntilVisible(
          chipFinder,
          300,
          scrollable: find
              .descendant(
                of: find.byType(AttendanceCorrectionSettingsView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        expect(chipFinder, findsOneWidget);

        // 3. İK Talepleri & Uyum ekranında kırmızı alarm kartı ve sebep görünmeli
        await tester.tap(find.byKey(const ValueKey('nav_hr_requests')));
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('tampered_attendance_alarm_card')),
          findsOneWidget,
        );
        expect(
          find.textContaining('Yüz Tanıma okutma saati değiştirildi'),
          findsOneWidget,
        );

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        container.dispose();
      },
    );
  });
}
