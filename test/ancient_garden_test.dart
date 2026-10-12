import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lugat/features/isometric_map/domain/models/ancient_garden_models.dart';
import 'package:lugat/features/isometric_map/providers/ancient_garden_provider.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  SharedPreferences.setMockInitialValues({});


  group('Ancient Garden - Domain Models Test', () {


    test('ConstructionItem progress calculation works correctly', () {
      final now = DateTime.now();
      final item = ConstructionItem(
        id: 'test_item_1',
        catalogId: 'olive_tree',
        localGridX: 2,
        localGridY: 2,
        sizeX: 2,
        sizeY: 2,
        startTime: now.subtract(const Duration(hours: 5)),
        totalDuration: const Duration(hours: 10),
      );

      expect(item.isConstructing, isTrue);
      expect(item.constructionProgress, closeTo(0.5, 0.05));
    });

    test('Speed boost reduces construction time correctly', () {
      final now = DateTime.now();
      final item = ConstructionItem(
        id: 'test_item_2',
        catalogId: 'olive_tree',
        localGridX: 2,
        localGridY: 2,
        sizeX: 2,
        sizeY: 2,
        startTime: now,
        totalDuration: const Duration(hours: 1),
        speedBoostMinutes: 60, // 60 minutes boost on a 1-hour item
      );

      expect(item.constructionProgress, 1.0);
      expect(item.isConstructing, isFalse);
    });

    test('Degradation State Machine follows GDD thresholds', () {
      final item = ConstructionItem(
        id: 'test_item_3',
        catalogId: 'scribe_hut',
        localGridX: 0,
        localGridY: 0,
        sizeX: 3,
        sizeY: 3,
        startTime: DateTime.now().subtract(const Duration(days: 2)),
        totalDuration: const Duration(hours: 1),
        healthPercentage: 1.0,
      );

      expect(item.degradationStage, DegradationStage.pristine);

      item.healthPercentage = 0.65;
      expect(item.degradationStage, DegradationStage.neglected);

      item.healthPercentage = 0.25;
      expect(item.degradationStage, DegradationStage.dilapidated);

      item.healthPercentage = 0.0;
      expect(item.degradationStage, DegradationStage.rubble);
    });

    test('"Öldürme, Uyut İlkesi" prevents health from dropping below 0.05', () {
      final item = ConstructionItem(
        id: 'test_item_4',
        catalogId: 'olive_tree',
        localGridX: 0,
        localGridY: 0,
        sizeX: 2,
        sizeY: 2,
        startTime: DateTime.now().subtract(const Duration(days: 30)),
        totalDuration: const Duration(hours: 1),
        healthPercentage: 1.0,
      );

      // Simulate 1 year of offline degradation
      item.updateDegradation(const Duration(days: 365));
      expect(item.healthPercentage, greaterThanOrEqualTo(0.05));
    });

    test('MapChunk occupancy check detects overlapping items', () {
      final chunk = MapChunk(
        chunkX: 0,
        chunkY: 0,
        title: 'Test Chunk',
        biomeType: 'lush_garden',
        isUnlocked: true,
        unlockCost: 0,
        requiredPuzzleCount: 0,
        placedItems: [
          ConstructionItem(
            id: 'item_a',
            catalogId: 'olive_tree',
            localGridX: 4,
            localGridY: 4,
            sizeX: 2,
            sizeY: 2,
            startTime: DateTime.now(),
            totalDuration: const Duration(hours: 1),
          ),
        ],
      );

      // Overlapping coordinates (4,4), (5,5)
      expect(chunk.isOccupied(4, 4, 2, 2), isTrue);
      expect(chunk.isOccupied(5, 5, 2, 2), isTrue);

      // Non-overlapping coordinates (0,0), (10,10)
      expect(chunk.isOccupied(0, 0, 2, 2), isFalse);
      expect(chunk.isOccupied(10, 10, 2, 2), isFalse);
    });

    test('Road category catalog items exist and have valid configuration', () {
      final roadItems = GardenCatalogItem.allItems.where((i) => i.category == ItemCategory.road).toList();
      expect(roadItems.length, greaterThanOrEqualTo(6));

      final cobblestone = GardenCatalogItem.findById('cobblestone_path');
      expect(cobblestone, isNotNull);
      expect(cobblestone!.category, ItemCategory.road);
      expect(cobblestone.sizeX, 1);
      expect(cobblestone.sizeY, 1);

      final marblePlaza = GardenCatalogItem.findById('marble_plaza');
      expect(marblePlaza, isNotNull);
      expect(marblePlaza!.category, ItemCategory.road);
      expect(marblePlaza.sizeX, 2);
      expect(marblePlaza.sizeY, 2);

      final grandFountain = GardenCatalogItem.findById('grand_fountain');
      expect(grandFountain, isNotNull);
      expect(grandFountain!.passiveCoinsPerHour, 15);
    });
  });

  group('Ancient Garden - State & Notifier Test', () {
    test('applyWordSolvedBoost grants coins and speed boost', () {
      final notifier = AncientGardenNotifier();
      final initialCoins = notifier.state.coins;
      final initialPuzzles = notifier.state.totalPuzzlesSolved;

      notifier.applyWordSolvedBoost(isCritical: false);

      expect(notifier.state.coins, initialCoins + 25);
      expect(notifier.state.totalPuzzlesSolved, initialPuzzles + 1);
      expect(notifier.state.isFrenzyActive, isFalse);
    });

    test('Critical word solve triggers 2X Frenzy mode', () {
      final notifier = AncientGardenNotifier();

      notifier.applyWordSolvedBoost(isCritical: true);

      expect(notifier.state.isFrenzyActive, isTrue);
      expect(notifier.state.frenzyRemainingSeconds, 3600);
    });

    test('Chunk unlock enforces neighbor adjacency and costs', () {
      final notifier = AncientGardenNotifier();

      // (1,0) is direct neighbor of (0,0) which is unlocked
      // Give enough coins and puzzles to test
      notifier.state = notifier.state.copyWith(
        coins: 10000,
        totalPuzzlesSolved: 100,
      );

      expect(notifier.canUnlockChunk(1, 0), isTrue);
      final unlocked = notifier.unlockChunk(1, 0);
      expect(unlocked, isTrue);
      expect(notifier.state.chunks['1,0']?.isUnlocked, isTrue);
    });

    test('Lumber Inc TransportCartEntity tracks world coordinates and speed', () {
      final cart = TransportCartEntity(
        id: 'test_cart',
        fromX: 0.0,
        fromY: 0.0,
        toX: 10.0,
        toY: 20.0,
        progress: 0.5,
      );

      expect(cart.currentWorldX, 5.0);
      expect(cart.currentWorldY, 10.0);
    });

    test('ConstructionItem bounceScale triggers damped spring on tap', () {
      final item = ConstructionItem(
        id: 'bounce_item',
        catalogId: 'olive_tree',
        localGridX: 0,
        localGridY: 0,
        sizeX: 2,
        sizeY: 2,
        startTime: DateTime.now(),
        totalDuration: const Duration(hours: 1),
      );

      expect(item.bounceScale, 1.0);

      item.lastTappedTime = DateTime.now();
      expect(item.bounceScale, greaterThan(1.0));
    });

    test('tapItem grants bonus coins and seeds with particle trigger', () {
      final notifier = AncientGardenNotifier();
      final initialCoins = notifier.state.coins;
      final initialSeeds = notifier.state.seeds;

      final reward = notifier.tapItem('0,0', 'starter_olive');
      expect(reward, isNotNull);
      expect(reward!['coins'], greaterThan(0));
      expect(reward['seeds'], greaterThan(0));

      expect(notifier.state.coins, initialCoins + reward['coins']!);
      expect(notifier.state.seeds, initialSeeds + reward['seeds']!);
    });

    test('Multi-road batch placement and cart waypoint recalculation', () {
      final notifier = AncientGardenNotifier();
      final roadItem = GardenCatalogItem.allItems.firstWhere((i) => i.id == 'ancient_stone_road');

      notifier.state = notifier.state.copyWith(coins: 1000, seeds: 100);

      // Start multi-road mode with 5 tiles
      notifier.startMultiRoadPlacement(roadItem, 5);
      expect(notifier.state.isMultiRoadMode, isTrue);
      expect(notifier.state.multiRoadTotalCount, 5);
      expect(notifier.state.multiRoadSelectedPoints, isEmpty);

      // Add points
      notifier.toggleMultiRoadPoint(1, 1);
      notifier.toggleMultiRoadPoint(1, 2);
      notifier.toggleMultiRoadPoint(1, 3);
      expect(notifier.state.multiRoadSelectedPoints.length, 3);

      // Toggle point again (removes it)
      notifier.toggleMultiRoadPoint(1, 3);
      expect(notifier.state.multiRoadSelectedPoints.length, 2);

      // Re-add and add another
      notifier.toggleMultiRoadPoint(1, 3);
      notifier.toggleMultiRoadPoint(2, 3);
      expect(notifier.state.multiRoadSelectedPoints.length, 4);

      // Confirm placement
      final initialCoins = notifier.state.coins;
      final success = notifier.confirmMultiRoadPlacement();
      expect(success, isTrue);
      expect(notifier.state.isMultiRoadMode, isFalse);
      expect(notifier.state.coins, initialCoins - roadItem.coinCost * 4);

      // Verify carts received waypoints
      final carts = notifier.state.transportCarts;
      expect(carts.isNotEmpty, isTrue);
      expect(carts.first.waypoints.length, greaterThanOrEqualTo(4));
    });
  });
}
