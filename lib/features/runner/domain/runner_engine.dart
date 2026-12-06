import 'dart:math' as math;

import 'package:flutter/foundation.dart';

import 'runner_models.dart';
import 'runner_predator_catalog.dart';

export 'runner_models.dart';

/// Pure Dart deterministic pseudo-3D 3-lane endless-runner simulation.
class RunnerEngine {
  RunnerEngine({int seed = 1337}) : _rng = math.Random(seed);

  static const double _jumpDuration = 0.56;
  static const double _slideDuration = 0.56;
  static const double _sanctuaryThresholdSec = 9.0;

  final math.Random _rng;
  RunnerState _state = const RunnerState();
  RunnerState get state => _state;

  double _jumpElapsed = 0.0;
  bool _isJumping = false;
  double _coinSpawnCooldown = 0.6;
  double _obstacleSpawnCooldown = 1.1;
  int _nextEntityId = 1;

  void resetToIdle({
    required int runSeconds,
    int startingTotalMeters = 0,
  }) {
    final safeSecs = math.max(5, runSeconds).toDouble();
    _isJumping = false;
    _jumpElapsed = 0.0;
    _coinSpawnCooldown = 0.5;
    _obstacleSpawnCooldown = 1.1;
    _state = RunnerState(
      phase: RunnerPhase.idleAtGate,
      startingTotalMeters: math.max(0, startingTotalMeters),
      remainingRunSeconds: safeSecs,
      maxRunSeconds: safeSecs,
      activePredatorKind:
          PredatorCatalog.activeForDistance(startingTotalMeters.toDouble()).kind,
    );
  }

  void startRun({
    required int runSeconds,
    int startingTotalMeters = 0,
  }) {
    final safeSecs = math.max(5, runSeconds).toDouble();
    _isJumping = false;
    _jumpElapsed = 0.0;
    _coinSpawnCooldown = 0.45;
    _obstacleSpawnCooldown = 1.0;
    final initialPhase = safeSecs <= _sanctuaryThresholdSec
        ? RunnerPhase.sanctuaryApproaching
        : RunnerPhase.running;
    _state = RunnerState(
      phase: initialPhase,
      startingTotalMeters: math.max(0, startingTotalMeters),
      remainingRunSeconds: safeSecs,
      maxRunSeconds: safeSecs,
      sanctuaryGateZ:
          initialPhase == RunnerPhase.sanctuaryApproaching ? 1.0 : null,
      activePredatorKind:
          PredatorCatalog.activeForDistance(startingTotalMeters.toDouble()).kind,
    );
  }

  void moveLeft() {
    if (!_state.isActiveRun) return;
    _state = _copyState(lane: (_state.lane - 1).clamp(0, 2));
  }

  void moveRight() {
    if (!_state.isActiveRun) return;
    _state = _copyState(lane: (_state.lane + 1).clamp(0, 2));
  }

  void jump() {
    if (!_state.isActiveRun || _isJumping) return;
    _isJumping = true;
    _jumpElapsed = 0.0;
    _state = _copyState(slideRemaining: 0.0);
  }

  void slide() {
    if (!_state.isActiveRun) return;
    _isJumping = false;
    _jumpElapsed = 0.0;
    _state = _copyState(jumpHeight: 0.0, slideRemaining: _slideDuration);
  }

  void enterSanctuaryNow() {
    if (!_state.isActiveRun) return;
    _state = _copyState(
      phase: RunnerPhase.reachedSanctuary,
      sanctuaryGateZ: 0.0,
    );
  }

  @visibleForTesting
  void debugSpawnObstacle({
    required int lane,
    required ObstacleKind kind,
    double z = 0.2,
  }) {
    final obs = RunnerObstacle(
      id: _nextEntityId++,
      lane: lane.clamp(0, 2),
      z: z,
      kind: kind,
    );
    _state = _copyState(obstacles: [..._state.obstacles, obs]);
  }

  @visibleForTesting
  void debugSpawnCoin({required int lane, double z = 0.2}) {
    final coin = RunnerCoin(id: _nextEntityId++, lane: lane.clamp(0, 2), z: z);
    _state = _copyState(coins: [..._state.coins, coin]);
  }

  RunnerTickEvents step(double rawDt) {
    if (!_state.isActiveRun) return const RunnerTickEvents();
    final dt = rawDt.clamp(0.0, 0.05);
    if (dt <= 0) return const RunnerTickEvents();

    final speedMps = 18.0 + math.min(9.0, _state.distanceMeters * 0.01);
    final nextDistance = _state.distanceMeters + speedMps * dt;
    final worldDeltaZ = (0.44 + (speedMps - 18.0) * 0.016) * dt;
    final nextRunSecs = math.max(0.0, _state.remainingRunSeconds - dt);

    var phase = _state.phase;
    var sanctuaryGateZ = _state.sanctuaryGateZ;
    var sanctuarySighted = false;
    if (phase == RunnerPhase.running && nextRunSecs <= _sanctuaryThresholdSec) {
      phase = RunnerPhase.sanctuaryApproaching;
      sanctuaryGateZ = 1.0;
      sanctuarySighted = true;
    } else if (sanctuaryGateZ != null) {
      sanctuaryGateZ = math.max(0.0, sanctuaryGateZ - worldDeltaZ * 0.27);
    }

    var jumpHeight = 0.0;
    var jumpProgress = 0.0;
    if (_isJumping) {
      _jumpElapsed += dt;
      final t = _jumpElapsed / _jumpDuration;
      if (t >= 1.0) {
        _isJumping = false;
        _jumpElapsed = 0.0;
      } else {
        jumpProgress = t.clamp(0.0, 1.0);
        jumpHeight = (4.0 * t * (1.0 - t)).clamp(0.0, 1.0);
      }
    }

    final slideRem = math.max(0.0, _state.slideRemaining - dt);
    final slideProgress =
        slideRem > 0.0 ? (1.0 - (slideRem / _slideDuration)).clamp(0.0, 1.0) : 0.0;
    final stumbleFlash = math.max(0.0, _state.stumbleFlash - dt * 2.2);
    final screenShake = math.max(0.0, _state.screenShake - dt * 3.0);
    final laneDiff = _state.lane.toDouble() - _state.laneVisualX;
    final nextVisualX = laneDiff.abs() < 0.02
        ? _state.lane.toDouble()
        : _state.laneVisualX + laneDiff * math.min(1.0, dt * 14.0);

    final activePredator = PredatorCatalog.activeForDistance(
      _state.startingTotalMeters + nextDistance,
    );

    final nextCoins = <RunnerCoin>[];
    var coinsCollected = _state.coinsCollected;
    var collectedCoinThisTick = false;
    for (final c in _state.coins) {
      final nz = c.z - worldDeltaZ;
      if (nz < -0.08 || c.collected) continue;
      if (nz <= 0.08 && (nextVisualX - c.lane).abs() <= 0.55) {
        coinsCollected += 1;
        collectedCoinThisTick = true;
        continue;
      }
      nextCoins.add(c.copyWith(z: nz));
    }

    var proximity = (_state.predatorProximity - 0.065 * dt).clamp(0.18, 1.0);
    var stumbled = false;
    var caught = false;
    var nextShake = screenShake;
    var nextFlash = stumbleFlash;

    final nextObstacles = <RunnerObstacle>[];
    for (final o in _state.obstacles) {
      final nz = o.z - worldDeltaZ;
      if (nz < -0.08) continue;
      var lane = o.lane;
      if (o.kind == ObstacleKind.tigerPounce && nz < 0.55 && nz > 0.30 && !o.resolved) {
        lane = lane == 1 ? 0 : 1;
      }
      var resolved = o.resolved;
      if (!resolved && nz <= 0.07) {
        resolved = true;
        final sameLane = (nextVisualX - lane).abs() <= 0.45;
        final cleared = switch (o.kind) {
          ObstacleKind.lowBarrier || ObstacleKind.tigerPounce => jumpHeight > 0.30,
          ObstacleKind.eagleDive => slideRem > 0.0,
          ObstacleKind.tallPillar || ObstacleKind.dragonFlame => false,
        };
        if (sameLane && !cleared) {
          stumbled = true;
          proximity = (proximity + 0.52).clamp(0.0, 1.0);
          nextShake = 1.0;
          nextFlash = 1.0;
          if (proximity >= 1.0) {
            caught = true;
            phase = RunnerPhase.caughtByBeast;
          }
        }
      }
      nextObstacles.add(o.copyWith(lane: lane, z: nz, resolved: resolved));
    }

    if (phase == RunnerPhase.running) {
      _coinSpawnCooldown -= dt;
      if (_coinSpawnCooldown <= 0) {
        _spawnCoinLine(nextCoins);
        _coinSpawnCooldown = 0.95 + _rng.nextDouble() * 0.55;
      }
      _obstacleSpawnCooldown -= dt;
      if (_obstacleSpawnCooldown <= 0) {
        _spawnObstaclePattern(nextObstacles, activePredator);
        _obstacleSpawnCooldown = 1.15 + _rng.nextDouble() * 0.65;
      }
    }

    var enteredSanctuary = false;
    var timedOut = false;
    if (!caught) {
      if (sanctuaryGateZ != null && sanctuaryGateZ <= 0.06) {
        phase = RunnerPhase.reachedSanctuary;
        sanctuaryGateZ = 0.0;
        enteredSanctuary = true;
      } else if (nextRunSecs <= 0.0) {
        if (phase == RunnerPhase.sanctuaryApproaching) {
          phase = RunnerPhase.reachedSanctuary;
          sanctuaryGateZ = 0.0;
          enteredSanctuary = true;
        } else {
          phase = RunnerPhase.outOfTime;
          timedOut = true;
        }
      }
    }

    _state = RunnerState(
      phase: phase,
      lane: _state.lane,
      laneVisualX: nextVisualX,
      jumpHeight: jumpHeight,
      jumpProgress: jumpProgress,
      slideRemaining: slideRem,
      slideProgress: slideProgress,
      stumbleFlash: nextFlash,
      screenShake: nextShake,
      distanceMeters: nextDistance,
      startingTotalMeters: _state.startingTotalMeters,
      remainingRunSeconds: nextRunSecs,
      maxRunSeconds: _state.maxRunSeconds,
      coinsCollected: coinsCollected,
      predatorProximity: proximity,
      activePredatorKind: activePredator.kind,
      roadScroll: (_state.roadScroll + worldDeltaZ * 4.5) % 1.0,
      roadCurve: math.sin(nextDistance * 0.018) * 0.42,
      animPhase: (_state.animPhase + dt * 9.5) % (math.pi * 20),
      sanctuaryGateZ: sanctuaryGateZ,
      coins: List<RunnerCoin>.unmodifiable(nextCoins),
      obstacles: List<RunnerObstacle>.unmodifiable(nextObstacles),
    );

    return RunnerTickEvents(
      coinCollected: collectedCoinThisTick,
      stumbled: stumbled,
      caught: caught,
      enteredSanctuary: enteredSanctuary,
      timedOut: timedOut,
      sanctuarySighted: sanctuarySighted,
    );
  }

  void _spawnCoinLine(List<RunnerCoin> target) {
    final lane = _rng.nextInt(3);
    for (var i = 0; i < 3; i++) {
      target.add(RunnerCoin(id: _nextEntityId++, lane: lane, z: 1.0 + i * 0.09));
    }
  }

  void _spawnObstaclePattern(
    List<RunnerObstacle> target,
    PredatorProfile predator,
  ) {
    final lane = _rng.nextInt(3);
    final roll = _rng.nextDouble();
    final kind = switch (predator.kind) {
      PredatorKind.wolf =>
        roll < 0.55 ? ObstacleKind.lowBarrier : ObstacleKind.tallPillar,
      PredatorKind.lion =>
        roll < 0.45 ? ObstacleKind.lowBarrier : ObstacleKind.tallPillar,
      PredatorKind.tiger =>
        roll < 0.45 ? ObstacleKind.tigerPounce : ObstacleKind.lowBarrier,
      PredatorKind.eagle =>
        roll < 0.5 ? ObstacleKind.eagleDive : ObstacleKind.lowBarrier,
      PredatorKind.dragon =>
        roll < 0.45 ? ObstacleKind.dragonFlame : ObstacleKind.eagleDive,
    };
    target.add(RunnerObstacle(id: _nextEntityId++, lane: lane, z: 1.02, kind: kind));
  }

  RunnerState _copyState({
    RunnerPhase? phase,
    int? lane,
    double? jumpHeight,
    double? slideRemaining,
    double? sanctuaryGateZ,
    List<RunnerCoin>? coins,
    List<RunnerObstacle>? obstacles,
  }) {
    return RunnerState(
      phase: phase ?? _state.phase,
      lane: lane ?? _state.lane,
      laneVisualX: _state.laneVisualX,
      jumpHeight: jumpHeight ?? _state.jumpHeight,
      jumpProgress: _state.jumpProgress,
      slideRemaining: slideRemaining ?? _state.slideRemaining,
      slideProgress: _state.slideProgress,
      stumbleFlash: _state.stumbleFlash,
      screenShake: _state.screenShake,
      distanceMeters: _state.distanceMeters,
      startingTotalMeters: _state.startingTotalMeters,
      remainingRunSeconds: _state.remainingRunSeconds,
      maxRunSeconds: _state.maxRunSeconds,
      coinsCollected: _state.coinsCollected,
      predatorProximity: _state.predatorProximity,
      activePredatorKind: _state.activePredatorKind,
      roadScroll: _state.roadScroll,
      roadCurve: _state.roadCurve,
      animPhase: _state.animPhase,
      sanctuaryGateZ: sanctuaryGateZ ?? _state.sanctuaryGateZ,
      coins: coins ?? _state.coins,
      obstacles: obstacles ?? _state.obstacles,
    );
  }
}
