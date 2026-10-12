import 'package:flutter_riverpod/flutter_riverpod.dart';

class DecorItem {
  final String id;
  final String name;
  final int selectedStyleIndex;
  final List<String> styleNames;
  final int level;
  final int upgradeCostCoins;

  DecorItem({
    required this.id,
    required this.name,
    required this.selectedStyleIndex,
    required this.styleNames,
    required this.level,
    required this.upgradeCostCoins,
  });

  DecorItem copyWith({
    int? selectedStyleIndex,
    int? level,
    int? upgradeCostCoins,
  }) {
    return DecorItem(
      id: id,
      name: name,
      selectedStyleIndex: selectedStyleIndex ?? this.selectedStyleIndex,
      styleNames: styleNames,
      level: level ?? this.level,
      upgradeCostCoins: upgradeCostCoins ?? this.upgradeCostCoins,
    );
  }
}

class DecorState {
  final int coins;
  final int gems;
  final List<DecorItem> items;

  DecorState({
    this.coins = 1200,
    this.gems = 50,
    required this.items,
  });

  DecorState copyWith({
    int? coins,
    int? gems,
    List<DecorItem>? items,
  }) {
    return DecorState(
      coins: coins ?? this.coins,
      gems: gems ?? this.gems,
      items: items ?? this.items,
    );
  }
}

class DecorNotifier extends StateNotifier<DecorState> {
  DecorNotifier()
      : super(DecorState(
          items: [
            DecorItem(
              id: 'desk_1',
              name: 'Sokrates Çalışma Masası',
              selectedStyleIndex: 0,
              styleNames: ['Klasik Ahşap', 'Mermer İskenderiye', 'Altın Rölyef'],
              level: 1,
              upgradeCostCoins: 300,
            ),
            DecorItem(
              id: 'shelf_1',
              name: 'Ana Bilgi Rafları',
              selectedStyleIndex: 0,
              styleNames: ['Koyu Meşe', 'Barok Oymalı', 'Görkemli Kristal'],
              level: 1,
              upgradeCostCoins: 500,
            ),
            DecorItem(
              id: 'tree_pot',
              name: 'Bilgi Ağacı Saksısı',
              selectedStyleIndex: 0,
              styleNames: ['Zeytin Dalı', 'Babil Sarmalağı', 'Defne Çelengi'],
              level: 1,
              upgradeCostCoins: 400,
            ),
          ],
        ));

  void selectStyle(String itemId, int styleIndex) {
    state = state.copyWith(
      items: state.items.map((item) {
        if (item.id == itemId) {
          return item.copyWith(selectedStyleIndex: styleIndex);
        }
        return item;
      }).toList(),
    );
  }

  bool upgradeItem(String itemId) {
    final itemIndex = state.items.indexWhere((i) => i.id == itemId);
    if (itemIndex == -1) return false;

    final item = state.items[itemIndex];
    if (state.coins >= item.upgradeCostCoins) {
      final updatedItem = item.copyWith(
        level: item.level + 1,
        upgradeCostCoins: (item.upgradeCostCoins * 1.5).round(),
      );
      final updatedList = List<DecorItem>.from(state.items);
      updatedList[itemIndex] = updatedItem;

      state = state.copyWith(
        coins: state.coins - item.upgradeCostCoins,
        items: updatedList,
      );
      return true;
    }
    return false;
  }
}

final decorProvider = StateNotifierProvider<DecorNotifier, DecorState>((ref) {
  return DecorNotifier();
});
