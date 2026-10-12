import 'dart:math';

enum ItemCategory {
  plant,
  building,
  decor,
  road,
  workerTent,
}

enum DegradationStage {
  pristine, // %100 - %70 (Canlı yeşil, tam üretim)
  neglected, // %69 - %30 (Sararmış yapraklar, çatlaklar, %50 üretim)
  dilapidated, // %29 - %1 (Kuru dallar, çatısı çökmüş, üretim durmuş)
  rubble, // %0 (Çorak leke / moloz)
}

enum WorkerType {
  gardener, // Bahçıvan
  stoneMason, // Taş Ustası
  architect, // Baş Mimar
  apprentice, // Çırak
}

enum WorkerStatus {
  idle,
  walking,
  working,
  maintaining,
}

class WorkerEntity {
  final String id;
  final WorkerType type;
  final String name;
  WorkerStatus status;
  int currentChunkX;
  int currentChunkY;
  double worldX;
  double worldY;
  String? targetItemId;

  WorkerEntity({
    required this.id,
    required this.type,
    required this.name,
    this.status = WorkerStatus.idle,
    this.currentChunkX = 0,
    this.currentChunkY = 0,
    this.worldX = 0.0,
    this.worldY = 0.0,
    this.targetItemId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'type': type.name,
        'name': name,
        'status': status.name,
        'currentChunkX': currentChunkX,
        'currentChunkY': currentChunkY,
        'worldX': worldX,
        'worldY': worldY,
        'targetItemId': targetItemId,
      };

  factory WorkerEntity.fromJson(Map<String, dynamic> json) => WorkerEntity(
        id: json['id'] as String,
        type: WorkerType.values.firstWhere(
          (e) => e.name == json['type'],
          orElse: () => WorkerType.apprentice,
        ),
        name: json['name'] as String? ?? 'İşçi',
        status: WorkerStatus.values.firstWhere(
          (e) => e.name == json['status'],
          orElse: () => WorkerStatus.idle,
        ),
        currentChunkX: json['currentChunkX'] as int? ?? 0,
        currentChunkY: json['currentChunkY'] as int? ?? 0,
        worldX: (json['worldX'] as num?)?.toDouble() ?? 0.0,
        worldY: (json['worldY'] as num?)?.toDouble() ?? 0.0,
        targetItemId: json['targetItemId'] as String?,
      );
}

/// 🛒 Low-Poly Transport Cart / Wagon Entity moving along settlement roads
class TransportCartEntity {
  final String id;
  int currentChunkX;
  int currentChunkY;
  double fromX;
  double fromY;
  double toX;
  double toY;
  double progress; // 0.0 to 1.0
  double speed; // progress per second
  String cargoType; // 'timber', 'stone', 'scroll', 'coins'
  int cargoAmount;
  bool isMoving;
  List<Point<double>> waypoints;
  int currentWaypointIndex;
  double headingAngle; // radians rotation on map

  TransportCartEntity({
    required this.id,
    this.currentChunkX = 0,
    this.currentChunkY = 0,
    required this.fromX,
    required this.fromY,
    required this.toX,
    required this.toY,
    this.progress = 0.0,
    this.speed = 0.08,
    this.cargoType = 'timber',
    this.cargoAmount = 10,
    this.isMoving = true,
    List<Point<double>>? waypoints,
    this.currentWaypointIndex = 0,
    this.headingAngle = 0.0,
  }) : waypoints = waypoints ?? [];

  double get currentWorldX => fromX + (toX - fromX) * progress;
  double get currentWorldY => fromY + (toY - fromY) * progress;

  Map<String, dynamic> toJson() => {
        'id': id,
        'currentChunkX': currentChunkX,
        'currentChunkY': currentChunkY,
        'fromX': fromX,
        'fromY': fromY,
        'toX': toX,
        'toY': toY,
        'progress': progress,
        'speed': speed,
        'cargoType': cargoType,
        'cargoAmount': cargoAmount,
        'isMoving': isMoving,
        'currentWaypointIndex': currentWaypointIndex,
        'headingAngle': headingAngle,
      };

  factory TransportCartEntity.fromJson(Map<String, dynamic> json) =>
      TransportCartEntity(
        id: json['id'] as String,
        currentChunkX: json['currentChunkX'] as int? ?? 0,
        currentChunkY: json['currentChunkY'] as int? ?? 0,
        fromX: (json['fromX'] as num?)?.toDouble() ?? 0.0,
        fromY: (json['fromY'] as num?)?.toDouble() ?? 0.0,
        toX: (json['toX'] as num?)?.toDouble() ?? 10.0,
        toY: (json['toY'] as num?)?.toDouble() ?? 10.0,
        progress: (json['progress'] as num?)?.toDouble() ?? 0.0,
        speed: (json['speed'] as num?)?.toDouble() ?? 0.08,
        cargoType: json['cargoType'] as String? ?? 'timber',
        cargoAmount: json['cargoAmount'] as int? ?? 10,
        isMoving: json['isMoving'] as bool? ?? true,
        currentWaypointIndex: json['currentWaypointIndex'] as int? ?? 0,
        headingAngle: (json['headingAngle'] as num?)?.toDouble() ?? 0.0,
      );
}

class GardenCatalogItem {
  final String id;
  final String name;
  final String description;
  final ItemCategory category;
  final int sizeX;
  final int sizeY;
  final Duration duration;
  final int coinCost;
  final int seedCost;
  final WorkerType workerType;
  final String bonusDescription;
  final int passiveCoinsPerHour;
  final int passiveSeedsPerHour;
  final String modelKey; // GLB key or procedural 3D model tag

  const GardenCatalogItem({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    required this.sizeX,
    required this.sizeY,
    required this.duration,
    required this.coinCost,
    this.seedCost = 0,
    required this.workerType,
    required this.bonusDescription,
    this.passiveCoinsPerHour = 0,
    this.passiveSeedsPerHour = 0,
    required this.modelKey,
  });

  static const List<GardenCatalogItem> allItems = [
    GardenCatalogItem(
      id: 'olive_tree',
      name: 'Asırlık Zeytin Fidanı',
      description: 'Gövdesi kadim bilgeliği, zeytini bereketi simgeler.',
      category: ItemCategory.plant,
      sizeX: 2,
      sizeY: 2,
      duration: Duration(hours: 10),
      coinCost: 150,
      workerType: WorkerType.gardener,
      bonusDescription: 'Bulmaca başına +%10 Altın bonusu',
      passiveCoinsPerHour: 10,
      modelKey: 'olive_tree',
    ),
    GardenCatalogItem(
      id: 'plane_tree',
      name: 'Kadim Çınar Ağacı',
      description: 'Kökleri derinlere uzanan, asırlara meydan okuyan çınar.',
      category: ItemCategory.plant,
      sizeX: 3,
      sizeY: 3,
      duration: Duration(days: 3),
      coinCost: 600,
      seedCost: 50,
      workerType: WorkerType.gardener,
      bonusDescription: 'Günlük 1 ücretsiz harf ipucu',
      passiveCoinsPerHour: 35,
      modelKey: 'plane_tree',
    ),
    GardenCatalogItem(
      id: 'date_palm',
      name: 'Cennet Hurması & Vaha Ağacı',
      description: 'Çölün sıcağına dayanıklı, kadim vaha bitkisi.',
      category: ItemCategory.plant,
      sizeX: 2,
      sizeY: 2,
      duration: Duration(hours: 24),
      coinCost: 350,
      workerType: WorkerType.gardener,
      bonusDescription: 'Saatte 20 pasif Kadim Tohum üretimi',
      passiveSeedsPerHour: 20,
      modelKey: 'date_palm',
    ),
    GardenCatalogItem(
      id: 'vineyard',
      name: 'Asma Bağları & Çardak',
      description: 'Gölgesinde dinlenilen, bereketli kadim asma bağları.',
      category: ItemCategory.plant,
      sizeX: 3,
      sizeY: 2,
      duration: Duration(hours: 16),
      coinCost: 280,
      workerType: WorkerType.gardener,
      bonusDescription: 'Bulmacalarda +%15 süre bonusu',
      passiveCoinsPerHour: 25,
      modelKey: 'vineyard',
    ),
    GardenCatalogItem(
      id: 'scribe_hut',
      name: 'Yazıcı Kulübesi',
      description: 'Kadim parşömenlerin yazıldığı ve korunduğu taş yapı.',
      category: ItemCategory.building,
      sizeX: 3,
      sizeY: 3,
      duration: Duration(hours: 24),
      coinCost: 400,
      workerType: WorkerType.stoneMason,
      bonusDescription: 'Saatte 50 pasif Altın üretimi',
      passiveCoinsPerHour: 50,
      modelKey: 'kumbet',
    ),
    GardenCatalogItem(
      id: 'observatory',
      name: 'Kadim Gözlemevi (Rasathane)',
      description: 'Yıldızların ve burçların izlendiği kadim kubbe.',
      category: ItemCategory.building,
      sizeX: 4,
      sizeY: 4,
      duration: Duration(days: 5),
      coinCost: 1200,
      seedCost: 100,
      workerType: WorkerType.architect,
      bonusDescription: 'Bölüm sonu 2x çarpan ödülleri',
      passiveCoinsPerHour: 100,
      modelKey: 'rasathane',
    ),
    GardenCatalogItem(
      id: 'ancient_archive',
      name: 'Bilgelik Külliyesi & Arşiv',
      description: 'Binlerce yıllık kadim el yazmalarının muhafaza edildiği mabet.',
      category: ItemCategory.building,
      sizeX: 4,
      sizeY: 4,
      duration: Duration(days: 4),
      coinCost: 950,
      seedCost: 80,
      workerType: WorkerType.architect,
      bonusDescription: 'Kelime çözümlerinde +25 Mana/Bilgelik',
      passiveCoinsPerHour: 80,
      modelKey: 'harrankulliye',
    ),
    GardenCatalogItem(
      id: 'holy_pool',
      name: 'Balıklıgöl & Su Kemeri',
      description: 'Şifalı suların ve kutsal balıkların yüzdüğü serin havuz.',
      category: ItemCategory.building,
      sizeX: 4,
      sizeY: 3,
      duration: Duration(days: 2),
      coinCost: 800,
      workerType: WorkerType.stoneMason,
      bonusDescription: 'Çevredeki bitkilerin aşınmasını %50 yavaşlatır',
      passiveCoinsPerHour: 60,
      modelKey: 'balikligol',
    ),
    GardenCatalogItem(
      id: 'marble_pillar',
      name: 'Mermer Sütun & Yol',
      description: 'Antik agora ve caddeleri süsleyen mermer sütunlar.',
      category: ItemCategory.decor,
      sizeX: 1,
      sizeY: 1,
      duration: Duration(minutes: 15),
      coinCost: 60,
      workerType: WorkerType.apprentice,
      bonusDescription: 'Yerleşke prestij puanı artışı',
      passiveCoinsPerHour: 5,
      modelKey: 'marble_pillar',
    ),
    GardenCatalogItem(
      id: 'cobblestone_path',
      name: 'Arnavut Kaldırımı Yol',
      description: 'Geleneksel kesme taşlarla döşenmiş estetik patika.',
      category: ItemCategory.road,
      sizeX: 1,
      sizeY: 1,
      duration: Duration(minutes: 2),
      coinCost: 20,
      workerType: WorkerType.apprentice,
      bonusDescription: 'İşçilerin bu yoldaki yürüme hızını %25 artırır',
      modelKey: 'cobblestone_path',
    ),
    GardenCatalogItem(
      id: 'ancient_stone_road',
      name: 'Kadim Taş Cadde',
      description: 'Antik Roma ve Selçuklu kervan yollarının dayanıklı taş döşemesi.',
      category: ItemCategory.road,
      sizeX: 1,
      sizeY: 1,
      duration: Duration(minutes: 5),
      coinCost: 35,
      workerType: WorkerType.stoneMason,
      bonusDescription: 'Yerleşke düzenini ve yürüyüş akışını güzelleştirir',
      modelKey: 'ancient_stone_road',
    ),
    GardenCatalogItem(
      id: 'terracotta_brick_path',
      name: 'Antik Tuğla Yol',
      description: 'Pişmiş toprak kiremit ve tuğlalardan balıksırtı örgü yol.',
      category: ItemCategory.road,
      sizeX: 1,
      sizeY: 1,
      duration: Duration(minutes: 4),
      coinCost: 30,
      workerType: WorkerType.apprentice,
      bonusDescription: 'Yerleşkeye sıcak Akdeniz ve Anadolu havası katar',
      modelKey: 'terracotta_brick_path',
    ),
    GardenCatalogItem(
      id: 'dirt_trail',
      name: 'Köy & Bahçe Patikası',
      description: 'Doğal taş ve sıkıştırılmış topraktan sade köy yolu.',
      category: ItemCategory.road,
      sizeX: 1,
      sizeY: 1,
      duration: Duration(minutes: 1),
      coinCost: 10,
      workerType: WorkerType.gardener,
      bonusDescription: 'Bitkiler ve ağaçlar arasında doğal geçitler oluşturur',
      modelKey: 'dirt_trail',
    ),
    GardenCatalogItem(
      id: 'road_curved_bend',
      name: 'Kavisli Antik Viraj & Dönemeç',
      description: 'Yolun yön değiştirdiği noktalarda kesintisiz kavisli taş bordürlü viraj.',
      category: ItemCategory.road,
      sizeX: 1,
      sizeY: 1,
      duration: Duration(minutes: 2),
      coinCost: 25,
      workerType: WorkerType.apprentice,
      bonusDescription: 'Köşelerde yumuşak kavisli dönüş sağlar',
      modelKey: 'road_curved_bend',
    ),
    GardenCatalogItem(
      id: 'road_t_junction',
      name: '3\'lü T-Kavşak & Çatal',
      description: 'Üç ana yolu birbirine bağlayan dairesel madalyonlu taş kavşak.',
      category: ItemCategory.road,
      sizeX: 1,
      sizeY: 1,
      duration: Duration(minutes: 3),
      coinCost: 35,
      workerType: WorkerType.stoneMason,
      bonusDescription: 'Yolların üçlü birleşim noktalarını düzenler',
      modelKey: 'road_t_junction',
    ),
    GardenCatalogItem(
      id: 'road_crossroad',
      name: '4\'lü Dörtyol Kavşağı & Döner Ada',
      description: 'Dört yönlü kervan caddelerinin kesiştiği anıt döner kavşak göbeği.',
      category: ItemCategory.road,
      sizeX: 2,
      sizeY: 2,
      duration: Duration(minutes: 10),
      coinCost: 80,
      workerType: WorkerType.stoneMason,
      bonusDescription: 'Dörtyol kesişimlerini anıtsal kavşağa dönüştürür',
      modelKey: 'road_crossroad',
    ),
    GardenCatalogItem(
      id: 'marble_plaza',
      name: 'Mermer Avlu & Meydan',
      description: 'Geometrik Selçuklu yıldız işlemeli geniş mermer meydan.',
      category: ItemCategory.road,
      sizeX: 2,
      sizeY: 2,
      duration: Duration(minutes: 20),
      coinCost: 120,
      workerType: WorkerType.stoneMason,
      bonusDescription: 'Çevresindeki yapıların prestijini ve gelirini +%10 artırır',
      modelKey: 'marble_plaza',
    ),
    GardenCatalogItem(
      id: 'grand_fountain',
      name: 'Büyük Selçuklu Şadırvanı',
      description: 'Sekizgen mermer havuz ve fıskiyeli anıtsal meydan çeşmesi.',
      category: ItemCategory.road,
      sizeX: 2,
      sizeY: 2,
      duration: Duration(hours: 4),
      coinCost: 350,
      seedCost: 20,
      workerType: WorkerType.stoneMason,
      bonusDescription: 'Meydandaki işçilere huzur verir ve saatte 15 Altın üretir',
      passiveCoinsPerHour: 15,
      modelKey: 'grand_fountain',
    ),
    GardenCatalogItem(
      id: 'worker_tent',
      name: 'Çırak & İşçi Çadırı',
      description: 'Yeni işçilerin dinlendiği konaklama alanı.',
      category: ItemCategory.workerTent,
      sizeX: 2,
      sizeY: 2,
      duration: Duration(hours: 2),
      coinCost: 500,
      workerType: WorkerType.apprentice,
      bonusDescription: 'Maksimum işçi kapasitesini +1 artırır',
      modelKey: 'worker_tent',
    ),
  ];

  static GardenCatalogItem? findById(String id) {
    try {
      return allItems.firstWhere((item) => item.id == id);
    } catch (_) {
      return null;
    }
  }
}

class ConstructionItem {
  final String id;
  final String catalogId;
  final int localGridX;
  final int localGridY;
  final int sizeX;
  final int sizeY;
  final DateTime startTime;
  final Duration totalDuration;
  int speedBoostMinutes;
  double healthPercentage; // 0.0 - 1.0 (1.0 = %100)
  DateTime lastHealthUpdate;
  String? assignedWorkerId;
  int rotation; // 0, 90, 180, 270
  DateTime? lastTappedTime;

  ConstructionItem({
    required this.id,
    required this.catalogId,
    required this.localGridX,
    required this.localGridY,
    required this.sizeX,
    required this.sizeY,
    required this.startTime,
    required this.totalDuration,
    this.speedBoostMinutes = 0,
    this.healthPercentage = 1.0,
    DateTime? lastHealthUpdate,
    this.assignedWorkerId,
    this.rotation = 0,
    this.lastTappedTime,
  }) : lastHealthUpdate = lastHealthUpdate ?? DateTime.now();

  GardenCatalogItem? get catalogItem => GardenCatalogItem.findById(catalogId);

  /// Damped spring bounce scale on touch (Lumber Inc Juicy Bounce)
  double get bounceScale {
    if (lastTappedTime == null) return 1.0;
    final elapsedMs = DateTime.now().difference(lastTappedTime!).inMilliseconds;
    if (elapsedMs < 0 || elapsedMs > 500) return 1.0;
    final t = elapsedMs / 500.0;
    return 1.0 + (sin((t + 0.05) * pi) * 0.22 * (1.0 - t)).clamp(0.0, 0.3);
  }

  double get constructionProgress {
    final now = DateTime.now();
    final elapsedSec = now.difference(startTime).inSeconds + (speedBoostMinutes * 60);
    if (totalDuration.inSeconds <= 0) return 1.0;
    return (elapsedSec / totalDuration.inSeconds).clamp(0.0, 1.0);
  }

  bool get isConstructing => constructionProgress < 1.0;

  Duration get remainingDuration {
    final now = DateTime.now();
    final elapsedSec = now.difference(startTime).inSeconds + (speedBoostMinutes * 60);
    final remainingSec = totalDuration.inSeconds - elapsedSec;
    if (remainingSec <= 0) return Duration.zero;
    return Duration(seconds: remainingSec);
  }

  DegradationStage get degradationStage {
    if (healthPercentage >= 0.70) return DegradationStage.pristine;
    if (healthPercentage >= 0.30) return DegradationStage.neglected;
    if (healthPercentage > 0.00) return DegradationStage.dilapidated;
    return DegradationStage.rubble;
  }

  String get degradationStageName {
    switch (degradationStage) {
      case DegradationStage.pristine:
        return 'Parlak & Canlı 🌿';
      case DegradationStage.neglected:
        return 'İhmal Edilmiş 🥀';
      case DegradationStage.dilapidated:
        return 'Harap / Kuru 🍂';
      case DegradationStage.rubble:
        return 'Enkaz 🪨';
    }
  }

  int get repairCostCoins {
    final baseCost = catalogItem?.coinCost ?? 100;
    switch (degradationStage) {
      case DegradationStage.pristine:
        return 0;
      case DegradationStage.neglected:
        return (baseCost * 0.15).ceil();
      case DegradationStage.dilapidated:
        return (baseCost * 0.40).ceil();
      case DegradationStage.rubble:
        return (baseCost * 0.80).ceil();
    }
  }

  /// Calculates degradation without going below 0.05 ("Öldürme, Uyut İlkesi" for existing items)
  void updateDegradation(Duration elapsed) {
    if (isConstructing) return;
    // Degradation rate: roughly %10 health per 8 hours (0.1 / 8 hours)
    final hours = elapsed.inSeconds / 3600.0;
    final loss = (hours * 0.0125);
    // Never drop below 0.05 (harita silinmez, harap olarak uyur)
    healthPercentage = max(0.05, healthPercentage - loss);
    lastHealthUpdate = DateTime.now();
  }

  void restoreHealth() {
    healthPercentage = 1.0;
    lastHealthUpdate = DateTime.now();
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'catalogId': catalogId,
        'localGridX': localGridX,
        'localGridY': localGridY,
        'sizeX': sizeX,
        'sizeY': sizeY,
        'startTime': startTime.toIso8601String(),
        'totalDurationSeconds': totalDuration.inSeconds,
        'speedBoostMinutes': speedBoostMinutes,
        'healthPercentage': healthPercentage,
        'lastHealthUpdate': lastHealthUpdate.toIso8601String(),
        'assignedWorkerId': assignedWorkerId,
        'rotation': rotation,
      };

  factory ConstructionItem.fromJson(Map<String, dynamic> json) => ConstructionItem(
        id: json['id'] as String,
        catalogId: json['catalogId'] as String,
        localGridX: json['localGridX'] as int,
        localGridY: json['localGridY'] as int,
        sizeX: json['sizeX'] as int? ?? 2,
        sizeY: json['sizeY'] as int? ?? 2,
        startTime: DateTime.parse(json['startTime'] as String),
        totalDuration: Duration(seconds: json['totalDurationSeconds'] as int? ?? 60),
        speedBoostMinutes: json['speedBoostMinutes'] as int? ?? 0,
        healthPercentage: (json['healthPercentage'] as num?)?.toDouble() ?? 1.0,
        lastHealthUpdate: json['lastHealthUpdate'] != null
            ? DateTime.parse(json['lastHealthUpdate'] as String)
            : DateTime.now(),
        assignedWorkerId: json['assignedWorkerId'] as String?,
        rotation: json['rotation'] as int? ?? 0,
      );
}

class MapChunk {
  final int chunkX;
  final int chunkY;
  final String title;
  final String biomeType;
  bool isUnlocked;
  final int unlockCost;
  final int requiredPuzzleCount;
  final List<ConstructionItem> placedItems;

  MapChunk({
    required this.chunkX,
    required this.chunkY,
    required this.title,
    required this.biomeType,
    this.isUnlocked = false,
    required this.unlockCost,
    required this.requiredPuzzleCount,
    List<ConstructionItem>? placedItems,
  }) : placedItems = placedItems ?? [];

  String get key => '$chunkX,$chunkY';

  bool isOccupied(int gx, int gy, int sx, int sy, {String? ignoreItemId}) {
    for (final item in placedItems) {
      if (ignoreItemId != null && item.id == ignoreItemId) continue;
      final x1 = item.localGridX;
      final y1 = item.localGridY;
      final x2 = x1 + item.sizeX;
      final y2 = y1 + item.sizeY;

      final targetX1 = gx;
      final targetY1 = gy;
      final targetX2 = gx + sx;
      final targetY2 = gy + sy;

      if (targetX1 < x2 && targetX2 > x1 && targetY1 < y2 && targetY2 > y1) {
        return true;
      }
    }
    return false;
  }

  Map<String, dynamic> toJson() => {
        'chunkX': chunkX,
        'chunkY': chunkY,
        'title': title,
        'biomeType': biomeType,
        'isUnlocked': isUnlocked,
        'unlockCost': unlockCost,
        'requiredPuzzleCount': requiredPuzzleCount,
        'placedItems': placedItems.map((e) => e.toJson()).toList(),
      };

  factory MapChunk.fromJson(Map<String, dynamic> json) => MapChunk(
        chunkX: json['chunkX'] as int,
        chunkY: json['chunkY'] as int,
        title: json['title'] as String? ?? 'Kadim Parsel',
        biomeType: json['biomeType'] as String? ?? 'lush_garden',
        isUnlocked: json['isUnlocked'] as bool? ?? false,
        unlockCost: json['unlockCost'] as int? ?? 500,
        requiredPuzzleCount: json['requiredPuzzleCount'] as int? ?? 10,
        placedItems: (json['placedItems'] as List<dynamic>?)
                ?.map((e) => ConstructionItem.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
      );
}
