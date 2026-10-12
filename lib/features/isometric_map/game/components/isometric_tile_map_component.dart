import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flutter/material.dart';

class InteractiveSceneObjectComponent extends PositionComponent with TapCallbacks {
  final String objectId;
  final String iconSymbol;
  final String title;
  final String? imagePath;
  final Color accentColor;
  final Function(String objectId, String title) onTapObject;
  final bool isRuined;

  double _animationTime = 0.0;
  Sprite? _structureSprite;

  InteractiveSceneObjectComponent({
    required this.objectId,
    required this.iconSymbol,
    required this.title,
    this.imagePath,
    required this.accentColor,
    required Vector2 position,
    required Vector2 size,
    required this.onTapObject,
    this.isRuined = true,
  }) : super(position: position, size: size, anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    if (imagePath != null && imagePath!.isNotEmpty) {
      try {
        final imgName = imagePath!.replaceFirst('assets/images/', '');
        _structureSprite = await Sprite.load(imgName);
      } catch (e) {
        // Sprite load fallback
      }
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _animationTime += dt;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final floatY = sin(_animationTime * 3.0) * 4.0;
    final pulseScale = 1.0 + sin(_animationTime * 4.5) * 0.08;

    // 1. 3D Model Artwork Render on Map (If sprite loaded)
    if (_structureSprite != null) {
      final spriteWidth = size.x * 0.85;
      final spriteHeight = size.y * 0.85;
      final spriteOffset = Offset(
        (size.x - spriteWidth) / 2,
        (size.y - spriteHeight) / 2 + floatY * 0.5,
      );

      _structureSprite!.render(
        canvas,
        position: Vector2(spriteOffset.dx, spriteOffset.dy),
        size: Vector2(spriteWidth, spriteHeight),
      );
    }

    // 2. Minimalist Glowing 3D Ground Ring
    final ringPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.40 + sin(_animationTime * 3.5) * 0.20)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x / 2, size.y / 2 + 10),
        width: size.x * pulseScale * 0.7,
        height: max(16.0, size.y * 0.35 * pulseScale),
      ),
      ringPaint,
    );

    final fillPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.12)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x / 2, size.y / 2 + 10),
        width: size.x * pulseScale * 0.7,
        height: max(16.0, size.y * 0.35 * pulseScale),
      ),
      fillPaint,
    );

    // 3. Minimalist Floating 3D Icon Pin Badge
    const badgeSize = 34.0;
    final badgeCenter = Offset(size.x / 2, size.y / 2 - 16 + floatY);

    final badgeBgPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.78)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(badgeCenter, badgeSize / 2, badgeBgPaint);

    final badgeBorderPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.90)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(badgeCenter, badgeSize / 2, badgeBorderPaint);

    final iconSpan = TextSpan(
      text: iconSymbol,
      style: const TextStyle(
        fontSize: 15,
        shadows: [Shadow(color: Colors.black, blurRadius: 4)],
      ),
    );
    final iconPainter = TextPainter(
      text: iconSpan,
      textDirection: TextDirection.ltr,
    );
    iconPainter.layout();
    iconPainter.paint(
      canvas,
      Offset(badgeCenter.dx - iconPainter.width / 2, badgeCenter.dy - iconPainter.height / 2),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    onTapObject(objectId, title);
  }
}

class LibraryIsometricGridComponent extends PositionComponent {
  final int bookshelfLevel;
  final int bookshelfStyle;
  final int deskLevel;
  final int deskStyle;
  final int carpetLevel;
  final int carpetStyle;
  final bool isDark;

  double _tick = 0.0;

  LibraryIsometricGridComponent({
    required this.bookshelfLevel,
    required this.bookshelfStyle,
    required this.deskLevel,
    required this.deskStyle,
    required this.carpetLevel,
    required this.carpetStyle,
    required this.isDark,
  });

  @override
  void update(double dt) {
    super.update(dt);
    _tick += dt;
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final screenWidth = size.x;
    final screenHeight = size.y;
    final isRuined = bookshelfLevel == 1 && deskLevel == 1;

    if (isRuined) {
      _renderAtmosphericParticles(canvas, screenWidth, screenHeight, true);
      return;
    }

    final centerX = screenWidth / 2;
    final startY = screenHeight * 0.22;

    const tileWidth = 76.0;
    const tileHeight = 38.0;
    const rows = 8;
    const cols = 8;

    for (int row = 0; row < rows; row++) {
      for (int col = 0; col < cols; col++) {
        final x = centerX + (col - row) * (tileWidth / 2);
        final y = startY + (col + row) * (tileHeight / 2);

        final tilePath = Path()
          ..moveTo(x, y)
          ..lineTo(x + tileWidth / 2, y + tileHeight / 2)
          ..lineTo(x, y + tileHeight)
          ..lineTo(x - tileWidth / 2, y + tileHeight / 2)
          ..close();

        final isEven = (row + col) % 2 == 0;
        final tileColor = isEven
            ? (isDark ? const Color(0xFF1F2937) : const Color(0xFFE2E8F0))
            : (isDark ? const Color(0xFF374151) : const Color(0xFFCBD5E1));

        final tilePaint = Paint()
          ..color = tileColor
          ..style = PaintingStyle.fill;
        canvas.drawPath(tilePath, tilePaint);

        final borderPaint = Paint()
          ..color = (isDark ? const Color(0xFF475569) : const Color(0xFF94A3B8))
              .withValues(alpha: 0.5)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 0.8;
        canvas.drawPath(tilePath, borderPaint);
      }
    }

    _renderAtmosphericParticles(canvas, screenWidth, screenHeight, false);
  }

  void _renderAtmosphericParticles(
      Canvas canvas, double screenWidth, double screenHeight, bool isRuined) {
    final rand = Random(42);
    final particlePaint = Paint()
      ..color = (isRuined ? const Color(0xFFFEF3C7) : const Color(0xFFF59E0B))
          .withValues(alpha: isRuined ? 0.35 : 0.6)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    for (int i = 0; i < 15; i++) {
      final px = (rand.nextDouble() * screenWidth);
      final py = (rand.nextDouble() * screenHeight);
      final pSize = 3.0 + sin(_tick * 2 + i) * 1.5;
      canvas.drawCircle(Offset(px, py), max(1.0, pSize), particlePaint);
    }
  }
}
