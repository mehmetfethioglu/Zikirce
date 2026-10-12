import 'dart:async';
import 'dart:convert';
import 'dart:math';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:lugat/features/isometric_map/domain/models/ancient_garden_models.dart';

class AncientGardenState {
  final Map<String, MapChunk> chunks;
  final int coins;
  final int seeds;
  final int totalPuzzlesSolved;
  final List<WorkerEntity> workers;
  final int maxWorkers;
  final List<TransportCartEntity> transportCarts;
  final String selectedChunkKey;
  final String? selectedItemId;
  final bool isFrenzyActive;
  final int frenzyRemainingSeconds;
  final int offlineRewardCoins;
  final List<String> offlineCompletedItems;
  final bool showOfflineModal;
  final bool isPlacementMode;
  final GardenCatalogItem? placementItem;
  final int placementGridX;
  final int placementGridY;
  final bool isMultiRoadMode;
  final GardenCatalogItem? multiRoadItem;
  final int multiRoadTotalCount;
  final List<Point<int>> multiRoadSelectedPoints;
  final bool isZoomedOut;
  final bool isFullScreen3D;
  final DateTime lastTickTime;
  final int wordSolveBoostTrigger; // Increments to trigger particle animation

  AncientGardenState({
    required this.chunks,
    this.coins = 500,
    this.seeds = 50,
    this.totalPuzzlesSolved = 0,
    required this.workers,
    this.maxWorkers = 2,
    List<TransportCartEntity>? transportCarts,
    this.selectedChunkKey = '0,0',
    this.selectedItemId,
    this.isFrenzyActive = false,
    this.frenzyRemainingSeconds = 0,
    this.offlineRewardCoins = 0,
    this.offlineCompletedItems = const [],
    this.showOfflineModal = false,
    this.isPlacementMode = false,
    this.placementItem,
    this.placementGridX = 10,
    this.placementGridY = 10,
    this.isMultiRoadMode = false,
    this.multiRoadItem,
    this.multiRoadTotalCount = 0,
    List<Point<int>>? multiRoadSelectedPoints,
    this.isZoomedOut = false,
    this.isFullScreen3D = false,
    DateTime? lastTickTime,
    this.wordSolveBoostTrigger = 0,
  })  : transportCarts = transportCarts ?? const [],
        multiRoadSelectedPoints = multiRoadSelectedPoints ?? const [],
        lastTickTime = lastTickTime ?? DateTime.now();

  MapChunk? get selectedChunk => chunks[selectedChunkKey] ?? chunks['0,0'];

  int get idleWorkersCount => workers.where((w) => w.status == WorkerStatus.idle).length;

  int get totalConstructingCount {
    int count = 0;
    for (final chunk in chunks.values) {
      if (chunk.isUnlocked) {
        count += chunk.placedItems.where((i) => i.isConstructing).length;
      }
    }
    return count;
  }

  int get totalPassiveCoinsPerHour {
    int total = 0;
    for (final chunk in chunks.values) {
      if (chunk.isUnlocked) {
        for (final item in chunk.placedItems) {
          if (!item.isConstructing) {
            final cat = item.catalogItem;
            if (cat != null) {
              double multiplier = 1.0;
              if (item.degradationStage == DegradationStage.neglected) {
                multiplier = 0.5;
              } else if (item.degradationStage != DegradationStage.pristine) {
                multiplier = 0.0;
              }
              total += (cat.passiveCoinsPerHour * multiplier).round();
            }
          }
        }
      }
    }
    return total;
  }

  AncientGardenState copyWith({
    Map<String, MapChunk>? chunks,
    int? coins,
    int? seeds,
    int? totalPuzzlesSolved,
    List<WorkerEntity>? workers,
    int? maxWorkers,
    List<TransportCartEntity>? transportCarts,
    String? selectedChunkKey,
    String? selectedItemId,
    bool? isFrenzyActive,
    int? frenzyRemainingSeconds,
    int? offlineRewardCoins,
    List<String>? offlineCompletedItems,
    bool? showOfflineModal,
    bool? isPlacementMode,
    GardenCatalogItem? placementItem,
    int? placementGridX,
    int? placementGridY,
    bool? isMultiRoadMode,
    GardenCatalogItem? multiRoadItem,
    int? multiRoadTotalCount,
    List<Point<int>>? multiRoadSelectedPoints,
    bool? isZoomedOut,
    bool? isFullScreen3D,
    DateTime? lastTickTime,
    int? wordSolveBoostTrigger,
  }) {
    return AncientGardenState(
      chunks: chunks ?? this.chunks,
      coins: coins ?? this.coins,
      seeds: seeds ?? this.seeds,
      totalPuzzlesSolved: totalPuzzlesSolved ?? this.totalPuzzlesSolved,
      workers: workers ?? this.workers,
      maxWorkers: maxWorkers ?? this.maxWorkers,
      transportCarts: transportCarts ?? this.transportCarts,
      selectedChunkKey: selectedChunkKey ?? this.selectedChunkKey,
      selectedItemId: selectedItemId ?? this.selectedItemId,
      isFrenzyActive: isFrenzyActive ?? this.isFrenzyActive,
      frenzyRemainingSeconds: frenzyRemainingSeconds ?? this.frenzyRemainingSeconds,
      offlineRewardCoins: offlineRewardCoins ?? this.offlineRewardCoins,
      offlineCompletedItems: offlineCompletedItems ?? this.offlineCompletedItems,
      showOfflineModal: showOfflineModal ?? this.showOfflineModal,
      isPlacementMode: isPlacementMode ?? this.isPlacementMode,
      placementItem: placementItem ?? this.placementItem,
      placementGridX: placementGridX ?? this.placementGridX,
      placementGridY: placementGridY ?? this.placementGridY,
      isMultiRoadMode: isMultiRoadMode ?? this.isMultiRoadMode,
      multiRoadItem: multiRoadItem ?? this.multiRoadItem,
      multiRoadTotalCount: multiRoadTotalCount ?? this.multiRoadTotalCount,
      multiRoadSelectedPoints: multiRoadSelectedPoints ?? this.multiRoadSelectedPoints,
      isZoomedOut: isZoomedOut ?? this.isZoomedOut,
      isFullScreen3D: isFullScreen3D ?? this.isFullScreen3D,
      lastTickTime: lastTickTime ?? this.lastTickTime,
      wordSolveBoostTrigger: wordSolveBoostTrigger ?? this.wordSolveBoostTrigger,
    );
  }
}

class AncientGardenNotifier extends StateNotifier<AncientGardenState> {
  Timer? _timer;
  static const String _prefKey = 'lugat_ancient_garden_v3_state';

  AncientGardenNotifier() : super(_getInitialState()) {
    _loadFromStorage();
    _startTicker();
  }

  static AncientGardenState _getInitialState() {
    final Map<String, MapChunk> initialChunks = {
      '0,0': MapChunk(
        chunkX: 0,
        chunkY: 0,
        title: 'Kadim Merkez Bahçesi',
        biomeType: 'lush_garden',
        isUnlocked: true,
        unlockCost: 0,
        requiredPuzzleCount: 0,
        placedItems: [
          ConstructionItem(
            id: 'starter_olive',
            catalogId: 'olive_tree',
            localGridX: 9,
            localGridY: 9,
            sizeX: 2,
            sizeY: 2,
            startTime: DateTime.now().subtract(const Duration(hours: 12)),
            totalDuration: const Duration(hours: 10),
            healthPercentage: 1.0,
          ),
          ConstructionItem(
            id: 'starter_scribe',
            catalogId: 'scribe_hut',
            localGridX: 5,
            localGridY: 6,
            sizeX: 3,
            sizeY: 3,
            startTime: DateTime.now().subtract(const Duration(hours: 30)),
            totalDuration: const Duration(hours: 24),
            healthPercentage: 0.95,
          ),
          ConstructionItem(
            id: 'starter_palm',
            catalogId: 'date_palm',
            localGridX: 13,
            localGridY: 7,
            sizeX: 2,
            sizeY: 2,
            startTime: DateTime.now().subtract(const Duration(hours: 30)),
            totalDuration: const Duration(hours: 24),
            healthPercentage: 1.0,
          ),
          ConstructionItem(
            id: 'starter_vineyard',
            catalogId: 'vineyard',
            localGridX: 6,
            localGridY: 12,
            sizeX: 3,
            sizeY: 2,
            startTime: DateTime.now().subtract(const Duration(hours: 20)),
            totalDuration: const Duration(hours: 16),
            healthPercentage: 0.90,
          ),
          ConstructionItem(
            id: 'starter_pillar1',
            catalogId: 'marble_pillar',
            localGridX: 9,
            localGridY: 7,
            sizeX: 1,
            sizeY: 1,
            startTime: DateTime.now().subtract(const Duration(hours: 2)),
            totalDuration: const Duration(minutes: 15),
            healthPercentage: 1.0,
          ),
          ConstructionItem(
            id: 'starter_pillar2',
            catalogId: 'marble_pillar',
            localGridX: 9,
            localGridY: 12,
            sizeX: 1,
            sizeY: 1,
            startTime: DateTime.now().subtract(const Duration(hours: 2)),
            totalDuration: const Duration(minutes: 15),
            healthPercentage: 1.0,
          ),
        ],

      ),
      '1,0': MapChunk(
        chunkX: 1,
        chunkY: 0,
        title: 'Zeytinlik Vadisi',
        biomeType: 'olive_grove',
        isUnlocked: false,
        unlockCost: 400,
        requiredPuzzleCount: 5,
      ),
      '0,1': MapChunk(
        chunkX: 0,
        chunkY: 1,
        title: 'Kadim Arşiv Tepesi',
        biomeType: 'archive_hill',
        isUnlocked: false,
        unlockCost: 750,
        requiredPuzzleCount: 12,
      ),
      '-1,0': MapChunk(
        chunkX: -1,
        chunkY: 0,
        title: 'Nil Havzası & Sarnıç',
        biomeType: 'water_basin',
        isUnlocked: false,
        unlockCost: 600,
        requiredPuzzleCount: 8,
      ),
      '0,-1': MapChunk(
        chunkX: 0,
        chunkY: -1,
        title: 'Rasathane Platosu',
        biomeType: 'observatory_plateau',
        isUnlocked: false,
        unlockCost: 1000,
        requiredPuzzleCount: 18,
      ),
    };

    final workers = [
      WorkerEntity(
        id: 'worker_1',
        type: WorkerType.gardener,
        name: 'Bahçıvan Halil',
        status: WorkerStatus.idle,
        worldX: 8.0,
        worldY: 8.0,
      ),
      WorkerEntity(
        id: 'worker_2',
        type: WorkerType.stoneMason,
        name: 'Taş Ustası Sinan',
        status: WorkerStatus.idle,
        worldX: 4.0,
        worldY: 4.0,
      ),
    ];

    // Initial Lumber Inc style Roadway Transport Carts
    final carts = [
      TransportCartEntity(
        id: 'cart_1',
        currentChunkX: 0,
        currentChunkY: 0,
        fromX: 2.0,
        fromY: 10.0,
        toX: 18.0,
        toY: 10.0,
        speed: 0.08,
        cargoType: 'timber',
        cargoAmount: 15,
      ),
      TransportCartEntity(
        id: 'cart_2',
        currentChunkX: 0,
        currentChunkY: 0,
        fromX: 10.0,
        fromY: 2.0,
        toX: 10.0,
        toY: 18.0,
        speed: 0.06,
        cargoType: 'stone',
        cargoAmount: 10,
      ),
    ];

    return AncientGardenState(
      chunks: initialChunks,
      coins: 450,
      seeds: 40,
      workers: workers,
      maxWorkers: 2,
      transportCarts: carts,
    );
  }

  void _startTicker() {
    _timer?.cancel();
    _timer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
      _onTick();
    });
  }

  void _onTick() {
    final now = DateTime.now();
    int frenzySec = state.frenzyRemainingSeconds;
    bool isFrenzy = state.isFrenzyActive;

    if (isFrenzy) {
      frenzySec -= 1;
      if (frenzySec <= 0) {
        frenzySec = 0;
        isFrenzy = false;
      }
    }

    // Refresh workers status
    final updatedWorkers = List<WorkerEntity>.from(state.workers);
    for (final worker in updatedWorkers) {
      if (worker.targetItemId != null) {
        // Find item
        bool itemStillConstructing = false;
        for (final chunk in state.chunks.values) {
          final found = chunk.placedItems.any((i) => i.id == worker.targetItemId && i.isConstructing);
          if (found) {
            itemStillConstructing = true;
            break;
          }
        }
        if (!itemStillConstructing) {
          worker.status = WorkerStatus.idle;
          worker.targetItemId = null;
        }
      }
    }

    // Advance Roadway Transport Carts along Road Waypoints
    final updatedCarts = List<TransportCartEntity>.from(state.transportCarts);
    for (final cart in updatedCarts) {
      if (cart.isMoving) {
        if (cart.waypoints.length >= 2) {
          cart.progress += cart.speed * 0.5;
          if (cart.progress >= 1.0) {
            cart.progress = 0.0;
            cart.currentWaypointIndex = (cart.currentWaypointIndex + 1) % cart.waypoints.length;
            final nextIdx = (cart.currentWaypointIndex + 1) % cart.waypoints.length;
            final curPt = cart.waypoints[cart.currentWaypointIndex];
            final nextPt = cart.waypoints[nextIdx];
            cart.fromX = curPt.x;
            cart.fromY = curPt.y;
            cart.toX = nextPt.x;
            cart.toY = nextPt.y;
            cart.headingAngle = atan2(cart.toY - cart.fromY, cart.toX - cart.fromX);
          }
        } else {
          // Linear ping-pong fallback if no road network yet
          cart.progress += cart.speed * 0.5;
          if (cart.progress >= 1.0) {
            final tmpX = cart.fromX;
            final tmpY = cart.fromY;
            cart.fromX = cart.toX;
            cart.fromY = cart.toY;
            cart.toX = tmpX;
            cart.toY = tmpY;
            cart.progress = 0.0;
            cart.headingAngle = atan2(cart.toY - cart.fromY, cart.toX - cart.fromX);
          }
        }
      }
    }

    state = state.copyWith(
      frenzyRemainingSeconds: frenzySec,
      isFrenzyActive: isFrenzy,
      workers: updatedWorkers,
      transportCarts: updatedCarts,
      lastTickTime: now,
    );
  }

  /// Lumber Inc Juicy Touch: tap an item to bounce and collect bonus rewards
  Map<String, int>? tapItem(String chunkKey, String itemId) {
    final chunk = state.chunks[chunkKey];
    if (chunk == null) return null;

    final itemIndex = chunk.placedItems.indexWhere((i) => i.id == itemId);
    if (itemIndex == -1) return null;

    final item = chunk.placedItems[itemIndex];
    item.lastTappedTime = DateTime.now();

    final bonusCoins = item.isConstructing ? 2 : 5;
    final bonusSeeds = item.catalogItem?.category == ItemCategory.plant ? 2 : 1;

    state = state.copyWith(
      coins: state.coins + bonusCoins,
      seeds: state.seeds + bonusSeeds,
      wordSolveBoostTrigger: state.wordSolveBoostTrigger + 1,
    );

    return {'coins': bonusCoins, 'seeds': bonusSeeds};
  }

  Future<void> _loadFromStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_prefKey);
      if (raw == null) return;

      final data = jsonDecode(raw) as Map<String, dynamic>;
      final rawChunks = data['chunks'] as Map<String, dynamic>?;
      final savedChunks = <String, MapChunk>{};

      if (rawChunks != null) {
        rawChunks.forEach((key, value) {
          savedChunks[key] = MapChunk.fromJson(value as Map<String, dynamic>);
        });
      }

      final savedCoins = data['coins'] as int? ?? state.coins;
      final savedSeeds = data['seeds'] as int? ?? state.seeds;
      final totalPuzzles = data['totalPuzzlesSolved'] as int? ?? state.totalPuzzlesSolved;
      final savedLastExit = data['lastExitTime'] != null
          ? DateTime.parse(data['lastExitTime'] as String)
          : DateTime.now();

      // Offline Calculation
      final now = DateTime.now();
      final offlineDuration = now.difference(savedLastExit);
      int offlineEarnedCoins = 0;
      final completedItemNames = <String>[];

      // Cap at 8 hours for passive calculation
      final effectiveSeconds = min(offlineDuration.inSeconds, 8 * 3600);
      final effectiveHours = effectiveSeconds / 3600.0;

      for (final chunk in savedChunks.values) {
        if (chunk.isUnlocked) {
          for (final item in chunk.placedItems) {
            // Apply degradation
            item.updateDegradation(offlineDuration);

            // Check if completed during offline
            if (item.isConstructing && item.constructionProgress >= 1.0) {
              completedItemNames.add(item.catalogItem?.name ?? 'Yapı');
            }

            // Calculate passive income
            if (!item.isConstructing) {
              final cat = item.catalogItem;
              if (cat != null && cat.passiveCoinsPerHour > 0) {
                double mult = item.degradationStage == DegradationStage.pristine
                    ? 1.0
                    : (item.degradationStage == DegradationStage.neglected ? 0.5 : 0.0);
                offlineEarnedCoins += (cat.passiveCoinsPerHour * effectiveHours * mult).round();
              }
            }
          }
        }
      }

      // Max workers calculation from tents
      int workerCap = 2;
      for (final chunk in savedChunks.values) {
        if (chunk.isUnlocked) {
          for (final item in chunk.placedItems) {
            if (!item.isConstructing && item.catalogId == 'worker_tent') {
              workerCap += 1;
            }
          }
        }
      }

      // Adjust workers pool
      final updatedWorkers = List<WorkerEntity>.from(state.workers);
      while (updatedWorkers.length < workerCap) {
        updatedWorkers.add(WorkerEntity(
          id: 'worker_${updatedWorkers.length + 1}',
          type: WorkerType.apprentice,
          name: 'Çırak ${updatedWorkers.length + 1}',
          status: WorkerStatus.idle,
        ));
      }

      final showModal = offlineDuration.inMinutes >= 10 && (offlineEarnedCoins > 0 || completedItemNames.isNotEmpty);

      state = state.copyWith(
        chunks: savedChunks.isNotEmpty ? savedChunks : state.chunks,
        coins: savedCoins + (showModal ? 0 : offlineEarnedCoins),
        seeds: savedSeeds,
        totalPuzzlesSolved: totalPuzzles,
        maxWorkers: workerCap,
        workers: updatedWorkers,
        offlineRewardCoins: offlineEarnedCoins,
        offlineCompletedItems: completedItemNames,
        showOfflineModal: showModal,
      );
    } catch (e) {
      debugPrint('Error loading Ancient Garden state: $e');
    }
  }

  Future<void> _saveToStorage() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final chunksMap = <String, dynamic>{};
      state.chunks.forEach((key, value) {
        chunksMap[key] = value.toJson();
      });

      final data = {
        'coins': state.coins,
        'seeds': state.seeds,
        'totalPuzzlesSolved': state.totalPuzzlesSolved,
        'lastExitTime': DateTime.now().toIso8601String(),
        'chunks': chunksMap,
      };

      await prefs.setString(_prefKey, jsonEncode(data));
    } catch (e) {
      debugPrint('Error saving Ancient Garden state: $e');
    }
  }

  /// Word Solved Callback from Word Wheel
  void applyWordSolvedBoost({bool isCritical = false}) {
    final speedMinutes = isCritical ? 30 : 15;
    final rewardCoins = isCritical ? 60 : 25;
    final rewardSeeds = isCritical ? 5 : 2;

    // Apply speed boost to all active constructions
    final updatedChunks = Map<String, MapChunk>.from(state.chunks);
    for (final chunk in updatedChunks.values) {
      if (chunk.isUnlocked) {
        for (final item in chunk.placedItems) {
          if (item.isConstructing) {
            item.speedBoostMinutes += speedMinutes;
          } else if (item.healthPercentage < 0.95) {
            // Restore a little bit of health (+5%) on word solve
            item.healthPercentage = min(1.0, item.healthPercentage + 0.05);
          }
        }
      }
    }

    bool startFrenzy = state.isFrenzyActive;
    int frenzySec = state.frenzyRemainingSeconds;
    if (isCritical) {
      startFrenzy = true;
      frenzySec = 3600; // 1 hour 2x frenzy
    }

    state = state.copyWith(
      chunks: updatedChunks,
      coins: state.coins + rewardCoins,
      seeds: state.seeds + rewardSeeds,
      totalPuzzlesSolved: state.totalPuzzlesSolved + 1,
      isFrenzyActive: startFrenzy,
      frenzyRemainingSeconds: frenzySec,
      wordSolveBoostTrigger: state.wordSolveBoostTrigger + 1,
    );

    _saveToStorage();
  }

  void startPlacement(GardenCatalogItem item) {
    if (state.coins < item.coinCost || state.seeds < item.seedCost) return;
    if (state.idleWorkersCount <= 0 && item.category != ItemCategory.decor) return;

    state = state.copyWith(
      isPlacementMode: true,
      placementItem: item,
      placementGridX: 8,
      placementGridY: 8,
      isZoomedOut: false,
    );
  }

  void updatePlacementCoord(int gx, int gy) {
    state = state.copyWith(
      placementGridX: gx.clamp(0, 20 - (state.placementItem?.sizeX ?? 1)),
      placementGridY: gy.clamp(0, 20 - (state.placementItem?.sizeY ?? 1)),
    );
  }

  bool canPlaceAtCurrentCoord() {
    if (state.placementItem == null) return false;
    final chunk = state.selectedChunk;
    if (chunk == null || !chunk.isUnlocked) return false;

    final item = state.placementItem!;
    final gx = state.placementGridX;
    final gy = state.placementGridY;

    if (gx < 0 || gy < 0 || gx + item.sizeX > 20 || gy + item.sizeY > 20) {
      return false;
    }

    return !chunk.isOccupied(gx, gy, item.sizeX, item.sizeY);
  }

  bool confirmPlacement() {
    final item = state.placementItem;
    if (item == null || !canPlaceAtCurrentCoord()) return false;
    if (state.coins < item.coinCost || state.seeds < item.seedCost) return false;

    final chunk = state.selectedChunk;
    if (chunk == null) return false;

    // Find available worker
    WorkerEntity? assignedWorker;
    final updatedWorkers = List<WorkerEntity>.from(state.workers);
    if (item.category != ItemCategory.decor) {
      try {
        assignedWorker = updatedWorkers.firstWhere((w) => w.status == WorkerStatus.idle);
      } catch (_) {
        return false;
      }
    }

    final newItem = ConstructionItem(
      id: 'item_${DateTime.now().millisecondsSinceEpoch}',
      catalogId: item.id,
      localGridX: state.placementGridX,
      localGridY: state.placementGridY,
      sizeX: item.sizeX,
      sizeY: item.sizeY,
      startTime: DateTime.now(),
      totalDuration: item.duration,
      assignedWorkerId: assignedWorker?.id,
    );

    if (assignedWorker != null) {
      assignedWorker.status = WorkerStatus.working;
      assignedWorker.targetItemId = newItem.id;
      assignedWorker.currentChunkX = chunk.chunkX;
      assignedWorker.currentChunkY = chunk.chunkY;
      assignedWorker.worldX = state.placementGridX.toDouble();
      assignedWorker.worldY = state.placementGridY.toDouble();
    }

    final updatedChunks = Map<String, MapChunk>.from(state.chunks);
    chunk.placedItems.add(newItem);
    updatedChunks[chunk.key] = chunk;

    // Worker capacity increase if worker tent is placed
    int newMaxWorkers = state.maxWorkers;
    if (item.id == 'worker_tent') {
      newMaxWorkers += 1;
      updatedWorkers.add(WorkerEntity(
        id: 'worker_${updatedWorkers.length + 1}',
        type: WorkerType.apprentice,
        name: 'Çırak ${updatedWorkers.length + 1}',
        status: WorkerStatus.idle,
      ));
    }

    state = state.copyWith(
      chunks: updatedChunks,
      coins: state.coins - item.coinCost,
      seeds: state.seeds - item.seedCost,
      workers: updatedWorkers,
      maxWorkers: newMaxWorkers,
      isPlacementMode: false,
      placementItem: null,
      selectedItemId: newItem.id,
    );

    _saveToStorage();
    return true;
  }

  void cancelPlacement() {
    state = state.copyWith(
      isPlacementMode: false,
      placementItem: null,
    );
  }

  void startMultiRoadPlacement(GardenCatalogItem item, int count) {
    if (count <= 0) return;
    state = state.copyWith(
      isMultiRoadMode: true,
      multiRoadItem: item,
      multiRoadTotalCount: count,
      multiRoadSelectedPoints: [],
      isPlacementMode: false,
      isZoomedOut: false,
    );
  }

  void toggleMultiRoadPoint(int gx, int gy) {
    if (!state.isMultiRoadMode) return;
    final chunk = state.selectedChunk;
    if (chunk == null || !chunk.isUnlocked) return;

    if (gx < 0 || gy < 0 || gx >= 20 || gy >= 20) return;

    final pt = Point<int>(gx, gy);
    final pts = List<Point<int>>.from(state.multiRoadSelectedPoints);

    if (pts.contains(pt)) {
      pts.remove(pt);
    } else {
      if (pts.length < state.multiRoadTotalCount) {
        if (!chunk.isOccupied(gx, gy, 1, 1)) {
          pts.add(pt);
        }
      }
    }

    state = state.copyWith(multiRoadSelectedPoints: pts);
  }

  bool confirmMultiRoadPlacement() {
    if (!state.isMultiRoadMode || state.multiRoadItem == null) return false;
    final item = state.multiRoadItem!;
    final points = state.multiRoadSelectedPoints;
    if (points.isEmpty) return false;

    final totalCost = item.coinCost * points.length;
    final totalSeeds = item.seedCost * points.length;
    if (state.coins < totalCost || state.seeds < totalSeeds) return false;

    final chunk = state.selectedChunk;
    if (chunk == null) return false;

    final updatedChunks = Map<String, MapChunk>.from(state.chunks);
    final placedList = List<ConstructionItem>.from(chunk.placedItems);

    for (int i = 0; i < points.length; i++) {
      final pt = points[i];
      final newRoadItem = ConstructionItem(
        id: 'road_${DateTime.now().millisecondsSinceEpoch}_$i',
        catalogId: item.id,
        localGridX: pt.x,
        localGridY: pt.y,
        sizeX: item.sizeX,
        sizeY: item.sizeY,
        startTime: DateTime.now().subtract(const Duration(minutes: 5)),
        totalDuration: const Duration(seconds: 1),
      );
      placedList.add(newRoadItem);
    }

    final updatedChunk = MapChunk(
      chunkX: chunk.chunkX,
      chunkY: chunk.chunkY,
      title: chunk.title,
      biomeType: chunk.biomeType,
      isUnlocked: chunk.isUnlocked,
      unlockCost: chunk.unlockCost,
      requiredPuzzleCount: chunk.requiredPuzzleCount,
      placedItems: placedList,
    );
    updatedChunks[chunk.key] = updatedChunk;

    state = state.copyWith(
      chunks: updatedChunks,
      coins: state.coins - totalCost,
      seeds: state.seeds - totalSeeds,
      isMultiRoadMode: false,
      multiRoadItem: null,
      multiRoadTotalCount: 0,
      multiRoadSelectedPoints: [],
      wordSolveBoostTrigger: state.wordSolveBoostTrigger + 1,
    );

    _recalculateCartRoutes();
    _saveToStorage();
    return true;
  }

  void cancelMultiRoadPlacement() {
    state = state.copyWith(
      isMultiRoadMode: false,
      multiRoadItem: null,
      multiRoadTotalCount: 0,
      multiRoadSelectedPoints: [],
    );
  }

  void _recalculateCartRoutes() {
    final roadPoints = <Point<double>>[];
    for (final chunk in state.chunks.values) {
      if (chunk.isUnlocked) {
        for (final item in chunk.placedItems) {
          if (item.catalogId.contains('road') ||
              item.catalogId.contains('path') ||
              item.catalogId.contains('trail') ||
              item.catalogId == 'marble_plaza') {
            final gx = chunk.chunkX * 20.0 + item.localGridX + item.sizeX * 0.5;
            final gy = chunk.chunkY * 20.0 + item.localGridY + item.sizeY * 0.5;
            roadPoints.add(Point(gx, gy));
          }
        }
      }
    }

    if (roadPoints.length >= 2) {
      final updatedCarts = List<TransportCartEntity>.from(state.transportCarts);
      for (final cart in updatedCarts) {
        cart.waypoints = List<Point<double>>.from(roadPoints);
        cart.currentWaypointIndex = 0;
        cart.fromX = roadPoints[0].x;
        cart.fromY = roadPoints[0].y;
        cart.toX = roadPoints[1].x;
        cart.toY = roadPoints[1].y;
        cart.progress = 0.0;
        cart.headingAngle = atan2(cart.toY - cart.fromY, cart.toX - cart.fromX);
      }
      state = state.copyWith(transportCarts: updatedCarts);
    }
  }

  void selectItem(String? itemId) {
    state = state.copyWith(selectedItemId: itemId);
  }

  void selectChunk(String chunkKey) {
    if (state.chunks.containsKey(chunkKey)) {
      state = state.copyWith(
        selectedChunkKey: chunkKey,
        isZoomedOut: false,
      );
    }
  }

  void toggleZoomOut() {
    state = state.copyWith(isZoomedOut: !state.isZoomedOut);
  }

  void toggleFullScreen3D() {
    state = state.copyWith(isFullScreen3D: !state.isFullScreen3D);
  }

  bool canUnlockChunk(int x, int y) {
    final key = '$x,$y';
    final chunk = state.chunks[key];
    if (chunk == null || chunk.isUnlocked) return false;
    if (state.coins < chunk.unlockCost || state.totalPuzzlesSolved < chunk.requiredPuzzleCount) {
      return false;
    }

    // Adjacency check: at least one direct neighbor must be unlocked
    final neighbors = [
      '${x + 1},$y',
      '${x - 1},$y',
      '$x,${y + 1}',
      '$x,${y - 1}',
    ];

    bool hasUnlockedNeighbor = false;
    for (final n in neighbors) {
      if (state.chunks[n]?.isUnlocked == true) {
        hasUnlockedNeighbor = true;
        break;
      }
    }
    return hasUnlockedNeighbor;
  }

  bool unlockChunk(int x, int y) {
    if (!canUnlockChunk(x, y)) return false;
    final key = '$x,$y';
    final chunk = state.chunks[key]!;

    final updatedChunks = Map<String, MapChunk>.from(state.chunks);
    chunk.isUnlocked = true;
    updatedChunks[key] = chunk;

    // Automatically discover further outer chunks if not present
    final outerCoords = [
      Point(x + 1, y),
      Point(x - 1, y),
      Point(x, y + 1),
      Point(x, y - 1),
    ];
    for (final coord in outerCoords) {
      final k = '${coord.x},${coord.y}';
      if (!updatedChunks.containsKey(k)) {
        updatedChunks[k] = MapChunk(
          chunkX: coord.x,
          chunkY: coord.y,
          title: 'Kadim Vadi Sınırı (${coord.x}, ${coord.y})',
          biomeType: (coord.x + coord.y) % 2 == 0 ? 'lush_garden' : 'olive_grove',
          isUnlocked: false,
          unlockCost: 500 + (coord.x.abs() + coord.y.abs()) * 250,
          requiredPuzzleCount: 10 + (coord.x.abs() + coord.y.abs()) * 5,
        );
      }
    }

    state = state.copyWith(
      chunks: updatedChunks,
      coins: state.coins - chunk.unlockCost,
      selectedChunkKey: key,
      isZoomedOut: false,
    );

    _saveToStorage();
    return true;
  }

  bool waterOrRepairItem(String chunkKey, String itemId) {
    final chunk = state.chunks[chunkKey];
    if (chunk == null) return false;

    final itemIndex = chunk.placedItems.indexWhere((i) => i.id == itemId);
    if (itemIndex == -1) return false;

    final item = chunk.placedItems[itemIndex];
    final cost = item.repairCostCoins;
    if (state.coins < cost) return false;

    item.restoreHealth();

    final updatedChunks = Map<String, MapChunk>.from(state.chunks);
    updatedChunks[chunkKey] = chunk;

    state = state.copyWith(
      chunks: updatedChunks,
      coins: state.coins - cost,
      wordSolveBoostTrigger: state.wordSolveBoostTrigger + 1,
    );

    _saveToStorage();
    return true;
  }

  bool performRevivalRitual() {
    int totalCost = 0;
    for (final chunk in state.chunks.values) {
      if (chunk.isUnlocked) {
        for (final item in chunk.placedItems) {
          totalCost += item.repairCostCoins;
        }
      }
    }

    // 25% discount for bulk ritual
    final finalCost = (totalCost * 0.75).round();
    if (state.coins < finalCost && finalCost > 0) return false;

    final updatedChunks = Map<String, MapChunk>.from(state.chunks);
    for (final chunk in updatedChunks.values) {
      if (chunk.isUnlocked) {
        for (final item in chunk.placedItems) {
          item.restoreHealth();
        }
      }
    }

    state = state.copyWith(
      chunks: updatedChunks,
      coins: state.coins - finalCost,
      wordSolveBoostTrigger: state.wordSolveBoostTrigger + 1,
    );

    _saveToStorage();
    return true;
  }

  void collectOfflineRewards() {
    state = state.copyWith(
      coins: state.coins + state.offlineRewardCoins,
      offlineRewardCoins: 0,
      offlineCompletedItems: const [],
      showOfflineModal: false,
    );
    _saveToStorage();
  }

  void dismissOfflineModal() {
    state = state.copyWith(
      showOfflineModal: false,
    );
  }

  void addCoins(int amount) {
    if (amount <= 0) return;
    state = state.copyWith(coins: state.coins + amount);
    _saveToStorage();
  }

  void deductCoins(int amount) {
    if (amount <= 0) return;
    state = state.copyWith(coins: max(0, state.coins - amount));
    _saveToStorage();
  }

  void addSeeds(int amount) {
    if (amount <= 0) return;
    state = state.copyWith(seeds: state.seeds + amount);
    _saveToStorage();
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}

final ancientGardenProvider =
    StateNotifierProvider<AncientGardenNotifier, AncientGardenState>((ref) {
  return AncientGardenNotifier();
});
