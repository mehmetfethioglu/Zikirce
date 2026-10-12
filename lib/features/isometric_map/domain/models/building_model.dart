class BuildingModel {
  final String id;
  final String name;
  final String glbPath;
  final int cost;
  final int costRemaining;
  final int currentLevel;
  final int maxLevel;
  final int incomePerSec;
  final double posX;
  final double posY;
  final double padX;
  final double padY;
  final String description;
  final bool isUnderConstruction;
  final double constructionEndTimeMs;
  final double constructionDurationMs;

  const BuildingModel({
    required this.id,
    required this.name,
    required this.glbPath,
    required this.cost,
    int? costRemaining,
    this.currentLevel = 0,
    this.maxLevel = 5,
    required this.incomePerSec,
    required this.posX,
    required this.posY,
    required this.padX,
    required this.padY,
    required this.description,
    this.isUnderConstruction = false,
    this.constructionEndTimeMs = 0.0,
    this.constructionDurationMs = 3000.0,
  }) : costRemaining = costRemaining ?? cost;

  bool get isUnlocked => currentLevel > 0;

  BuildingModel copyWith({
    String? id,
    String? name,
    String? glbPath,
    int? cost,
    int? costRemaining,
    int? currentLevel,
    int? maxLevel,
    int? incomePerSec,
    double? posX,
    double? posY,
    double? padX,
    double? padY,
    String? description,
    bool? isUnderConstruction,
    double? constructionEndTimeMs,
    double? constructionDurationMs,
  }) {
    return BuildingModel(
      id: id ?? this.id,
      name: name ?? this.name,
      glbPath: glbPath ?? this.glbPath,
      cost: cost ?? this.cost,
      costRemaining: costRemaining ?? this.costRemaining,
      currentLevel: currentLevel ?? this.currentLevel,
      maxLevel: maxLevel ?? this.maxLevel,
      incomePerSec: incomePerSec ?? this.incomePerSec,
      posX: posX ?? this.posX,
      posY: posY ?? this.posY,
      padX: padX ?? this.padX,
      padY: padY ?? this.padY,
      description: description ?? this.description,
      isUnderConstruction: isUnderConstruction ?? this.isUnderConstruction,
      constructionEndTimeMs: constructionEndTimeMs ?? this.constructionEndTimeMs,
      constructionDurationMs: constructionDurationMs ?? this.constructionDurationMs,
    );
  }
}
