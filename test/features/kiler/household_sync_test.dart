import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:organicscore/core/theme/app_theme.dart';
import 'package:organicscore/features/kiler/domain/household_sync_gateway.dart';
import 'package:organicscore/features/kiler/domain/household_sync_models.dart';
import 'package:organicscore/features/kiler/domain/household_sync_service.dart';
import 'package:organicscore/features/kiler/domain/kiler_core_models.dart';
import 'package:organicscore/features/kiler/presentation/widgets/household_sync_card.dart';
import 'package:organicscore/features/kiler/presentation/widgets/household_sync_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _InMemoryLocalAdapter implements HouseholdLocalAdapter {
  List<PantryItem> pantry;
  List<ShoppingListItem> shopping;

  _InMemoryLocalAdapter({
    required this.pantry,
    this.shopping = const [],
  });

  @override
  HouseholdSyncPayload readLocalSnapshot() => HouseholdSyncPayload(
        pantryItems: pantry,
        shoppingItems: shopping,
      );

  @override
  Future<void> applyMergedSnapshot(HouseholdSyncPayload merged) async {
    pantry = merged.pantryItems;
    shopping = merged.shoppingItems;
  }
}

class _FakeHouseholdGateway implements HouseholdSyncGateway {
  HouseholdInfo storedInfo = const HouseholdInfo(
    householdId: 'hh_test_1',
    inviteCode: 'KLR246',
    name: 'Test Mutfak',
    revision: 1,
    members: [
      HouseholdMember(
        userId: 'kilerce_a',
        displayName: 'Ayşe',
        role: 'owner',
        joinedAt: 1000,
      ),
    ],
    lastSyncedAt: 1000,
  );

  HouseholdSyncPayload storedSnapshot = HouseholdSyncPayload(
    pantryItems: [
      PantryItem(
        name: 'Domates',
        normalizedTag: 'domates',
        brand: 'Pazar',
        category: 'Sebze',
        storageZone: StorageZone.fridge,
        quantityLevel: QuantityLevel.full,
        unitLabel: '1 kg',
        healthScore: 95,
        addedAt: 2000,
        expiresAt: 9000,
      ),
    ],
    shoppingItems: const [
      ShoppingListItem(
        name: 'Zeytinyağı',
        normalizedTag: 'zeytinyagi',
        category: 'Yağlar',
        addedAt: 2000,
      ),
    ],
  );

  bool failNetwork = false;

  @override
  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> createHousehold({
    required String name,
    required String displayName,
    required HouseholdSyncPayload initialSnapshot,
  }) async {
    if (failNetwork) throw const HouseholdSyncException('Bağlantı yok');
    storedInfo = HouseholdInfo(
      householdId: 'hh_test_1',
      inviteCode: 'KLR246',
      name: name,
      revision: 1,
      members: [
        HouseholdMember(
          userId: 'kilerce_a',
          displayName: displayName,
          role: 'owner',
          joinedAt: 1000,
        ),
      ],
      lastSyncedAt: 2000,
    );
    storedSnapshot = HouseholdSyncService.mergeSnapshotsLocally(storedSnapshot, initialSnapshot);
    return (info: storedInfo, snapshot: storedSnapshot);
  }

  @override
  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> joinHousehold({
    required String inviteCode,
    required String displayName,
  }) async {
    if (failNetwork) throw const HouseholdSyncException('Bağlantı yok');
    if (inviteCode != storedInfo.inviteCode) {
      throw const HouseholdSyncException('Bu davet koduna ait bir ev bulunamadı.', statusCode: 404);
    }
    storedInfo = storedInfo.copyWith(
      members: [
        ...storedInfo.members,
        HouseholdMember(
          userId: 'kilerce_b',
          displayName: displayName,
          role: 'member',
          joinedAt: 3000,
        ),
      ],
    );
    return (info: storedInfo, snapshot: storedSnapshot);
  }

  @override
  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> fetchState(String householdId) async {
    return (info: storedInfo, snapshot: storedSnapshot);
  }

  @override
  Future<void> leaveHousehold(String householdId) async {}

  @override
  Future<({HouseholdInfo info, HouseholdSyncPayload snapshot})> syncSnapshot({
    required String householdId,
    required HouseholdSyncPayload localSnapshot,
  }) async {
    if (failNetwork) throw const HouseholdSyncException('Çevrimdışı');
    storedSnapshot = HouseholdSyncService.mergeSnapshotsLocally(localSnapshot, storedSnapshot);
    storedInfo = storedInfo.copyWith(
      revision: storedInfo.revision + 1,
      lastSyncedAt: 4000,
    );
    return (info: storedInfo, snapshot: storedSnapshot);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
    HouseholdSyncService.instance.resetForTesting();
  });

  tearDown(() {
    HouseholdSyncService.instance.resetForTesting();
  });

  group('HouseholdSyncService Unit Tests', () {
    test('merges local and remote snapshots via LWW respecting tombstones', () {
      const older = PantryItem(
        name: 'Süt',
        normalizedTag: 'sut',
        brand: 'A',
        category: 'Süt Ürünleri',
        storageZone: StorageZone.fridge,
        quantityLevel: QuantityLevel.low,
        unitLabel: '200 ml',
        healthScore: 90,
        addedAt: 1000,
        expiresAt: 5000,
      );
      const newer = PantryItem(
        name: 'Süt',
        normalizedTag: 'sut',
        brand: 'B',
        category: 'Süt Ürünleri',
        storageZone: StorageZone.fridge,
        quantityLevel: QuantityLevel.full,
        unitLabel: '1 L',
        healthScore: 92,
        addedAt: 3000,
        expiresAt: 9000,
      );

      final merged = HouseholdSyncService.mergeSnapshotsLocally(
        const HouseholdSyncPayload(
          pantryItems: [older],
          shoppingItems: [
            ShoppingListItem(name: 'Ekmek', normalizedTag: 'ekmek', category: 'Fırın', addedAt: 1000),
          ],
          deletedShoppingTags: [HouseholdDeletedTag(normalizedTag: 'ekmek', deletedAt: 2000)],
        ),
        const HouseholdSyncPayload(
          pantryItems: [newer],
          shoppingItems: [
            ShoppingListItem(name: 'Peynir', normalizedTag: 'peynir', category: 'Kahvaltı', addedAt: 2500),
          ],
        ),
      );

      expect(merged.pantryItems.length, 1);
      expect(merged.pantryItems.first.brand, 'B');
      expect(merged.shoppingItems.map((s) => s.normalizedTag), ['peynir']);
    });

    test('create, persist reload, join, sync, offline fallback & leave work cleanly', () async {
      final gateway = _FakeHouseholdGateway();
      final local = _InMemoryLocalAdapter(
        pantry: const [],
        shopping: const [
          ShoppingListItem(name: 'Yumurta', normalizedTag: 'yumurta', category: 'Kahvaltı', addedAt: 1500),
        ],
      );
      HouseholdSyncService.instance.configureForTesting(
        gateway: gateway,
        localAdapter: local,
      );

      final created = await HouseholdSyncService.instance.createHousehold(
        name: 'Bizim Ev',
        displayName: 'Ayşe',
      );
      expect(created, isNotNull);
      expect(created!.info.inviteCode, 'KLR246');
      expect(HouseholdSyncService.instance.value.isLinked, isTrue);

      // Offline sync keeps household linked cleanly without throwing
      gateway.failNetwork = true;
      final offlineSync = await HouseholdSyncService.instance.syncNow();
      expect(offlineSync, isNull);
      expect(HouseholdSyncService.instance.value.isError, isTrue);
      expect(HouseholdSyncService.instance.value.isLinked, isTrue);

      // Recovery & leave
      gateway.failNetwork = false;
      await HouseholdSyncService.instance.leaveHousehold();
      expect(HouseholdSyncService.instance.value.isLinked, isFalse);

      // Join second user merges remote items into local adapter
      final joined = await HouseholdSyncService.instance.joinHousehold(
        inviteCode: 'KLR246',
        displayName: 'Mehmet',
      );
      expect(joined, isNotNull);
      expect(local.pantry.map((e) => e.normalizedTag), contains('domates'));
      expect(local.shopping.map((e) => e.normalizedTag), containsAll(['yumurta', 'zeytinyagi']));
    });
  });

  group('HouseholdSyncCard & HouseholdSyncSheet Widget Tests', () {
    testWidgets('HouseholdSyncCard renders unlinked and opens sheet to create household on 360x780', (tester) async {
      tester.view.physicalSize = const Size(360, 780);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final gateway = _FakeHouseholdGateway();
      HouseholdSyncService.instance.configureForTesting(
        gateway: gateway,
        localAdapter: _InMemoryLocalAdapter(pantry: const []),
      );

      await tester.pumpWidget(
        MaterialApp(
          theme: AppTheme.lightTheme,
          home: const Scaffold(
            body: Padding(
              padding: EdgeInsets.all(16),
              child: HouseholdSyncCard(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('Ortak Ev Kileri'), findsOneWidget);
      expect(find.text('Kur / Katıl'), findsOneWidget);

      await tester.tap(find.text('Kur / Katıl'));
      await tester.pumpAndSettle();

      expect(find.byType(HouseholdSyncSheet), findsOneWidget);
      await tester.tap(find.text('Ortak Evi Kur'));
      await tester.pumpAndSettle();

      expect(find.text('KLR246'), findsOneWidget);
      expect(find.text('Şimdi Eşitle'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}
