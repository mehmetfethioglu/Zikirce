import 'dart:math' as math;
import 'dart:ui';

import 'package:flutter/foundation.dart';

import '../../../../data/models/puzzle_level.dart';
import 'town_map_data.dart';

enum TownLootKind { coin, irfan }

@immutable
class TownLootDrop {
  const TownLootDrop({
    required this.id,
    required this.packId,
    required this.kind,
    required this.amount,
    required this.u,
    required this.v,
    required this.createdAtMs,
  });

  factory TownLootDrop.fromJson(Map<String, dynamic> json) => TownLootDrop(
        id: json['id'] as String,
        packId: json['packId'] as String? ?? '',
        kind: json['kind'] == 'irfan' ? TownLootKind.irfan : TownLootKind.coin,
        amount: (json['amount'] as num?)?.toInt() ?? 1,
        u: (json['u'] as num).toDouble(),
        v: (json['v'] as num).toDouble(),
        createdAtMs: (json['createdAtMs'] as num?)?.toInt() ?? 0,
      );

  final String id;
  final String packId;
  final TownLootKind kind;
  final int amount;
  final double u;
  final double v;
  final int createdAtMs;

  Offset get offset => Offset(u, v);

  TownLootDrop copyWith({int? amount}) => TownLootDrop(
        id: id,
        packId: packId,
        kind: kind,
        amount: amount ?? this.amount,
        u: u,
        v: v,
        createdAtMs: createdAtMs,
      );

  Map<String, dynamic> toJson() => <String, dynamic>{
        'id': id,
        'packId': packId,
        'kind': kind.name,
        'amount': amount,
        'u': u,
        'v': v,
        'createdAtMs': createdAtMs,
      };
}

@immutable
class TownLootPop {
  const TownLootPop({
    required this.id,
    required this.kind,
    required this.amount,
    required this.u,
    required this.v,
    required this.nonce,
  });

  final String id;
  final TownLootKind kind;
  final int amount;
  final double u;
  final double v;
  final int nonce;

  Offset get offset => Offset(u, v);
}

@immutable
class TownLootCollectionResult {
  const TownLootCollectionResult({
    this.collectedDrops = const [],
    this.totalCoins = 0,
    this.totalIrfan = 0,
  });

  static const TownLootCollectionResult empty = TownLootCollectionResult();

  final List<TownLootDrop> collectedDrops;
  final int totalCoins;
  final int totalIrfan;

  bool get isEmpty => collectedDrops.isEmpty;
}

/// Pure policy for spawning, tapping, and capping 25% "Bereket Hasadı" drops
/// along the cobblestone road directly outside the completed Medrese.
abstract final class TownLootPolicy {
  static const int maxActiveDrops = 24;
  static const double defaultMagnetRadius = 0.082;
  static const double tapHitRadius = 0.048;

  static List<TownLootDrop> buildSessionHarvestDrops({
    required String packId,
    required int earnedCoins,
    required int earnedIrfanPoints,
    required TownMapData mapData,
    required List<QuotePack> packs,
    int? seedMs,
  }) {
    final anchors = mapData.medreseAnchors;
    if (anchors.isEmpty || mapData.nodes.isEmpty) return const [];

    final harvestCoins = earnedCoins > 0 ? math.max(2, (earnedCoins * 0.25).round()) : 0;
    final harvestIrfan =
        earnedIrfanPoints > 0 ? math.max(5, (earnedIrfanPoints * 0.25).round()) : 0;
    if (harvestCoins <= 0 && harvestIrfan <= 0) return const [];

    final packIdx = packs.indexWhere((p) => p.id == packId);
    final anchor = anchors[(packIdx >= 0 ? packIdx : 0) % anchors.length];
    final nav = TownRoadNavigator(mapData);
    final roadSpots = _nearbyRoadOffsets(anchor, mapData);

    final coinAmounts = _splitAmount(harvestCoins, minChunks: 3, maxChunks: 5);
    final irfanAmounts = _splitAmount(harvestIrfan, minChunks: 2, maxChunks: 3);
    final nowMs = seedMs ?? DateTime.now().millisecondsSinceEpoch;

    final drops = <TownLootDrop>[];
    final totalChunks = coinAmounts.length + irfanAmounts.length;
    var slotIdx = 0;

    for (var i = 0; i < coinAmounts.length; i++) {
      final pt = _jitterOnRoad(roadSpots, slotIdx++, totalChunks, nav, nowMs + i);
      drops.add(
        TownLootDrop(
          id: 'loot_${nowMs}_c$i',
          packId: packId,
          kind: TownLootKind.coin,
          amount: coinAmounts[i],
          u: pt.dx,
          v: pt.dy,
          createdAtMs: nowMs,
        ),
      );
    }

    for (var i = 0; i < irfanAmounts.length; i++) {
      final pt = _jitterOnRoad(roadSpots, slotIdx++, totalChunks, nav, nowMs + 100 + i);
      drops.add(
        TownLootDrop(
          id: 'loot_${nowMs}_i$i',
          packId: packId,
          kind: TownLootKind.irfan,
          amount: irfanAmounts[i],
          u: pt.dx,
          v: pt.dy,
          createdAtMs: nowMs,
        ),
      );
    }

    return drops;
  }

  static TownLootDrop? findTappedDrop({
    required Offset tapNorm,
    required List<TownLootDrop> drops,
    double hitRadius = tapHitRadius,
  }) {
    TownLootDrop? best;
    var bestDist = hitRadius;
    for (final drop in drops) {
      final d = (drop.offset - tapNorm).distance;
      if (d <= bestDist) {
        bestDist = d;
        best = drop;
      }
    }
    return best;
  }

  static List<TownLootDrop> enforceCap(List<TownLootDrop> drops) {
    if (drops.length <= maxActiveDrops) return List<TownLootDrop>.unmodifiable(drops);
    final overflowCount = drops.length - maxActiveDrops;
    final dropped = drops.take(overflowCount);
    final kept = drops.skip(overflowCount).toList();

    var extraCoins = 0;
    var extraIrfan = 0;
    for (final item in dropped) {
      if (item.kind == TownLootKind.coin) {
        extraCoins += item.amount;
      } else {
        extraIrfan += item.amount;
      }
    }

    if (extraCoins > 0) {
      final idx = kept.lastIndexWhere((d) => d.kind == TownLootKind.coin);
      if (idx >= 0) {
        kept[idx] = kept[idx].copyWith(amount: kept[idx].amount + extraCoins);
      } else if (kept.isNotEmpty) {
        kept[0] = kept[0].copyWith(amount: kept[0].amount + extraCoins);
      }
    }
    if (extraIrfan > 0) {
      final idx = kept.lastIndexWhere((d) => d.kind == TownLootKind.irfan);
      if (idx >= 0) {
        kept[idx] = kept[idx].copyWith(amount: kept[idx].amount + extraIrfan);
      } else if (kept.isNotEmpty) {
        kept[kept.length - 1] = kept.last.copyWith(amount: kept.last.amount + extraIrfan);
      }
    }
    return List<TownLootDrop>.unmodifiable(kept);
  }

  static List<Offset> _nearbyRoadOffsets(TownBuildingAnchor anchor, TownMapData mapData) {
    final nodeMap = {for (final n in mapData.nodes) n.id: n.offset};
    final adj = <String, List<String>>{for (final n in mapData.nodes) n.id: <String>[]};
    for (final edge in mapData.edges) {
      if (edge.length < 2) continue;
      adj[edge[0]]?.add(edge[1]);
      adj[edge[1]]?.add(edge[0]);
    }

    final visited = <String>{anchor.doorNodeId};
    final queue = <String>[anchor.doorNodeId];
    final pts = <Offset>[];
    var head = 0;
    while (head < queue.length && pts.length < 6) {
      final id = queue[head++];
      final pt = nodeMap[id];
      if (pt != null) pts.add(pt);
      if (pts.length >= 4) continue;
      for (final nbr in adj[id] ?? const <String>[]) {
        if (visited.add(nbr)) queue.add(nbr);
      }
    }
    return pts.isEmpty ? [anchor.doorOffset] : pts;
  }

  static Offset _jitterOnRoad(
    List<Offset> roadSpots,
    int slotIdx,
    int totalSlots,
    TownRoadNavigator nav,
    int seed,
  ) {
    final a = roadSpots[slotIdx % roadSpots.length];
    final b = roadSpots[(slotIdx + 1) % roadSpots.length];
    final t = totalSlots <= 1 ? 0.5 : (slotIdx % 3) * 0.35 + 0.15;
    final base = Offset.lerp(a, b, t.clamp(0.0, 1.0))!;
    final angle = ((seed * 1103515245 + 12345) & 0xFFFF) / 65535.0 * math.pi * 2;
    final radius = 0.012 + (slotIdx % 3) * 0.004;
    final candidate = Offset(
      base.dx + math.cos(angle) * radius,
      base.dy + math.sin(angle) * radius,
    );
    return nav.clampToWalkable(candidate, maxDist: 0.022);
  }

  static List<int> _splitAmount(
    int total, {
    required int minChunks,
    required int maxChunks,
  }) {
    if (total <= 0) return const [];
    final count = total < minChunks ? total : math.min(maxChunks, math.max(minChunks, (total / 3).ceil()));
    final base = total ~/ count;
    var rem = total % count;
    return [
      for (var i = 0; i < count; i++) base + (rem-- > 0 ? 1 : 0),
    ];
  }
}
