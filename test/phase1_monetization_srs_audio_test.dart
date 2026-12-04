import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:lugat/core/config/cloud_config.dart';
import 'package:lugat/core/services/offline_audio_pack_service.dart';
import 'package:lugat/core/services/voice_narration_service.dart';
import 'package:lugat/data/services/cloud_sync_service.dart';
import 'package:lugat/features/dictionary/data/srs_repository.dart';
import 'package:lugat/features/dictionary/domain/srs_engine.dart';
import 'package:lugat/features/monetization/domain/monetization_models.dart';
import 'package:lugat/features/monetization/services/cloud_entitlement_client.dart';
import 'package:lugat/features/monetization/services/cuhela_monetization_service.dart';
import 'package:lugat/features/monetization/services/rewarded_bonus_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  const testConfig = CloudConfig(apiBaseUrl: 'https://cuhela-test.example.com');

  group('Entitlement expiration & cloud client', () {
    test(
        'StoreCuhelaMonetizationService expires past-due monthly Plus and keeps lifetime active',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final service = StoreCuhelaMonetizationService(sharedPreferences: prefs);

      final pastMs = DateTime.now().millisecondsSinceEpoch - 60000;
      await service.saveEntitlement(
        CuhelaEntitlementState(
          isPlusActive: true,
          activePlanId: 'cuhela_plus_monthly',
          purchasedSkus: const {'cuhela_plus_monthly'},
          expiresAtEpochMs: pastMs,
          updatedAtEpochMs: pastMs - 100000,
        ),
      );

      final loadedExpired = await service.loadEntitlement();
      expect(loadedExpired.isPlusActive, isFalse);
      expect(loadedExpired.activePlanId, isNull);

      await service.saveEntitlement(
        const CuhelaEntitlementState(
          isPlusActive: true,
          activePlanId: 'cuhela_plus_lifetime',
          purchasedSkus: {'cuhela_plus_lifetime'},
          expiresAtEpochMs: null,
          updatedAtEpochMs: 1000,
        ),
      );
      final loadedLife = await service.loadEntitlement();
      expect(loadedLife.isPlusActive, isTrue);
      expect(loadedLife.activePlanId, 'cuhela_plus_lifetime');
    });

    test('HttpCloudEntitlementClient parses verifyPurchase and fetchEntitlement',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final futureMs = DateTime.now().millisecondsSinceEpoch + 86400000 * 30;

      final mockClient = MockClient((req) async {
        if (req.method == 'POST' && req.url.path == '/v1/entitlement/verify') {
          return http.Response(
            jsonEncode({
              'isPlusActive': true,
              'activePlanId': 'cuhela_plus_monthly',
              'expiresAt': futureMs,
              'verifiedSource': 'store_receipt_pending',
              'updatedAt': 1000,
            }),
            200,
          );
        }
        if (req.method == 'GET' && req.url.path == '/v1/entitlement') {
          return http.Response(
            jsonEncode({
              'isPlusActive': true,
              'activePlanId': 'cuhela_plus_monthly',
              'expiresAt': futureMs,
              'verifiedSource': 'store_receipt_pending',
              'updatedAt': 1000,
            }),
            200,
          );
        }
        return http.Response('Not Found', 404);
      });
      addTearDown(mockClient.close);

      final sync = HttpCloudSyncService(
        sharedPreferences: prefs,
        httpClient: mockClient,
        cloudConfig: testConfig,
      );
      final client = HttpCloudEntitlementClient(
        httpClient: mockClient,
        cloudSyncService: sync,
        cloudConfig: testConfig,
      );

      final verified = await client.verifyPurchase(
        sku: 'cuhela_plus_monthly',
        platform: 'android',
        verificationData: 'gp_tok_1234',
      );
      expect(verified, isNotNull);
      expect(verified!.isPlusActive, isTrue);
      expect(verified.expiresAtEpochMs, futureMs);

      final fetched = await client.fetchEntitlement();
      expect(fetched, isNotNull);
      expect(fetched!.activePlanId, 'cuhela_plus_monthly');
    });
  });

  group('SM-2 SrsEngine & SrsRepository', () {
    test('advances intervals 1 -> 6 -> scaled and resets on wrong answer', () {
      const now = 1_700_000_000_000;
      var card = const SrsCardState(wordKey: 'HİKMET');

      card = SrsEngine.review(card, correct: true, nowMs: now);
      expect(card.repetitions, 1);
      expect(card.intervalDays, 1);

      card = SrsEngine.review(card, correct: true, nowMs: now + SrsEngine.dayMs);
      expect(card.repetitions, 2);
      expect(card.intervalDays, 6);

      card = SrsEngine.review(
        card,
        correct: true,
        nowMs: now + 7 * SrsEngine.dayMs,
      );
      expect(card.repetitions, 3);
      expect(card.intervalDays, greaterThan(6));

      card = SrsEngine.review(
        card,
        correct: false,
        nowMs: now + 10 * SrsEngine.dayMs,
      );
      expect(card.repetitions, 0);
      expect(card.intervalDays, 1);
      expect(card.lapses, 1);
    });

    test('selectDueWordKeys prioritizes overdue/lapsed words and persists via SrsRepository',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = SrsRepository(prefs);
      const now = 1_700_000_000_000;

      await repo.recordAnswer('KELAM', correct: false, nowMs: now - 2 * SrsEngine.dayMs);
      await repo.recordAnswer('NUR', correct: true, nowMs: now);

      final cards = repo.loadCards();
      final picked = SrsEngine.selectDueWordKeys(
        ['NUR', 'KELAM', 'YENI'],
        cards,
        nowMs: now,
        limit: 3,
      );
      expect(picked, ['KELAM', 'YENI', 'NUR']);
      expect(SrsEngine.countDueWords(['NUR', 'KELAM', 'YENI'], cards, nowMs: now), 2);

      await repo.clearAll();
      expect(repo.loadCards(), isEmpty);
    });
  });

  group('OfflineAudioPackService & Tiered Atelier Gift', () {
    test('downloads deduplicated words, measures cache bytes, and clears cache',
        () async {
      final tempDir = await Directory.systemTemp.createTemp('cuhela_pack_dl_');
      addTearDown(() async {
        if (await tempDir.exists()) await tempDir.delete(recursive: true);
      });

      final payload = List<int>.filled(64, 3);
      final mockClient = MockClient((req) async => http.Response.bytes(payload, 200));
      addTearDown(mockClient.close);

      final voice = CloudVoiceNarrationService(
        httpClient: mockClient,
        cloudConfig: testConfig,
        cacheDirResolver: () async => tempDir,
        customPlayer: (source, {required bool waitComplete}) async {},
      );
      addTearDown(voice.dispose);

      final packSvc = OfflineAudioPackService(
        voiceService: voice,
        cacheDirResolver: () async => tempDir,
      );

      final progressSteps = <(int, int)>[];
      final count = await packSvc.downloadWords(
        ['ALEM', 'ALEM', 'BEREKET'],
        onProgress: (d, t) => progressSteps.add((d, t)),
      );
      expect(count, 2);
      expect(progressSteps.last, (2, 2));

      // Each word prefetches both meaning + word clip => 4 files * 64 bytes = 256 bytes
      final bytes = await packSvc.measureCacheBytes();
      expect(bytes, 256);

      await packSvc.clearCache();
      expect(await packSvc.measureCacheBytes(), 0);
    });

    test('RewardedBonusService enforces 1/day for free and 3/day for Plus in Atelier',
        () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final svc = RewardedBonusService(sharedPreferences: prefs);
      const dateKey = '2026-12-04';

      expect(RewardedBonusService.atelierGiftAmount(isPlusActive: false), 15);
      expect(RewardedBonusService.atelierGiftAmount(isPlusActive: true), 30);

      expect(await svc.claimAtelierGift(dateKey: dateKey, isPlusActive: false), isTrue);
      expect(await svc.claimAtelierGift(dateKey: dateKey, isPlusActive: false), isFalse);
      expect(svc.remainingAtelierClaimsToday(dateKey, isPlusActive: false), 0);

      // Plus unlocks up to 3 total claims on the same day
      expect(svc.remainingAtelierClaimsToday(dateKey, isPlusActive: true), 2);
      expect(await svc.claimAtelierGift(dateKey: dateKey, isPlusActive: true), isTrue);
      expect(await svc.claimAtelierGift(dateKey: dateKey, isPlusActive: true), isTrue);
      expect(await svc.claimAtelierGift(dateKey: dateKey, isPlusActive: true), isFalse);
    });
  });
}
