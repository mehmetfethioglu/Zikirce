import 'dart:convert';

import 'package:flutter/foundation.dart';

import '../../lobby/domain/medrese_library_models.dart';
import 'runner_models.dart';
import 'runner_predator_catalog.dart';

@immutable
class Runner3dHudSnapshot {
  const Runner3dHudSnapshot({
    this.phase = RunnerPhase.idleAtGate,
    this.distanceMeters = 0,
    this.remainingRunSeconds = 30,
    this.coinsCollected = 0,
    this.predatorKind = PredatorKind.wolf,
  });

  final RunnerPhase phase;
  final int distanceMeters;
  final int remainingRunSeconds;
  final int coinsCollected;
  final PredatorKind predatorKind;

  bool get isActiveRun =>
      phase == RunnerPhase.running || phase == RunnerPhase.sanctuaryApproaching;

  bool get isFinished =>
      phase == RunnerPhase.reachedSanctuary ||
      phase == RunnerPhase.caughtByBeast ||
      phase == RunnerPhase.outOfTime;

  PredatorProfile get activePredator => PredatorCatalog.byKind(predatorKind);
}

enum Runner3dBridgeKind { ready, hud, event, finished, contextLost, libraryEvent }

@immutable
class Runner3dBridgeMessage {
  const Runner3dBridgeMessage({
    required this.kind,
    this.snapshot,
    this.eventName,
    this.libraryEvent,
  });

  final Runner3dBridgeKind kind;
  final Runner3dHudSnapshot? snapshot;
  final String? eventName;
  final MedreseLibraryBridgeEvent? libraryEvent;
}

abstract final class Runner3dBridgeParser {
  static Runner3dBridgeMessage? tryParse(String raw) {
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! Map<String, dynamic>) return null;
      final type = decoded['type'];
      if (type == 'ready') {
        return const Runner3dBridgeMessage(kind: Runner3dBridgeKind.ready);
      }
      if (type == 'contextLost') {
        return const Runner3dBridgeMessage(kind: Runner3dBridgeKind.contextLost);
      }
      if (type == 'library') {
        final libEvt = MedreseLibraryBridgeEvent.tryFromMap(decoded);
        if (libEvt == null) return null;
        return Runner3dBridgeMessage(
          kind: Runner3dBridgeKind.libraryEvent,
          libraryEvent: libEvt,
        );
      }
      if (type == 'event') {
        final name = decoded['name']?.toString();
        if (name == null || name.isEmpty) return null;
        return Runner3dBridgeMessage(
          kind: Runner3dBridgeKind.event,
          eventName: name,
        );
      }
      if (type == 'hud' || type == 'finished') {
        return Runner3dBridgeMessage(
          kind: type == 'finished'
              ? Runner3dBridgeKind.finished
              : Runner3dBridgeKind.hud,
          snapshot: Runner3dHudSnapshot(
            phase: _parsePhase(decoded['phase']?.toString()),
            distanceMeters: _toInt(decoded['distanceMeters']),
            remainingRunSeconds: _toInt(decoded['remainingRunSeconds']),
            coinsCollected: _toInt(decoded['coinsCollected']),
            predatorKind: _parsePredator(decoded['predatorKind']?.toString()),
          ),
        );
      }
      return null;
    } catch (_) {
      return null;
    }
  }

  static int _toInt(Object? raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.round();
    return int.tryParse(raw?.toString() ?? '') ?? 0;
  }

  static RunnerPhase _parsePhase(String? raw) => switch (raw) {
        'running' => RunnerPhase.running,
        'sanctuaryApproaching' => RunnerPhase.sanctuaryApproaching,
        'reachedSanctuary' => RunnerPhase.reachedSanctuary,
        'caughtByBeast' => RunnerPhase.caughtByBeast,
        'outOfTime' => RunnerPhase.outOfTime,
        _ => RunnerPhase.idleAtGate,
      };

  static PredatorKind _parsePredator(String? raw) => switch (raw) {
        'lion' => PredatorKind.lion,
        'tiger' => PredatorKind.tiger,
        'eagle' => PredatorKind.eagle,
        'dragon' => PredatorKind.dragon,
        _ => PredatorKind.wolf,
      };
}
