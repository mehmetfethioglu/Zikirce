import 'dart:math';
import 'package:flame/components.dart';
import 'package:flame/events.dart';
import 'package:flame/flame.dart';
import 'package:flutter/material.dart';

class MascotFlameComponent extends PositionComponent with TapCallbacks {
  final String mascotId;
  final String mascotName;
  final String quote;
  final Color avatarColor;
  final List<Vector2> waypoints;
  final Function(String mascotName, String quote) onTapQuote;
  final String assetPath;
  final String sadAssetPath;
  final String? glbPath;
  final String? sadGlbPath;
  final bool isRuined;

  Sprite? _avatarSprite;
  Sprite? _sadAvatarSprite;
  int _currentWaypointIndex = 0;
  double _animationTime = 0.0;
  bool _showBubble = false;

  MascotFlameComponent({
    required this.mascotId,
    required this.mascotName,
    required this.quote,
    required this.avatarColor,
    required Vector2 position,
    required this.waypoints,
    required this.onTapQuote,
    required this.assetPath,
    required this.sadAssetPath,
    this.glbPath,
    this.sadGlbPath,
    this.isRuined = false,
    Vector2? customSize,
  }) : super(position: position, size: customSize ?? Vector2(140, 140), anchor: Anchor.center);

  @override
  Future<void> onLoad() async {
    await super.onLoad();
    Flame.images.clearCache();
    try {
      _avatarSprite = await Sprite.load(assetPath);
    } catch (e) {
      debugPrint("Happy Mascot sprite load warning: $e");
    }
    try {
      _sadAvatarSprite = await Sprite.load(sadAssetPath);
    } catch (e) {
      debugPrint("Sad 3D Mascot sprite load warning: $e");
    }
  }

  @override
  void update(double dt) {
    super.update(dt);
    _animationTime += dt;

    if (!isRuined && waypoints.isNotEmpty) {
      final target = waypoints[_currentWaypointIndex];
      final direction = target - position;

      if (direction.length < 2.0) {
        _currentWaypointIndex = (_currentWaypointIndex + 1) % waypoints.length;
      } else {
        position += direction.normalized() * (35.0 * dt);
      }
    }
  }

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final floatY = isRuined ? sin(_animationTime * 1.5) * 2.0 : sin(_animationTime * 3) * 4;

    // 1. Soft Oval Ground Shadow under 3D Character
    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.35)
      ..style = PaintingStyle.fill;
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(size.x / 2, size.y - 10),
        width: size.x * 0.6,
        height: 18,
      ),
      shadowPaint,
    );

    // 2. Render Full Transparent 3D Character Sprite (NO CIRCLE, NO CLIPPING!)
    final currentSprite = isRuined ? (_sadAvatarSprite ?? _avatarSprite) : _avatarSprite;

    if (currentSprite != null) {
      final charRect = Rect.fromCenter(
        center: Offset(size.x / 2, size.y / 2 - 10 + floatY),
        width: size.x - 10,
        height: size.y - 10,
      );
      currentSprite.renderRect(canvas, charRect);
    } else {
      final bgPaint = Paint()
        ..color = isRuined ? Colors.grey.shade800 : avatarColor
        ..style = PaintingStyle.fill;
      canvas.drawCircle(Offset(size.x / 2, size.y / 2), size.x * 0.35, bgPaint);
    }

    // 3. Floating Glassmorphic 3D Character Name Tag Ribbon
    final nameTagWidth = (size.x * 0.65).clamp(90.0, 150.0);
    const nameTagHeight = 24.0;
    final nameTagRect = Rect.fromCenter(
      center: Offset(size.x / 2, size.y - 4 + floatY),
      width: nameTagWidth,
      height: nameTagHeight,
    );

    final nameTagPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.5)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(nameTagRect, const Radius.circular(12)),
      nameTagPaint,
    );

    final nameTagBorder = Paint()
      ..color = Colors.white.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    canvas.drawRRect(
      RRect.fromRectAndRadius(nameTagRect, const Radius.circular(12)),
      nameTagBorder,
    );

    final nameSpan = TextSpan(
      text: isRuined ? "$mascotName 😢" : "$mascotName ✨",
      style: const TextStyle(
        color: Colors.white,
        fontSize: 11,
        fontWeight: FontWeight.bold,
        shadows: [
          Shadow(color: Colors.black, blurRadius: 4),
        ],
      ),
    );
    final namePainter = TextPainter(
      text: nameSpan,
      textDirection: TextDirection.ltr,
    );
    namePainter.layout();
    namePainter.paint(
      canvas,
      Offset(size.x / 2 - namePainter.width / 2,
          size.y - 4 + floatY - namePainter.height / 2),
    );

    // 4. Glassmorphic Speech Bubble
    if (_showBubble) {
      _renderSpeechBubble(canvas, floatY);
    }
  }

  void _renderSpeechBubble(Canvas canvas, double floatY) {
    const bubbleWidth = 200.0;
    const bubbleHeight = 62.0;
    final bubbleRect = Rect.fromCenter(
      center: Offset(size.x / 2, -36 + floatY),
      width: bubbleWidth,
      height: bubbleHeight,
    );

    // Glassmorphism Fill
    final bubblePaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.6)
      ..style = PaintingStyle.fill;
    canvas.drawRRect(
      RRect.fromRectAndRadius(bubbleRect, const Radius.circular(14)),
      bubblePaint,
    );

    // Glassmorphism Border
    final bubbleBorder = Paint()
      ..color = isRuined ? const Color(0xFFF59E0B) : Colors.white.withValues(alpha: 0.5)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;
    canvas.drawRRect(
      RRect.fromRectAndRadius(bubbleRect, const Radius.circular(14)),
      bubbleBorder,
    );

    final displayText = isRuined
        ? "Harran Kütüphanemiz bin yıl önceki ihtişamını yitirip harabeye dönmüş... Bulmacaları çözüp restore etmama yardım et! 😢"
        : quote;

    final quoteSpan = TextSpan(
      text: displayText.length > 50 ? "${displayText.substring(0, 48)}..." : displayText,
      style: const TextStyle(
        color: Colors.white,
        fontSize: 10.5,
        fontWeight: FontWeight.w600,
        height: 1.2,
      ),
    );
    final quotePainter = TextPainter(
      text: quoteSpan,
      textDirection: TextDirection.ltr,
      maxLines: 2,
    );
    quotePainter.layout(maxWidth: bubbleWidth - 16);
    quotePainter.paint(
      canvas,
      Offset(size.x / 2 - quotePainter.width / 2,
          -36 + floatY - quotePainter.height / 2),
    );
  }

  @override
  void onTapDown(TapDownEvent event) {
    _showBubble = !_showBubble;
    final textToSpeak = isRuined
        ? "Harran Kütüphanemiz bin yıl önceki ihtişamını yitirip harabeye dönmüş... Bulmacaları çözüp burayı restore etmama yardım et! 😢"
        : quote;
    onTapQuote(mascotName, textToSpeak);
  }
}
