import 'dart:math';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:lugat/features/isometric_map/domain/models/mascot_tower_card_model.dart';
import 'package:lugat/features/isometric_map/game/components/enemy_unit_component.dart';
import 'package:lugat/features/isometric_map/game/components/mascot_tower_component.dart';

class TowerSlot {
  final int gridX;
  final int gridY;
  final Vector2 isoPosition;
  MascotTowerComponent? tower;

  int totalCost;
  int costRemaining;
  MascotTowerCardModel? queuedModel;
  double cobwebLevel;
  double dustLevel;
  double upgradeBounceAnim;

  TowerSlot({
    required this.gridX,
    required this.gridY,
    required this.isoPosition,
    this.tower,
    this.totalCost = 50,
    int? costRemaining,
    this.queuedModel,
    this.cobwebLevel = 0.0,
    this.dustLevel = 0.0,
    this.upgradeBounceAnim = 0.0,
  }) : costRemaining = costRemaining ?? 50;

  bool get isFunded => costRemaining <= 0;
  bool get isUnderConstruction => costRemaining > 0 && costRemaining < totalCost;
  bool get hasCobwebs => cobwebLevel > 0.05;
}

class ProjectileEffect {
  final Vector2 start;
  final Vector2 end;
  final Color color;
  final double duration;
  double elapsed = 0.0;

  ProjectileEffect({
    required this.start,
    required this.end,
    required this.color,
    this.duration = 0.22,
  });

  bool get isFinished => elapsed >= duration;

  void update(double dt) {
    elapsed += dt;
  }
}

class CoinPourParticle {
  final Vector2 start;
  final Vector2 target;
  final Vector2 control;
  final double duration;
  double elapsed = 0.0;

  CoinPourParticle({
    required this.start,
    required this.target,
    required this.control,
    this.duration = 0.35,
  });

  bool get isFinished => elapsed >= duration;

  void update(double dt) {
    elapsed += dt;
  }

  Vector2 get currentPos {
    final t = (elapsed / duration).clamp(0.0, 1.0);
    final u = 1.0 - t;
    final x = u * u * start.x + 2 * u * t * control.x + t * t * target.x;
    final y = u * u * start.y + 2 * u * t * control.y + t * t * target.y;
    return Vector2(x, y);
  }
}

class SparkleCleanParticle {
  Vector2 position;
  Vector2 velocity;
  final Color color;
  final double maxLife;
  double life = 0.0;

  SparkleCleanParticle({
    required this.position,
    required this.velocity,
    required this.color,
    this.maxLife = 0.6,
  });

  bool get isFinished => life >= maxLife;

  void update(double dt) {
    life += dt;
    position += velocity * dt;
  }
}

class FloatingCombatText {
  Vector2 position;
  final String text;
  final Color color;
  final double fontSize;
  final bool isCrit;
  final double maxLife;
  double life = 0.0;
  Vector2 velocity;

  FloatingCombatText({
    required this.position,
    required this.text,
    required this.color,
    this.fontSize = 14.0,
    this.isCrit = false,
    this.maxLife = 0.85,
    Vector2? velocity,
  }) : velocity = velocity ?? Vector2(Random().nextDouble() * 30 - 15, -65.0);

  bool get isFinished => life >= maxLife;

  void update(double dt) {
    life += dt;
    position += velocity * dt;
    velocity.y += 45 * dt;
  }

  double get alpha => (1.0 - (life / maxLife)).clamp(0.0, 1.0);
}

class WisdomShockwave {
  final Vector2 center;
  double radius = 0.0;
  final double maxRadius;
  final double speed;
  double alpha = 1.0;

  WisdomShockwave({
    required this.center,
    this.maxRadius = 500.0,
    this.speed = 500.0,
  });

  bool get isFinished => radius >= maxRadius;

  void update(double dt) {
    radius += speed * dt;
    alpha = (1.0 - (radius / maxRadius)).clamp(0.0, 1.0);
  }
}

class IsometricTDGame extends FlameGame with TapCallbacks {
  final Function(double damage) onBaseDamaged;
  final Function(int coins) onEnemyKilled;
  final Function() onWaveCleared;
  final Function(TowerSlot slot) onSlotTapped;
  final Function(int coinsSpent)? onCoinsSpent;

  final List<TowerSlot> slots = [];
  final List<EnemyUnitComponent> enemies = [];
  final List<MascotTowerComponent> towers = [];
  final List<ProjectileEffect> projectiles = [];
  final List<Vector2> waypoints = [];
  final List<CoinPourParticle> coinParticles = [];
  final List<SparkleCleanParticle> sparkles = [];
  final List<WisdomShockwave> shockwaves = [];
  final List<FloatingCombatText> combatTexts = [];

  double screenShakeIntensity = 0.0;
  double screenShakeDuration = 0.0;

  Vector2 halilPos = Vector2.zero();
  Vector2 halilTargetPos = Vector2.zero();
  TowerSlot? targetedSlot;
  bool isHalilMoving = false;
  bool isHalilPouring = false;
  bool isHalilSweeping = false;
  double halilSpeed = 190.0;
  double halilAnimTime = 0.0;
  double coinPourTickTimer = 0.0;
  double sweepTickTimer = 0.0;

  int currentWave = 1;
  double waveSpawnTimer = 0.0;
  int enemiesSpawnedInWave = 0;
  int totalEnemiesInWave = 8;
  bool isSpawningWave = false;
  double animationTime = 0.0;
  double baseLibraryCobweb = 0.0;

  IsometricTDGame({
    required this.onBaseDamaged,
    required this.onEnemyKilled,
    required this.onWaveCleared,
    required this.onSlotTapped,
    this.onCoinsSpent,
  });

  @override
  Color backgroundColor() => const Color(0xFF166534);

  @override
  Future<void> onLoad() async {
    await super.onLoad();

    _setupWaypoints();
    _setupSlots();

    if (waypoints.isNotEmpty) {
      halilPos = waypoints.last.clone()..y += 15;
      halilTargetPos = halilPos.clone();
    }

    startWave(1);
  }

  @override
  void onGameResize(Vector2 size) {
    super.onGameResize(size);
    _setupWaypoints();
    _setupSlots();
  }

  void _setupWaypoints() {
    final centerX = size.x * 0.5;
    final centerY = size.y * 0.48; // Centered vertically in viewport

    waypoints.clear();
    waypoints.addAll([
      Vector2(centerX - 150, centerY - 95),  // Entrance Top-Left
      Vector2(centerX - 50, centerY - 45),   // Top bridge
      Vector2(centerX + 125, centerY - 60),  // Top-Right bend
      Vector2(centerX + 105, centerY + 30),  // Middle-Right curve
      Vector2(centerX - 95, centerY + 55),   // Middle-Left bend
      Vector2(centerX, centerY + 115),       // Castle Fortress Gate
    ]);
  }

  void _setupSlots() {
    final centerX = size.x * 0.5;
    final centerY = size.y * 0.48;

    final slotOffsets = [
      Vector2(centerX - 110, centerY - 60),
      Vector2(centerX + 40, centerY - 90),
      Vector2(centerX + 145, centerY - 15),
      Vector2(centerX + 15, centerY),
      Vector2(centerX - 135, centerY + 20),
      Vector2(centerX - 25, centerY + 80),
    ];

    slots.clear();
    for (int i = 0; i < slotOffsets.length; i++) {
      final slot = TowerSlot(
        gridX: i % 3,
        gridY: i ~/ 3,
        isoPosition: slotOffsets[i],
        totalCost: 40 + (i * 15),
      );
      slots.add(slot);
    }
  }

  void triggerScreenShake(double intensity, double duration) {
    screenShakeIntensity = intensity;
    screenShakeDuration = duration;
  }

  void addCombatText(Vector2 pos, String text, Color color, {bool isCrit = false, double fontSize = 14.0}) {
    combatTexts.add(
      FloatingCombatText(
        position: pos.clone()..y -= 15,
        text: text,
        color: color,
        isCrit: isCrit,
        fontSize: fontSize,
      ),
    );
  }

  void startWave(int wave) {
    currentWave = wave;
    enemiesSpawnedInWave = 0;
    totalEnemiesInWave = 6 + (wave * 3);
    waveSpawnTimer = 0.0;
    isSpawningWave = true;
  }

  void spawnEnemy() {
    EnemyType eType = EnemyType.tozCanavari;
    double hp = 50.0 + (currentWave * 20);
    double speed = 55.0 + (currentWave * 3);
    String name = 'Toz Canavarı';

    final rand = Random().nextDouble();
    if (rand > 0.6) {
      eType = EnemyType.cehaletOrumcegi;
      hp = 40.0 + (currentWave * 18);
      speed = 80.0 + (currentWave * 4);
      name = 'Cehalet Örümceği';
    } else if (rand < 0.25 && currentWave >= 2) {
      eType = EnemyType.kitapKurdu;
      hp = 140.0 + (currentWave * 50);
      speed = 36.0;
      name = 'Kitap Kurdu';
    }

    final enemy = EnemyUnitComponent(
      type: eType,
      name: name,
      maxHp: hp,
      speed: speed,
      waypoints: waypoints,
      onReachedEnd: (e) {
        enemies.remove(e);
        baseLibraryCobweb = (baseLibraryCobweb + 0.2).clamp(0.0, 1.0);
        triggerScreenShake(8.0, 0.3);
        onBaseDamaged(eType == EnemyType.kitapKurdu ? 20.0 : 10.0);
        _checkWaveCompletion();
      },
      onKilled: (e) {
        enemies.remove(e);
        addCombatText(e.position, '+15 🪙', const Color(0xFFFFD54F), fontSize: 13);
        onEnemyKilled(15);
        _checkWaveCompletion();
      },
      onSpreadWebOrDust: (pos, intensity) {
        _spreadWebOrDustNear(pos, intensity);
      },
    );

    enemies.add(enemy);
    add(enemy);
    enemiesSpawnedInWave++;
  }

  void _spreadWebOrDustNear(Vector2 pos, double intensity) {
    for (final slot in slots) {
      if (slot.isoPosition.distanceTo(pos) < 65) {
        slot.cobwebLevel = (slot.cobwebLevel + intensity).clamp(0.0, 1.0);
        slot.dustLevel = (slot.dustLevel + intensity * 0.8).clamp(0.0, 1.0);
        slot.tower?.addWeb(intensity);
      }
    }
  }

  void _checkWaveCompletion() {
    if (enemiesSpawnedInWave >= totalEnemiesInWave && enemies.isEmpty) {
      isSpawningWave = false;
      triggerScreenShake(4.0, 0.4);
      onWaveCleared();
    }
  }

  void directHalilToSlot(TowerSlot slot, [MascotTowerCardModel? towerModel]) {
    targetedSlot = slot;
    if (towerModel != null) {
      slot.queuedModel = towerModel;
    }
    halilTargetPos = slot.isoPosition + Vector2(0, 24);
  }

  bool placeTower(TowerSlot slot, MascotTowerCardModel towerModel) {
    slot.queuedModel = towerModel;
    directHalilToSlot(slot, towerModel);
    return true;
  }

  void _buildQueuedTower(TowerSlot slot) {
    final model = slot.queuedModel ?? MascotTowerCardModel.defaultTowers()[slot.gridX % 4];
    final tower = MascotTowerComponent(
      towerModel: model,
      gridX: slot.gridX,
      gridY: slot.gridY,
      position: slot.isoPosition,
      onAttack: (t, enemy) {
        _handleTowerAttack(t, enemy);
      },
      onTapTower: (t) {
        onSlotTapped(slot);
      },
    );

    slot.tower = tower;
    slot.queuedModel = null;
    slot.costRemaining = slot.totalCost;
    slot.upgradeBounceAnim = 1.0;
    towers.add(tower);
    add(tower);

    triggerScreenShake(6.0, 0.25);
    addCombatText(slot.isoPosition, '✨ KULE HAZIR!', const Color(0xFFFFD700), isCrit: true, fontSize: 15);

    for (int i = 0; i < 20; i++) {
      final angle = (i / 20.0) * 2 * pi;
      final speed = 85.0 + Random().nextDouble() * 70;
      sparkles.add(
        SparkleCleanParticle(
          position: slot.isoPosition.clone()..y -= 25,
          velocity: Vector2(cos(angle) * speed, sin(angle) * speed),
          color: model.themeColor,
          maxLife: 0.7,
        ),
      );
    }
  }

  void _handleTowerAttack(MascotTowerComponent tower, EnemyUnitComponent enemy) {
    final start = tower.position.clone()..y -= 45;
    final end = enemy.position.clone();

    projectiles.add(
      ProjectileEffect(
        start: start,
        end: end,
        color: tower.towerModel.themeColor,
      ),
    );

    final isCrit = Random().nextDouble() < 0.25;
    final damage = tower.towerModel.damage * (isCrit ? 1.8 : 1.0);

    enemy.takeDamage(damage);

    final dmgText = isCrit ? '💥 CRIT -${damage.toInt()}' : '-${damage.toInt()}';
    final dmgColor = isCrit ? const Color(0xFFEF4444) : const Color(0xFFFEF08A);
    addCombatText(enemy.position, dmgText, dmgColor, isCrit: isCrit, fontSize: isCrit ? 16.0 : 13.0);

    switch (tower.towerModel.type) {
      case MascotTowerType.sokrates:
        enemy.applySlow(0.4, 2.0);
        break;
      case MascotTowerType.ibnSina:
        enemy.applyPoison(tower.towerModel.damage * 0.4, 3.0);
        break;
      case MascotTowerType.einstein:
        triggerScreenShake(2.0, 0.1);
        break;
      case MascotTowerType.mimarSinan:
        enemy.applySlow(0.7, 1.5);
        break;
    }
  }

  void triggerWordSpellVolley(int wordLength) {
    triggerScreenShake(6.0, 0.35);

    for (int i = 0; i < enemies.length && i < wordLength; i++) {
      final enemy = enemies[i];
      final start = Vector2(size.x * 0.5 + (Random().nextDouble() * 120 - 60), size.y);
      final end = enemy.position.clone();

      projectiles.add(
        ProjectileEffect(
          start: start,
          end: end,
          color: const Color(0xFFFFD700),
          duration: 0.28,
        ),
      );

      enemy.takeDamage(30.0);
      addCombatText(enemy.position, '📖 HİKMET -30', const Color(0xFF38BDF8), isCrit: true, fontSize: 14.0);
    }
  }

  void triggerScreenClearUltimate() {
    triggerScreenShake(14.0, 0.55);

    for (final enemy in List<EnemyUnitComponent>.from(enemies)) {
      enemy.takeDamage(9999.0);
    }

    for (final slot in slots) {
      slot.cobwebLevel = 0.0;
      slot.dustLevel = 0.0;
      slot.tower?.cleanWebsAndDust(1.0);
    }
    baseLibraryCobweb = 0.0;

    final center = waypoints.isNotEmpty ? waypoints.last : Vector2(size.x * 0.5, size.y * 0.3);
    shockwaves.add(WisdomShockwave(center: center));

    for (int i = 0; i < 40; i++) {
      final angle = Random().nextDouble() * 2 * pi;
      final dist = Random().nextDouble() * 200;
      sparkles.add(
        SparkleCleanParticle(
          position: center + Vector2(cos(angle) * dist, sin(angle) * dist),
          velocity: Vector2(cos(angle) * 150, sin(angle) * 150),
          color: const Color(0xFFFFD700),
          maxLife: 1.0,
        ),
      );
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    animationTime += dt;
    halilAnimTime += dt;

    if (screenShakeDuration > 0) {
      screenShakeDuration -= dt;
      if (screenShakeDuration <= 0) {
        screenShakeIntensity = 0.0;
      }
    }

    if (isSpawningWave && enemiesSpawnedInWave < totalEnemiesInWave) {
      waveSpawnTimer += dt;
      if (waveSpawnTimer >= 1.4) {
        spawnEnemy();
        waveSpawnTimer = 0.0;
      }
    }

    _updateHalilMovement(dt);

    for (final tower in towers) {
      tower.findTarget(enemies);
    }

    for (final slot in slots) {
      if (slot.upgradeBounceAnim > 0) {
        slot.upgradeBounceAnim = (slot.upgradeBounceAnim - dt * 2.5).clamp(0.0, 1.0);
      }
    }

    projectiles.removeWhere((p) {
      p.update(dt);
      return p.isFinished;
    });

    coinParticles.removeWhere((c) {
      c.update(dt);
      return c.isFinished;
    });

    sparkles.removeWhere((s) {
      s.update(dt);
      return s.isFinished;
    });

    combatTexts.removeWhere((ct) {
      ct.update(dt);
      return ct.isFinished;
    });

    shockwaves.removeWhere((w) {
      w.update(dt);
      return w.isFinished;
    });
  }

  void _updateHalilMovement(double dt) {
    final distance = halilPos.distanceTo(halilTargetPos);
    if (distance > 8.0) {
      isHalilMoving = true;
      isHalilPouring = false;
      isHalilSweeping = false;
      final dir = (halilTargetPos - halilPos).normalized();
      halilPos += dir * (halilSpeed * dt);
    } else {
      isHalilMoving = false;

      if (targetedSlot != null) {
        final slot = targetedSlot!;

        if (slot.hasCobwebs || slot.dustLevel > 0.05) {
          isHalilSweeping = true;
          isHalilPouring = false;
          sweepTickTimer += dt;

          if (sweepTickTimer >= 0.12) {
            slot.cobwebLevel = max(0.0, slot.cobwebLevel - 0.08);
            slot.dustLevel = max(0.0, slot.dustLevel - 0.08);
            slot.tower?.cleanWebsAndDust(0.08);

            sparkles.add(
              SparkleCleanParticle(
                position: slot.isoPosition + Vector2(Random().nextDouble() * 20 - 10, -15),
                velocity: Vector2(Random().nextDouble() * 40 - 20, -50),
                color: const Color(0xFF38BDF8),
              ),
            );
            sweepTickTimer = 0.0;
          }
        } else if (slot.tower == null) {
          isHalilSweeping = false;
          isHalilPouring = true;
          coinPourTickTimer += dt;

          if (coinPourTickTimer >= 0.07 && slot.costRemaining > 0) {
            final spend = min(2, slot.costRemaining);
            slot.costRemaining -= spend;
            onCoinsSpent?.call(spend);

            final start = halilPos + Vector2(0, -25);
            final target = slot.isoPosition + Vector2(0, -6);
            final control = Vector2((start.x + target.x) / 2, min(start.y, target.y) - 30);
            coinParticles.add(
              CoinPourParticle(start: start, target: target, control: control),
            );

            if (slot.costRemaining <= 0) {
              _buildQueuedTower(slot);
              isHalilPouring = false;
              targetedSlot = null;
            }
            coinPourTickTimer = 0.0;
          }
        } else {
          isHalilPouring = false;
          isHalilSweeping = false;
        }
      } else {
        _findNextAutonomousTask();
      }
    }
  }

  void _findNextAutonomousTask() {
    for (final slot in slots) {
      if (slot.hasCobwebs || slot.dustLevel > 0.2) {
        directHalilToSlot(slot);
        break;
      }
    }
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);

    final tapPos = event.canvasPosition;
    for (final slot in slots) {
      if (slot.isoPosition.distanceTo(tapPos) < 55) {
        directHalilToSlot(slot);
        onSlotTapped(slot);
        break;
      }
    }
  }

  @override
  void render(Canvas canvas) {
    canvas.save();

    if (screenShakeIntensity > 0) {
      final offsetX = (Random().nextDouble() - 0.5) * 2 * screenShakeIntensity;
      final offsetY = (Random().nextDouble() - 0.5) * 2 * screenShakeIntensity;
      canvas.translate(offsetX, offsetY);
    }

    super.render(canvas);

    _renderStylized3DWorldEnvironment(canvas);
    _render3DStoneCobblestoneRoad(canvas);
    _render3DKingdomCastleCitadel(canvas);
    _render3DSummoningDaises(canvas);
    _render3DTowerDecorations(canvas);
    _renderProjectiles(canvas);
    _renderHalilMascot(canvas);
    _renderCoinParticles(canvas);
    _renderSparkles(canvas);
    _renderShockwaves(canvas);
    _renderFloatingCombatTexts(canvas);

    canvas.restore();
  }

  void _renderStylized3DWorldEnvironment(Canvas canvas) {
    final width = size.x;
    final height = size.y;

    final grassShader = RadialGradient(
      center: const Alignment(0.1, -0.2),
      radius: 1.2,
      colors: [
        const Color(0xFF4ADE80),
        const Color(0xFF22C55E),
        const Color(0xFF15803D),
        const Color(0xFF14532D),
      ],
      stops: const [0.0, 0.35, 0.7, 1.0],
    ).createShader(Rect.fromLTWH(0, 0, width, height));

    canvas.drawRect(Rect.fromLTWH(0, 0, width, height), Paint()..shader = grassShader);

    _renderSceneryDecorations(canvas, width, height);
  }

  void _renderSceneryDecorations(Canvas canvas, double width, double height) {
    final treeLocations = [
      Offset(22, height * 0.18),
      Offset(width - 22, height * 0.22),
      Offset(26, height * 0.52),
      Offset(width - 26, height * 0.58),
      Offset(32, height * 0.82),
      Offset(width - 30, height * 0.86),
    ];

    for (final loc in treeLocations) {
      canvas.drawOval(
        Rect.fromCenter(center: Offset(loc.dx, loc.dy + 10), width: 30, height: 14),
        Paint()..color = Colors.black.withValues(alpha: 0.3),
      );

      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(loc.dx - 3.5, loc.dy - 6, 7, 14), const Radius.circular(3)),
        Paint()..color = const Color(0xFF78350F),
      );

      final p1 = Path()
        ..moveTo(loc.dx - 16, loc.dy)
        ..lineTo(loc.dx, loc.dy - 18)
        ..lineTo(loc.dx + 16, loc.dy)
        ..close();
      canvas.drawPath(p1, Paint()..color = const Color(0xFF166534));

      final p2 = Path()
        ..moveTo(loc.dx - 12, loc.dy - 10)
        ..lineTo(loc.dx, loc.dy - 26)
        ..lineTo(loc.dx + 12, loc.dy - 10)
        ..close();
      canvas.drawPath(p2, Paint()..color = const Color(0xFF16A34A));

      final p3 = Path()
        ..moveTo(loc.dx - 8, loc.dy - 18)
        ..lineTo(loc.dx, loc.dy - 32)
        ..lineTo(loc.dx + 8, loc.dy - 18)
        ..close();
      canvas.drawPath(p3, Paint()..color = const Color(0xFF4ADE80));
    }
  }

  void _render3DStoneCobblestoneRoad(Canvas canvas) {
    if (waypoints.length < 2) return;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 48
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    final sideWallPaint = Paint()
      ..color = const Color(0xFF334155)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 42
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final roadTopPaint = Paint()
      ..color = const Color(0xFF64748B)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 34
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final goldRunePaint = Paint()
      ..color = const Color(0xFFFFD700).withValues(alpha: 0.85)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0
      ..strokeCap = StrokeCap.round;

    final path = Path();
    path.moveTo(waypoints[0].x, waypoints[0].y);
    for (int i = 1; i < waypoints.length; i++) {
      path.lineTo(waypoints[i].x, waypoints[i].y);
    }

    final depthPath = Path();
    depthPath.moveTo(waypoints[0].x, waypoints[0].y + 9);
    for (int i = 1; i < waypoints.length; i++) {
      depthPath.lineTo(waypoints[i].x, waypoints[i].y + 9);
    }

    canvas.drawPath(depthPath, shadowPaint);
    canvas.drawPath(depthPath, sideWallPaint);
    canvas.drawPath(path, roadTopPaint);
    canvas.drawPath(path, goldRunePaint);

    final pulse = (sin(animationTime * 4) + 1) * 0.5;
    for (final wp in waypoints) {
      canvas.drawCircle(
        Offset(wp.x, wp.y),
        10 + (pulse * 3.5),
        Paint()
          ..color = const Color(0xFFFFD700).withValues(alpha: 0.35 + (pulse * 0.35))
          ..style = PaintingStyle.fill,
      );
      canvas.drawCircle(Offset(wp.x, wp.y), 5.5, Paint()..color = const Color(0xFFFFD700));
      canvas.drawCircle(
        Offset(wp.x, wp.y),
        5.5,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4,
      );
    }
  }

  void _render3DKingdomCastleCitadel(Canvas canvas) {
    final exitPos = waypoints.last;
    final cx = exitPos.x;
    final cy = exitPos.y;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 20), width: 120, height: 50),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.55)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );

    final rampartRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 50, cy - 12, 100, 38),
      const Radius.circular(12),
    );
    canvas.drawRRect(rampartRRect, Paint()..color = const Color(0xFF1E293B));
    canvas.drawRRect(
      rampartRRect,
      Paint()
        ..color = const Color(0xFFFFD700)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final gateRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(cx - 16, cy - 6, 32, 28),
      const Radius.circular(8),
    );
    canvas.drawRRect(gateRRect, Paint()..color = const Color(0xFF0F172A));
    canvas.drawRRect(
      gateRRect,
      Paint()
        ..color = const Color(0xFFF59E0B)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final towerLeft = Rect.fromLTWH(cx - 46, cy - 54, 20, 44);
    final towerRight = Rect.fromLTWH(cx + 26, cy - 54, 20, 44);

    canvas.drawRRect(RRect.fromRectAndRadius(towerLeft, const Radius.circular(5)), Paint()..color = const Color(0xFF475569));
    canvas.drawRRect(RRect.fromRectAndRadius(towerRight, const Radius.circular(5)), Paint()..color = const Color(0xFF475569));

    final roofLeft = Path()
      ..moveTo(cx - 50, cy - 54)
      ..lineTo(cx - 36, cy - 74)
      ..lineTo(cx - 22, cy - 54)
      ..close();
    canvas.drawPath(roofLeft, Paint()..color = const Color(0xFFF59E0B));
    canvas.drawPath(roofLeft, Paint()..color = const Color(0xFFFEF08A)..style = PaintingStyle.stroke..strokeWidth = 1.4);

    final roofRight = Path()
      ..moveTo(cx + 22, cy - 54)
      ..lineTo(cx + 36, cy - 74)
      ..lineTo(cx + 50, cy - 54)
      ..close();
    canvas.drawPath(roofRight, Paint()..color = const Color(0xFFF59E0B));
    canvas.drawPath(roofRight, Paint()..color = const Color(0xFFFEF08A)..style = PaintingStyle.stroke..strokeWidth = 1.4);

    final centerRoof = Path()
      ..moveTo(cx - 28, cy - 46)
      ..lineTo(cx, cy - 72)
      ..lineTo(cx + 28, cy - 46)
      ..close();

    final goldRoofShader = LinearGradient(
      colors: [const Color(0xFFFFD700), const Color(0xFFD97706)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ).createShader(Rect.fromLTWH(cx - 28, cy - 72, 56, 26));

    canvas.drawPath(centerRoof, Paint()..shader = goldRoofShader);
    canvas.drawPath(
      centerRoof,
      Paint()
        ..color = Colors.white
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    final pulse = sin(animationTime * 3) * 5;
    final orbPos = Offset(cx, cy - 88 + pulse);

    final orbGlow = Paint()
      ..shader = RadialGradient(
        colors: [
          const Color(0xFF38BDF8),
          const Color(0xFF38BDF8).withValues(alpha: 0.0),
        ],
      ).createShader(Rect.fromCircle(center: orbPos, radius: 28));
    canvas.drawCircle(orbPos, 28, orbGlow);
    canvas.drawCircle(orbPos, 12, Paint()..color = Colors.white);
    canvas.drawCircle(
      orbPos,
      12,
      Paint()
        ..color = const Color(0xFF38BDF8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );
  }

  void _render3DSummoningDaises(Canvas canvas) {
    for (final slot in slots) {
      if (slot.tower != null) continue;

      final pos = slot.isoPosition;

      canvas.drawOval(
        Rect.fromCenter(center: Offset(pos.x, pos.y + 12), width: 62, height: 28),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.5)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );

      final sideWall = RRect.fromRectAndRadius(
        Rect.fromLTWH(pos.x - 26, pos.y - 4, 52, 16),
        const Radius.circular(12),
      );
      canvas.drawRRect(sideWall, Paint()..color = const Color(0xFF1E293B));
      canvas.drawRRect(
        sideWall,
        Paint()
          ..color = const Color(0xFF475569)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.2,
      );

      final topFace = Rect.fromCenter(center: Offset(pos.x, pos.y - 4), width: 52, height: 24);
      canvas.drawOval(topFace, Paint()..color = const Color(0xFF334155));
      canvas.drawOval(
        topFace,
        Paint()
          ..color = const Color(0xFFFFD700)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );

      if (slot.isUnderConstruction) {
        final progress = ((slot.totalCost - slot.costRemaining) / slot.totalCost).clamp(0.0, 1.0);
        final arcPaint = Paint()
          ..color = const Color(0xFFFFD700)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 4.0
          ..strokeCap = StrokeCap.round;

        canvas.drawArc(topFace, -pi / 2, 2 * pi * progress, false, arcPaint);

        final costStr = '${slot.totalCost - slot.costRemaining}/${slot.totalCost}🪙';
        TextPainter(
          text: TextSpan(
            text: costStr,
            style: const TextStyle(
              color: Color(0xFFFFD54F),
              fontSize: 10.0,
              fontWeight: FontWeight.w900,
              shadows: [Shadow(color: Colors.black, blurRadius: 3)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )
          ..layout()
          ..paint(canvas, Offset(pos.x - 18, pos.y - 24));
      } else {
        final pulse = (sin(animationTime * 3.5) + 1) * 0.5;
        final innerGlow = Paint()
          ..color = const Color(0xFFFFD700).withValues(alpha: 0.25 + (pulse * 0.35))
          ..style = PaintingStyle.fill;
        canvas.drawOval(topFace, innerGlow);

        TextPainter(
          text: const TextSpan(
            text: '+',
            style: TextStyle(
              color: Color(0xFFFFD700),
              fontSize: 18,
              fontWeight: FontWeight.w900,
              shadows: [Shadow(color: Colors.black, blurRadius: 2)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )
          ..layout()
          ..paint(canvas, Offset(pos.x - 6, pos.y - 17));
      }
    }
  }

  void _render3DTowerDecorations(Canvas canvas) {
    for (final slot in slots) {
      final tower = slot.tower;
      if (tower == null) continue;

      final pos = slot.isoPosition;
      final bounce = slot.upgradeBounceAnim * 12.0;

      canvas.drawOval(
        Rect.fromCenter(center: Offset(pos.x, pos.y + 10), width: 62, height: 28),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.55)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5),
      );

      final baseExtrusion = RRect.fromRectAndRadius(
        Rect.fromLTWH(pos.x - 28, pos.y - 6 - bounce, 56, 18),
        const Radius.circular(12),
      );
      canvas.drawRRect(baseExtrusion, Paint()..color = const Color(0xFF1E293B));

      final baseTop = Rect.fromCenter(center: Offset(pos.x, pos.y - 6 - bounce), width: 54, height: 24);
      canvas.drawOval(baseTop, Paint()..color = tower.towerModel.themeColor.withValues(alpha: 0.45));
      canvas.drawOval(
        baseTop,
        Paint()
          ..color = const Color(0xFFFFD700)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
  }

  void _renderHalilMascot(Canvas canvas) {
    final x = halilPos.x;
    final y = halilPos.y;
    final bounceY = isHalilMoving ? (sin(halilAnimTime * 14) * 3.5) : (sin(halilAnimTime * 3) * 1.5);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(x, y + 7), width: 36, height: 16),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.5)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    final backpackCenter = Offset(x - 9, y - 18 + bounceY);
    canvas.drawCircle(
      backpackCenter,
      12,
      Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.6)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6),
    );
    canvas.drawCircle(backpackCenter, 9, Paint()..color = const Color(0xFFD97706));
    canvas.drawCircle(
      backpackCenter,
      9,
      Paint()
        ..color = const Color(0xFFFFD700)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    final bodyCenter = Offset(x, y - 18 + bounceY);
    final bodyShader = RadialGradient(
      center: const Alignment(-0.3, -0.35),
      radius: 0.85,
      colors: [const Color(0xFF34D399), const Color(0xFF047857)],
    ).createShader(Rect.fromCircle(center: bodyCenter, radius: 14));

    canvas.drawCircle(bodyCenter, 14, Paint()..shader = bodyShader);
    canvas.drawCircle(
      bodyCenter,
      14,
      Paint()
        ..color = const Color(0xFFFFD700)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    final eyePaint = Paint()..color = Colors.white;
    canvas.drawCircle(Offset(x - 3.5, y - 20 + bounceY), 3.0, eyePaint);
    canvas.drawCircle(Offset(x + 3.5, y - 20 + bounceY), 3.0, eyePaint);
    canvas.drawCircle(Offset(x - 3.0, y - 20 + bounceY), 1.8, Paint()..color = Colors.black);
    canvas.drawCircle(Offset(x + 4.0, y - 20 + bounceY), 1.8, Paint()..color = Colors.black);

    final smilePath = Path()
      ..moveTo(x - 2.5, y - 15 + bounceY)
      ..quadraticBezierTo(x + 0.5, y - 12 + bounceY, x + 3.5, y - 15 + bounceY);
    canvas.drawPath(
      smilePath,
      Paint()
        ..color = Colors.black87
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    if (isHalilSweeping) {
      final sweepAngle = sin(halilAnimTime * 18) * 0.5;
      final broomPaint = Paint()
        ..color = const Color(0xFFB45309)
        ..strokeWidth = 3.0;
      canvas.save();
      canvas.translate(x + 10, y - 8 + bounceY);
      canvas.rotate(sweepAngle);
      canvas.drawLine(Offset.zero, const Offset(0, 18), broomPaint);
      canvas.drawOval(
        const Rect.fromLTWH(-6, 14, 12, 8),
        Paint()..color = const Color(0xFFFDE047),
      );
      canvas.restore();
    } else {
      TextPainter(
        text: const TextSpan(text: '📜', style: TextStyle(fontSize: 12)),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(canvas, Offset(x + 7, y - 26 + bounceY));
    }
  }

  void _renderCoinParticles(Canvas canvas) {
    for (final coin in coinParticles) {
      final pos = coin.currentPos;
      final coinPaint = Paint()..color = const Color(0xFFFFD700);
      final glowPaint = Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.7)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5);

      canvas.drawCircle(Offset(pos.x, pos.y), 6, glowPaint);
      canvas.drawCircle(Offset(pos.x, pos.y), 4, coinPaint);
      canvas.drawCircle(
        Offset(pos.x, pos.y),
        4,
        Paint()
          ..color = Colors.white
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );
    }
  }

  void _renderSparkles(Canvas canvas) {
    for (final s in sparkles) {
      final alpha = (1.0 - (s.life / s.maxLife)).clamp(0.0, 1.0);
      final sparklePaint = Paint()..color = s.color.withValues(alpha: alpha);
      canvas.drawCircle(Offset(s.position.x, s.position.y), 3.5 * alpha, sparklePaint);
    }
  }

  void _renderShockwaves(Canvas canvas) {
    for (final w in shockwaves) {
      final shockPaint = Paint()
        ..color = const Color(0xFFFFD700).withValues(alpha: w.alpha * 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 8.0 * w.alpha;

      canvas.drawCircle(Offset(w.center.x, w.center.y), w.radius, shockPaint);

      final innerPaint = Paint()
        ..color = const Color(0xFF38BDF8).withValues(alpha: w.alpha * 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0;
      canvas.drawCircle(Offset(w.center.x, w.center.y), max(0, w.radius - 20), innerPaint);
    }
  }

  void _renderProjectiles(Canvas canvas) {
    for (final p in projectiles) {
      final linePaint = Paint()
        ..color = p.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.0
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(Offset(p.start.x, p.start.y), Offset(p.end.x, p.end.y), linePaint);

      final glowPaint = Paint()
        ..color = Colors.white
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(p.end.x, p.end.y), 4.5, glowPaint);
    }
  }

  void _renderFloatingCombatTexts(Canvas canvas) {
    for (final ct in combatTexts) {
      final textSpan = TextSpan(
        text: ct.text,
        style: TextStyle(
          color: ct.color.withValues(alpha: ct.alpha),
          fontSize: ct.fontSize,
          fontWeight: FontWeight.w900,
          shadows: [
            Shadow(
              color: Colors.black.withValues(alpha: ct.alpha),
              blurRadius: 3,
              offset: const Offset(1, 1),
            ),
          ],
        ),
      );

      final tp = TextPainter(
        text: textSpan,
        textDirection: TextDirection.ltr,
      )..layout();

      tp.paint(canvas, Offset(ct.position.x - tp.width / 2, ct.position.y));
    }
  }
}
