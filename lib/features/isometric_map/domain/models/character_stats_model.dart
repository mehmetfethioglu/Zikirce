import 'dart:math';

enum StatType {
  speed,
  lightRadius,
  magnetRadius,
  shield,
}

class CharacterStatsModel {
  final int speedLevel;
  final int lightRadiusLevel;
  final int magnetRadiusLevel;
  final int shieldCount;

  const CharacterStatsModel({
    this.speedLevel = 1,
    this.lightRadiusLevel = 1,
    this.magnetRadiusLevel = 1,
    this.shieldCount = 0,
  });

  // Effective game values based on levels
  double get movementSpeed => 2.2 + (speedLevel - 1) * 0.45;
  double get lightRadius => 3.5 + (lightRadiusLevel - 1) * 0.8;
  double get magnetRadius => 1.8 + (magnetRadiusLevel - 1) * 0.5;

  // Upgrade costs
  int getSpeedUpgradeGoldCost() => 25 * pow(1.6, speedLevel - 1).round();
  int getLightUpgradeGoldCost() => 30 * pow(1.6, lightRadiusLevel - 1).round();
  int getMagnetUpgradeGoldCost() => 20 * pow(1.5, magnetRadiusLevel - 1).round();
  int getShieldUpgradeDiamondCost() => 5 * (shieldCount + 1);

  CharacterStatsModel copyWith({
    int? speedLevel,
    int? lightRadiusLevel,
    int? magnetRadiusLevel,
    int? shieldCount,
  }) {
    return CharacterStatsModel(
      speedLevel: speedLevel ?? this.speedLevel,
      lightRadiusLevel: lightRadiusLevel ?? this.lightRadiusLevel,
      magnetRadiusLevel: magnetRadiusLevel ?? this.magnetRadiusLevel,
      shieldCount: shieldCount ?? this.shieldCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'speedLevel': speedLevel,
        'lightRadiusLevel': lightRadiusLevel,
        'magnetRadiusLevel': magnetRadiusLevel,
        'shieldCount': shieldCount,
      };

  factory CharacterStatsModel.fromJson(Map<String, dynamic> json) {
    return CharacterStatsModel(
      speedLevel: json['speedLevel'] as int? ?? 1,
      lightRadiusLevel: json['lightRadiusLevel'] as int? ?? 1,
      magnetRadiusLevel: json['magnetRadiusLevel'] as int? ?? 1,
      shieldCount: json['shieldCount'] as int? ?? 0,
    );
  }
}
