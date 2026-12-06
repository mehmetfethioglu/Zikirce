import 'package:flutter/foundation.dart';

import 'runner_predator_catalog.dart';

enum RunnerPhase {
  idleAtGate,
  running,
  sanctuaryApproaching,
  reachedSanctuary,
  caughtByBeast,
  outOfTime,
}

enum ObstacleKind {
  lowBarrier,
  tallPillar,
  eagleDive,
  tigerPounce,
  dragonFlame,
}

enum PlayerPosture { running, jumping, sliding, stumbling }

@immutable
class RunnerCoin {
  const RunnerCoin({
    required this.id,
    required this.lane,
    required this.z,
    this.collected = false,
  });

  final int id;
  final int lane;
  final double z;
  final bool collected;

  RunnerCoin copyWith({double? z, bool? collected}) => RunnerCoin(
        id: id,
        lane: lane,
        z: z ?? this.z,
        collected: collected ?? this.collected,
      );
}

@immutable
class RunnerObstacle {
  const RunnerObstacle({
    required this.id,
    required this.lane,
    required this.z,
    required this.kind,
    this.resolved = false,
  });

  final int id;
  final int lane;
  final double z;
  final ObstacleKind kind;
  final bool resolved;

  RunnerObstacle copyWith({int? lane, double? z, bool? resolved}) =>
      RunnerObstacle(
        id: id,
        lane: lane ?? this.lane,
        z: z ?? this.z,
        kind: kind,
        resolved: resolved ?? this.resolved,
      );
}

@immutable
class RunnerTickEvents {
  const RunnerTickEvents({
    this.coinCollected = false,
    this.stumbled = false,
    this.caught = false,
    this.enteredSanctuary = false,
    this.timedOut = false,
    this.sanctuarySighted = false,
  });

  final bool coinCollected;
  final bool stumbled;
  final bool caught;
  final bool enteredSanctuary;
  final bool timedOut;
  final bool sanctuarySighted;
}

@immutable
class RunnerState {
  const RunnerState({
    this.phase = RunnerPhase.idleAtGate,
    this.lane = 1,
    this.laneVisualX = 1.0,
    this.jumpHeight = 0.0,
    this.jumpProgress = 0.0,
    this.slideRemaining = 0.0,
    this.slideProgress = 0.0,
    this.stumbleFlash = 0.0,
    this.screenShake = 0.0,
    this.distanceMeters = 0.0,
    this.startingTotalMeters = 0,
    this.remainingRunSeconds = 30.0,
    this.maxRunSeconds = 30.0,
    this.coinsCollected = 0,
    this.predatorProximity = 0.24,
    this.activePredatorKind = PredatorKind.wolf,
    this.roadScroll = 0.0,
    this.roadCurve = 0.0,
    this.animPhase = 0.0,
    this.sanctuaryGateZ,
    this.coins = const [],
    this.obstacles = const [],
  });

  final RunnerPhase phase;
  final int lane;
  final double laneVisualX;
  final double jumpHeight;
  final double jumpProgress;
  final double slideRemaining;
  final double slideProgress;
  final double stumbleFlash;
  final double screenShake;
  final double distanceMeters;
  final int startingTotalMeters;
  final double remainingRunSeconds;
  final double maxRunSeconds;
  final int coinsCollected;
  final double predatorProximity;
  final PredatorKind activePredatorKind;
  final double roadScroll;
  final double roadCurve;
  final double animPhase;
  final double? sanctuaryGateZ;
  final List<RunnerCoin> coins;
  final List<RunnerObstacle> obstacles;

  double get cumulativeMeters => startingTotalMeters + distanceMeters;

  PredatorProfile get activePredator => PredatorCatalog.byKind(activePredatorKind);

  bool get isActiveRun =>
      phase == RunnerPhase.running || phase == RunnerPhase.sanctuaryApproaching;

  bool get isFinished =>
      phase == RunnerPhase.reachedSanctuary ||
      phase == RunnerPhase.caughtByBeast ||
      phase == RunnerPhase.outOfTime;

  PlayerPosture get posture {
    if (stumbleFlash > 0.15) return PlayerPosture.stumbling;
    if (jumpHeight > 0.08) return PlayerPosture.jumping;
    if (slideRemaining > 0.0) return PlayerPosture.sliding;
    return PlayerPosture.running;
  }
}
