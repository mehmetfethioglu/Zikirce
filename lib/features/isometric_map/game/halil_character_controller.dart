import 'dart:math';
import 'package:flutter/material.dart';

enum HalilAnimState { idle, walking, running, jumping, sliding }

class HalilState {
  final double posX;
  final double posY;
  final double angle; // Direction facing in radians
  final int currentLane; // -1: Left, 0: Center, 1: Right
  final double jumpOffsetY; // Vertical jump elevation
  final bool isSliding;
  final HalilAnimState animState;
  final String? nearbyBuildingId;

  const HalilState({
    this.posX = 0.0,
    this.posY = 0.0,
    this.angle = 0.0,
    this.currentLane = 0,
    this.jumpOffsetY = 0.0,
    this.isSliding = false,
    this.animState = HalilAnimState.running,
    this.nearbyBuildingId,
  });

  HalilState copyWith({
    double? posX,
    double? posY,
    double? angle,
    int? currentLane,
    double? jumpOffsetY,
    bool? isSliding,
    HalilAnimState? animState,
    String? nearbyBuildingId,
  }) {
    return HalilState(
      posX: posX ?? this.posX,
      posY: posY ?? this.posY,
      angle: angle ?? this.angle,
      currentLane: currentLane ?? this.currentLane,
      jumpOffsetY: jumpOffsetY ?? this.jumpOffsetY,
      isSliding: isSliding ?? this.isSliding,
      animState: animState ?? this.animState,
      nearbyBuildingId: nearbyBuildingId,
    );
  }
}

class HalilCharacterController extends ValueNotifier<HalilState> {
  HalilCharacterController() : super(const HalilState());

  static const double baseRunSpeed = 0.16;
  static const double mapLimit = 6.5;

  // --- TEMPLE RUN GESTURE CONTROLS ---

  void swipeLeft() {
    if (value.currentLane > -1) {
      value = value.copyWith(currentLane: value.currentLane - 1);
    }
  }

  void swipeRight() {
    if (value.currentLane < 1) {
      value = value.copyWith(currentLane: value.currentLane + 1);
    }
  }

  void triggerJump() {
    if (value.animState == HalilAnimState.jumping) return;
    value = value.copyWith(
      animState: HalilAnimState.jumping,
      jumpOffsetY: 1.2,
    );
    Future.delayed(const Duration(milliseconds: 650), () {
      if (value.animState == HalilAnimState.jumping) {
        value = value.copyWith(
          animState: HalilAnimState.running,
          jumpOffsetY: 0.0,
        );
      }
    });
  }

  void triggerSlide() {
    if (value.isSliding) return;
    value = value.copyWith(
      isSliding: true,
      animState: HalilAnimState.sliding,
    );
    Future.delayed(const Duration(milliseconds: 600), () {
      if (value.isSliding) {
        value = value.copyWith(
          isSliding: false,
          animState: HalilAnimState.running,
        );
      }
    });
  }

  // Temple Run Continuous Auto-Forward Tick
  void updateRunnerTick(double forwardSpeedFactor) {
    // 1. Calculate Target Lane Offset (Sol, Orta, Sağ Şerit)
    final targetLaneX = value.currentLane * 0.85;
    final currentX = value.posX + (targetLaneX - value.posX) * 0.25;

    // 2. Auto Forward Movement (Continuous Temple Run Motion)
    final forwardDir = value.angle;
    final speed = baseRunSpeed * forwardSpeedFactor;

    final normDx = sin(forwardDir) * speed;
    final normDy = cos(forwardDir) * speed;

    double nextX = currentX + normDx;
    double nextY = value.posY + normDy;

    // Loop or bounce back when hitting boundary walls
    if (nextX.abs() > mapLimit) nextX = -nextX * 0.9;
    if (nextY.abs() > mapLimit) nextY = -nextY * 0.9;

    value = value.copyWith(
      posX: nextX,
      posY: nextY,
      animState: value.animState == HalilAnimState.idle ? HalilAnimState.running : value.animState,
    );
  }

  void turnCornerRight() {
    // Turn 90 degrees right
    final newAngle = (value.angle + pi / 2) % (pi * 2);
    value = value.copyWith(angle: newAngle);
  }

  void turnCornerLeft() {
    // Turn 90 degrees left
    final newAngle = (value.angle - pi / 2) % (pi * 2);
    value = value.copyWith(angle: newAngle);
  }

  void move(Offset joystickDelta) {
    if (joystickDelta == Offset.zero) return;

    final dx = joystickDelta.dx;
    final dy = joystickDelta.dy;
    final magnitude = sqrt(dx * dx + dy * dy);

    if (magnitude < 0.05) return;

    final newAngle = atan2(dx, dy);
    final speed = moveSpeed * 1.4;

    final normDx = (dx / magnitude) * speed;
    final normDy = (dy / magnitude) * speed;

    final newX = (value.posX + normDx).clamp(-mapLimit, mapLimit);
    final newY = (value.posY + normDy).clamp(-mapLimit, mapLimit);

    value = value.copyWith(
      posX: newX,
      posY: newY,
      angle: newAngle,
      animState: HalilAnimState.running,
    );
  }

  void moveTowards(double targetX, double targetY) {
    final dx = targetX - value.posX;
    final dy = targetY - value.posY;
    final dist = sqrt(dx * dx + dy * dy);

    if (dist < 0.2) return;

    final angle = atan2(dx, dy);
    final normDx = (dx / dist) * baseRunSpeed * 1.4;
    final normDy = (dy / dist) * baseRunSpeed * 1.4;

    value = value.copyWith(
      posX: (value.posX + normDx).clamp(-mapLimit, mapLimit),
      posY: (value.posY + normDy).clamp(-mapLimit, mapLimit),
      angle: angle,
      animState: HalilAnimState.running,
    );
  }

  static const double moveSpeed = 0.16;
}
