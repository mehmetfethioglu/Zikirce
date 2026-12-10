import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lugat/core/config/cloud_config.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/deep_link_service.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/core/services/turkish_letter_audio.dart';
import 'package:lugat/core/services/voice_narration_service.dart';
import 'package:lugat/core/theme/app_theme.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/player_progress.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/data/repositories/progress_repository.dart';
import 'package:lugat/data/services/cloud_sync_service.dart';
import 'package:lugat/data/services/http_cloud_account_service.dart';
import 'package:lugat/data/services/oauth_token_provider.dart';
import 'package:lugat/features/daily_challenge/presentation/screens/daily_challenge_screen.dart';
import 'package:lugat/features/navigation/deep_link_gate.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _FakeDeepLinkService implements DeepLinkService {
  _FakeDeepLinkService({this.initialLink});

  final String? initialLink;
  final StreamController<String> _controller = StreamController<String>.broadcast();

  void emit(String link) {
    _controller.add(link);
  }

  @override
  Future<String?> getInitialLink() async => initialLink;

  @override
  Stream<String> get links => _controller.stream;

  @override
  void dispose() {
    unawaited(_controller.close());
  }
}

class _StubLevelRepo implements LevelRepository {
  @override
  int get corpusVersion => 4;

  @override
  Future<void> ensureLoaded() async {}

  @override
  Future<void> reloadFromCache() async {}

  @override
  List<QuotePack> get packs => const [];

  @override
  List<PuzzleLevel> get levels => const [];

  @override
  List<PuzzleLevel> levelsInPack(String packId) => const [];

  @override
  QuotePack? packById(String id) => null;

  @override
  PuzzleLevel getDailyLevel(DateTime date) => throw UnimplementedError();

  @override
  PuzzleLevel getLevel(int id) => throw UnimplementedError();
}

class _FullAlphabetStubDict implements DictionaryRepository {
  @override
  Future<void> ensureLoaded() async {}

  @override
  int get totalCount => 27;

  @override
  DictionaryEntry? lookup(String normalizedKey) => null;

  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => const [];

  @override
  List<DictionaryEntry> getAll({int limit = 200}) => const [];

  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];

  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      const [];

  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) {
    return [
      DictionaryEntry(
        key: '${normalizedLetter}KELIME',
        display: '${normalizedLetter}kelime',
        clue: 'Örnek tanım',
        meaning: 'Örnek tanım',
        tier: 1,
      ),
    ];
  }
}

void main() {
  const testConfig = CloudConfig(apiBaseUrl: 'https://cuhela-test.example.com');

  group('HttpCloudAccountService.deleteAccount', () {
    test('deletes account on 200, resets local identity, and clears status cache',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      String? capturedMethod;
      String? capturedPath;
      String? capturedPlayerId;

      final mockClient = MockClient((req) async {
        capturedMethod = req.method;
        capturedPath = req.url.path;
        capturedPlayerId = req.headers['X-Cuhela-Player-Id'];
        if (req.method == 'POST' && req.url.path == '/v1/auth/recovery-code') {
          return http.Response(
            jsonEncode({'recoveryCode': 'CH-AAAA-BBBB-CCCC', 'createdAt': 1000}),
            200,
          );
        }
        if (req.method == 'DELETE' && req.url.path == '/v1/account') {
          return http.Response(jsonEncode({'status': 'deleted'}), 200);
        }
        return http.Response('Not Found', 404);
      });
      addTearDown(mockClient.close);

      final cloudSync = HttpCloudSyncService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudConfig: testConfig,
      );
      final oldIdentity = cloudSync.identity;

      final accountSvc = HttpCloudAccountService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudSyncService: cloudSync,
        oauthTokenProvider: const NoopOAuthTokenProvider(),
        cloudConfig: testConfig,
      );

      final codeRes = await accountSvc.generateRecoveryCode(PlayerProgress.initial());
      expect(codeRes.isSuccess, isTrue);
      expect(accountSvc.cachedStatus.hasRecoveryCode, isTrue);

      final delRes = await accountSvc.deleteAccount();
      expect(delRes.ok, isTrue);
      expect(capturedMethod, 'DELETE');
      expect(capturedPath, '/v1/account');
      expect(capturedPlayerId, oldIdentity.playerId);

      expect(accountSvc.cachedStatus.hasRecoveryCode, isFalse);
      expect(accountSvc.cachedStatus.linkedProviders, isEmpty);
      expect(cloudSync.identity.playerId, isNot(oldIdentity.playerId));
      expect(cloudSync.identity.secretToken, isNot(oldIdentity.secretToken));
    });

    test('preserves local identity when server fails deletion (500)', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();

      final mockClient = MockClient((req) async {
        return http.Response(
          jsonEncode({'error': {'code': 'INTERNAL', 'message': 'Hata'}}),
          500,
        );
      });
      addTearDown(mockClient.close);

      final cloudSync = HttpCloudSyncService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudConfig: testConfig,
      );
      final oldId = cloudSync.identity.playerId;

      final accountSvc = HttpCloudAccountService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudSyncService: cloudSync,
        oauthTokenProvider: const NoopOAuthTokenProvider(),
        cloudConfig: testConfig,
      );

      final delRes = await accountSvc.deleteAccount();
      expect(delRes.ok, isFalse);
      expect(cloudSync.identity.playerId, oldId);
    });
  });

  group('DeepLinkGate', () {
    testWidgets(
        'opens DailyChallengeScreen for initial cuhela:// link and deduplicates rapid repeats',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await SharedPreferencesProgressRepository(prefs).saveProgress(
        PlayerProgress.initial().copyWith(hasSeenOnboarding: true),
      );
      final fakeLinks = _FakeDeepLinkService(
        initialLink: 'cuhela://challenge/20261204-1-320',
      );
      addTearDown(fakeLinks.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(prefs),
            deepLinkServiceProvider.overrideWithValue(fakeLinks),
            soundServiceProvider.overrideWithValue(const NoopSoundService()),
            voiceNarrationServiceProvider
                .overrideWithValue(const NoopVoiceNarrationService()),
            cloudSyncServiceProvider.overrideWithValue(const NoopCloudSyncService()),
            levelRepositoryProvider.overrideWithValue(_StubLevelRepo()),
            dictionaryRepositoryProvider
                .overrideWithValue(_FullAlphabetStubDict()),
            bootstrapProvider.overrideWith((ref) async {}),
          ],
          child: MaterialApp(
            theme: AppTheme.light(),
            home: const DeepLinkGate(
              child: Scaffold(body: Text('Ana Ekran')),
            ),
          ),
        ),
      );

      await tester.pump();
      await tester.pump(const Duration(milliseconds: 400));

      expect(find.byType(DailyChallengeScreen), findsOneWidget);

      // Emitting the exact same link immediately must be deduplicated
      fakeLinks.emit('cuhela://challenge/20261204-1-320');
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.byType(DailyChallengeScreen), findsOneWidget);

      // Ensure progressControllerProvider stays mounted cleanly
      final container = ProviderScope.containerOf(
        tester.element(find.byType(DailyChallengeScreen)),
      );
      expect(container.read(progressControllerProvider).progress.hasSeenOnboarding,
          isTrue);

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
    });
  });

  group('CloudVoiceNarrationService LRU cache', () {
    test('evicts oldest m4a clips beyond maxCacheBytes and clears on clearCache',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('cuhela_voice_lru_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final payload = List<int>.filled(100, 7);
      final mockClient = MockClient((req) async {
        return http.Response.bytes(payload, 200);
      });
      addTearDown(mockClient.close);

      final service = CloudVoiceNarrationService(
        httpClient: mockClient,
        cloudConfig: testConfig,
        cacheDirResolver: () async => tempDir,
        maxCacheBytes: 220,
        pruneEveryNWrites: 1,
        customPlayer: (source, {required bool waitComplete}) async {},
      );
      addTearDown(service.dispose);

      await service.playClip('ALEM', VoiceClipKind.word);
      await Future<void>.delayed(const Duration(milliseconds: 25));
      await service.playClip('BEREKET', VoiceClipKind.word);
      await Future<void>.delayed(const Duration(milliseconds: 25));
      await service.playClip('CEMAL', VoiceClipKind.word);

      final audioRoot =
          Directory('${tempDir.path}${Platform.pathSeparator}$voiceAudioCacheFolder');
      final files = await audioRoot
          .list(recursive: true)
          .where((e) => e is File && e.path.endsWith('.m4a'))
          .cast<File>()
          .toList();
      final totalBytes = files.fold<int>(0, (s, f) => s + f.lengthSync());
      expect(totalBytes, lessThanOrEqualTo(220));
      expect(files.length, 2);
      expect(
        files.any((f) => f.path.contains('cemal_')),
        isTrue,
      );

      await service.clearCache();
      expect(await audioRoot.exists(), isFalse);
    });
  });
}
