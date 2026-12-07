import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hasibu/core/database/hasibu_database.dart';
import 'package:hasibu/core/guide/hasibu_user_guide_models.dart';
import 'package:hasibu/core/guide/hasibu_user_guide_registry.dart';
import 'package:hasibu/core/security/hasibu_security_service.dart';
import 'package:hasibu/core/services/external_url_launcher.dart';
import 'package:hasibu/features/pdks/domain/pdks_models.dart';
import 'package:hasibu/features/pdks/presentation/providers/pdks_providers.dart';
import 'package:hasibu/features/pdks/presentation/screens/company_branches_settings_view.dart';
import 'package:hasibu/features/pdks/presentation/screens/hasibu_login_screen.dart';
import 'package:hasibu/features/pdks/presentation/screens/hasibu_shell_screen.dart';
import 'package:hasibu/features/pdks/presentation/screens/hasibu_user_guide_video_banner.dart';
import 'package:hasibu/features/pdks/presentation/widgets/hasibu_user_guide_widgets.dart';
import 'package:hasibu/main.dart';
import 'package:shared_preferences/shared_preferences.dart';

HasibuDatabase _buildGuideTestDb() {
  final db = HasibuDatabase.inMemory();
  db.saveCompanySettings(
    db.getCompanySettings().copyWith(
          companyName: 'HASIBU KILAVUZ TEST A.Ş.',
          adminPasswordUpdated: true,
          adminPassword: HasibuSecurityService.hashPassword('Admin#2026'),
          autoCloudBackupEnabled: false,
          autoCloudBackupOnChange: false,
          autoPollEnabled: false,
        ),
  );
  return db;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues(<String, Object>{});
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    ExternalUrlLauncher.testDelegate = null;
  });

  tearDown(() {
    ExternalUrlLauncher.testDelegate = null;
  });

  group('Hasibu User Guide Registry & URL Launcher', () {
    test('all 20 HasibuGuideTopicId entries exist with complete Turkish guide data',
        () {
      const sections = HasibuUserGuideRegistry.allSections;
      expect(sections.length, equals(HasibuGuideTopicId.allIds.length));
      expect(sections.length, equals(20));

      final seenIds = <String>{};
      for (final section in sections) {
        expect(seenIds.add(section.id), isTrue, reason: 'Duplicate ${section.id}');
        expect(section.title.trim(), isNotEmpty);
        expect(section.shortSummary.trim(), isNotEmpty);
        expect(section.purpose.trim(), isNotEmpty);
        expect(section.whatIsHere, isNotEmpty);
        expect(section.howToUseSteps, isNotEmpty);
      }

      for (final id in HasibuGuideTopicId.allIds) {
        final found = HasibuUserGuideRegistry.findById(id);
        expect(found, isNotNull, reason: 'Missing guide section for $id');
      }

      expect(
        HasibuUserGuideRegistry.resolveForTopic('unknown_page_id').id,
        equals(sections.first.id),
      );
    });

    test('Turkish-insensitive search finds matching guide topics', () {
      final izinMatches = HasibuUserGuideRegistry.search('İZİN');
      final subeMatches = HasibuUserGuideRegistry.search('şube');
      final puantajMatches = HasibuUserGuideRegistry.search('PUANTAJ');
      final kioskMatches = HasibuUserGuideRegistry.search('kiosk');
      final kapasiteMatches = HasibuUserGuideRegistry.search('kapasite');
      final uzaktanMatches = HasibuUserGuideRegistry.search('uzaktan');

      expect(
        izinMatches.any((s) => s.id == HasibuGuideTopicId.leavesReports),
        isTrue,
      );
      expect(
        subeMatches.any((s) => s.id == HasibuGuideTopicId.settingsBranches),
        isTrue,
      );
      expect(
        puantajMatches.any((s) => s.id == HasibuGuideTopicId.monthlyPuantaj),
        isTrue,
      );
      expect(
        kioskMatches.any((s) => s.id == HasibuGuideTopicId.kioskMode),
        isTrue,
      );
      expect(
        kapasiteMatches.any((s) => s.id == HasibuGuideTopicId.faceTerminals),
        isTrue,
      );
      expect(
        uzaktanMatches.any((s) => s.id == HasibuGuideTopicId.settingsCloud),
        isTrue,
      );
    });

    test('ExternalUrlLauncher validates URLs and delegates valid YouTube links',
        () async {
      expect(
        await ExternalUrlLauncher.openUrl(''),
        equals(ExternalUrlLaunchStatus.invalidUrl),
      );
      expect(
        await ExternalUrlLauncher.openUrl('javascript:alert(1)'),
        equals(ExternalUrlLaunchStatus.invalidUrl),
      );
      expect(
        await ExternalUrlLauncher.openUrl('file:///C:/test.mp4'),
        equals(ExternalUrlLaunchStatus.invalidUrl),
      );

      Uri? openedUri;
      ExternalUrlLauncher.testDelegate = (uri) async {
        openedUri = uri;
        return true;
      };

      final res = await ExternalUrlLauncher.openUrl(
        'https://www.youtube.com/watch?v=dQw4w9WgXcQ',
      );
      expect(res, equals(ExternalUrlLaunchStatus.opened));
      expect(openedUri?.host, equals('www.youtube.com'));
    });
  });

  group('Hasibu User Guide UI & Responsive Tests', () {
    testWidgets(
        'HasibuUserGuideQuickCard opens full guide, searches, and closes cleanly on desktop',
        (tester) async {
      tester.view.physicalSize = const Size(1440, 900);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: HasibuUserGuideQuickCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('settings_user_guide_card')),
        findsOneWidget,
      );
      await tester.tap(
        find.byKey(const ValueKey('settings_open_user_guide_button')),
      );
      await tester.pumpAndSettle();

      expect(find.text('Hasibu Kullanım Kılavuzu'), findsOneWidget);
      expect(find.text('Bu Sayfada Ne Var?'), findsOneWidget);
      expect(find.text('Ne İşe Yarar?'), findsOneWidget);
      expect(find.text('Nasıl Kullanılır?'), findsOneWidget);
      expect(
        find.byKey(const ValueKey('guide_video_coming_soon')),
        findsOneWidget,
      );

      await tester.enterText(
        find.byKey(const ValueKey('guide_search_field')),
        'puantaj',
      );
      await tester.pumpAndSettle();

      final puantajToc = find.byKey(
        const ValueKey('guide_toc_item_${HasibuGuideTopicId.monthlyPuantaj}'),
      );
      expect(puantajToc, findsOneWidget);
      await tester.tap(puantajToc);
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey('guide_detail_header_${HasibuGuideTopicId.monthlyPuantaj}'),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byKey(const ValueKey('user_guide_close_button')));
      await tester.pumpAndSettle();
      expect(find.text('Hasibu Kullanım Kılavuzu'), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'HasibuGuideInfoButton opens directly to page topic on mobile 390x844 and toggles TOC',
        (tester) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            appBar: AppBar(
              actions: const [
                HasibuGuideInfoButton(topicId: HasibuGuideTopicId.monthlyPuantaj),
              ],
            ),
            body: const SizedBox.shrink(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final infoBtn = find.byKey(
        const ValueKey('guide_info_button_${HasibuGuideTopicId.monthlyPuantaj}'),
      );
      expect(infoBtn, findsOneWidget);
      await tester.tap(infoBtn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey('guide_detail_header_${HasibuGuideTopicId.monthlyPuantaj}'),
        ),
        findsOneWidget,
      );
      final allTopicsBtn =
          find.byKey(const ValueKey('guide_mobile_all_topics_button'));
      expect(allTopicsBtn, findsOneWidget);
      await tester.tap(allTopicsBtn);
      await tester.pumpAndSettle();

      final loginToc = find.byKey(
        const ValueKey('guide_toc_item_${HasibuGuideTopicId.login}'),
      );
      await tester.scrollUntilVisible(
        loginToc,
        200,
        scrollable: find.descendant(
          of: find.byType(ListView),
          matching: find.byType(Scrollable),
        ),
      );
      await tester.tap(loginToc);
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey('guide_detail_header_${HasibuGuideTopicId.login}'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'HasibuGuideVideoBanner renders clickable YouTube link when videos exist',
        (tester) async {
      Uri? launchedUri;
      ExternalUrlLauncher.testDelegate = (uri) async {
        launchedUri = uri;
        return true;
      };

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: HasibuGuideVideoBanner(
                videos: <HasibuGuideVideoLink>[
                  HasibuGuideVideoLink(
                    title: 'Canlı Yoklama Nasıl Kullanılır?',
                    url: 'https://youtu.be/hasibu_demo_01',
                    durationLabel: '03:45',
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.byKey(const ValueKey('guide_video_list_card')), findsOneWidget);
      expect(find.text('Canlı Yoklama Nasıl Kullanılır?'), findsOneWidget);
      expect(find.text('Süre: 03:45'), findsOneWidget);

      await tester.tap(find.byKey(const ValueKey('guide_watch_video_0')));
      await tester.pumpAndSettle();

      expect(
        launchedUri?.toString(),
        equals('https://youtu.be/hasibu_demo_01'),
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Settings App & Version page exposes User Guide card and top i button',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = _buildGuideTestDb();
      await tester.pumpWidget(
        ProviderScope(
          overrides: [hasibuDatabaseProvider.overrideWithValue(db)],
          child: const MaterialApp(
            home: Scaffold(body: CompanyAndBranchesSettingsView()),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('settings_tile_about')));
      await tester.pumpAndSettle();

      expect(
        find.byKey(const ValueKey('settings_user_guide_card')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('settings_release_notes_card')),
        findsOneWidget,
      );
      final aboutInfoBtn = find.byKey(
        const ValueKey('guide_info_button_${HasibuGuideTopicId.settingsAbout}'),
      );
      expect(aboutInfoBtn, findsOneWidget);

      await tester.tap(aboutInfoBtn);
      await tester.pumpAndSettle();

      expect(
        find.byKey(
          const ValueKey('guide_detail_header_${HasibuGuideTopicId.settingsAbout}'),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets(
        'Login screen and authenticated Shell screen show page-specific top i button',
        (tester) async {
      tester.view.physicalSize = const Size(1280, 860);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = _buildGuideTestDb();
      final container = ProviderContainer(
        overrides: [hasibuDatabaseProvider.overrideWithValue(db)],
      );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            theme: HasibuApp.buildThemeForMode(HasibuThemeMode.light),
            home: const HasibuShellScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      // Login ekranında i butonu görünmeli
      expect(find.byType(HasibuLoginScreen), findsOneWidget);
      final loginInfoBtn = find.byKey(
        const ValueKey('guide_info_button_${HasibuGuideTopicId.login}'),
      );
      expect(loginInfoBtn, findsOneWidget);

      await tester.tap(loginInfoBtn);
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey('guide_detail_header_${HasibuGuideTopicId.login}'),
        ),
        findsOneWidget,
      );
      await tester.tap(find.byKey(const ValueKey('user_guide_close_button')));
      await tester.pumpAndSettle();

      // Yönetici oturumu aç -> Shell ekranında aktif sayfanın i butonu görünmeli
      final loginOutcome = container
          .read(pdksDashboardProvider.notifier)
          .attemptUnifiedLogin(identifier: 'admin', password: 'Admin#2026');
      expect(loginOutcome.outcome.name, equals('authenticated'));
      await tester.pumpAndSettle();

      final liveInfoBtn = find.byKey(
        const ValueKey('guide_info_button_${HasibuGuideTopicId.livePdks}'),
      );
      expect(liveInfoBtn, findsOneWidget);

      // Başka bir sayfaya geç -> üst i butonu ilgili sayfaya güncellenmeli
      await tester.tap(find.byKey(const ValueKey('nav_monthly_puantaj')));
      await tester.pumpAndSettle();

      final puantajInfoBtn = find.byKey(
        const ValueKey('guide_info_button_${HasibuGuideTopicId.monthlyPuantaj}'),
      );
      expect(puantajInfoBtn, findsOneWidget);

      await tester.tap(puantajInfoBtn);
      await tester.pumpAndSettle();
      expect(
        find.byKey(
          const ValueKey(
            'guide_detail_header_${HasibuGuideTopicId.monthlyPuantaj}',
          ),
        ),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
      await tester.pumpWidget(const SizedBox.shrink());
      container.dispose();
    });
  });
}
