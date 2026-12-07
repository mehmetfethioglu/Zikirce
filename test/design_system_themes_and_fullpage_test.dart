import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hasibu/core/database/hasibu_database.dart';
import 'package:hasibu/features/pdks/domain/pdks_models.dart';
import 'package:hasibu/features/pdks/presentation/providers/pdks_providers.dart';
import 'package:hasibu/features/pdks/presentation/screens/attendance_absence_report_view.dart';
import 'package:hasibu/features/pdks/presentation/screens/attendance_correction_settings_view.dart';
import 'package:hasibu/features/pdks/presentation/screens/company_branches_settings_view.dart';
import 'package:hasibu/features/pdks/presentation/screens/employees_management_settings_view.dart';
import 'package:hasibu/features/pdks/presentation/widgets/hasibu_full_page_scaffold.dart';
import 'package:hasibu/features/pdks/presentation/widgets/hasibu_theme_palette.dart';
import 'package:hasibu/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
  });

  group('Hasibu Multi-Theme Palette & Rounded Design System Tests', () {
    test('HasibuThemeMode round-trips all 8 theme presets safely', () {
      expect(HasibuThemeMode.lightPresets.length, 4);
      expect(HasibuThemeMode.darkPresets.length, 3);
      expect(HasibuThemeMode.values.length, 8);

      for (final mode in HasibuThemeMode.values) {
        expect(HasibuThemeMode.fromName(mode.name), equals(mode));
      }
      expect(HasibuThemeMode.fromName('unknown_theme'), HasibuThemeMode.light);

      expect(HasibuPalette.forMode(HasibuThemeMode.mint).isDark, isFalse);
      expect(HasibuPalette.forMode(HasibuThemeMode.parchment).isDark, isFalse);
      expect(HasibuPalette.forMode(HasibuThemeMode.kraft).isDark, isFalse);
      expect(HasibuPalette.forMode(HasibuThemeMode.dark).isDark, isTrue);
      expect(HasibuPalette.forMode(HasibuThemeMode.spaceGray).isDark, isTrue);
      expect(HasibuPalette.forMode(HasibuThemeMode.oled).isDark, isTrue);
      expect(
        HasibuPalette.forMode(HasibuThemeMode.oled).bg,
        const Color(0xFF000000),
      );
      expect(
        HasibuPalette.forMode(HasibuThemeMode.mint).bg !=
            HasibuPalette.forMode(HasibuThemeMode.light).bg,
        isTrue,
      );
    });

    test('HasibuApp builds softly rounded button and card shapes across themes',
        () {
      for (final mode in HasibuThemeMode.values) {
        final theme = HasibuApp.buildThemeForMode(mode);
        final filledShape = theme.filledButtonTheme.style?.shape?.resolve({});
        final outlinedShape =
            theme.outlinedButtonTheme.style?.shape?.resolve({});
        expect(filledShape, isA<RoundedRectangleBorder>());
        expect(outlinedShape, isA<RoundedRectangleBorder>());
        expect(theme.cardTheme.shape, isA<RoundedRectangleBorder>());
        expect(theme.extension<HasibuPalette>(), isNotNull);
      }
    });

    testWidgets(
        'Settings list opens dedicated detail pages and switches themes live with zero overflow',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = HasibuDatabase.inMemory();
      final container = ProviderContainer(
        overrides: [hasibuDatabaseProvider.overrideWithValue(db)],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: Consumer(
            builder: (context, ref, _) {
              final mode = ref.watch(
                pdksDashboardProvider.select((s) => s.activeThemeMode),
              );
              return MaterialApp(
                theme: HasibuApp.buildThemeForMode(
                  mode.isLightPreset ? mode : HasibuThemeMode.light,
                ),
                darkTheme: HasibuApp.buildThemeForMode(
                  mode.isDarkPreset ? mode : HasibuThemeMode.dark,
                ),
                themeMode: mode.isDarkPreset ? ThemeMode.dark : ThemeMode.light,
                home: const Scaffold(body: CompanyAndBranchesSettingsView()),
              );
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(find.byKey(const ValueKey('settings_tile_appearance')), findsOneWidget);
      expect(find.byKey(const ValueKey('settings_tile_company')), findsOneWidget);
      expect(find.byKey(const ValueKey('settings_tile_security')), findsOneWidget);
      expect(find.byKey(const ValueKey('settings_tile_cloud')), findsOneWidget);
      expect(find.byKey(const ValueKey('settings_tile_branches')), findsOneWidget);
      expect(find.byKey(const ValueKey('settings_tile_about')), findsOneWidget);

      // Görünüm & Tema detay sayfasına gir
      await tester.tap(find.byKey(const ValueKey('settings_tile_appearance')));
      await tester.pumpAndSettle();
      expect(find.byType(HasibuFullPageScaffold), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('theme_option_mint')));
      await tester.pumpAndSettle();
      expect(
        container.read(pdksDashboardProvider).activeThemeMode,
        HasibuThemeMode.mint,
      );

      await tester.tap(find.byKey(const ValueKey('theme_option_parchment')));
      await tester.pumpAndSettle();
      expect(
        container.read(pdksDashboardProvider).activeThemeMode,
        HasibuThemeMode.parchment,
      );

      await tester.tap(find.byKey(const ValueKey('theme_option_kraft')));
      await tester.pumpAndSettle();
      expect(
        container.read(pdksDashboardProvider).activeThemeMode,
        HasibuThemeMode.kraft,
      );

      await tester.tap(find.byKey(const ValueKey('theme_option_spaceGray')));
      await tester.pumpAndSettle();
      expect(
        container.read(pdksDashboardProvider).activeThemeMode,
        HasibuThemeMode.spaceGray,
      );

      await tester.tap(find.byKey(const ValueKey('theme_option_oled')));
      await tester.pumpAndSettle();
      expect(
        container.read(pdksDashboardProvider).activeThemeMode,
        HasibuThemeMode.oled,
      );

      await tester.tap(find.byTooltip('Geri'));
      await tester.pumpAndSettle();

      // Uygulama & Sürüm Bilgisi detay sayfasından Sürüm Notları tam sayfa açılır
      await tester.tap(find.byKey(const ValueKey('settings_tile_about')));
      await tester.pumpAndSettle();
      expect(find.byType(HasibuFullPageScaffold), findsOneWidget);

      await tester
          .tap(find.byKey(const ValueKey('settings_open_release_notes_button')));
      await tester.pumpAndSettle();
      expect(find.byType(HasibuFullPageScaffold), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      await tester
          .tap(find.byKey(const ValueKey('release_notes_close_button')));
      await tester.pumpAndSettle();

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    });

    testWidgets(
        'Simplified AttendanceAbsenceReportView renders cleanly on Mobile 390x844 and Desktop 1280x860',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = HasibuDatabase.inMemory();
      final container = ProviderContainer(
        overrides: [hasibuDatabaseProvider.overrideWithValue(db)],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: HasibuApp.buildThemeForMode(HasibuThemeMode.mint),
            home: const Scaffold(body: AttendanceAbsenceReportView()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(
        find.text('Çok Günlü Devam / Devamsızlık Raporu'),
        findsOneWidget,
      );

      tester.view.physicalSize = const Size(1280, 860);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    });

    testWidgets(
        'AttendanceCorrectionSettingsView filters out terminated employees by default and toggles Aktif/İşten Ayrılan/Tümü cleanly',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = HasibuDatabase.inMemory();
      final dbEmployees = db.getEmployees();
      final activeEmp = dbEmployees.first;
      final terminatedEmp = dbEmployees.last.copyWith(
        exitDate: () => '2020-01-15',
      );
      db.upsertEmployee(terminatedEmp);

      final container = ProviderContainer(
        overrides: [hasibuDatabaseProvider.overrideWithValue(db)],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: HasibuApp.buildThemeForMode(HasibuThemeMode.light),
            home: const Scaffold(body: AttendanceCorrectionSettingsView()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      // Varsayılan (Aktif) görünümde işten ayrılan personel gizlidir
      expect(find.textContaining(activeEmp.fullName), findsOneWidget);
      expect(find.textContaining(terminatedEmp.fullName), findsNothing);

      // İşten Ayrılan sekmesine geçince yalnızca ayrılan personel görünür
      await tester.tap(find.byKey(const ValueKey('corr_filter_terminated')));
      await tester.pumpAndSettle();
      expect(find.textContaining(terminatedEmp.fullName), findsOneWidget);
      expect(find.textContaining(activeEmp.fullName), findsNothing);

      // Tümü sekmesinde ikisi de görünür; mobilde taşma olmaz
      await tester.tap(find.byKey(const ValueKey('corr_filter_all')));
      await tester.pumpAndSettle();
      expect(find.textContaining(activeEmp.fullName), findsOneWidget);
      await tester.scrollUntilVisible(
        find.textContaining(terminatedEmp.fullName),
        300,
        scrollable: find.byType(Scrollable).first,
      );
      expect(find.textContaining(terminatedEmp.fullName), findsOneWidget);

      tester.view.physicalSize = const Size(390, 844);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    });

    testWidgets(
        'Minimalist employee card opens full-page Dossier and full-page Editor cleanly on mobile',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = HasibuDatabase.inMemory();
      final container = ProviderContainer(
        overrides: [hasibuDatabaseProvider.overrideWithValue(db)],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: HasibuApp.buildThemeForMode(HasibuThemeMode.parchment),
            home: const Scaffold(body: EmployeesManagementSettingsView()),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      final firstEmp =
          container.read(pdksDashboardProvider).dailyStatuses.first.employee;
      final firstCardNo = firstEmp.cardNo;

      // Düzenle butonuna tıkla -> AlertDialog yerine tam sayfa (HasibuFullPageScaffold) açılmalı
      final editBtn = find.byKey(ValueKey('edit_employee_btn_$firstCardNo'));
      await tester.ensureVisible(editBtn);
      await tester.pumpAndSettle();
      await tester.tap(editBtn);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(HasibuFullPageScaffold), findsOneWidget);
      expect(find.byType(AlertDialog), findsNothing);
      expect(
        find.byKey(const ValueKey('employee_dialog_save_button')),
        findsOneWidget,
      );
      await tester.tap(find.byTooltip('Kapat'));
      await tester.pumpAndSettle();

      // Personel ismine/kartına tıkla -> Tam sayfa özlük / geçmiş ekranı açılmalı
      final nameFinder = find.text(firstEmp.fullName).first;
      await tester.ensureVisible(nameFinder);
      await tester.pumpAndSettle();
      await tester.tap(nameFinder);
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.byType(HasibuFullPageScaffold), findsOneWidget);
      expect(
        find.byKey(const ValueKey('employee_detail_tab_selector')),
        findsOneWidget,
      );

      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
      await tester.pump();
    });
  });
}
