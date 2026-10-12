import 'package:flutter/material.dart';

class RegionLevelModel {
  final String id;
  final String title;
  final String city;
  final String description;
  final String glbAssetPath;
  final int diamondUnlockCost;
  final bool isUnlockedByDefault;
  final Color themeColor;
  final String iconName;

  const RegionLevelModel({
    required this.id,
    required this.title,
    required this.city,
    required this.description,
    required this.glbAssetPath,
    this.diamondUnlockCost = 0,
    this.isUnlockedByDefault = false,
    this.themeColor = const Color(0xFF00BCD4),
    this.iconName = 'map',
  });

  static const List<RegionLevelModel> defaultRegions = [
    RegionLevelModel(
      id: 'balikligol',
      title: 'Balıklıgöl Labirenti',
      city: 'Şanlıurfa',
      description: 'Tarihi havuz ve dehlizler arasında cehaletten kaç, vecizelerle ışığı yakala.',
      glbAssetPath: 'assets/models/balikligol.glb',
      diamondUnlockCost: 0,
      isUnlockedByDefault: true,
      themeColor: Color(0xFF0288D1),
      iconName: 'water',
    ),
    RegionLevelModel(
      id: 'gobeklitepe',
      title: 'Göbeklitepe Tapınak Parkuru',
      city: 'Şanlıurfa',
      description: 'Tarihin sıfır noktasındaki dikili taşlar arasında kadim vecizeleri keşfet.',
      glbAssetPath: 'assets/models/gobeklitepe.glb',
      diamondUnlockCost: 15,
      isUnlockedByDefault: false,
      themeColor: Color(0xFFFF8F00),
      iconName: 'temple',
    ),
    RegionLevelModel(
      id: 'harranevleri',
      title: 'Harran Kümbet Evleri',
      city: 'Şanlıurfa',
      description: 'Kubbeli toprak evlerin labirent dehlizlerinde bilgelik arayışına çık.',
      glbAssetPath: 'assets/models/harrankulliye.glb',
      diamondUnlockCost: 30,
      isUnlockedByDefault: false,
      themeColor: Color(0xFF8D6E63),
      iconName: 'home',
    ),
    RegionLevelModel(
      id: 'efes',
      title: 'Efes Antik Kenti',
      city: 'İzmir',
      description: 'Mermer sütunlar ve Celcus kütüphanesinin dehlizlerinde bilginin peşinden koş.',
      glbAssetPath: 'assets/models/kumbet.glb',
      diamondUnlockCost: 50,
      isUnlockedByDefault: false,
      themeColor: Color(0xFFAB47BC),
      iconName: 'library',
    ),
    RegionLevelModel(
      id: 'kapadokya',
      title: 'Kapadokya Yeraltı Şehri',
      city: 'Nevşehir',
      description: 'Derinkuyu yeraltı dehlizlerinde cehalete karşı ışık çemberi oluştur.',
      glbAssetPath: 'assets/models/rasathane.glb',
      diamondUnlockCost: 75,
      isUnlockedByDefault: false,
      themeColor: Color(0xFFE64A19),
      iconName: 'cave',
    ),
  ];
}
