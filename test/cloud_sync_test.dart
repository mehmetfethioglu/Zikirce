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
import 'package:lugat/data/services/http_cloud_account_service.dart';
import 'package:lugat/data/services/oauth_token_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeOAuthTokenProvider implements OAuthTokenProvider {
  _FakeOAuthTokenProvider(this.result);

  OAuthTokenFetchResult result;

  @override
  bool supportsProvider(AuthProviderType provider) =>
      provider == AuthProviderType.google;

  @override
  Future<OAuthTokenFetchResult> fetchIdToken(AuthProviderType provider) async =>
      result;
}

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
        if (req.url.path == '/v1/daily/leaderboard') {
          expect(req.url.queryParameters['scope'], 'weekly');
          return http.Response(
            jsonEncode({
              'dateKey': '2026-11-29',
              'totalPlayers': 10,
              'playerRank': 2,
              'playerScore': 320,
              'playerTotalScore': 640,
              'topEntries': const [],
            }),
            200,
          );
        }
        expect(req.url.path, '/v1/daily/score');
        final sent = jsonDecode(req.body) as Map<String, dynamic>;
        expect(sent['score'], 320);
        return http.Response(
          jsonEncode({
            'dateKey': '2026-11-29',
            'totalPlayers': 42,
            'playerRank': 3,
            'percentile': 7,
            'playerScore': 320,
            'topEntries': [
              {
                'playerId': 'lg_top1',
                'nickname': 'Allame',
                'score': 410,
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
        score: 320,
        elapsedMs: 95000,
      );
      expect(summary, isNotNull);
      expect(summary!.playerRank, 3);
      expect(summary.totalPlayers, 42);
      expect(summary.topEntries.first.nickname, 'Allame');

      final weekly = await okService.fetchDailyLeaderboard(
        dateKey: '2026-11-29',
        scope: 'weekly',
      );
      expect(weekly, isNotNull);
      expect(weekly!.playerScore, 320);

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

    test('claimNickname accepts available name on 200 and rejects duplicate on 409 without mutating local identity',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final mockClient = MockClient((req) async {
        expect(req.url.path, '/v1/profile/nickname');
        final body = jsonDecode(req.body) as Map<String, dynamic>;
        if (body['nickname'] == 'mehmetfethioglu') {
          return http.Response(
            jsonEncode({
              'error': {
                'code': 'NICKNAME_TAKEN',
                'message': 'Bu kullanıcı adı başka bir oyuncu tarafından kullanılıyor.',
              },
            }),
            409,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        return http.Response(
          jsonEncode({'status': 'ok', 'nickname': body['nickname']}),
          200,
        );
      });
      addTearDown(mockClient.close);

      final service = HttpCloudSyncService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudConfig: testConfig,
      );
      final okClaim = await service.claimNickname('Fethullah');
      expect(okClaim.ok, isTrue);
      expect(okClaim.isTaken, isFalse);
      expect(service.identity.nickname, 'Fethullah');

      final dupClaim = await service.claimNickname('mehmetfethioglu');
      expect(dupClaim.ok, isFalse);
      expect(dupClaim.isTaken, isTrue);
      expect(dupClaim.message, contains('kullanılıyor'));
      expect(service.identity.nickname, 'Fethullah');
    });
  });

  group('HttpCloudAccountService (Recovery Code & OAuth)', () {
    test('generateRecoveryCode and restoreWithRecoveryCode swap device identity',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final mockClient = MockClient((req) async {
        if (req.url.path == '/v1/auth/recovery-code') {
          expect(req.headers['X-Cuhela-Player-Id'], startsWith('ch_'));
          expect(req.headers['X-Cuhela-Token'], isNotEmpty);
          return http.Response(
            jsonEncode({
              'recoveryCode': 'CH-ABCD-EFGH-2345',
              'createdAt': 1700000000000,
            }),
            200,
          );
        }
        if (req.url.path == '/v1/auth/restore-code') {
          final body = jsonDecode(req.body) as Map<String, dynamic>;
          expect(body['recoveryCode'], 'CH-ABCD-EFGH-2345');
          return http.Response(
            jsonEncode({
              'status': 'restored',
              'playerId': 'ch_old_player_1234',
              'secretToken': 'new_session_secret_0123456789abcdef',
              'nickname': 'MehmetFethioglu',
              'updatedAt': 1700000005000,
              'progress': PlayerProgress.initial().copyWith(coins: 950).toJson(),
              'linkedProviders': [
                {
                  'provider': 'google',
                  'emailHint': 'm***@gmail.com',
                  'linkedAt': 1700000001000,
                },
              ],
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });
      addTearDown(mockClient.close);

      final cloudSync = HttpCloudSyncService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudConfig: testConfig,
      );
      final accountSvc = HttpCloudAccountService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudSyncService: cloudSync,
        oauthTokenProvider: const NoopOAuthTokenProvider(),
        cloudConfig: testConfig,
      );

      final gen = await accountSvc.generateRecoveryCode(PlayerProgress.initial());
      expect(gen.isSuccess, isTrue);
      expect(gen.recoveryCode, 'CH-ABCD-EFGH-2345');
      expect(accountSvc.cachedStatus.hasRecoveryCode, isTrue);

      final restore =
          await accountSvc.restoreWithRecoveryCode('CH-ABCD-EFGH-2345');
      expect(restore.status, CloudAuthActionStatus.restored);
      expect(restore.restoredNickname, 'MehmetFethioglu');
      expect(restore.restoredProgressJson?['coins'], 950);
      expect(cloudSync.identity.playerId, 'ch_old_player_1234');
      expect(cloudSync.identity.secretToken, 'new_session_secret_0123456789abcdef');
      expect(cloudSync.identity.nickname, 'MehmetFethioglu');
      expect(accountSvc.cachedStatus.isLinked(AuthProviderType.google), isTrue);
    });

    test('linkOrRestoreWithOAuth handles cancelled, linked, restored and unlink',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      var mode = 'linked';
      final mockClient = MockClient((req) async {
        if (req.url.path == '/v1/auth/oauth') {
          if (mode == 'linked') {
            return http.Response(
              jsonEncode({
                'status': 'linked',
                'playerId': req.headers['X-Cuhela-Player-Id'],
                'provider': 'google',
                'emailHint': 'm***@gmail.com',
                'linkedProviders': [
                  {'provider': 'google', 'emailHint': 'm***@gmail.com'},
                ],
              }),
              200,
            );
          }
          return http.Response(
            jsonEncode({
              'status': 'restored',
              'playerId': 'ch_google_owner_99',
              'secretToken': 'google_session_secret_0123456789ab',
              'nickname': 'Kâtip',
              'updatedAt': 1700000010000,
              'progress': PlayerProgress.initial().copyWith(coins: 420).toJson(),
              'provider': 'google',
              'emailHint': 'm***@gmail.com',
              'linkedProviders': [
                {'provider': 'google', 'emailHint': 'm***@gmail.com'},
              ],
            }),
            200,
          );
        }
        if (req.url.path == '/v1/auth/status') {
          return http.Response(
            jsonEncode({
              'hasRecoveryCode': false,
              'linkedProviders': [
                {'provider': 'google', 'emailHint': 'm***@gmail.com'},
              ],
            }),
            200,
          );
        }
        if (req.url.path == '/v1/auth/unlink') {
          return http.Response(
            jsonEncode({'status': 'unlinked', 'linkedProviders': []}),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });
      addTearDown(mockClient.close);

      final fakeOAuth = _FakeOAuthTokenProvider(
        const OAuthTokenFetchResult(cancelled: true),
      );
      final cloudSync = HttpCloudSyncService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudConfig: testConfig,
      );
      final accountSvc = HttpCloudAccountService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudSyncService: cloudSync,
        oauthTokenProvider: fakeOAuth,
        cloudConfig: testConfig,
      );

      final cancelledRes = await accountSvc.linkOrRestoreWithOAuth(
        AuthProviderType.google,
        PlayerProgress.initial(),
      );
      expect(cancelledRes.status, CloudAuthActionStatus.cancelled);

      fakeOAuth.result = const OAuthTokenFetchResult(idToken: 'fake.jwt.token_value');
      final linkedRes = await accountSvc.linkOrRestoreWithOAuth(
        AuthProviderType.google,
        PlayerProgress.initial(),
      );
      expect(linkedRes.status, CloudAuthActionStatus.linked);
      expect(linkedRes.emailHint, 'm***@gmail.com');

      final fetched = await accountSvc.fetchAccountStatus();
      expect(fetched.isLinked(AuthProviderType.google), isTrue);

      mode = 'restored';
      final restoredRes = await accountSvc.linkOrRestoreWithOAuth(
        AuthProviderType.google,
        PlayerProgress.initial(),
      );
      expect(restoredRes.status, CloudAuthActionStatus.restored);
      expect(cloudSync.identity.playerId, 'ch_google_owner_99');
      expect(restoredRes.restoredProgressJson?['coins'], 420);

      final unlinked = await accountSvc.unlinkProvider(AuthProviderType.google);
      expect(unlinked, isTrue);
      expect(accountSvc.cachedStatus.isLinked(AuthProviderType.google), isFalse);
    });
  });
}
