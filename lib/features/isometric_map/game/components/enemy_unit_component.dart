import 'dart:math';
import 'package:flame/components.dart';
import 'package:flutter/material.dart';

enum EnemyType {
  cahillik,         // Standard Dust Brawler
  unutkanlik,       // Fast Ignorance Runner
  bilgiKirliligi,   // Heavy Bookworm Boss
  tozCanavari,      // Dust Bunny / Toz Canavarı 🌫️
  cehaletOrumcegi,  // Ignorance Spider / Cehalet Örümceği 🕷️
  kitapKurdu,       // Bookworm / Kitap Kurdu 🐛
}

class EnemyUnitComponent extends PositionComponent {
  final EnemyType type;
  final String name;
  double maxHp;
  double hp;
  double speed; // pixels per second
  final List<Vector2> waypoints;
  int currentWaypointIndex = 0;

  // Status effects
  double slowFactor = 1.0; // 1.0 = normal speed, 0.5 = 50% slow
  double poisonTimer = 0.0;
  double poisonDamagePerSec = 0.0;
  double animationTimer = 0.0;
  double hitFlashTimer = 0.0;

  final void Function(EnemyUnitComponent enemy)? onReachedEnd;
  final void Function(EnemyUnitComponent enemy)? onKilled;
  final void Function(Vector2 position, double intensity)? onSpreadWebOrDust;

  EnemyUnitComponent({
    required this.type,
    required this.name,
    required this.maxHp,
    required this.speed,
    required this.waypoints,
    this.onReachedEnd,
    this.onKilled,
    this.onSpreadWebOrDust,
    Vector2? size,
  })  : hp = maxHp,
        super(
          size: size ?? Vector2(52, 52),
          anchor: Anchor.center,
        ) {
    if (waypoints.isNotEmpty) {
      position = waypoints[0].clone();
    }
  }

  bool get isDead => hp <= 0;

  void takeDamage(double amount) {
    hp -= amount;
    hitFlashTimer = 0.12;
    if (hp <= 0) {
      hp = 0;
      onKilled?.call(this);
      removeFromParent();
    }
  }

  void applySlow(double factor, double duration) {
    slowFactor = factor;
    Future.delayed(Duration(milliseconds: (duration * 1000).toInt()), () {
      if (isMounted) {
        slowFactor = 1.0;
      }
    });
  }

  void applyPoison(double damagePerSec, double duration) {
    poisonDamagePerSec = damagePerSec;
    poisonTimer = duration;
  }

  @override
  void update(double dt) {
    super.update(dt);
    if (isDead || waypoints.isEmpty) return;
    animationTimer += dt;
    if (hitFlashTimer > 0) {
      hitFlashTimer = max(0.0, hitFlashTimer - dt);
    }

    // Poison DOT tick
    if (poisonTimer > 0) {
      poisonTimer -= dt;
      takeDamage(poisonDamagePerSec * dt);
    }

    if (currentWaypointIndex >= waypoints.length) return;

    final target = waypoints[currentWaypointIndex];
    final distance = position.distanceTo(target);

    final currentSpeed = speed * slowFactor;
    final moveDistance = currentSpeed * dt;

    // Periodically spread dust / cobweb on environment
    if (animationTimer % 1.2 < dt) {
      onSpreadWebOrDust?.call(position, type == EnemyType.cehaletOrumcegi ? 0.25 : 0.15);
    }

    if (distance <= moveDistance) {
      position = target.clone();
      currentWaypointIndex++;
      if (currentWaypointIndex >= waypoints.length) {
        onReachedEnd?.call(this);
        removeFromParent();
      }
    } else {
      final direction = (target - position).normalized();
      position += direction * moveDistance;
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final radius = size.x / 2;
    Color topColor;
    Color bottomColor;
    Color glowColor;
    String symbol;

    switch (type) {
      case EnemyType.tozCanavari:
      case EnemyType.cahillik:
        topColor = const Color(0xFF94A3B8);
        bottomColor = const Color(0xFF475569);
        glowColor = const Color(0xFFCBD5E1);
        symbol = '🌫️';
        break;
      case EnemyType.cehaletOrumcegi:
      case EnemyType.unutkanlik:
        topColor = const Color(0xFFA855F7);
        bottomColor = const Color(0xFF6B21A8);
        glowColor = const Color(0xFFC084FC);
        symbol = '🕷️';
        break;
      case EnemyType.kitapKurdu:
      case EnemyType.bilgiKirliligi:
        topColor = const Color(0xFF2DD4BF);
        bottomColor = const Color(0xFF0F766E);
        glowColor = const Color(0xFF5EEAD4);
        symbol = '🐛';
        break;
    }

    if (slowFactor < 1.0) {
      topColor = const Color(0xFF7DD3FC);
      bottomColor = const Color(0xFF0284C7);
      glowColor = const Color(0xFFBAE6FD);
    }

    // KingShot Bounce / Walk Wiggle
    final bounceY = sin(animationTimer * 12) * 3.5;
    final centerPos = Offset(radius, radius + bounceY);

    // 1. Soft Dynamic Drop Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(radius, radius + 15), width: radius * 1.7, height: radius * 0.7),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );

    // 2. Outer Aura / Glow
    final glowPaint = Paint()
      ..color = glowColor.withValues(alpha: 0.35)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10);
    canvas.drawCircle(centerPos, radius + 3, glowPaint);

    // 3. 3D Spherical Body with Gradient
    if (hitFlashTimer > 0) {
      // Hit flash white
      canvas.drawCircle(centerPos, radius - 3, Paint()..color = Colors.white);
    } else {
      final bodyShader = RadialGradient(
        center: const Alignment(-0.35, -0.4),
        radius: 0.85,
        colors: [topColor, bottomColor],
      ).createShader(Rect.fromCircle(center: centerPos, radius: radius - 3));

      canvas.drawCircle(centerPos, radius - 3, Paint()..shader = bodyShader);

      // Gold / Glowing Rim Border
      final borderPaint = Paint()
        ..color = Colors.white.withValues(alpha: 0.85)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0;
      canvas.drawCircle(centerPos, radius - 3, borderPaint);
    }

    // 4. Spider Legs / Creature Appendages
    if (type == EnemyType.cehaletOrumcegi || type == EnemyType.unutkanlik) {
      final legPaint = Paint()
        ..color = const Color(0xFF3B0764)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round;
      final wiggle = sin(animationTimer * 16) * 4;

      canvas.drawLine(Offset(radius - 14, centerPos.dy), Offset(radius - 24, centerPos.dy - 10 + wiggle), legPaint);
      canvas.drawLine(Offset(radius - 14, centerPos.dy), Offset(radius - 24, centerPos.dy + 10 - wiggle), legPaint);
      canvas.drawLine(Offset(radius + 14, centerPos.dy), Offset(radius + 24, centerPos.dy - 10 - wiggle), legPaint);
      canvas.drawLine(Offset(radius + 14, centerPos.dy), Offset(radius + 24, centerPos.dy + 10 + wiggle), legPaint);
    }

    // 5. Stylized Emoji / Creature Icon
    TextPainter(
      text: TextSpan(
        text: symbol,
        style: TextStyle(fontSize: radius * 1.05),
      ),
      textDirection: TextDirection.ltr,
    )
      ..layout()
      ..paint(canvas, Offset(radius * 0.46, centerPos.dy - (radius * 0.58)));

    // 6. Status Icon Badge (❄️ Freeze / 🧪 Poison)
    if (slowFactor < 1.0 || poisonTimer > 0) {
      final statusStr = slowFactor < 1.0 ? '❄️' : '🧪';
      TextPainter(
        text: TextSpan(
          text: statusStr,
          style: const TextStyle(fontSize: 12),
        ),
        textDirection: TextDirection.ltr,
      )
        ..layout()
        ..paint(canvas, Offset(radius + 6, centerPos.dy - 20));
    }

    // 7. Polished King Shot RPG Health Bar
    final barWidth = size.x;
    const barHeight = 6.0;
    final barTop = -14.0 + bounceY;

    // Background Container
    final bgBarRRect = RRect.fromRectAndRadius(
      Rect.fromLTWH(0, barTop, barWidth, barHeight),
      const Radius.circular(4),
    );
    canvas.drawRRect(bgBarRRect, Paint()..color = const Color(0xFF0F172A));
    canvas.drawRRect(
      bgBarRRect,
      Paint()
        ..color = const Color(0xFF334155)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    final hpRatio = (hp / maxHp).clamp(0.0, 1.0);
    final hpColor = hpRatio > 0.5
        ? const Color(0xFF10B981) // Vibrant emerald
        : hpRatio > 0.25
            ? const Color(0xFFF59E0B) // Amber
            : const Color(0xFFEF4444); // Crimson red

    if (hpRatio > 0) {
      final fillRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(0.5, barTop + 0.5, (barWidth - 1) * hpRatio, barHeight - 1),
        const Radius.circular(3),
      );
      canvas.drawRRect(fillRRect, Paint()..color = hpColor);

      // Glossy highlight reflection on top half of health bar
      final glossRRect = RRect.fromRectAndRadius(
        Rect.fromLTWH(1, barTop + 1, (barWidth - 2) * hpRatio, (barHeight - 2) * 0.45),
        const Radius.circular(2),
      );
      canvas.drawRRect(glossRRect, Paint()..color = Colors.white.withValues(alpha: 0.45));
    }
  }
}
