import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'kiler_models.dart';

/// Immutable monthly food-waste savings summary for Kilerce's ₺ counter.
class MonthlySavingsSnapshot {
  final String monthKey;
  final int rescuedItemCount;
  final int totalSavedTl;
  final List<String> recentRescuedNames;

  const MonthlySavingsSnapshot({
    required this.monthKey,
    required this.rescuedItemCount,
    required this.totalSavedTl,
    required this.recentRescuedNames,
  });

  const MonthlySavingsSnapshot.empty(this.monthKey)
      : rescuedItemCount = 0,
        totalSavedTl = 0,
        recentRescuedNames = const [];

  Map<String, dynamic> toJson() => {
        'month_key': monthKey,
        'rescued_item_count': rescuedItemCount,
        'total_saved_tl': totalSavedTl,
        'recent_rescued_names': recentRescuedNames,
      };

  factory MonthlySavingsSnapshot.fromJson(
    Map<String, dynamic> json,
    String fallbackMonthKey,
  ) {
    final rawNames = json['recent_rescued_names'];
    final names = rawNames is List
        ? rawNames.map((e) => e.toString().trim()).where((e) => e.isNotEmpty).toList()
        : const <String>[];
    return MonthlySavingsSnapshot(
      monthKey: (json['month_key'] as String?) ?? fallbackMonthKey,
      rescuedItemCount: (json['rescued_item_count'] as num?)?.toInt() ?? 0,
      totalSavedTl: (json['total_saved_tl'] as num?)?.toInt() ?? 0,
      recentRescuedNames: names.take(5).toList(),
    );
  }
}

/// Tracks monthly ₺ savings and rescued pantry item counts in SharedPreferences.
class WasteSavingsService extends ValueNotifier<MonthlySavingsSnapshot> {
  static final WasteSavingsService instance = WasteSavingsService._internal();

  WasteSavingsService._internal()
      : super(MonthlySavingsSnapshot.empty(monthKeyFor(DateTime.now())));

  static const String _prefPrefix = 'kilerce_waste_savings_v1_';
  static const int _maxRecentNames = 5;

  static const Map<String, int> _tagValueTl = {
    'zeytinyagi': 260,
    'kiyma': 220,
    'kusbasi_et': 240,
    'kuzu_eti': 250,
    'balik': 210,
    'tavuk': 145,
    'hindi': 155,
    'hamsi': 135,
    'tereyagi': 165,
    'peynir': 150,
    'kasar': 155,
    'bal': 180,
    'sucuk': 170,
    'avokado': 80,
    'enginar': 85,
  };

  static const Map<String, int> _categoryValueTl = {
    'Et, Tavuk & Yumurta': 140,
    'Süt & Kahvaltılık': 85,
    'Sebze & Meyve': 48,
    'Bakliyat & Tahıl': 62,
    'Sos, Yağ & Baharat': 95,
  };

  static String monthKeyFor(DateTime dt) =>
      '${dt.year}-${dt.month.toString().padLeft(2, '0')}';

  /// Returns whether consuming [item] qualifies as preventing near-expiry or stagnant waste.
  static bool isRescueEligible(PantryItem item) =>
      item.isExpiringSoon || item.isLongWaiting;

  /// Estimates the ₺ value saved when [item] is rescued before going to waste.
  static int estimateItemValueTl(PantryItem item) {
    final int base =
        _tagValueTl[item.normalizedTag] ?? _categoryValueTl[item.category] ?? 65;
    final double ratio = item.quantityLevel.fillRatio;
    return (base * ratio).round().clamp(25, 400);
  }

  /// Loads the persisted savings snapshot for [now]'s calendar month.
  Future<void> loadCurrentMonth({DateTime? now}) async {
    final String key = monthKeyFor(now ?? DateTime.now());
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? raw = prefs.getString('$_prefPrefix$key');
      if (raw == null || raw.trim().isEmpty) {
        value = MonthlySavingsSnapshot.empty(key);
        return;
      }
      final decoded = jsonDecode(raw);
      if (decoded is Map<String, dynamic>) {
        value = MonthlySavingsSnapshot.fromJson(decoded, key);
      }
    } catch (e) {
      debugPrint('WasteSavingsService.loadCurrentMonth error: $e');
      value = MonthlySavingsSnapshot.empty(key);
    }
  }

  /// Records rescued items from [items], updates state, and persists for [now]'s month.
  Future<int> recordRescuedItems(
    Iterable<PantryItem> items, {
    DateTime? now,
  }) async {
    final List<PantryItem> eligible = items.where(isRescueEligible).toList();
    if (eligible.isEmpty) return 0;

    final String key = monthKeyFor(now ?? DateTime.now());
    final MonthlySavingsSnapshot current =
        value.monthKey == key ? value : MonthlySavingsSnapshot.empty(key);

    int addedTl = 0;
    final List<String> updatedNames = [...current.recentRescuedNames];
    for (final item in eligible) {
      addedTl += estimateItemValueTl(item);
      final String cleanName = item.name.trim();
      if (cleanName.isNotEmpty) {
        updatedNames.remove(cleanName);
        updatedNames.insert(0, cleanName);
      }
    }

    final MonthlySavingsSnapshot next = MonthlySavingsSnapshot(
      monthKey: key,
      rescuedItemCount: current.rescuedItemCount + eligible.length,
      totalSavedTl: current.totalSavedTl + addedTl,
      recentRescuedNames: updatedNames.take(_maxRecentNames).toList(),
    );
    value = next;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('$_prefPrefix$key', jsonEncode(next.toJson()));
    } catch (e) {
      debugPrint('WasteSavingsService.recordRescuedItems persist error: $e');
    }
    return addedTl;
  }

  Future<int> recordRescuedItem(PantryItem item, {DateTime? now}) =>
      recordRescuedItems([item], now: now);

  /// Formats a warm social/WhatsApp share summary of this month's savings.
  String buildShareSummary() {
    if (value.rescuedItemCount <= 0) {
      return 'Kilerce ile dolabımdaki ürünleri tazeyken değerlendirip mutfak israfını önlüyorum 🌿';
    }
    return 'Bu ay Kilerce ile ${value.rescuedItemCount} ürünü israf olmadan değerlendirdim ve tahmini ₺${value.totalSavedTl} tasarruf ettim! 🌿🍳';
  }

  @visibleForTesting
  void resetForTesting({DateTime? now}) {
    value = MonthlySavingsSnapshot.empty(monthKeyFor(now ?? DateTime.now()));
  }
}
