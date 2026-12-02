import 'dart:math' as math;

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'halil_sprite_direction.dart';
import 'town_road_navigator.dart';

/// Drives low-speed virtual joystick walking & stride animation frames without bloating the view widget.
class TownJoystickDriver {
  TownJoystickDriver({
    required this.vsync,
    required this.onStep,
    required this.onStop,
  });

  final TickerProvider vsync;
  final void Function(Offset nextPos, HalilDirection dir, int walkFrame) onStep;
  final VoidCallback onStop;

  Ticker? _ticker;
  Duration? _lastElapsed;
  Offset _vector = Offset.zero;
  double _strideAccumulator = 0.0;

  late TownRoadNavigator navigator;
  late Offset currentPos;
  int walkFrames = 8;

  bool get isWalking => _vector.distance >= 0.08;

  void updateInput(Offset vec) {
    _vector = vec;
    if (!isWalking) {
      stop();
      onStop();
      return;
    }
    _ticker ??= vsync.createTicker(_onTick);
    if (!_ticker!.isActive) {
      _lastElapsed = null;
      _ticker!.start();
    }
  }

  void stop() {
    if (_ticker?.isActive ?? false) _ticker!.stop();
    _lastElapsed = null;
    _vector = Offset.zero;
  }

  void _onTick(Duration elapsed) {
    if (!isWalking) return;
    final dtSec = _lastElapsed == null
        ? 0.016
        : ((elapsed - _lastElapsed!).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _lastElapsed = elapsed;

    final step = _vector * (0.072 * dtSec);
    final nextPos = navigator.clampToWalkable(currentPos + step);
    final frames = math.max(1, walkFrames);
    _strideAccumulator += dtSec * frames * 1.85 * _vector.distance.clamp(0.3, 1.0);
    onStep(
      nextPos,
      directionFromVector(_vector.dx, _vector.dy),
      _strideAccumulator.floor() % frames,
    );
  }

  void dispose() {
    _ticker?.stop();
    _ticker?.dispose();
  }
}
