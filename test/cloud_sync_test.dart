import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lugat/core/config/cloud_config.dart';
import 'package:lugat/data/models/cloud_models.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/services/cloud_sync_service.dart';
import 'package:lugat/data/services/content_sync_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const testConfig = CloudConfig(apiBaseUrl: 'https://cuhela-test.example.com');

  group('CloudContentSyncService (OTA R2)', () {
    test('downloads, verifies SHA-256 and caches newer corpus version',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tempDir = await Directory.systemTemp.createTemp('lugat_ota_ok_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final payloadObj = {
        'packs': [
          {
            'id': 'rn_sozler',
            'title': 'Sözler',
            'subtitle': 'İman hakikatleri',
            'authorGroup': 'Bediüzzaman Said Nursî',
            'price': 0,
            'iconName': 'auto_stories',
            'accentHex': '#2A6B5C',
          },
        ],
        'quotes': [
          {
            'i': 1,
            'p': 'rn_sozler',
            's': 'Birinci Söz',
            't': '{0} hayrın başıdır.',
            'w': [
              ['BİSMİLLAH', 'Bismillah', 'Bismillah', 'Allah adıyla başlama'],
            ],
          },
        ],
      };
      final gzBytes = gzip.encode(utf8.encode(jsonEncode(payloadObj)));
      final shaHex = sha256.convert(gzBytes).toString();

      final mockClient = MockClient((req) async {
        if (req.url.path == '/v1/content/manifest') {
          return http.Response(
            jsonEncode({
              'version': 5,
              'file': 'risale_corpus_v5.json.gz',
              'sha256': shaHex,
              'sizeBytes': gzBytes.length,
              'packCount': 1,
              'quoteCount': 1,
              'updatedAt': '2026-11-29T16:00:00Z',
            }),
            200,
            headers: {'etag': '"v5-etag"'},
          );
        }
        if (req.url.path == '/v1/content/corpus/risale_corpus_v5.json.gz') {
          return http.Response.bytes(gzBytes, 200);
        }
        return http.Response('Not Found', 404);
      });
      addTearDown(mockClient.close);

      final service = CloudContentSyncService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudConfig: testConfig,
        supportDirResolver: () async => tempDir,
      );

      final res = await service.checkForUpdate(force: true);
      expect(res.status, CorpusUpdateStatus.updated);
      expect(res.activeVersion, 5);
      expect(service.cachedCorpusVersion, 5);

      final cachedFile = await service.cachedCorpusFile();
      expect(cachedFile, isNotNull);
      expect(await cachedFile!.exists(), isTrue);
    });

    test('rejects archive when SHA-256 checksum mismatches', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final tempDir = await Directory.systemTemp.createTemp('lugat_ota_bad_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final gzBytes = gzip.encode(utf8.encode('{"packs":[],"quotes":[]}'));
      final mockClient = MockClient((req) async {
        if (req.url.path == '/v1/content/manifest') {
          return http.Response(
            jsonEncode({
              'version': 6,
              'file': 'risale_corpus_v6.json.gz',
              'sha256': '00000000000000000000000000000000',
              'sizeBytes': gzBytes.length,
              'packCount': 23,
              'quoteCount': 4434,
              'updatedAt': '2026-11-29T16:00:00Z',
            }),
            200,
          );
        }
        return http.Response.bytes(gzBytes, 200);
      });
      addTearDown(mockClient.close);

      final service = CloudContentSyncService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudConfig: testConfig,
        supportDirResolver: () async => tempDir,
      );

      final res = await service.checkForUpdate(force: true);
      expect(res.status, CorpusUpdateStatus.offlineOrError);
      expect(service.cachedCorpusVersion, CloudConfig.bundledCorpusVersion);
      expect(await service.cachedCorpusFile(), isNull);
    });
  });

  group('HttpCloudSyncService (D1 Sync & Leaderboard)', () {
    test('syncProgress pushes state and handles cloud_newer payload', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      var callCount = 0;
      final mockClient = MockClient((req) async {
        callCount++;
        expect(req.headers['X-Cuhela-Player-Id'], startsWith('ch_'));
        expect(req.headers['X-Cuhela-Token'], isNotEmpty);

        if (callCount == 1) {
          return http.Response(
            jsonEncode({'status': 'synced', 'updatedAt': 1000}),
            200,
          );
        }
        final newer = PlayerProgress.initial().copyWith(coins: 777).toJson();
        return http.Response(
          jsonEncode({
            'status': 'cloud_newer',
            'updatedAt': 9999999999999,
            'nickname': 'BulutOkur',
            'progress': newer,
          }),
          200,
        );
      });
      addTearDown(mockClient.close);

      final service = HttpCloudSyncService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudConfig: testConfig,
      );

      final pushRes = await service.syncProgress(PlayerProgress.initial());
      expect(pushRes.status, CloudSyncStatus.synced);
      expect(service.lastSyncedAt, isNotNull);

      final pullRes = await service.syncProgress(PlayerProgress.initial());
      expect(pullRes.status, CloudSyncStatus.cloudNewer);
      expect(pullRes.cloudProgressJson?['coins'], 777);
    });

    test('submitAndFetchDailyLeaderboard parses rank and degrades gracefully offline',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final okClient = MockClient((req) async {
        expect(req.url.path, '/v1/daily/score');
        return http.Response(
          jsonEncode({
            'dateKey': '2026-11-29',
            'totalPlayers': 42,
            'playerRank': 3,
            'percentile': 7,
            'playerScore': 25,
            'topEntries': [
              {
                'playerId': 'lg_top1',
                'nickname': 'Allame',
                'score': 27,
                'elapsedMs': 61000,
                'rank': 1,
                'isCurrentPlayer': false,
              },
            ],
          }),
          200,
        );
      });
      addTearDown(okClient.close);

      final okService = HttpCloudSyncService(
        sharedPreferences: prefs,
        httpClient: okClient,
        cloudConfig: testConfig,
      );
      final summary = await okService.submitAndFetchDailyLeaderboard(
        dateKey: '2026-11-29',
        score: 25,
        elapsedMs: 95000,
      );
      expect(summary, isNotNull);
      expect(summary!.playerRank, 3);
      expect(summary.totalPlayers, 42);
      expect(summary.topEntries.first.nickname, 'Allame');

      final errClient = MockClient((_) async {
        throw const SocketException('No internet');
      });
      addTearDown(errClient.close);

      final offlineService = HttpCloudSyncService(
        sharedPreferences: prefs,
        httpClient: errClient,
        cloudConfig: testConfig,
      );
      final fallback = await offlineService.submitAndFetchDailyLeaderboard(
        dateKey: '2026-11-29',
        score: 20,
        elapsedMs: 110000,
      );
      expect(fallback, isNull);
    });
  });
}
