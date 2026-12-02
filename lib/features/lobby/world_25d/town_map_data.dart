import 'dart:ui';

import 'package:flutter/foundation.dart';

export 'town_road_navigator.dart';

@immutable
class TownNode {
  const TownNode({required this.id, required this.u, required this.v});

  factory TownNode.fromJson(Map<String, dynamic> json) => TownNode(
        id: json['id'] as String,
        u: (json['u'] as num).toDouble(),
        v: (json['v'] as num).toDouble(),
      );

  final String id;
  final double u;
  final double v;

  Offset get offset => Offset(u, v);
}

@immutable
class TownOccluder {
  const TownOccluder({
    required this.id,
    required this.asset,
    required this.u0,
    required this.v0,
    required this.u1,
    required this.v1,
    required this.sortV,
  });

  factory TownOccluder.fromJson(Map<String, dynamic> json) => TownOccluder(
        id: json['id'] as String,
        asset: json['asset'] as String,
        u0: (json['u0'] as num).toDouble(),
        v0: (json['v0'] as num).toDouble(),
        u1: (json['u1'] as num).toDouble(),
        v1: (json['v1'] as num).toDouble(),
        sortV: (json['sortV'] as num).toDouble(),
      );

  final String id;
  final String asset;
  final double u0;
  final double v0;
  final double u1;
  final double v1;
  final double sortV;
}

enum TownLandmarkKind {
  medrese,
  daily27,
  monument;

  static TownLandmarkKind fromJson(String? raw) {
    switch (raw) {
      case 'daily27':
        return TownLandmarkKind.daily27;
      case 'monument':
        return TownLandmarkKind.monument;
      default:
        return TownLandmarkKind.medrese;
    }
  }
}

@immutable
class TownBuildingAnchor {
  const TownBuildingAnchor({
    required this.id,
    required this.doorNodeId,
    required this.doorU,
    required this.doorV,
    required this.baseU,
    required this.baseV,
    required this.labelU,
    required this.labelV,
    this.kind = TownLandmarkKind.medrese,
    this.hitRadius = 0.068,
    this.occluderId,
  });

  factory TownBuildingAnchor.fromJson(Map<String, dynamic> json) =>
      TownBuildingAnchor(
        id: json['id'] as String,
        doorNodeId: json['doorNodeId'] as String,
        doorU: (json['doorU'] as num).toDouble(),
        doorV: (json['doorV'] as num).toDouble(),
        baseU: (json['baseU'] as num).toDouble(),
        baseV: (json['baseV'] as num).toDouble(),
        labelU: (json['labelU'] as num).toDouble(),
        labelV: (json['labelV'] as num).toDouble(),
        kind: TownLandmarkKind.fromJson(json['kind'] as String?),
        hitRadius: (json['hitRadius'] as num?)?.toDouble() ?? 0.068,
        occluderId: json['occluderId'] as String?,
      );

  final String id;
  final String doorNodeId;
  final double doorU;
  final double doorV;
  final double baseU;
  final double baseV;
  final double labelU;
  final double labelV;
  final TownLandmarkKind kind;
  final double hitRadius;
  final String? occluderId;

  Offset get doorOffset => Offset(doorU, doorV);
  Offset get baseOffset => Offset(baseU, baseV);
}

@immutable
class HalilSpriteMeta {
  const HalilSpriteMeta({
    required this.walkAsset,
    required this.idleAsset,
    required this.frameWidth,
    required this.frameHeight,
    required this.walkFrames,
    required this.idleFrames,
    required this.directions,
    required this.anchorX,
    required this.anchorY,
  });

  factory HalilSpriteMeta.fromJson(Map<String, dynamic> json) =>
      HalilSpriteMeta(
        walkAsset: json['walkAsset'] as String,
        idleAsset: json['idleAsset'] as String,
        frameWidth: (json['frameWidth'] as num).toInt(),
        frameHeight: (json['frameHeight'] as num).toInt(),
        walkFrames: (json['walkFrames'] as num).toInt(),
        idleFrames: (json['idleFrames'] as num).toInt(),
        directions: (json['directions'] as num).toInt(),
        anchorX: (json['anchorX'] as num).toDouble(),
        anchorY: (json['anchorY'] as num).toDouble(),
      );

  final String walkAsset;
  final String idleAsset;
  final int frameWidth;
  final int frameHeight;
  final int walkFrames;
  final int idleFrames;
  final int directions;
  final double anchorX;
  final double anchorY;
}

@immutable
class TownMapData {
  const TownMapData({
    required this.mapAsset,
    required this.mapWidth,
    required this.mapHeight,
    required this.halilHeightNorm,
    required this.halil,
    required this.occluders,
    required this.nodes,
    required this.edges,
    required this.buildings,
  });

  factory TownMapData.fromJson(Map<String, dynamic> json) => TownMapData(
        mapAsset: json['mapAsset'] as String,
        mapWidth: (json['mapWidth'] as num).toInt(),
        mapHeight: (json['mapHeight'] as num).toInt(),
        halilHeightNorm: (json['halilHeightNorm'] as num).toDouble(),
        halil: HalilSpriteMeta.fromJson(json['halil'] as Map<String, dynamic>),
        occluders: (json['occluders'] as List<dynamic>)
            .map((e) => TownOccluder.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        nodes: (json['nodes'] as List<dynamic>)
            .map((e) => TownNode.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
        edges: (json['edges'] as List<dynamic>)
            .map((e) => (e as List<dynamic>).cast<String>())
            .toList(growable: false),
        buildings: (json['buildings'] as List<dynamic>)
            .map((e) => TownBuildingAnchor.fromJson(e as Map<String, dynamic>))
            .toList(growable: false),
      );

  /// Synchronous default matching the 10-landmark portrait S-curve town masterplan.
  static final TownMapData fallback = TownMapData(
    mapAsset: 'assets/world_25d/town_map.webp',
    mapWidth: 1080,
    mapHeight: 2160,
    halilHeightNorm: 0.01098,
    halil: const HalilSpriteMeta(
      walkAsset: 'assets/world_25d/halil_walk_sheet.webp',
      idleAsset: 'assets/world_25d/halil_idle_sheet.webp',
      frameWidth: 160,
      frameHeight: 160,
      walkFrames: 8,
      idleFrames: 4,
      directions: 5,
      anchorX: 0.5,
      anchorY: 0.79263,
    ),
    occluders: const [],
    nodes: const [
      TownNode(id: 'road_0', u: 0.5, v: 0.96246),
      TownNode(id: 'road_1', u: 0.46974, v: 0.93253),
      TownNode(id: 'road_2', u: 0.43684, v: 0.89461),
      TownNode(id: 'road_3', u: 0.41645, v: 0.86093),
      TownNode(id: 'road_4', u: 0.41579, v: 0.83075),
      TownNode(id: 'road_5', u: 0.45689, v: 0.80905),
      TownNode(id: 'road_6', u: 0.51053, v: 0.79084),
      TownNode(id: 'road_7', u: 0.55789, v: 0.77313),
      TownNode(id: 'road_8', u: 0.58947, v: 0.75492),
      TownNode(id: 'road_9', u: 0.58782, v: 0.73321),
      TownNode(id: 'road_10', u: 0.55789, v: 0.71101),
      TownNode(id: 'road_11', u: 0.48026, v: 0.69106),
      TownNode(id: 'road_12', u: 0.41053, v: 0.6711),
      TownNode(id: 'road_13', u: 0.40758, v: 0.6489),
      TownNode(id: 'road_14', u: 0.44211, v: 0.6272),
      TownNode(id: 'road_15', u: 0.52105, v: 0.60973),
      TownNode(id: 'road_16', u: 0.59474, v: 0.59128),
      TownNode(id: 'road_17', u: 0.60132, v: 0.56633),
      TownNode(id: 'road_18', u: 0.58421, v: 0.53939),
      TownNode(id: 'road_19', u: 0.56118, v: 0.51345),
      TownNode(id: 'road_20', u: 0.54737, v: 0.4875),
      TownNode(id: 'road_21', u: 0.58453, v: 0.46031),
      TownNode(id: 'road_22', u: 0.61053, v: 0.43562),
      TownNode(id: 'road_23', u: 0.55626, v: 0.41815),
      TownNode(id: 'road_24', u: 0.48421, v: 0.40369),
      TownNode(id: 'road_25', u: 0.43487, v: 0.39021),
      TownNode(id: 'road_26', u: 0.40526, v: 0.37575),
      TownNode(id: 'road_27', u: 0.40626, v: 0.35579),
      TownNode(id: 'road_28', u: 0.43684, v: 0.33584),
      TownNode(id: 'road_29', u: 0.52139, v: 0.32137),
      TownNode(id: 'road_30', u: 0.59474, v: 0.3079),
      TownNode(id: 'road_31', u: 0.58289, v: 0.29168),
      TownNode(id: 'road_32', u: 0.53684, v: 0.27597),
      TownNode(id: 'road_33', u: 0.46842, v: 0.26399),
      TownNode(id: 'road_34', u: 0.42105, v: 0.25202),
      TownNode(id: 'road_35', u: 0.46908, v: 0.23455),
      TownNode(id: 'road_36', u: 0.53158, v: 0.22009),
      TownNode(id: 'door_kumbet_l1', u: 0.313, v: 0.83229),
      TownNode(id: 'door_kumbet_r1', u: 0.68411, v: 0.75893),
      TownNode(id: 'door_kumbet_l2', u: 0.30611, v: 0.67511),
      TownNode(id: 'door_kumbet_r2', u: 0.691, v: 0.59776),
      TownNode(id: 'door_kumbet_r3', u: 0.70516, v: 0.43715),
      TownNode(id: 'door_cami', u: 0.56421, v: 0.20182),
      TownNode(id: 'door_harrankulliye', u: 0.309, v: 0.37481),
      TownNode(id: 'door_rasathane', u: 0.31337, v: 0.2486),
      TownNode(id: 'door_balikligol', u: 0.49411, v: 0.51749),
      TownNode(id: 'door_gobeklitepe', u: 0.69916, v: 0.30943),
    ],
    edges: const [
      ['road_0', 'road_1'],
      ['road_1', 'road_2'],
      ['road_2', 'road_3'],
      ['road_3', 'road_4'],
      ['road_4', 'road_5'],
      ['road_5', 'road_6'],
      ['road_6', 'road_7'],
      ['road_7', 'road_8'],
      ['road_8', 'road_9'],
      ['road_9', 'road_10'],
      ['road_10', 'road_11'],
      ['road_11', 'road_12'],
      ['road_12', 'road_13'],
      ['road_13', 'road_14'],
      ['road_14', 'road_15'],
      ['road_15', 'road_16'],
      ['road_16', 'road_17'],
      ['road_17', 'road_18'],
      ['road_18', 'road_19'],
      ['road_19', 'road_20'],
      ['road_20', 'road_21'],
      ['road_21', 'road_22'],
      ['road_22', 'road_23'],
      ['road_23', 'road_24'],
      ['road_24', 'road_25'],
      ['road_25', 'road_26'],
      ['road_26', 'road_27'],
      ['road_27', 'road_28'],
      ['road_28', 'road_29'],
      ['road_29', 'road_30'],
      ['road_30', 'road_31'],
      ['road_31', 'road_32'],
      ['road_32', 'road_33'],
      ['road_33', 'road_34'],
      ['road_34', 'road_35'],
      ['road_35', 'road_36'],
      ['door_kumbet_l1', 'road_4'],
      ['door_kumbet_r1', 'road_8'],
      ['door_kumbet_l2', 'road_12'],
      ['door_kumbet_r2', 'road_16'],
      ['door_kumbet_r3', 'road_22'],
      ['door_cami', 'road_36'],
      ['door_harrankulliye', 'road_26'],
      ['door_rasathane', 'road_34'],
      ['door_balikligol', 'road_18'],
      ['door_gobeklitepe', 'road_30'],
    ],
    buildings: const [
      TownBuildingAnchor(id: 'kumbet_l1_d1', doorNodeId: 'door_kumbet_l1', doorU: 0.313, doorV: 0.83229, baseU: 0.27777, baseV: 0.79745, labelU: 0.27777, labelV: 0.79745, hitRadius: 0.032, occluderId: 'kumbet_l1'),
      TownBuildingAnchor(id: 'kumbet_l1_d2', doorNodeId: 'door_kumbet_l1', doorU: 0.313, doorV: 0.83229, baseU: 0.20765, baseV: 0.80611, labelU: 0.20765, labelV: 0.80611, hitRadius: 0.032, occluderId: 'kumbet_l1'),
      TownBuildingAnchor(id: 'kumbet_l1_d3', doorNodeId: 'door_kumbet_l1', doorU: 0.313, doorV: 0.83229, baseU: 0.20465, baseV: 0.79373, labelU: 0.20465, labelV: 0.79373, hitRadius: 0.032, occluderId: 'kumbet_l1'),
      TownBuildingAnchor(id: 'kumbet_l1_d4', doorNodeId: 'door_kumbet_l1', doorU: 0.313, doorV: 0.83229, baseU: 0.27059, baseV: 0.78702, labelU: 0.27059, labelV: 0.78702, hitRadius: 0.032, occluderId: 'kumbet_l1'),
      TownBuildingAnchor(id: 'kumbet_r1_d1', doorNodeId: 'door_kumbet_r1', doorU: 0.68411, doorV: 0.75893, baseU: 0.76622, baseV: 0.72934, labelU: 0.76622, labelV: 0.72934, hitRadius: 0.032, occluderId: 'kumbet_r1'),
      TownBuildingAnchor(id: 'kumbet_r1_d2', doorNodeId: 'door_kumbet_r1', doorU: 0.68411, doorV: 0.75893, baseU: 0.72622, baseV: 0.72906, labelU: 0.72622, labelV: 0.72906, hitRadius: 0.032, occluderId: 'kumbet_r1'),
      TownBuildingAnchor(id: 'kumbet_r1_d3', doorNodeId: 'door_kumbet_r1', doorU: 0.68411, doorV: 0.75893, baseU: 0.71018, baseV: 0.71433, labelU: 0.71018, labelV: 0.71433, hitRadius: 0.032, occluderId: 'kumbet_r1'),
      TownBuildingAnchor(id: 'kumbet_r1_d4', doorNodeId: 'door_kumbet_r1', doorU: 0.68411, doorV: 0.75893, baseU: 0.78322, baseV: 0.71912, labelU: 0.78322, labelV: 0.71912, hitRadius: 0.032, occluderId: 'kumbet_r1'),
      TownBuildingAnchor(id: 'kumbet_l2_d1', doorNodeId: 'door_kumbet_l2', doorU: 0.30611, doorV: 0.67511, baseU: 0.2679, baseV: 0.64315, labelU: 0.2679, labelV: 0.64315, hitRadius: 0.032, occluderId: 'kumbet_l2'),
      TownBuildingAnchor(id: 'kumbet_l2_d2', doorNodeId: 'door_kumbet_l2', doorU: 0.30611, doorV: 0.67511, baseU: 0.19795, baseV: 0.64931, labelU: 0.19795, labelV: 0.64931, hitRadius: 0.032, occluderId: 'kumbet_l2'),
      TownBuildingAnchor(id: 'kumbet_l2_d3', doorNodeId: 'door_kumbet_l2', doorU: 0.30611, doorV: 0.67511, baseU: 0.19162, baseV: 0.63974, labelU: 0.19162, labelV: 0.63974, hitRadius: 0.032, occluderId: 'kumbet_l2'),
      TownBuildingAnchor(id: 'kumbet_l2_d4', doorNodeId: 'door_kumbet_l2', doorU: 0.30611, doorV: 0.67511, baseU: 0.26122, baseV: 0.63229, labelU: 0.26122, labelV: 0.63229, hitRadius: 0.032, occluderId: 'kumbet_l2'),
      TownBuildingAnchor(id: 'kumbet_r2_d1', doorNodeId: 'door_kumbet_r2', doorU: 0.691, doorV: 0.59776, baseU: 0.77067, baseV: 0.56994, labelU: 0.77067, labelV: 0.56994, hitRadius: 0.032, occluderId: 'kumbet_r2'),
      TownBuildingAnchor(id: 'kumbet_r2_d2', doorNodeId: 'door_kumbet_r2', doorU: 0.691, doorV: 0.59776, baseU: 0.73653, baseV: 0.57039, labelU: 0.73653, labelV: 0.57039, hitRadius: 0.032, occluderId: 'kumbet_r2'),
      TownBuildingAnchor(id: 'kumbet_r2_d3', doorNodeId: 'door_kumbet_r2', doorU: 0.691, doorV: 0.59776, baseU: 0.71661, baseV: 0.55664, labelU: 0.71661, labelV: 0.55664, hitRadius: 0.032, occluderId: 'kumbet_r2'),
      TownBuildingAnchor(id: 'kumbet_r2_d4', doorNodeId: 'door_kumbet_r2', doorU: 0.691, doorV: 0.59776, baseU: 0.79278, baseV: 0.56127, labelU: 0.79278, labelV: 0.56127, hitRadius: 0.032, occluderId: 'kumbet_r2'),
      TownBuildingAnchor(id: 'kumbet_r3_d1', doorNodeId: 'door_kumbet_r3', doorU: 0.70516, doorV: 0.43715, baseU: 0.7823, baseV: 0.40759, labelU: 0.7823, labelV: 0.40759, hitRadius: 0.032),
      TownBuildingAnchor(id: 'kumbet_r3_d2', doorNodeId: 'door_kumbet_r3', doorU: 0.70516, doorV: 0.43715, baseU: 0.7513, baseV: 0.40843, labelU: 0.7513, labelV: 0.40843, hitRadius: 0.032),
      TownBuildingAnchor(id: 'kumbet_r3_d3', doorNodeId: 'door_kumbet_r3', doorU: 0.70516, doorV: 0.43715, baseU: 0.72953, baseV: 0.39608, labelU: 0.72953, labelV: 0.39608, hitRadius: 0.032),
      TownBuildingAnchor(id: 'kumbet_r3_d4', doorNodeId: 'door_kumbet_r3', doorU: 0.70516, doorV: 0.43715, baseU: 0.81319, baseV: 0.40142, labelU: 0.81319, labelV: 0.40142, hitRadius: 0.032),
      TownBuildingAnchor(id: 'cami', doorNodeId: 'door_cami', doorU: 0.56421, doorV: 0.20182, baseU: 0.58421, baseV: 0.14922, labelU: 0.58421, labelV: 0.06419, hitRadius: 0.088),
      TownBuildingAnchor(id: 'harrankulliye', doorNodeId: 'door_harrankulliye', doorU: 0.309, doorV: 0.37481, baseU: 0.25, baseV: 0.33812, labelU: 0.25, labelV: 0.26293, hitRadius: 0.088),
      TownBuildingAnchor(id: 'rasathane', doorNodeId: 'door_rasathane', doorU: 0.31337, doorV: 0.2486, baseU: 0.24737, baseV: 0.21092, labelU: 0.24737, labelV: 0.1367, hitRadius: 0.088),
      TownBuildingAnchor(id: 'balikligol', doorNodeId: 'door_balikligol', doorU: 0.49411, doorV: 0.51749, baseU: 0.44211, baseV: 0.48857, labelU: 0.44211, labelV: 0.44076, kind: TownLandmarkKind.daily27, hitRadius: 0.085, occluderId: 'balikligol'),
      TownBuildingAnchor(id: 'gobeklitepe', doorNodeId: 'door_gobeklitepe', doorU: 0.69916, doorV: 0.30943, baseU: 0.76316, baseV: 0.29206, labelU: 0.76316, labelV: 0.25674, kind: TownLandmarkKind.monument, hitRadius: 0.085),
    ],
  );

  final String mapAsset;
  final int mapWidth;
  final int mapHeight;
  final double halilHeightNorm;
  final HalilSpriteMeta halil;
  final List<TownOccluder> occluders;
  final List<TownNode> nodes;
  final List<List<String>> edges;
  final List<TownBuildingAnchor> buildings;

  List<TownBuildingAnchor> get medreseAnchors => buildings
      .where((b) => b.kind == TownLandmarkKind.medrese)
      .toList(growable: false);

  TownBuildingAnchor? anchorById(String id) {
    for (final b in buildings) {
      if (b.id == id) return b;
    }
    return null;
  }
}
