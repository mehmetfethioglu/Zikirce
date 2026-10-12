import 'dart:async';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/services/audio_effects_service.dart';
import 'package:lugat/features/isometric_map/domain/models/building_model.dart';

class CityBuildingState {
  final int gold;
  final List<BuildingModel> buildings;
  final String? activeBuildingId;

  const CityBuildingState({
    required this.gold,
    required this.buildings,
    this.activeBuildingId,
  });

  int get totalPassiveIncomePerSec {
    int total = 0;
    for (final b in buildings) {
      if (b.isUnlocked) {
        total += b.incomePerSec * b.currentLevel;
      }
    }
    return total;
  }

  CityBuildingState copyWith({
    int? gold,
    List<BuildingModel>? buildings,
    String? activeBuildingId,
  }) {
    return CityBuildingState(
      gold: gold ?? this.gold,
      buildings: buildings ?? this.buildings,
      activeBuildingId: activeBuildingId ?? this.activeBuildingId,
    );
  }
}

class CityBuildingNotifier extends StateNotifier<CityBuildingState> {
  Timer? _incomeTimer;

  static const String baseGroundGlb = 'assets/models/zemin4.glb';
  static const String stonePathGlb = 'assets/models/zemin3.glb';

  CityBuildingNotifier()
      : super(
          const CityBuildingState(
            gold: 100,
            buildings: [
              BuildingModel(
                id: 'balikligol',
                name: '🐟 Balıklıgöl & Aynzeliha',
                glbPath: 'assets/models/balikligol.glb',
                cost: 6,
                incomePerSec: 5,
                posX: -4.8,
                posY: -3.8,
                padX: -3.6,
                padY: -3.2,
                description: 'Hz. İbrahim\'in ateşe atıldığı yer olarak bilinen kutsal merkez.',
              ),
              BuildingModel(
                id: 'gobeklitepe',
                name: '🏛️ Göbeklitepe Tapınağı',
                glbPath: 'assets/models/gobeklitepe.glb',
                cost: 15,
                incomePerSec: 15,
                posX: 4.8,
                posY: -3.8,
                padX: 3.6,
                padY: -3.2,
                description: 'Tarihin sıfır noktası. İnsanlığın bilinen en eski inanç ve kültür merkezi.',
              ),
              BuildingModel(
                id: 'cami',
                name: '🕌 Halil-ür Rahman Camii',
                glbPath: 'assets/models/cami.glb',
                cost: 30,
                incomePerSec: 35,
                posX: -4.8,
                posY: 3.8,
                padX: -3.6,
                padY: 3.2,
                description: 'Kadim Şanlıurfa mimarisinin ve maneviyatının simge yapısı.',
              ),
              BuildingModel(
                id: 'harrankulliye',
                name: '🏫 Harran Külliyesi',
                glbPath: 'assets/models/harrankulliye.glb',
                cost: 60,
                incomePerSec: 75,
                posX: 4.8,
                posY: 3.8,
                padX: 3.6,
                padY: 3.2,
                description: 'Dünyanın en eski üniversitelerinden biri olan kadim ilim yuvası.',
              ),
            ],
          ),
        ) {
    _startPassiveIncomeTimer();
  }

  void _startPassiveIncomeTimer() {
    _incomeTimer?.cancel();
    _incomeTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      final inc = state.totalPassiveIncomePerSec;
      if (inc > 0) {
        state = state.copyWith(gold: state.gold + inc);
      }
    });
  }

  @override
  void dispose() {
    _incomeTimer?.cancel();
    super.dispose();
  }

  void addGold(int amount) {
    if (amount > 0) {
      state = state.copyWith(gold: state.gold + amount);
    }
  }

  bool startConstruction(String buildingId, int goldToPay, double nowMs, {double durationMs = 3000.0}) {
    if (state.gold < goldToPay || goldToPay <= 0) return false;

    final list = state.buildings.map((b) {
      if (b.id == buildingId) {
        final newRemaining = (b.costRemaining - goldToPay).clamp(0, b.cost);
        final bool isFullyFunded = newRemaining <= 0;
        return b.copyWith(
          costRemaining: newRemaining,
          isUnderConstruction: isFullyFunded ? true : b.isUnderConstruction,
          constructionEndTimeMs: isFullyFunded ? (nowMs + durationMs) : b.constructionEndTimeMs,
          constructionDurationMs: durationMs,
        );
      }
      return b;
    }).toList();

    state = state.copyWith(
      gold: state.gold - goldToPay,
      buildings: list,
    );
    return true;
  }

  List<String> checkConstructionProgress(double nowMs) {
    final List<String> completedIds = [];
    bool stateChanged = false;

    final list = state.buildings.map((b) {
      if (b.isUnderConstruction && nowMs >= b.constructionEndTimeMs) {
        completedIds.add(b.id);
        stateChanged = true;
        final nextLevel = b.currentLevel + 1;
        final nextCost = (b.cost * 1.8).round();
        return b.copyWith(
          currentLevel: nextLevel,
          cost: nextCost,
          costRemaining: nextCost,
          incomePerSec: (b.incomePerSec * 1.6).round(),
          isUnderConstruction: false,
          constructionEndTimeMs: 0.0,
        );
      }
      return b;
    }).toList();

    if (stateChanged) {
      AudioEffectsService.playBuildingUpgradeSound();
      state = state.copyWith(buildings: list);
    }
    return completedIds;
  }

  bool depositCoins(String buildingId, int amount) {
    if (state.gold < amount) return false;
    bool leveledUp = false;
    final list = state.buildings.map((b) {
      if (b.id == buildingId) {
        final newRemaining = b.costRemaining - amount;
        if (newRemaining <= 0) {
          leveledUp = true;
          final nextLevel = b.currentLevel + 1;
          final nextCost = (b.cost * 1.8).round();
          return b.copyWith(
            currentLevel: nextLevel,
            cost: nextCost,
            costRemaining: nextCost,
            incomePerSec: (b.incomePerSec * 1.6).round(),
          );
        } else {
          return b.copyWith(costRemaining: newRemaining);
        }
      }
      return b;
    }).toList();

    if (leveledUp) {
      AudioEffectsService.playBuildingUpgradeSound();
    }

    state = state.copyWith(
      gold: state.gold - amount,
      buildings: list,
    );
    final updated = list.firstWhere((b) => b.id == buildingId);
    return updated.costRemaining == updated.cost;
  }
}

final cityBuildingProvider =
    StateNotifierProvider<CityBuildingNotifier, CityBuildingState>((ref) {
  return CityBuildingNotifier();
});
