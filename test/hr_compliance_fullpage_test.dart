import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hasibu/core/database/hasibu_database.dart';
import 'package:hasibu/core/security/hasibu_security_service.dart';
import 'package:hasibu/core/services/google_drive_sync_service.dart';
import 'package:hasibu/features/pdks/domain/pdks_models.dart';
import 'package:hasibu/features/pdks/presentation/providers/pdks_providers.dart';
import 'package:hasibu/features/pdks/presentation/screens/hr_requests_compliance_view.dart';
import 'package:hasibu/features/pdks/presentation/widgets/hasibu_full_page_scaffold.dart';
import 'package:hasibu/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

HasibuDatabase _buildHrComplianceTestDb() {
  final db = HasibuDatabase.inMemory();
  db.saveCompanySettings(
    db.getCompanySettings().copyWith(
          companyName: 'HASIBU UYUM TEST A.Ş.',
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
      id: 961,
      cardNo: '99601',
      fullName: 'KEMAL YILDIZ',
      title: 'Üretim Uzmanı',
      departmentId: 1,
      branchId: 1,
      shiftId: 1,
      hireDate: '2022-04-01',
    ),
  );
  db.upsertEmployee(
    const Employee(
      id: 962,
      cardNo: '99602',
      fullName: 'ZEYNEP KARA',
      title: 'Kalite Sorumlusu',
      departmentId: 1,
      branchId: 1,
      shiftId: 1,
      hireDate: '2023-03-01',
    ),
  );
  // 99601 için süresi dolmuş sağlık raporu -> Kritik Proaktif Uyarı üretir
  db.upsertPersonnelDocument(
    const PersonnelDocument(
      id: 'doc_exp_961',
      employeeId: 961,
      category: PersonnelDocumentCategory.saglikRaporu,
      title: 'Periyodik Sağlık Raporu',
      filePath: r'C:\Docs\99601_saglik.pdf',
      uploadDate: '2025-10-10',
      expiryDate: '2026-10-10',
    ),
  );
  return db;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  group('İK Talep Onay Merkezi & 4857 Uyum Radarı Tam Sayfa Testleri', () {
    testWidgets(
      'Critical alert banner opens full-page HasibuFullPageScaffold (not AlertDialog), selects employee cards, and performs actions with zero overflow',
      (tester) async {
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        final db = _buildHrComplianceTestDb();
        addTearDown(db.dispose);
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
        expect(
          notifier.loginAsAdmin(
            username: 'admin',
            password: 'TestAdmin#2026',
          ),
          isTrue,
        );

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const HasibuApp(),
          ),
        );
        await tester.pumpAndSettle();

        // 1. Kritik uyarı banner'ına tıkla -> popup (AlertDialog) yerine tam sayfa (HasibuFullPageScaffold) açılmalı
        final bannerFinder =
            find.byKey(const ValueKey('live_pdks_proactive_alert_banner'));
        expect(bannerFinder, findsOneWidget);
        await tester.tap(bannerFinder);
        await tester.pumpAndSettle();

        expect(find.byType(HasibuFullPageScaffold), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(find.byType(HrRequestsAndComplianceView), findsOneWidget);
        expect(tester.takeException(), isNull);

        // Kritik filtre başlangıçta seçili olmalı ve 99601 kritik kartı görünmeli
        final criticalChip = tester.widget<ChoiceChip>(
          find.byKey(const ValueKey('hr_alerts_filter_critical')),
        );
        expect(criticalChip.selected, isTrue);

        final alertCardFinder =
            find.byKey(const ValueKey('proactive_alert_doc_exp_doc_exp_961'));
        await tester.scrollUntilVisible(
          alertCardFinder,
          250,
          scrollable: find
              .descendant(
                of: find.byType(HrRequestsAndComplianceView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(alertCardFinder);
        await tester.pumpAndSettle();
        expect(alertCardFinder, findsOneWidget);

        // 2. Personel uyarı kartını seç -> satır içi hızlı butonlar + üst seçili personel paneli dolmalı
        await tester.tap(alertCardFinder);
        await tester.pumpAndSettle();

        expect(
          find.byKey(
            const ValueKey('alert_inline_actions_doc_exp_doc_exp_961'),
          ),
          findsOneWidget,
        );

        // Üstteki Seçili Personel Kartı panelini görünür alana kaydır
        final actionPanelFinder =
            find.byKey(const ValueKey('hr_selected_employee_action_panel'));
        await tester.scrollUntilVisible(
          actionPanelFinder,
          -300,
          scrollable: find
              .descendant(
                of: find.byType(HrRequestsAndComplianceView),
                matching: find.byType(Scrollable),
              )
              .first,
        );
        await tester.ensureVisible(actionPanelFinder);
        await tester.pumpAndSettle();
        expect(
          find.descendant(
            of: actionPanelFinder,
            matching: find.textContaining('KEMAL YILDIZ (#99601)'),
          ),
          findsOneWidget,
        );

        // 3a. Seçili personel üzerinden İzin / Rapor Ata aksiyonu
        final assignLeaveBtn =
            find.byKey(const ValueKey('hr_action_assign_leave_99601'));
        await tester.ensureVisible(assignLeaveBtn);
        await tester.pumpAndSettle();
        await tester.tap(assignLeaveBtn);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Mazeret İzni').last);
        await tester.pumpAndSettle();

        final leaves961 = db.getLeaveRecordsForEmployee(961);
        expect(
          leaves961.any(
            (l) =>
                l.date == '2026-10-19' && l.leaveType == LeaveType.mazeretIzni,
          ),
          isTrue,
        );

        // 3b. Seçili personel üzerinden Giriş / Çıkış Ekle-Düzelt akışı
        final addPunchBtn =
            find.byKey(const ValueKey('hr_action_add_punch_99601'));
        await tester.ensureVisible(addPunchBtn);
        await tester.pumpAndSettle();
        await tester.tap(addPunchBtn);
        await tester.pumpAndSettle();
        expect(
          find.byKey(const ValueKey('live_attendance_punch_dialog')),
          findsOneWidget,
        );
        await tester.enterText(
          find.byKey(const ValueKey('live_punch_time_field')),
          '08:15',
        );
        await tester.tap(find.byKey(const ValueKey('live_punch_save_button')));
        await tester.pumpAndSettle();

        final logs961 = notifier.getAttendanceLogsForEmployeeOnDate(
          '99601',
          '2026-10-19',
        );
        expect(logs961.length, equals(1));
        expect(logs961.first.timeFormatted, equals('08:15'));

        // 3c. Seçili personel üzerinden Özlük & Geçmiş tam sayfasını aç ve geri dön
        final openDossierBtn =
            find.byKey(const ValueKey('hr_action_open_dossier_99601'));
        await tester.ensureVisible(openDossierBtn);
        await tester.pumpAndSettle();
        await tester.tap(openDossierBtn);
        await tester.pumpAndSettle();
        expect(find.textContaining('KEMAL YILDIZ'), findsWidgets);
        await tester.tap(find.byTooltip('Kapat'));
        await tester.pumpAndSettle();

        // 4. "Personel Değiştir" rehberinden 99602 personel kartını seç
        final selectEmpBtn =
            find.byKey(const ValueKey('hr_select_employee_button'));
        await tester.ensureVisible(selectEmpBtn);
        await tester.pumpAndSettle();
        await tester.tap(selectEmpBtn);
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byKey(const ValueKey('hr_compliance_picker_search_field')),
          '99602',
        );
        await tester.pumpAndSettle();
        final pick962 =
            find.byKey(const ValueKey('hr_compliance_picker_tile_99602'));
        expect(pick962, findsOneWidget);
        await tester.tap(pick962);
        await tester.pumpAndSettle();

        expect(
          find.descendant(
            of: actionPanelFinder,
            matching: find.textContaining('ZEYNEP KARA (#99602)'),
          ),
          findsOneWidget,
        );

        // 5. Mobil görünümde (390x844) taşma hatası olmamalı
        tester.view.physicalSize = const Size(390, 844);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);

        await tester.pumpWidget(const SizedBox.shrink());
        await tester.pumpAndSettle();
        container.dispose();
      },
    );
  });
}
