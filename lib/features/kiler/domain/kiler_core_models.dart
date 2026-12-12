import 'package:flutter/material.dart';

enum StorageZone {
  fridge('FRIDGE', 'Buzdolabı', '❄️', Icons.kitchen_rounded),
  pantry('PANTRY', 'Kiler & Erzak', '🏺', Icons.inventory_2_rounded),
  freezer('FREEZER', 'Dondurucu', '🧊', Icons.ac_unit_rounded);

  final String dbCode;
  final String label;
  final String emoji;
  final IconData icon;

  const StorageZone(this.dbCode, this.label, this.emoji, this.icon);

  static StorageZone fromDb(String? code) {
    for (final z in StorageZone.values) {
      if (z.dbCode == code) return z;
    }
    return StorageZone.fridge;
  }
}

enum QuantityLevel {
  full('FULL', 'Tam Dolu', 1.0),
  half('HALF', 'Yarım', 0.55),
  low('LOW', 'Az Kaldı', 0.22);

  final String dbCode;
  final String label;
  final double fillRatio;

  const QuantityLevel(this.dbCode, this.label, this.fillRatio);

  static QuantityLevel fromDb(String? code) {
    for (final q in QuantityLevel.values) {
      if (q.dbCode == code) return q;
    }
    return QuantityLevel.full;
  }

  QuantityLevel get nextStepDown {
    switch (this) {
      case QuantityLevel.full:
        return QuantityLevel.half;
      case QuantityLevel.half:
        return QuantityLevel.low;
      case QuantityLevel.low:
        return QuantityLevel.low;
    }
  }
}

class PantryItem {
  @visibleForTesting
  static DateTime Function() clock = DateTime.now;

  final int? id;
  final String? barcode;
  final String name;
  final String normalizedTag;
  final String brand;
  final String category;
  final StorageZone storageZone;
  final QuantityLevel quantityLevel;
  final String unitLabel;
  final int healthScore;
  final int addedAt;
  final int expiresAt;

  const PantryItem({
    this.id,
    this.barcode,
    required this.name,
    required this.normalizedTag,
    required this.brand,
    required this.category,
    required this.storageZone,
    required this.quantityLevel,
    required this.unitLabel,
    required this.healthScore,
    required this.addedAt,
    required this.expiresAt,
  });

  int get daysRemaining {
    final nowMs = clock().millisecondsSinceEpoch;
    final diffMs = expiresAt - nowMs;
    return (diffMs / 86400000).ceil();
  }

  int get daysInPantry {
    final nowMs = clock().millisecondsSinceEpoch;
    final diffMs = nowMs - addedAt;
    if (diffMs <= 0) return 0;
    return diffMs ~/ 86400000;
  }

  double get shelfLifeElapsedRatio {
    final totalSpan = expiresAt - addedAt;
    if (totalSpan <= 0) return 1.0;
    final elapsed = clock().millisecondsSinceEpoch - addedAt;
    if (elapsed <= 0) return 0.0;
    return (elapsed / totalSpan).clamp(0.0, 2.0);
  }

  bool get isExpired => daysRemaining < 0;
  bool get isExpiringSoon => daysRemaining >= 0 && daysRemaining <= 3;

  /// Detects stagnant products waiting long enough to risk spoilage or clutter.
  bool get isLongWaiting {
    if (isExpired || isExpiringSoon) return false;
    final inDays = daysInPantry;
    if (storageZone == StorageZone.fridge) {
      return inDays >= 5;
    }
    return (inDays >= 14 && shelfLifeElapsedRatio >= 0.55) || inDays >= 21;
  }

  bool get needsWasteRescue => isExpired || isExpiringSoon || isLongWaiting;

  int get rescuePriorityScore {
    if (isExpired) return 100;
    if (isExpiringSoon) {
      return (95 - (daysRemaining * 5)).clamp(80, 95);
    }
    if (isLongWaiting) {
      return 50 + daysInPantry.clamp(0, 30);
    }
    return 0;
  }

  String get waitingReasonLabel {
    if (isExpired) {
      return 'Tazelik süresini ${daysRemaining.abs()}g geçti — bir kontrol et';
    }
    if (daysRemaining == 0) return 'Bugün son günü — sofrada değerlendirelim';
    if (isExpiringSoon) return 'Son $daysRemaining gün — tazeyken değerlendir';
    if (isLongWaiting) {
      return '$daysInPantry gündür dolapta bekliyor — bir tarif seçelim mi?';
    }
    return freshnessLabel;
  }

  String get freshnessLabel {
    final days = daysRemaining;
    if (days < 0) return 'Kontrol Et (${days.abs()}g geçti)';
    if (days == 0) return 'Bugün Son Gün';
    if (days <= 3) return 'Son $days Gün · Tazeyken Kullan';
    if (days > 45) return '${(days / 30).round()} Ay Taze';
    return '$days Gün Taze';
  }

  PantryItem copyWith({
    int? id,
    String? barcode,
    String? name,
    String? normalizedTag,
    String? brand,
    String? category,
    StorageZone? storageZone,
    QuantityLevel? quantityLevel,
    String? unitLabel,
    int? healthScore,
    int? addedAt,
    int? expiresAt,
  }) {
    return PantryItem(
      id: id ?? this.id,
      barcode: barcode ?? this.barcode,
      name: name ?? this.name,
      normalizedTag: normalizedTag ?? this.normalizedTag,
      brand: brand ?? this.brand,
      category: category ?? this.category,
      storageZone: storageZone ?? this.storageZone,
      quantityLevel: quantityLevel ?? this.quantityLevel,
      unitLabel: unitLabel ?? this.unitLabel,
      healthScore: healthScore ?? this.healthScore,
      addedAt: addedAt ?? this.addedAt,
      expiresAt: expiresAt ?? this.expiresAt,
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'barcode': barcode,
        'name': name,
        'normalized_tag': normalizedTag,
        'brand': brand,
        'category': category,
        'storage_zone': storageZone.dbCode,
        'quantity_level': quantityLevel.dbCode,
        'unit_label': unitLabel,
        'health_score': healthScore,
        'added_at': addedAt,
        'expires_at': expiresAt,
      };

  factory PantryItem.fromMap(Map<String, dynamic> map) {
    return PantryItem(
      id: map['id'] as int?,
      barcode: map['barcode'] as String?,
      name: (map['name'] as String?) ?? 'Ürün',
      normalizedTag: (map['normalized_tag'] as String?) ?? 'genel',
      brand: (map['brand'] as String?) ?? 'Mutfak',
      category: (map['category'] as String?) ?? 'Genel Gıda',
      storageZone: StorageZone.fromDb(map['storage_zone'] as String?),
      quantityLevel: QuantityLevel.fromDb(map['quantity_level'] as String?),
      unitLabel: (map['unit_label'] as String?) ?? '1 Paket',
      healthScore: (map['health_score'] as int?) ?? 85,
      addedAt: (map['added_at'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
      expiresAt: (map['expires_at'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
    );
  }
}

class ShoppingListItem {
  final int? id;
  final String name;
  final String normalizedTag;
  final String category;
  final bool isChecked;
  final String sourceNote;
  final int addedAt;

  const ShoppingListItem({
    this.id,
    required this.name,
    required this.normalizedTag,
    required this.category,
    this.isChecked = false,
    this.sourceNote = 'Manuel eklendi',
    required this.addedAt,
  });

  ShoppingListItem copyWith({
    int? id,
    String? name,
    String? normalizedTag,
    String? category,
    bool? isChecked,
    String? sourceNote,
    int? addedAt,
  }) {
    return ShoppingListItem(
      id: id ?? this.id,
      name: name ?? this.name,
      normalizedTag: normalizedTag ?? this.normalizedTag,
      category: category ?? this.category,
      isChecked: isChecked ?? this.isChecked,
      sourceNote: sourceNote ?? this.sourceNote,
      addedAt: addedAt ?? this.addedAt,
    );
  }

  Map<String, dynamic> toMap() => {
        if (id != null) 'id': id,
        'name': name,
        'normalized_tag': normalizedTag,
        'category': category,
        'is_checked': isChecked ? 1 : 0,
        'source_note': sourceNote,
        'added_at': addedAt,
      };

  factory ShoppingListItem.fromMap(Map<String, dynamic> map) {
    return ShoppingListItem(
      id: map['id'] as int?,
      name: (map['name'] as String?) ?? 'Ürün',
      normalizedTag: (map['normalized_tag'] as String?) ?? 'genel',
      category: (map['category'] as String?) ?? 'Genel Gıda',
      isChecked: ((map['is_checked'] as int?) ?? 0) == 1,
      sourceNote: (map['source_note'] as String?) ?? '',
      addedAt: (map['added_at'] as int?) ?? DateTime.now().millisecondsSinceEpoch,
    );
  }
}

enum QuantityConsumptionAction {
  stepDown('Azaldı'),
  finished('Bitti (Alışverişe)');

  final String label;
  const QuantityConsumptionAction(this.label);
}
