import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hasibu/core/database/hasibu_database.dart';
import 'package:hasibu/core/services/cloud_auto_sync_coordinator.dart';
import 'package:hasibu/core/services/google_auth_adapter.dart';
import 'package:hasibu/core/services/google_drive_sync_service.dart';
import 'package:hasibu/features/pdks/domain/pdks_models.dart';
import 'package:hasibu/features/pdks/presentation/providers/pdks_providers.dart';
import 'package:hasibu/features/pdks/presentation/screens/cloud_backup_center_dialog.dart';
import 'package:shared_preferences/shared_preferences.dart';

typedef _MockDioHandler = Future<ResponseBody> Function(
  RequestOptions options,
  String? bodyText,
);

class _StubHttpClientAdapter implements HttpClientAdapter {
  final _MockDioHandler _handler;

  _StubHttpClientAdapter(this._handler);

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    String? bodyText;
    if (requestStream != null) {
      final chunks = await requestStream.toList();
      final bytes = chunks.expand((c) => c).toList(growable: false);
      bodyText = utf8.decode(bytes, allowMalformed: true);
    }
    return _handler(options, bodyText);
  }

  @override
  void close({bool force = false}) {}
}

class _FakeGoogleAuthAdapter implements GoogleAuthAdapter {
  @override
  bool get isNativePlatform => false;

  @override
  Future<BrowserGoogleSignInResult> signIn({
    String? loginHintEmail,
    String? customClientId,
    String? customClientSecret,
    Duration timeout = const Duration(seconds: 120),
    List<String> extraScopes = const <String>[],
  }) async {
    return const BrowserGoogleSignInResult(
      success: true,
      accessToken: 'ya29.fake-token',
      email: 'ortak@gmail.com',
      message: 'OK',
    );
  }

  @override
  Future<String?> refreshAccessTokenSilently() async => null;

  @override
  Future<void> signOut() async {}
}

class _FakeSyncDrive {
  final Map<String, ({String id, String content, DateTime modified})> files =
      <String, ({String id, String content, DateTime modified})>{};
  int downloadCalls = 0;
  int listCalls = 0;
  bool simulateApiError = false;

  Dio buildDio() {
    final dio = Dio();
    dio.httpClientAdapter = _StubHttpClientAdapter((options, bodyText) async {
      if (simulateApiError) {
        return ResponseBody.fromString(
          jsonEncode({'error': 'network_unavailable'}),
          503,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }
      final path = options.uri.path;
      if (path.endsWith('/drive/v3/files') && options.method == 'GET') {
        final q = (options.queryParameters['q'] ?? '').toString();
        final nameMatch = RegExp(r"name = '([^']+)'").firstMatch(q);
        if (nameMatch == null && q == 'trashed = false') {
          listCalls++;
          final items = files.entries
              .map(
                (e) => <String, dynamic>{
                  'id': e.value.id,
                  'name': e.key,
                  'modifiedTime': e.value.modified.toUtc().toIso8601String(),
                  'size': utf8.encode(e.value.content).length.toString(),
                },
              )
              .toList(growable: false);
          return ResponseBody.fromString(
            jsonEncode({'files': items}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        final targetName = nameMatch?.group(1) ?? '';
        final hit = files[targetName];
        return ResponseBody.fromString(
          jsonEncode({
            'files': hit == null
                ? <dynamic>[]
                : <Map<String, dynamic>>[
                    <String, dynamic>{
                      'id': hit.id,
                      'name': targetName,
                      'modifiedTime': hit.modified.toUtc().toIso8601String(),
                    },
                  ],
          }),
          200,
          headers: {
            Headers.contentTypeHeader: [Headers.jsonContentType],
          },
        );
      }

      if (path.contains('/drive/v3/files/') &&
          options.uri.queryParameters['alt'] == 'media' &&
          options.method == 'GET') {
        downloadCalls++;
        final fileId = path.split('/').last;
        for (final entry in files.values) {
          if (entry.id == fileId) {
            return ResponseBody.fromString(entry.content, 200);
          }
        }
        return ResponseBody.fromString('Not found', 404);
      }

      if (path.contains('/upload/drive/v3/files')) {
        final body = bodyText ?? '';
        if (options.method == 'POST') {
          final metaMatch =
              RegExp(r'\{"name":"([^"]+)"[^}]*\}').firstMatch(body);
          final name = metaMatch?.group(1) ?? 'hasibu_sync.enc';
          final parts = body.split('Content-Type: application/octet-stream');
          String payload = '';
          if (parts.length >= 2) {
            payload = parts[1].trim();
            final endIdx = payload.indexOf('\r\n--hasibu_sync_');
            if (endIdx > 0) payload = payload.substring(0, endIdx).trim();
          }
          final id = 'drv-${files.length + 1}';
          files[name] = (id: id, content: payload, modified: DateTime.now());
          return ResponseBody.fromString(
            jsonEncode({'id': id}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
        if (options.method == 'PATCH') {
          final fileId = path.split('/').last;
          final key = files.entries.firstWhere((e) => e.value.id == fileId).key;
          files[key] = (id: fileId, content: body, modified: DateTime.now());
          return ResponseBody.fromString(
            jsonEncode({'id': fileId}),
            200,
            headers: {
              Headers.contentTypeHeader: [Headers.jsonContentType],
            },
          );
        }
      }

      return ResponseBody.fromString(jsonEncode({'error': 'unhandled'}), 404);
    });
    return dio;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues(<String, String>{});
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  group('Açılış Bulut Kontrolü & Periyodik Otomatik Senkronizasyon', () {
    test(
      'startup checks cloud backup and automatically pulls newer data once, skipping matching watermark on next check',
      () async {
        final drive = _FakeSyncDrive();
        final dirA = await Directory.systemTemp.createTemp('hasibu_boot_a_');
        final dirB = await Directory.systemTemp.createTemp('hasibu_boot_b_');
        addTearDown(() async {
          await dirA.delete(recursive: true);
          await dirB.delete(recursive: true);
        });

        // Cihaz A yeni personel ekleyip buluta yükler
        final dbA = HasibuDatabase.inMemory();
        addTearDown(dbA.dispose);
        dbA.saveCompanySettings(
          dbA.getCompanySettings().copyWith(
                syncGmailAccount: 'ortak@gmail.com',
                syncFolderPath: dirA.path,
                autoCloudBackupEnabled: false,
              ),
        );
        dbA.upsertEmployee(
          Employee(
            id: 991,
            fullName: 'Bulut Yeni Personel',
            cardNo: '00991',
            title: 'Operatör',
            departmentId: 1,
            branchId: 1,
            hireDate: '2025-01-01',
          ),
        );
        final syncA = GoogleDriveSyncService(
          db: dbA,
          secureStorage: const FlutterSecureStorage(),
          dio: drive.buildDio(),
        );
        await syncA.saveOAuthTokens(accessToken: 'ya29.device-a');
        await syncA.saveWorkspaceKey('ortak-anahtar-2026');
        final pushRes = await syncA.pushToCloud(deviceName: 'Cihaz A', force: true);
        expect(pushRes.isCloudApiVerified, isTrue);

        // Cihaz B açılırken yalnızca kalıcı token/gmail ve eski boş DB var (filigran temizlenir)
        FlutterSecureStorage.setMockInitialValues(<String, String>{});
        final dbB = HasibuDatabase.inMemory();
        addTearDown(dbB.dispose);
        dbB.saveCompanySettings(
          dbB.getCompanySettings().copyWith(
                syncGmailAccount: 'ortak@gmail.com',
                syncFolderPath: dirB.path,
                autoCloudBackupEnabled: true,
                autoCloudBackupMinutes: 15,
              ),
        );
        final syncB = GoogleDriveSyncService(
          db: dbB,
          secureStorage: const FlutterSecureStorage(),
          dio: drive.buildDio(),
        );
        await syncB.saveOAuthTokens(accessToken: 'ya29.device-b');
        await syncB.saveWorkspaceKey('ortak-anahtar-2026');

        final containerB = ProviderContainer(
          overrides: [
            hasibuDatabaseProvider.overrideWithValue(dbB),
            googleDriveSyncServiceProvider.overrideWithValue(syncB),
            googleAuthAdapterProvider.overrideWithValue(_FakeGoogleAuthAdapter()),
          ],
        );
        addTearDown(containerB.dispose);
        final notifierB = containerB.read(pdksDashboardProvider.notifier);

        await notifierB.restorePersistedGoogleSession();

        expect(dbB.getEmployees().any((e) => e.cardNo == '00991'), isTrue);
        final st = containerB.read(pdksDashboardProvider);
        expect(
          st.syncStatus.message,
          contains('Açılışta buluttan güncel yedek otomatik çekildi'),
        );
        final downloadsAfterFirst = drive.downloadCalls;
        expect(downloadsAfterFirst, greaterThan(0));

        // 2. kontrol: aynı modifiedTime & size -> gereksiz tekrar indirme yapmamalı
        final secondCheck = await notifierB.checkAndPullNewerCloudBackup();
        expect(secondCheck.outcome, equals(CloudAutoPullOutcome.alreadyUpToDate));
        expect(drive.downloadCalls, equals(downloadsAfterFirst));
      },
    );

    test(
      'runPeriodicCloudSync pulls newer cloud revision and preserves local interval preference',
      () async {
        final drive = _FakeSyncDrive();
        final dirA = await Directory.systemTemp.createTemp('hasibu_per_a_');
        final dirB = await Directory.systemTemp.createTemp('hasibu_per_b_');
        addTearDown(() async {
          await dirA.delete(recursive: true);
          await dirB.delete(recursive: true);
        });

        final dbA = HasibuDatabase.inMemory();
        addTearDown(dbA.dispose);
        dbA.saveCompanySettings(
          dbA.getCompanySettings().copyWith(
                syncGmailAccount: 'ortak@gmail.com',
                syncFolderPath: dirA.path,
                autoCloudBackupEnabled: true,
                autoCloudBackupMinutes: 60,
              ),
        );
        final syncA = GoogleDriveSyncService(
          db: dbA,
          secureStorage: const FlutterSecureStorage(),
          dio: drive.buildDio(),
        );
        await syncA.saveOAuthTokens(accessToken: 'ya29.device-a');
        await syncA.saveWorkspaceKey('ortak-anahtar-2026');
        await syncA.pushToCloud(deviceName: 'Cihaz A', force: true);

        // Cihaz B ilk açılış senkronunu yapar ve kendi 12 dk kontrol sıklığını ayarlar
        FlutterSecureStorage.setMockInitialValues(<String, String>{});
        final dbB = HasibuDatabase.inMemory();
        addTearDown(dbB.dispose);
        dbB.saveCompanySettings(
          dbB.getCompanySettings().copyWith(
                syncGmailAccount: 'ortak@gmail.com',
                syncFolderPath: dirB.path,
                autoCloudBackupEnabled: true,
                autoCloudBackupMinutes: 12,
                autoCloudBackupOnChange: false,
              ),
        );
        final syncB = GoogleDriveSyncService(
          db: dbB,
          secureStorage: const FlutterSecureStorage(),
          dio: drive.buildDio(),
        );
        await syncB.saveOAuthTokens(accessToken: 'ya29.device-b');
        await syncB.saveWorkspaceKey('ortak-anahtar-2026');

        final containerB = ProviderContainer(
          overrides: [
            hasibuDatabaseProvider.overrideWithValue(dbB),
            googleDriveSyncServiceProvider.overrideWithValue(syncB),
            googleAuthAdapterProvider.overrideWithValue(_FakeGoogleAuthAdapter()),
          ],
        );
        addTearDown(containerB.dispose);
        final notifierB = containerB.read(pdksDashboardProvider.notifier);
        await notifierB.restorePersistedGoogleSession();

        // Şimdi Cihaz A yeni personel ekleyip daha yeni modifiedTime ile yükler
        dbA.upsertEmployee(
          Employee(
            id: 992,
            fullName: 'Periyodik Bulut Personeli',
            cardNo: '00992',
            title: 'Uzman',
            departmentId: 1,
            branchId: 1,
            hireDate: '2025-01-01',
          ),
        );
        await syncA.pushToCloud(deviceName: 'Cihaz A', force: true);
        final prevEntry = drive.files['hasibu_sync.enc']!;
        drive.files['hasibu_sync.enc'] = (
          id: prevEntry.id,
          content: prevEntry.content,
          modified: DateTime.now().add(const Duration(minutes: 2)),
        );

        await notifierB.runPeriodicCloudSync();

        expect(dbB.getEmployees().any((e) => e.cardNo == '00992'), isTrue);
        expect(
          dbB.getCompanySettings().autoCloudBackupMinutes,
          equals(12),
        );
      },
    );

    test(
      'restorePersistedGoogleSession keeps connected status non-destructively when Drive check fails offline',
      () async {
        final drive = _FakeSyncDrive()..simulateApiError = true;
        final db = HasibuDatabase.inMemory();
        addTearDown(db.dispose);
        db.saveCompanySettings(
          db.getCompanySettings().copyWith(syncGmailAccount: 'ortak@gmail.com'),
        );
        final sync = GoogleDriveSyncService(
          db: db,
          secureStorage: const FlutterSecureStorage(),
          dio: drive.buildDio(),
        );
        await sync.saveOAuthTokens(accessToken: 'ya29.offline-token');

        final container = ProviderContainer(
          overrides: [
            hasibuDatabaseProvider.overrideWithValue(db),
            googleDriveSyncServiceProvider.overrideWithValue(sync),
            googleAuthAdapterProvider.overrideWithValue(_FakeGoogleAuthAdapter()),
          ],
        );
        addTearDown(container.dispose);

        await container
            .read(pdksDashboardProvider.notifier)
            .restorePersistedGoogleSession();

        final st = container.read(pdksDashboardProvider);
        expect(st.isGoogleCloudConnected, isTrue);
        expect(st.syncStatus.stage, equals(DriveSyncStage.synced));
      },
    );
  });

  group('Otomatik Senkronizasyon Yanı Kontrol Sıklığı Seçicisi UI', () {
    Future<HasibuDatabase> pumpQuickCardHost(
      WidgetTester tester, {
      required Size viewportSize,
      bool initialAutoEnabled = false,
      int initialMinutes = 30,
    }) async {
      tester.view.physicalSize = viewportSize;
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = HasibuDatabase.inMemory();
      addTearDown(db.dispose);
      db.saveCompanySettings(
        db.getCompanySettings().copyWith(
              autoCloudBackupEnabled: initialAutoEnabled,
              autoCloudBackupMinutes: initialMinutes,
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
            googleAuthAdapterProvider.overrideWithValue(_FakeGoogleAuthAdapter()),
          ],
          child: const MaterialApp(
            home: Scaffold(
              body: SingleChildScrollView(
                padding: EdgeInsets.all(16),
                child: CloudBackupQuickCard(),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      return db;
    }

    testWidgets('Desktop 1440x900: interval selector appears beside toggle when enabled and persists preset + custom minutes', (tester) async {
      final db = await pumpQuickCardHost(
        tester,
        viewportSize: const Size(1440, 900),
      );

      expect(
        find.byKey(const ValueKey('quick_dropdown_auto_cloud_interval')),
        findsNothing,
      );

      await tester.tap(
        find.byKey(const ValueKey('quick_switch_auto_cloud_backup')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);

      expect(
        find.byKey(const ValueKey('quick_dropdown_auto_cloud_interval')),
        findsOneWidget,
      );

      // Hazır seçenekten 5 dk seçimi
      await tester.tap(
        find.byKey(const ValueKey('quick_dropdown_auto_cloud_interval')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('5 dk').last);
      await tester.pumpAndSettle();
      expect(db.getCompanySettings().autoCloudBackupMinutes, equals(5));

      // Özel süre belirle... (12 dk)
      await tester.tap(
        find.byKey(const ValueKey('quick_dropdown_auto_cloud_interval')),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Özel süre belirle...').last);
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const ValueKey('field_custom_cloud_interval_minutes')),
        '12',
      );
      await tester.tap(
        find.byKey(const ValueKey('btn_save_custom_cloud_interval')),
      );
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(db.getCompanySettings().autoCloudBackupMinutes, equals(12));
      expect(find.text('Her 12 dk'), findsOneWidget);
    });

    testWidgets('Mobile 390x844: renders inline interval selector without overflow', (tester) async {
      await pumpQuickCardHost(
        tester,
        viewportSize: const Size(390, 844),
        initialAutoEnabled: true,
        initialMinutes: 15,
      );

      expect(
        find.byKey(const ValueKey('quick_dropdown_auto_cloud_interval')),
        findsOneWidget,
      );
      expect(find.text('Her 15 dk'), findsOneWidget);
    });
  });
}
