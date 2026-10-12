import 'package:flutter/material.dart';

enum MascotTowerType {
  sokrates, // Felsefe: Slow & Freeze
  ibnSina,  // Tıp: Poison & AoE DOT
  einstein, // Bilim: High single-target Laser
  mimarSinan, // Mimari: Barricade & Defense
}

class MascotTowerCardModel {
  final String id;
  final String name;
  final String title;
  final MascotTowerType type;
  final int level;
  final int cardCount;
  final int cardsNeededForNextLevel;
  final double damage;
  final double attackRange;
  final double attackRate; // Attacks per second
  final int manaCost;
  final Color themeColor;
  final String iconSymbol;
  final String quote;

  const MascotTowerCardModel({
    required this.id,
    required this.name,
    required this.title,
    required this.type,
    this.level = 1,
    this.cardCount = 0,
    this.cardsNeededForNextLevel = 5,
    required this.damage,
    required this.attackRange,
    required this.attackRate,
    required this.manaCost,
    required this.themeColor,
    required this.iconSymbol,
    required this.quote,
  });

  MascotTowerCardModel copyWith({
    int? level,
    int? cardCount,
    int? cardsNeededForNextLevel,
    double? damage,
    double? attackRange,
    double? attackRate,
    int? manaCost,
  }) {
    return MascotTowerCardModel(
      id: id,
      name: name,
      title: title,
      type: type,
      level: level ?? this.level,
      cardCount: cardCount ?? this.cardCount,
      cardsNeededForNextLevel: cardsNeededForNextLevel ?? this.cardsNeededForNextLevel,
      damage: damage ?? this.damage,
      attackRange: attackRange ?? this.attackRange,
      attackRate: attackRate ?? this.attackRate,
      manaCost: manaCost ?? this.manaCost,
      themeColor: themeColor,
      iconSymbol: iconSymbol,
      quote: quote,
    );
  }

  static List<MascotTowerCardModel> defaultTowers() {
    return [
      const MascotTowerCardModel(
        id: 'sokrates',
        name: 'Sokrates',
        title: 'Felsefe & Sorgulama',
        type: MascotTowerType.sokrates,
        level: 1,
        cardCount: 3,
        cardsNeededForNextLevel: 5,
        damage: 15.0,
        attackRange: 180.0,
        attackRate: 1.0,
        manaCost: 40,
        themeColor: Color(0xFFF59E0B),
        iconSymbol: '🦉',
        quote: 'Bildiğim tek şey, hiçbir şey bilmediğimdir. Sorgulama düşmanı dondurur!',
      ),
      const MascotTowerCardModel(
        id: 'ibn_sina',
        name: 'İbn-i Sina',
        title: 'Tıp & Şifa',
        type: MascotTowerType.ibnSina,
        level: 1,
        cardCount: 2,
        cardsNeededForNextLevel: 5,
        damage: 10.0, // Poison DOT
        attackRange: 160.0,
        attackRate: 1.2,
        manaCost: 50,
        themeColor: Color(0xFF10B981),
        iconSymbol: '🩺',
        quote: 'Aletlerin en faydalısı kalemdir. Şifalı iksirler alan hasarı verir!',
      ),
      const MascotTowerCardModel(
        id: 'einstein',
        name: 'Einstein',
        title: 'Fizik & Uzay',
        type: MascotTowerType.einstein,
        level: 1,
        cardCount: 4,
        cardsNeededForNextLevel: 5,
        damage: 40.0,
        attackRange: 220.0,
        attackRate: 0.7,
        manaCost: 75,
        themeColor: Color(0xFF8B5CF6),
        iconSymbol: '⚛️',
        quote: 'Hayal gücü bilgiden önemlidir. Lazer ışını yüksek tekil hasar atar!',
      ),
      const MascotTowerCardModel(
        id: 'mimar_sinan',
        name: 'Mimar Sinan',
        title: 'Mimari & Taş İşçiliği',
        type: MascotTowerType.mimarSinan,
        level: 1,
        cardCount: 1,
        cardsNeededForNextLevel: 5,
        damage: 8.0,
        attackRange: 120.0,
        attackRate: 1.5,
        manaCost: 30,
        themeColor: Color(0xFF3B82F6),
        iconSymbol: '🏛️',
        quote: 'Kubbelerim sarsılmaz! Taş barikatlar düşmanları durdurur!',
      ),
    ];
  }
}
