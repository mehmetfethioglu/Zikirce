import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lugat/core/providers/core_providers.dart';
import 'package:lugat/core/services/sound_service.dart';
import 'package:lugat/data/models/dictionary_entry.dart';
import 'package:lugat/data/models/puzzle_level.dart';
import 'package:lugat/data/repositories/dictionary_repository.dart';
import 'package:lugat/data/repositories/level_repository.dart';
import 'package:lugat/features/monetization/domain/monetization_models.dart';
import 'package:lugat/features/monetization/services/cuhela_monetization_service.dart';
import 'package:lugat/features/monetization/state/monetization_controller.dart';
import 'package:lugat/features/progress/state/progress_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _StubMonetizationService implements CuhelaMonetizationService {
  CuhelaEntitlementState stored = const CuhelaEntitlementState();
  bool shouldSucceed = true;

  @override
  Future<CuhelaEntitlementState> loadEntitlement() async => stored;

  @override
  Future<void> initializeStore({
    required void Function(CuhelaEntitlementState updated, int coinsGranted, String msg)
        onUpdate,
    required void Function(String message) onError,
  }) async {}

  @override
  Future<MonetizationActionResult> purchase(CuhelaPlanTier tier) async {
    if (!shouldSucceed) {
      return const MonetizationActionResult(success: false, message: 'Hata');
    }
    if (tier.isConsumable) {
      return const MonetizationActionResult(
        success: true,
        message: '+500 Akçe eklendi',
        coinsGranted: 500,
      );
    }
    stored = stored.copyWith(
      isPlusActive: true,
      activePlanId: tier.sku,
      purchasedSkus: {...stored.purchasedSkus, tier.sku},
    );
    return MonetizationActionResult(
      success: true,
      message: '${tier.title} aktif',
      entitlement: stored,
    );
  }

  @override
  Future<MonetizationActionResult> restorePurchases() async {
    return MonetizationActionResult(
      success: stored.isPlusActive,
      message: stored.isPlusActive ? 'Geri yüklendi' : 'Kayıt yok',
      entitlement: stored,
    );
  }

  @override
  String localizedPriceFor(CuhelaPlanTier tier) => tier.fallbackPrice;

  @override
  void dispose() {}
}

class _DummyLevelRepo implements LevelRepository {
  @override
  int get corpusVersion => 4;
  @override
  Future<void> ensureLoaded() async {}
  @override
  Future<void> reloadFromCache() async {}
  @override
  PuzzleLevel getDailyLevel(DateTime date) => throw UnimplementedError();
  @override
  PuzzleLevel getLevel(int id) => throw UnimplementedError();
  @override
  List<PuzzleLevel> get levels => const [];
  @override
  List<PuzzleLevel> levelsInPack(String packId) => const [];
  @override
  QuotePack? packById(String id) => null;
  @override
  List<QuotePack> get packs => const [];
}

class _DummyDictRepo implements DictionaryRepository {
  @override
  Future<void> ensureLoaded() async {}
  @override
  List<DictionaryEntry> entriesStartingWith(String normalizedLetter) =>
      const [];
  @override
  DictionaryEntry? lookup(String normalizedKey) => null;
  @override
  List<DictionaryEntry> getAll({int limit = 200}) => const [];
  @override
  List<DictionaryEntry> search(String query, {int limit = 100}) => const [];
  @override
  List<DictionaryEntry> getRandomDistractors(String excludeKey, int count) =>
      const [];
  @override
  List<DictionaryEntry> findRelated(DictionaryEntry entry, {int limit = 4}) =>
      const [];
  @override
  int get totalCount => 0;
}

void main() {
  test('StoreCuhelaMonetizationService seals entitlement with SHA-256 and rejects tampered vault',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final service = StoreCuhelaMonetizationService(sharedPreferences: prefs);

    const ent = CuhelaEntitlementState(
      isPlusActive: true,
      activePlanId: 'cuhela_plus_yearly',
      purchasedSkus: {'cuhela_plus_yearly'},
      updatedAtEpochMs: 123456,
    );
    await service.saveEntitlement(ent);

    final loaded = await service.loadEntitlement();
    expect(loaded.isPlusActive, isTrue);
    expect(loaded.activePlanId, 'cuhela_plus_yearly');

    // Tamper with payload without updating signature
    await prefs.setString(
      StoreCuhelaMonetizationService.vaultPrefsKey,
      jsonEncode({
        'payload': jsonEncode(const CuhelaEntitlementState(isPlusActive: true).toJson()),
        'sig': 'deadbeef',
      }),
    );
    final tampered = await service.loadEntitlement();
    expect(tampered.isPlusActive, isFalse);
  });

  test('MonetizationController grants coins for akcePack500 and activates Plus',
      () async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    final stub = _StubMonetizationService();

    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        levelRepositoryProvider.overrideWithValue(_DummyLevelRepo()),
        dictionaryRepositoryProvider.overrideWithValue(_DummyDictRepo()),
        soundServiceProvider.overrideWithValue(const NoopSoundService()),
        monetizationServiceProvider.overrideWithValue(stub),
      ],
    );
    addTearDown(container.dispose);

    await container.read(progressControllerProvider.notifier).init();
    final startCoins = container.read(progressControllerProvider).progress.coins;

    final monCtrl = container.read(monetizationControllerProvider.notifier);
    await monCtrl.init();

    await monCtrl.purchase(CuhelaPlanTier.akcePack500);
    expect(
      container.read(progressControllerProvider).progress.coins,
      startCoins + 500,
    );

    await monCtrl.purchase(CuhelaPlanTier.lifetime);
    expect(
      container.read(monetizationControllerProvider).entitlement.isPlusActive,
      isTrue,
    );
  });
}
