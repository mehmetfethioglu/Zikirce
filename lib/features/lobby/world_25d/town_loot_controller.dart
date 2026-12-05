import 'dart:async';
import 'dart:convert';
import 'dart:ui';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/services/sound_service.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../progress/state/progress_controller.dart';
import 'town_loot_models.dart';
import 'town_map_data.dart';

@immutable
class TownLootState {
  const TownLootState({
    this.drops = const [],
    this.lastSpawnNonce = 0,
    this.lastCollectedCoins = 0,
    this.lastCollectedIrfan = 0,
    this.lastCollectedNonce = 0,
  });

  final List<TownLootDrop> drops;
  final int lastSpawnNonce;
  final int lastCollectedCoins;
  final int lastCollectedIrfan;
  final int lastCollectedNonce;

  bool get hasDrops => drops.isNotEmpty;

  int get totalCoins => drops
      .where((d) => d.kind == TownLootKind.coin)
      .fold<int>(0, (sum, d) => sum + d.amount);

  int get totalIrfan => drops
      .where((d) => d.kind == TownLootKind.irfan)
      .fold<int>(0, (sum, d) => sum + d.amount);

  TownLootState copyWith({
    List<TownLootDrop>? drops,
    int? lastSpawnNonce,
    int? lastCollectedCoins,
    int? lastCollectedIrfan,
    int? lastCollectedNonce,
  }) =>
      TownLootState(
        drops: drops ?? this.drops,
        lastSpawnNonce: lastSpawnNonce ?? this.lastSpawnNonce,
        lastCollectedCoins: lastCollectedCoins ?? this.lastCollectedCoins,
        lastCollectedIrfan: lastCollectedIrfan ?? this.lastCollectedIrfan,
        lastCollectedNonce: lastCollectedNonce ?? this.lastCollectedNonce,
      );
}

final townLootControllerProvider =
    StateNotifierProvider<TownLootController, TownLootState>((ref) {
  final prefs = ref.watch(sharedPreferencesProvider);
  final ledger = ref.watch(dailySessionLedgerProvider);
  final sound = ref.watch(soundServiceProvider);
  return TownLootController(
    sharedPreferences: prefs,
    onGrantCoins: (coins) =>
        ref.read(progressControllerProvider.notifier).grantHarvestCoins(coins),
    onGrantIrfan: (points) => ledger.addBonusPoints(
      dateKey: TurkishText.dateKey(DateTime.now()),
      points: points,
    ),
    soundService: sound,
    isSoundEnabled: () => ref.read(progressControllerProvider).progress.soundEnabled,
  );
});

class TownLootController extends StateNotifier<TownLootState> {
  TownLootController({
    required SharedPreferences sharedPreferences,
    required this.onGrantCoins,
    required this.onGrantIrfan,
    SoundService soundService = const NoopSoundService(),
    bool Function()? isSoundEnabled,
  })  : _prefs = sharedPreferences,
        _sound = soundService,
        _isSoundEnabled = isSoundEnabled ?? (() => true),
        super(TownLootState(drops: _loadDrops(sharedPreferences)));

  static const String storageKey = 'cuhela_town_loot_v1';

  final SharedPreferences _prefs;
  final Future<void> Function(int coins) onGrantCoins;
  final Future<void> Function(int irfanPoints) onGrantIrfan;
  final SoundService _sound;
  final bool Function() _isSoundEnabled;
  int _noteStep = 0;

  static List<TownLootDrop> _loadDrops(SharedPreferences prefs) {
    final raw = prefs.getString(storageKey);
    if (raw == null || raw.isEmpty) return const [];
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return const [];
      final parsed = <TownLootDrop>[];
      for (final entry in decoded) {
        if (entry is Map<String, dynamic>) {
          parsed.add(TownLootDrop.fromJson(entry));
        } else if (entry is Map) {
          parsed.add(TownLootDrop.fromJson(Map<String, dynamic>.from(entry)));
        }
      }
      return TownLootPolicy.enforceCap(parsed);
    } catch (_) {
      return const [];
    }
  }

  Future<void> _persistDrops(List<TownLootDrop> drops) async {
    if (drops.isEmpty) {
      await _prefs.remove(storageKey);
    } else {
      await _prefs.setString(
        storageKey,
        jsonEncode([for (final d in drops) d.toJson()]),
      );
    }
  }

  Future<void> spawnSessionHarvest({
    required String packId,
    required int earnedCoins,
    required int earnedIrfanPoints,
    required List<QuotePack> packs,
    TownMapData? mapData,
  }) async {
    final fresh = TownLootPolicy.buildSessionHarvestDrops(
      packId: packId,
      earnedCoins: earnedCoins,
      earnedIrfanPoints: earnedIrfanPoints,
      mapData: mapData ?? TownMapData.fallback,
      packs: packs,
    );
    if (fresh.isEmpty) return;
    final nextDrops = TownLootPolicy.enforceCap([...state.drops, ...fresh]);
    state = state.copyWith(
      drops: nextDrops,
      lastSpawnNonce: state.lastSpawnNonce + 1,
    );
    await _persistDrops(nextDrops);
  }

  Future<TownLootCollectionResult> collectNearby({
    required Offset halilNorm,
    double magnetRadius = TownLootPolicy.defaultMagnetRadius,
  }) async {
    if (state.drops.isEmpty) return TownLootCollectionResult.empty;

    final collected = <TownLootDrop>[];
    final remaining = <TownLootDrop>[];
    for (final drop in state.drops) {
      if ((drop.offset - halilNorm).distance <= magnetRadius) {
        collected.add(drop);
      } else {
        remaining.add(drop);
      }
    }
    if (collected.isEmpty) return TownLootCollectionResult.empty;

    var coins = 0;
    var irfan = 0;
    for (final drop in collected) {
      if (drop.kind == TownLootKind.coin) {
        coins += drop.amount;
      } else {
        irfan += drop.amount;
      }
    }

    // Commit remaining drops synchronously before async credit to prevent double collection.
    state = state.copyWith(
      drops: List<TownLootDrop>.unmodifiable(remaining),
      lastCollectedCoins: coins,
      lastCollectedIrfan: irfan,
      lastCollectedNonce: state.lastCollectedNonce + 1,
    );
    if (remaining.isEmpty) _noteStep = 0;

    if (_isSoundEnabled()) {
      if (remaining.isEmpty) {
        unawaited(_sound.play(GameSound.bonus));
      } else {
        unawaited(_sound.playTileNote(_noteStep++));
      }
    }

    await _persistDrops(remaining);
    if (coins > 0) await onGrantCoins(coins);
    if (irfan > 0) await onGrantIrfan(irfan);

    return TownLootCollectionResult(
      collectedDrops: List<TownLootDrop>.unmodifiable(collected),
      totalCoins: coins,
      totalIrfan: irfan,
    );
  }

  Future<TownLootCollectionResult> collectAll() => collectNearby(
        halilNorm: const Offset(0.5, 0.5),
        magnetRadius: 2.0,
      );
}
