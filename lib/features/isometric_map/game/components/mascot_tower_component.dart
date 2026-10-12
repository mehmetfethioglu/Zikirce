import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';
import 'package:lugat/features/isometric_map/domain/models/mascot_tower_card_model.dart';
import 'package:lugat/features/isometric_map/game/components/enemy_unit_component.dart';

class MascotTowerComponent extends PositionComponent with TapCallbacks {
  final MascotTowerCardModel towerModel;
  final int gridX;
  final int gridY;
  bool isSelected = false;

  double attackTimer = 0.0;
  double animationTimer = 0.0;
  double cobwebLevel = 0.0; // 0.0 to 1.0
  double dustLevel = 0.0;   // 0.0 to 1.0
  double attackRecoil = 0.0; // 0.0 to 1.0
  EnemyUnitComponent? targetEnemy;

  final void Function(MascotTowerComponent tower, EnemyUnitComponent enemy)? onAttack;
  final void Function(MascotTowerComponent tower)? onTapTower;

  MascotTowerComponent({
    required this.towerModel,
    required this.gridX,
    required this.gridY,
    required Vector2 position,
    this.onAttack,
    this.onTapTower,
  }) : super(
          position: position,
          size: Vector2(72, 88),
          anchor: Anchor.bottomCenter,
        );

  bool get isWebbed => cobwebLevel > 0.1;

  void cleanWebsAndDust(double amount) {
    cobwebLevel = (cobwebLevel - amount).clamp(0.0, 1.0);
    dustLevel = (dustLevel - amount).clamp(0.0, 1.0);
  }

  void addWeb(double amount) {
    cobwebLevel = (cobwebLevel + amount).clamp(0.0, 1.0);
  }

  void addDust(double amount) {
    dustLevel = (dustLevel + amount).clamp(0.0, 1.0);
  }

  @override
  void update(double dt) {
    super.update(dt);
    animationTimer += dt;
    attackTimer += dt;
    if (attackRecoil > 0) {
      attackRecoil = max(0.0, attackRecoil - dt * 3.5);
    }

    // Webbed or dusty towers attack slower
    final penalty = isWebbed ? 0.4 : 1.0;
    final attackCooldown = (1.0 / towerModel.attackRate) / penalty;

    if (attackTimer >= attackCooldown) {
      if (targetEnemy != null &&
          targetEnemy!.isMounted &&
          !targetEnemy!.isDead &&
          position.distanceTo(targetEnemy!.position) <= towerModel.attackRange) {
        attackRecoil = 1.0;
        onAttack?.call(this, targetEnemy!);
        attackTimer = 0.0;
      }
    }
  }

  void findTarget(List<EnemyUnitComponent> enemies) {
    EnemyUnitComponent? closest;
    double minDistance = towerModel.attackRange;

    for (final enemy in enemies) {
      if (enemy.isDead || !enemy.isMounted) continue;
      final dist = position.distanceTo(enemy.position);
      if (dist <= minDistance) {
        minDistance = dist;
        closest = enemy;
      }
    }
    targetEnemy = closest;
  }

  @override
  void onTapDown(TapDownEvent event) {
    isSelected = !isSelected;
    onTapTower?.call(this);
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final width = size.x;
    final height = size.y;
    final pulse = sin(animationTimer * 3.5) * 2.5;
    final recoilY = attackRecoil * 4.0;

    // Draw Range Circle if selected
    if (isSelected) {
      final rangePaint = Paint()
        ..color = towerModel.themeColor.withValues(alpha: 0.18)
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(width / 2, height / 2), towerModel.attackRange, rangePaint);

      final rangeBorder = Paint()
        ..color = towerModel.themeColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(Offset(width / 2, height / 2), towerModel.attackRange, rangeBorder);
    }

    // 1. Tower Base 3D Pedestal (Beveled Stone Bastion)
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.55)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(width * 0.5, height - 8), width: width * 0.9, height: 26),
      shadowPaint,
    );

    // Stone Base Extrusion
    final stoneSidePath = Path()
      ..moveTo(width * 0.1, height - 18)
      ..lineTo(width * 0.5, height - 6)
      ..lineTo(width * 0.9, height - 18)
      ..lineTo(width * 0.9, height - 10)
      ..lineTo(width * 0.5, height + 2)
      ..lineTo(width * 0.1, height - 10)
      ..close();
    canvas.drawPath(stoneSidePath, Paint()..color = const Color(0xFF1E293B));

    final stoneTopPath = Path()
      ..moveTo(width * 0.5, height - 6)
      ..lineTo(width * 0.9, height - 18)
      ..lineTo(width * 0.5, height - 30)
      ..lineTo(width * 0.1, height - 18)
      ..close();

    final stoneTopShader = LinearGradient(
      colors: [const Color(0xFF475569), const Color(0xFF334155)],
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
    ).createShader(Rect.fromLTWH(width * 0.1, height - 30, width * 0.8, 24));
    canvas.drawPath(stoneTopPath, Paint()..shader = stoneTopShader);
    canvas.drawPath(
      stoneTopPath,
      Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.8)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8,
    );

    // 2. Tower Body / Spire Column with Theme Color
    final bodyCenter = Offset(width * 0.5, height * 0.44 + pulse * 0.4 + recoilY);
    const radius = 26.0;

    // Glowing Aura
    final glowPaint = Paint()
      ..color = towerModel.themeColor.withValues(alpha: isWebbed ? 0.25 : 0.65)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 14);
    canvas.drawCircle(bodyCenter, radius + 5, glowPaint);

    // 3D Spherical Tower Core
    final coreShader = RadialGradient(
      center: const Alignment(-0.35, -0.4),
      radius: 0.85,
      colors: [
        towerModel.themeColor,
        Color.lerp(towerModel.themeColor, Colors.black, 0.45)!,
      ],
    ).createShader(Rect.fromCircle(center: bodyCenter, radius: radius));
    canvas.drawCircle(bodyCenter, radius, Paint()..shader = coreShader);

    // Golden Embossed Rim
    final borderPaint = Paint()
      ..color = const Color(0xFFFFD700)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.5;
    canvas.drawCircle(bodyCenter, radius, borderPaint);

    // Inner Ring
    canvas.drawCircle(
      bodyCenter,
      radius - 4,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.3)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // 3. Tower Type Specific 3D Architecture Ornament
    _renderTowerTypeOrnament(canvas, width, height, bodyCenter, pulse, recoilY);

    // 4. Mascot Symbol / Emoji
    TextPainter(
      text: TextSpan(
        text: towerModel.iconSymbol,
        style: const TextStyle(fontSize: 26),
      ),
      textDirection: TextDirection.ltr,
    )
      ..layout()
      ..paint(canvas, Offset(bodyCenter.dx - 15, bodyCenter.dy - 17));

    // 5. King Shot Style Star Rating & Level Badge
    _renderLevelAndStars(canvas, width, height, recoilY);

    // 6. Cobweb Overlay if webbed
    if (cobwebLevel > 0.05) {
      _renderCobweb(canvas, bodyCenter);
    }
  }

  void _renderTowerTypeOrnament(Canvas canvas, double width, double height, Offset bodyCenter, double pulse, double recoilY) {
    switch (towerModel.type) {
      case MascotTowerType.sokrates:
        // Floating Crystal Crown
        final crystalPos = Offset(bodyCenter.dx, bodyCenter.dy - 34 + pulse);
        final crystalPath = Path()
          ..moveTo(crystalPos.dx, crystalPos.dy - 12)
          ..lineTo(crystalPos.dx + 8, crystalPos.dy)
          ..lineTo(crystalPos.dx, crystalPos.dy + 12)
          ..lineTo(crystalPos.dx - 8, crystalPos.dy)
          ..close();
        canvas.drawPath(crystalPath, Paint()..color = const Color(0xFF38BDF8));
        canvas.drawPath(
          crystalPath,
          Paint()
            ..color = Colors.white
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        break;

      case MascotTowerType.ibnSina:
        // Glowing Alchemy Flask Ring
        final flaskPos = Offset(bodyCenter.dx + 16, bodyCenter.dy - 20);
        canvas.drawCircle(flaskPos, 6, Paint()..color = const Color(0xFF10B981));
        canvas.drawCircle(flaskPos, 6, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 1.5);
        break;

      case MascotTowerType.einstein:
        // Electric Orbit Rings
        final orbitPaint = Paint()
          ..color = const Color(0xFFA855F7)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5;
        canvas.drawOval(
          Rect.fromCenter(center: bodyCenter, width: 62, height: 20),
          orbitPaint,
        );
        break;

      case MascotTowerType.mimarSinan:
        // Stone Fortress Parapet Crest
        final parapetRect = RRect.fromRectAndRadius(
          Rect.fromLTWH(bodyCenter.dx - 18, bodyCenter.dy - 36, 36, 12),
          const Radius.circular(4),
        );
        canvas.drawRRect(parapetRect, Paint()..color = const Color(0xFF64748B));
        canvas.drawRRect(
          parapetRect,
          Paint()
            ..color = const Color(0xFFF59E0B)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.5,
        );
        break;
    }
  }

  void _renderLevelAndStars(Canvas canvas, double width, double height, double recoilY) {
    // Level Badge Container (Golden Ribbon)
    final badgeWidth = 46.0;
    final badgeHeight = 16.0;
    final badgeLeft = (width - badgeWidth) * 0.5;
    final badgeTop = -2.0 + recoilY;

    final badgeRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(badgeLeft, badgeTop, badgeWidth, badgeHeight),
      const Radius.circular(8),
    );

    // Gold Gradient Background
    final goldShader = LinearGradient(
      colors: [const Color(0xFFF59E0B), const Color(0xFFB45309)],
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
    ).createShader(Rect.fromLTWH(badgeLeft, badgeTop, badgeWidth, badgeHeight));

    canvas.drawRRect(badgeRRect, Paint()..shader = goldShader);
    canvas.drawRRect(
      badgeRRect,
      Paint()
        ..color = const Color(0xFFFEF08A)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Level Text
    TextPainter(
      text: TextSpan(
        text: 'Lv.${towerModel.level}',
        style: const TextStyle(
          color: Colors.white,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          shadows: [Shadow(color: Colors.black, blurRadius: 2, offset: Offset(0, 1))],
        ),
      ),
      textDirection: TextDirection.ltr,
    )
      ..layout()
      ..paint(canvas, Offset(badgeLeft + 10, badgeTop + 1));

    // Star Row under the tower
    final starsCount = min(towerModel.level, 5);
    final starRowWidth = starsCount * 10.0;
    final starStartLeft = (width - starRowWidth) * 0.5;

    for (int i = 0; i < starsCount; i++) {
      TextPainter(
        text: const TextSpan(
          text: '⭐',
          style: TextStyle(fontSize: 8),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(canvas, Offset(starStartLeft + (i * 10), height - 2));
    }
  }

  void _renderCobweb(Canvas canvas, Offset webCenter) {
    if (cobwebLevel <= 0.1) return;
    final webPaint = Paint()
      ..color = Colors.white.withValues(alpha: (cobwebLevel * 0.6).clamp(0.0, 0.6))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    canvas.drawCircle(webCenter, 18, webPaint);
    canvas.drawCircle(webCenter, 26, webPaint);

    TextPainter(
      text: const TextSpan(
        text: '🕸️',
        style: TextStyle(fontSize: 14),
      ),
      textDirection: TextDirection.ltr,
    )
      ..layout()
      ..paint(canvas, Offset(webCenter.dx - 7, webCenter.dy - 8));
  }
}
