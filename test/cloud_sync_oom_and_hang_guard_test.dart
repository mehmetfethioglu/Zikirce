import 'dart:convert';
import 'dart:io';
import 'package:dio/dio.dart';
import 'package:drift/drift.dart' hide isNotNull, isNull;
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:zikirce/core/database/app_database.dart';
import 'package:zikirce/core/services/cloud_sync_payload_codec.dart';
import 'package:zikirce/core/services/cloud_sync_transfer_helper.dart';
import 'package:zikirce/core/services/data_reconciliation_service.dart';
import 'package:zikirce/core/services/google_drive_auth_helper.dart';
import 'package:zikirce/core/services/google_drive_backup_exporter.dart';

class _Stub403Adapter implements HttpClientAdapter {
  final List<String?> seenSpaces = [];

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    seenSpaces.add(options.queryParameters['spaces']?.toString());
    return ResponseBody.fromString('{"error":"forbidden"}', 403);
  }

  @override
  void close({bool force = false}) {}
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  late AppDatabase db;

  setUp(() {
    const channel = MethodChannel('plugins.flutter.io/path_provider');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall methodCall) async {
      return Directory.systemTemp.path;
    });
    SharedPreferences.setMockInitialValues({});
    db = AppDatabase(NativeDatabase.memory(), 'test_oom_guard.sqlite');
  });

  tearDown(() async {
    await db.close();
  });

  group('CloudSyncPayloadCodec', () {
    test('round-trips small and large (>32KB) payloads off main isolate', () async {
      final smallPayload = <String, dynamic>{
        'AppVersion': '2.0',
        'TotalZikir': 123,
      };
      final smallJson =
          await CloudSyncPayloadCodec.encodeJsonOffMainIsolate(smallPayload);
      final smallDecoded =
          await CloudSyncPayloadCodec.decodeJsonMapOffMainIsolate(smallJson);
      expect(smallDecoded, equals(smallPayload));

      final largePayload = <String, dynamic>{
        'ZikirLogs': List<Map<String, dynamic>>.generate(
          600,
          (i) => {
            'LogId': i,
            'ZikirId': 1,
            'CekilenMiktar': 33,
            'Note': 'zikirce_large_payload_item_${i}_padding_text_abcdef',
          },
        ),
      };
      final largeJson =
          await CloudSyncPayloadCodec.encodeJsonOffMainIsolate(largePayload);
      expect(largeJson.length, greaterThan(32 * 1024));
      final largeDecoded =
          await CloudSyncPayloadCodec.decodeJsonMapOffMainIsolate(largeJson);
      expect(largeDecoded?['ZikirLogs'], hasLength(600));
    });

    test('buildMultipartPayloadBytes formats headers with and without appDataFolder', () {
      final withAppData = utf8.decode(
        CloudSyncPayloadCodec.buildMultipartPayloadBytes(
          boundary: 'b123',
          filename: 'sync.json',
          content: '{"ok":true}',
          useAppData: true,
        ),
      );
      expect(withAppData, contains('--b123\r\n'));
      expect(withAppData, contains('"parents":["appDataFolder"]'));
      expect(withAppData, contains('{"ok":true}\r\n--b123--\r\n'));

      final withoutAppData = utf8.decode(
        CloudSyncPayloadCodec.buildMultipartPayloadBytes(
          boundary: 'b456',
          filename: 'sync.json',
          content: '{"ok":true}',
          useAppData: false,
        ),
      );
      expect(withoutAppData, isNot(contains('appDataFolder')));
      expect(withoutAppData, contains('"name":"sync.json"'));
    });
  });

  group('CloudSyncAuthBackoff', () {
    test('blocks same token on 403, recovers on new token, OOM, and reset', () {
      var now = DateTime(2026, 12, 3, 1, 0, 0);
      final backoff = CloudSyncAuthBackoff(nowProvider: () => now);

      expect(backoff.isBlocked, isFalse);
      backoff.recordForbidden('token_a', cooldown: const Duration(minutes: 15));
      expect(backoff.isBlocked, isTrue);
      expect(backoff.isBlockedForToken('token_a'), isTrue);

      // Token change (re-login) automatically clears 403 block
      expect(backoff.isBlockedForToken('token_b'), isFalse);
      expect(backoff.isBlocked, isFalse);

      // OOM blocks regardless of token until cooldown expires
      backoff.recordOom(cooldown: const Duration(minutes: 10));
      expect(backoff.isBlockedForToken('token_b'), isTrue);
      now = now.add(const Duration(minutes: 11));
      expect(backoff.isBlockedForToken('token_b'), isFalse);

      // Manual reset clears immediately
      backoff.recordForbidden('token_c');
      expect(backoff.isBlocked, isTrue);
      backoff.reset();
      expect(backoff.isBlocked, isFalse);

      final dio403 = DioException(
        requestOptions: RequestOptions(path: '/files'),
        response: Response(
          requestOptions: RequestOptions(path: '/files'),
          statusCode: 403,
        ),
      );
      expect(CloudSyncAuthBackoff.isAuthDeniedException(dio403), isTrue);
    });
  });

  group('GoogleDriveBackupExporter avatar caps', () {
    test('omits AvatarBase64 when disabled or oversized (>512KB), keeps <=512KB', () async {
      final tempDir = Directory.systemTemp.createTempSync('zikirce_avatar_test_');
      try {
        final smallFile = File('${tempDir.path}/small.jpg')
          ..writeAsBytesSync(List<int>.filled(128, 7));
        final largeFile = File('${tempDir.path}/large.jpg')
          ..writeAsBytesSync(
            List<int>.filled(CloudSyncPayloadCodec.maxAvatarBase64Bytes + 64, 9),
          );

        await db.delete(db.userProfiles).go();
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString('UserProfileImage', smallFile.path);
        final realExporter = GoogleDriveBackupExporter(
          db: db,
          sp: const GoogleDriveBackupPrefsHelper(null),
        );

        final omittedPayload =
            await realExporter.createBackupPayload(includeAvatarBase64: false);
        expect(omittedPayload['UserProfile']['AvatarBase64'], isEmpty);

        final smallPayload =
            await realExporter.createBackupPayload(includeAvatarBase64: true);
        expect(smallPayload['UserProfile']['AvatarBase64'], isNotEmpty);

        await prefs.setString('UserProfileImage', largeFile.path);
        final oversizedPayload =
            await realExporter.createBackupPayload(includeAvatarBase64: true);
        expect(oversizedPayload['UserProfile']['AvatarBase64'], isEmpty);
      } finally {
        if (tempDir.existsSync()) tempDir.deleteSync(recursive: true);
      }
    });
  });

  group('CloudSyncTransferHelper & ZikirLog dedup', () {
    test('querySyncFiles returns forbidden when both appDataFolder and drive return 403', () async {
      final dio = Dio()..httpClientAdapter = _Stub403Adapter();
      var fallbackCalled = false;

      final res = await CloudSyncTransferHelper.querySyncFiles(
        dio,
        'token_test',
        appDataQuery: "name = 'Zikirce_CloudSync.json'",
        driveRootQuery: "name = 'Zikirce_CloudSync.json'",
        useDriveRootFallback: false,
        onFallbackToDriveRoot: () => fallbackCalled = true,
      );

      expect(fallbackCalled, isTrue);
      expect(res.isForbidden, isTrue);
      expect(res.statusCode, equals(403));
      expect((dio.httpClientAdapter as _Stub403Adapter).seenSpaces,
          equals(['appDataFolder', 'drive']));
    });

    test('smartMergeCloudPayload does not duplicate ZikirLog missing TarihUnix', () async {
      await db.into(db.zikirs).insert(
            ZikirsCompanion.insert(
              id: const Value(1),
              name: 'Sübhanallah',
              target: const Value(33),
            ),
            mode: InsertMode.insertOrReplace,
          );

      final remotePayload = <String, dynamic>{
        'ZikirLogs': [
          {
            'ZikirId': 1,
            'CekilenMiktar': 33,
            'dateStr': '2026-12-03',
          },
        ],
      };

      expect(
        await DataReconciliationService.smartMergeCloudPayload(db, remotePayload),
        isTrue,
      );
      expect(
        await DataReconciliationService.smartMergeCloudPayload(db, remotePayload),
        isTrue,
      );

      final logs = await db.select(db.zikirLogs).get();
      expect(logs, hasLength(1));
      expect(logs.first.count, equals(33));
    });
  });
}
