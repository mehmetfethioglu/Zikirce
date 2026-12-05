import 'dart:async';

import 'package:flutter/material.dart';

import 'town_loot_models.dart';

/// Manages bounded spawn/pop animations and magnetic loot collection checks
/// for [Town25dWorldView] without using any infinite ticker loops.
class TownLootWalkBridge {
  TownLootWalkBridge({
    required TickerProvider vsync,
    required this.onChanged,
  }) {
    popAnimController = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 550),
    )
      ..addListener(onChanged)
      ..addStatusListener((st) {
        if (st == AnimationStatus.completed && floatingPops.isNotEmpty) {
          floatingPops = const [];
          onChanged();
        }
      });

    spawnAnimController = AnimationController(
      vsync: vsync,
      duration: const Duration(milliseconds: 420),
      value: 1.0,
    )..addListener(onChanged);
  }

  final VoidCallback onChanged;
  late final AnimationController popAnimController;
  late final AnimationController spawnAnimController;
  List<TownLootPop> floatingPops = const [];
  int _popNonce = 0;
  bool _disposed = false;

  double get spawnScale =>
      Curves.easeOutBack.transform(spawnAnimController.value.clamp(0.0, 1.0));

  double get popProgress => popAnimController.value;

  void onLootCountChanged(int previousCount, int currentCount) {
    if (currentCount > previousCount) {
      spawnAnimController.forward(from: 0.0);
    }
  }

  void checkHarvestAt({
    required Offset pos,
    required List<TownLootDrop> drops,
    required Future<TownLootCollectionResult> Function(Offset halilNorm)? onCheck,
  }) {
    if (onCheck == null || drops.isEmpty) return;
    unawaited(onCheck(pos).then((res) {
      if (_disposed || res.isEmpty) return;
      floatingPops = <TownLootPop>[
        for (final d in res.collectedDrops)
          TownLootPop(
            id: d.id,
            kind: d.kind,
            amount: d.amount,
            u: d.u,
            v: d.v,
            nonce: ++_popNonce,
          ),
      ];
      onChanged();
      popAnimController.forward(from: 0.0);
    }));
  }

  void dispose() {
    _disposed = true;
    popAnimController.dispose();
    spawnAnimController.dispose();
  }
}
