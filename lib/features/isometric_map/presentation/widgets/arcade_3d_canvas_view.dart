import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lugat/features/isometric_map/domain/models/building_model.dart';
import 'package:lugat/features/isometric_map/game/halil_character_controller.dart';
import 'package:lugat/features/isometric_map/providers/arcade_puzzle_provider.dart';

class FlyingCoinParticle {
  final String id;
  final Offset startPos;
  final Offset targetPos;
  final Offset controlPos;
  final int value;
  final double startTimeMs;
  final double durationMs;

  FlyingCoinParticle({
    required this.id,
    required this.startPos,
    required this.targetPos,
    required this.controlPos,
    required this.value,
    required this.startTimeMs,
    this.durationMs = 450.0,
  });

  double getProgress(double currentTimeMs) {
    if (currentTimeMs <= startTimeMs) return 0.0;
    final elapsed = currentTimeMs - startTimeMs;
    return (elapsed / durationMs).clamp(0.0, 1.0);
  }

  Offset getPosition(double progress) {
    final t = progress;
    final u = 1.0 - t;
    final tt = t * t;
    final uu = u * u;
    final double x = uu * startPos.dx + 2 * u * t * controlPos.dx + tt * targetPos.dx;
    final double y = uu * startPos.dy + 2 * u * t * controlPos.dy + tt * targetPos.dy;
    return Offset(x, y);
  }
}

class LevelUpStarParticle {
  final String id;
  final Offset startPos;
  final double velocityX;
  final double velocityY;
  final Color color;
  final double size;
  final double startTimeMs;
  final double durationMs;

  LevelUpStarParticle({
    required this.id,
    required this.startPos,
    required this.velocityX,
    required this.velocityY,
    required this.color,
    required this.size,
    required this.startTimeMs,
    this.durationMs = 900.0,
  });

  double getProgress(double currentTimeMs) {
    if (currentTimeMs <= startTimeMs) return 0.0;
    return ((currentTimeMs - startTimeMs) / durationMs).clamp(0.0, 1.0);
  }

  Offset getPosition(double progress) {
    final t = progress;
    final x = startPos.dx + velocityX * t * 70.0;
    final y = startPos.dy + velocityY * t * 70.0 + 0.5 * 140.0 * t * t;
    return Offset(x, y);
  }
}

class Arcade3DCanvasView extends StatefulWidget {
  final HalilState halilState;
  final ArcadePuzzleState puzzleState;
  final List<BuildingModel> buildings;
  final String? activeTargetPadId;
  final List<FlyingCoinParticle> flyingCoins;
  final List<LevelUpStarParticle> levelUpParticles;
  final bool draw3DModelHalilOverlay;
  final double userCamX;
  final double userCamY;

  const Arcade3DCanvasView({
    super.key,
    required this.halilState,
    required this.puzzleState,
    required this.buildings,
    this.activeTargetPadId,
    this.flyingCoins = const [],
    this.levelUpParticles = const [],
    this.draw3DModelHalilOverlay = true,
    this.userCamX = 0.0,
    this.userCamY = 0.0,
  });

  @override
  State<Arcade3DCanvasView> createState() => _Arcade3DCanvasViewState();
}

class _Arcade3DCanvasViewState extends State<Arcade3DCanvasView>
    with SingleTickerProviderStateMixin {
  late AnimationController _animController;
  ui.Image? _halilPixarImage;

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    )..repeat();

    _loadHalilPixarImage();
  }

  Future<void> _loadHalilPixarImage() async {
    try {
      final ByteData data = await rootBundle.load('assets/images/halil_pixar.png');
      final ui.Codec codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
      final ui.FrameInfo frameInfo = await codec.getNextFrame();
      if (mounted) {
        setState(() {
          _halilPixarImage = frameInfo.image;
        });
      }
    } catch (e) {
      debugPrint('Error loading halil_pixar.png asset: $e');
    }
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _animController,
      builder: (context, child) {
        return CustomPaint(
          painter: _Arcade3DIsometricPainter(
            halilState: widget.halilState,
            puzzleState: widget.puzzleState,
            buildings: widget.buildings,
            activeTargetPadId: widget.activeTargetPadId,
            flyingCoins: widget.flyingCoins,
            levelUpParticles: widget.levelUpParticles,
            draw3DModelHalilOverlay: widget.draw3DModelHalilOverlay,
            halilPixarImage: _halilPixarImage,
            animValue: _animController.value,
            userCamX: widget.userCamX,
            userCamY: widget.userCamY,
          ),
          size: Size.infinite,
        );
      },
    );
  }
}

class _Arcade3DIsometricPainter extends CustomPainter {
  final HalilState halilState;
  final ArcadePuzzleState puzzleState;
  final List<BuildingModel> buildings;
  final String? activeTargetPadId;
  final List<FlyingCoinParticle> flyingCoins;
  final List<LevelUpStarParticle> levelUpParticles;
  final bool draw3DModelHalilOverlay;
  final ui.Image? halilPixarImage;
  final double animValue;
  final double userCamX;
  final double userCamY;

  _Arcade3DIsometricPainter({
    required this.halilState,
    required this.puzzleState,
    required this.buildings,
    this.activeTargetPadId,
    this.flyingCoins = const [],
    this.levelUpParticles = const [],
    this.draw3DModelHalilOverlay = true,
    this.halilPixarImage,
    required this.animValue,
    required this.userCamX,
    required this.userCamY,
  });

  // Permanent Rich 3D Isometric World Projection
  Offset worldToScreen(double wx, double wy, Size size, {double cameraOffsetX = 0, double cameraOffsetY = 0}) {
    final centerX = size.width / 2 - cameraOffsetX;
    final centerY = size.height / 2 - cameraOffsetY;

    final isoX = (wx - wy) * 38.0;
    final isoY = (wx + wy) * 22.0;

    return Offset(centerX + isoX, centerY + isoY);
  }

  @override
  void paint(Canvas canvas, Size size) {
    final isMoving = halilState.animState == HalilAnimState.running || halilState.animState == HalilAnimState.walking;
    final halilIso = worldToScreen(halilState.posX, halilState.posY, size);

    final cameraOffsetX = (isMoving ? (halilIso.dx - size.width / 2) * 0.45 : 0.0) + userCamX * 38.0;
    final cameraOffsetY = (isMoving ? (halilIso.dy - size.height / 2) * 0.45 : 0.0) + userCamY * 22.0;

    // 1. Draw 3D Infinite Grass Ground with Texture & Cobblestone Paths
    _drawGrassGround3D(canvas, size, cameraOffsetX, cameraOffsetY);

    // 2. Draw 3D Pixar Labyrinth Walls & Regional Structures (Balıklıgöl, Göbeklitepe, Harran)
    _draw3DLabyrinth3D(canvas, size, cameraOffsetX, cameraOffsetY);

    // 3. Draw 3D Dehliz Portals (Glowing Pillars/Vecize Entrances)
    _drawDehlizPortals3D(canvas, size, cameraOffsetX, cameraOffsetY);

    // 6. Draw 3D Upgrade Pads
    _drawUpgradePads3D(canvas, size, cameraOffsetX, cameraOffsetY);

    // 7. Draw 3D Buildings
    _drawBuildings3D(canvas, size, cameraOffsetX, cameraOffsetY);

    // 8. Draw 3D Ground Coins & Diamonds
    _drawGroundCoins3D(canvas, size, cameraOffsetX, cameraOffsetY);

    // 9. Draw Hikmet Light Shield around Halil
    _drawHikmetLightShield3D(canvas, size, cameraOffsetX, cameraOffsetY);

    // 10. Draw 3D Halil Character
    _drawHalilCharacter3D(canvas, size, cameraOffsetX, cameraOffsetY);

    // 11. Draw Flying Coin Animations towards Top HUD
    _drawFlyingCoins3D(canvas, size);

    // 12. Draw Level Up Celebration Star/Confetti Particles
    _drawLevelUpParticles3D(canvas, size);
  }

  void _draw3DLabyrinth3D(Canvas canvas, Size size, double cx, double cy) {
    final regionId = puzzleState.currentRegionId;

    // Rich 3D Labyrinth Maze Wall Layout (World coordinates)
    final wallBlocks = [
      // Outer Labyrinth Boundaries
      const _WallData(-6.0, -6.0, 12.0, 0.8, 1.4),
      const _WallData(-6.0, 5.2, 12.0, 0.8, 1.4),
      const _WallData(-6.0, -6.0, 0.8, 12.0, 1.4),
      const _WallData(5.2, -6.0, 0.8, 12.0, 1.4),

      // Inner Maze Corridors & Dehliz Entrances
      const _WallData(-4.2, -3.2, 3.8, 0.8, 1.2),
      const _WallData(0.5, -4.2, 0.8, 3.8, 1.2),
      const _WallData(-2.5, 0.6, 3.8, 0.8, 1.2),
      const _WallData(2.0, 1.5, 0.8, 3.8, 1.2),
      const _WallData(-4.5, 3.2, 3.2, 0.8, 1.2),
      const _WallData(1.5, -1.8, 3.2, 0.8, 1.2),
      const _WallData(-1.2, -2.8, 0.8, 2.5, 1.2),
      const _WallData(3.2, -2.2, 0.8, 2.8, 1.2),
    ];

    Color topColor;
    Color frontColor;
    Color sideColor;

    if (regionId == 'gobeklitepe') {
      // Göbeklitepe Megalithic Stone Monolith Shading
      topColor = const Color(0xFFFFB74D);
      frontColor = const Color(0xFFF57C00);
      sideColor = const Color(0xFFE65100);
    } else if (regionId == 'harranevleri') {
      // Harran Conical Clay Mud-brick Shading
      topColor = const Color(0xFFD7CCC8);
      frontColor = const Color(0xFFA1887F);
      sideColor = const Color(0xFF6D4C41);
    } else {
      // Balıklıgöl Turquoise Stone Walls & Water Channels
      topColor = const Color(0xFF80CBC4);
      frontColor = const Color(0xFF00897B);
      sideColor = const Color(0xFF004D40);

      _drawWaterChannels3D(canvas, size, cx, cy);
    }

    for (final wall in wallBlocks) {
      _draw3DWallBlock(
        canvas,
        size,
        wall.wx,
        wall.wy,
        wall.w,
        wall.l,
        wall.h,
        topColor,
        frontColor,
        sideColor,
        cx,
        cy,
      );
    }
  }

  void _drawWaterChannels3D(Canvas canvas, Size size, double cx, double cy) {
    // Balıklıgöl Sacred Fish Canal Channels
    final channelPos = worldToScreen(-3.0, -1.5, size, cameraOffsetX: cx, cameraOffsetY: cy);
    final nowMs = DateTime.now().millisecondsSinceEpoch.toDouble();
    final wave = sin(nowMs * 0.003) * 3.0;

    final waterRect = Rect.fromCenter(center: channelPos, width: 140, height: 40);
    canvas.drawRRect(
      RRect.fromRectAndRadius(waterRect, const Radius.circular(12)),
      Paint()..color = const Color(0xFF0288D1).withValues(alpha: 0.75),
    );

    // Floating Fish 🐟 Symbols in Water Channel
    for (int i = 0; i < 3; i++) {
      final fishX = channelPos.dx - 40 + (i * 35) + wave;
      final fishY = channelPos.dy - 5 + sin((nowMs * 0.005) + i) * 4;
      canvas.drawOval(
        Rect.fromCenter(center: Offset(fishX, fishY), width: 10, height: 5),
        Paint()..color = const Color(0xFFFFB300),
      );
    }
  }

  void _draw3DWallBlock(
    Canvas canvas,
    Size size,
    double wx,
    double wy,
    double width,
    double length,
    double height,
    Color topColor,
    Color frontColor,
    Color sideColor,
    double cx,
    double cy,
  ) {
    final p0 = worldToScreen(wx, wy, size, cameraOffsetX: cx, cameraOffsetY: cy);
    final p1 = worldToScreen(wx + width, wy, size, cameraOffsetX: cx, cameraOffsetY: cy);
    final p2 = worldToScreen(wx + width, wy + length, size, cameraOffsetX: cx, cameraOffsetY: cy);
    final p3 = worldToScreen(wx, wy + length, size, cameraOffsetX: cx, cameraOffsetY: cy);

    final hPx = height * 24.0;

    final t0 = p0 - Offset(0, hPx);
    final t1 = p1 - Offset(0, hPx);
    final t2 = p2 - Offset(0, hPx);
    final t3 = p3 - Offset(0, hPx);

    // Shadow
    final shadowPath = Path()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(p1.dx + 6, p1.dy + 3)
      ..lineTo(p2.dx + 6, p2.dy + 3)
      ..lineTo(p3.dx, p3.dy)
      ..close();
    canvas.drawPath(
      shadowPath,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.25)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
    );

    // Front Left Face
    final frontPath = Path()
      ..moveTo(p0.dx, p0.dy)
      ..lineTo(t0.dx, t0.dy)
      ..lineTo(t3.dx, t3.dy)
      ..lineTo(p3.dx, p3.dy)
      ..close();
    canvas.drawPath(frontPath, Paint()..color = frontColor);

    // Front Right Side Face
    final sidePath = Path()
      ..moveTo(p3.dx, p3.dy)
      ..lineTo(t3.dx, t3.dy)
      ..lineTo(t2.dx, t2.dy)
      ..lineTo(p2.dx, p2.dy)
      ..close();
    canvas.drawPath(sidePath, Paint()..color = sideColor);

    // Top Face
    final topPath = Path()
      ..moveTo(t0.dx, t0.dy)
      ..lineTo(t1.dx, t1.dy)
      ..lineTo(t2.dx, t2.dy)
      ..lineTo(t3.dx, t3.dy)
      ..close();
    canvas.drawPath(topPath, Paint()..color = topColor);
    canvas.drawPath(
      topPath,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.35)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  void _drawDehlizPortals3D(Canvas canvas, Size size, double cx, double cy) {
    final dehlizPositions = [
      const Offset(4.0, 4.0),
      const Offset(-4.0, -4.0),
    ];

    final nowMs = DateTime.now().millisecondsSinceEpoch.toDouble();
    final pulseScale = 1.0 + sin(nowMs * 0.005) * 0.12;

    for (int i = 0; i < dehlizPositions.length; i++) {
      final pos = dehlizPositions[i];
      final screenPos = worldToScreen(pos.dx, pos.dy, size, cameraOffsetX: cx, cameraOffsetY: cy);

      // Glowing Golden Portal Ground Ring
      final groundGlowPaint = Paint()
        ..shader = ui.Gradient.radial(
          screenPos,
          36 * pulseScale,
          [const Color(0xFFFFD54F), const Color(0xFFFF8F00).withValues(alpha: 0.0)],
        );
      canvas.drawOval(
        Rect.fromCenter(center: screenPos, width: 72 * pulseScale, height: 36 * pulseScale),
        groundGlowPaint,
      );

      // Portal Pillar Beam
      final beamPath = Path()
        ..moveTo(screenPos.dx - 18, screenPos.dy)
        ..lineTo(screenPos.dx - 12, screenPos.dy - 65)
        ..lineTo(screenPos.dx + 12, screenPos.dy - 65)
        ..lineTo(screenPos.dx + 18, screenPos.dy)
        ..close();

      final beamGradient = Paint()
        ..shader = ui.Gradient.linear(
          Offset(screenPos.dx, screenPos.dy),
          Offset(screenPos.dx, screenPos.dy - 65),
          [
            const Color(0xFFFFD54F).withValues(alpha: 0.65),
            const Color(0xFFFF8F00).withValues(alpha: 0.05),
          ],
        );
      canvas.drawPath(beamPath, beamGradient);

      // Top Icon Badge
      final badgeRect = RRect.fromLTRBR(
        screenPos.dx - 36,
        screenPos.dy - 82,
        screenPos.dx + 36,
        screenPos.dy - 62,
        const Radius.circular(8),
      );
      canvas.drawRRect(badgeRect, Paint()..color = const Color(0xFF3E2723));
      canvas.drawRRect(
        badgeRect,
        Paint()
          ..color = const Color(0xFFFFD54F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      final tp = TextPainter(
        text: const TextSpan(
          text: '🏛️ DEHLİZ',
          style: TextStyle(
            color: Color(0xFFFFD54F),
            fontSize: 10,
            fontWeight: FontWeight.w900,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(screenPos.dx - tp.width / 2, screenPos.dy - 77));
    }
  }


  void _drawHikmetLightShield3D(Canvas canvas, Size size, double cx, double cy) {
    final hPos = worldToScreen(halilState.posX, halilState.posY, size, cameraOffsetX: cx, cameraOffsetY: cy);
    final lightRad = puzzleState.characterStats.lightRadius * 12.0;

    final nowMs = DateTime.now().millisecondsSinceEpoch.toDouble();
    final wave = sin(nowMs * 0.004) * 4.0;

    final shieldPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.15)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6.0);

    canvas.drawCircle(hPos, lightRad + wave, shieldPaint);

    final borderPaint = Paint()
      ..color = const Color(0xFF00E5FF).withValues(alpha: 0.45)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5;

    canvas.drawCircle(hPos, lightRad + wave, borderPaint);
  }


  void _drawLevelUpParticles3D(Canvas canvas, Size size) {
    final double nowMs = DateTime.now().millisecondsSinceEpoch.toDouble();

    for (final p in levelUpParticles) {
      final progress = p.getProgress(nowMs);
      if (progress <= 0.0 || progress >= 1.0) continue;

      final pos = p.getPosition(progress);
      final alpha = (1.0 - progress).clamp(0.0, 1.0);

      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(progress * pi * 4);

      // Star shape
      final starPath = Path();
      const double rOuter = 7.0;
      const double rInner = 3.0;
      for (int i = 0; i < 5; i++) {
        final angleOuter = i * (2 * pi / 5) - pi / 2;
        final angleInner = angleOuter + pi / 5;
        if (i == 0) {
          starPath.moveTo(cos(angleOuter) * rOuter, sin(angleOuter) * rOuter);
        } else {
          starPath.lineTo(cos(angleOuter) * rOuter, sin(angleOuter) * rOuter);
        }
        starPath.lineTo(cos(angleInner) * rInner, sin(angleInner) * rInner);
      }
      starPath.close();

      canvas.drawPath(
        starPath,
        Paint()..color = p.color.withValues(alpha: alpha),
      );

      canvas.restore();
    }
  }

  void _drawBuildings3D(Canvas canvas, Size size, double cx, double cy) {
    for (final b in buildings) {
      final bPos = worldToScreen(b.posX, b.posY, size, cameraOffsetX: cx, cameraOffsetY: cy);

      // LEVEL 0: İnşaat Arsa Temeli (Kilitli/Başlangıç Durumu)
      if (b.currentLevel == 0) {
        _drawLevel0GroundPlot(canvas, bPos, b);
        continue;
      }

      // LEVEL 1 - LEVEL 5: Kademeli Mimari Gelişim
      switch (b.id) {
        case 'balikligol':
          _drawBalikliGolTiers(canvas, bPos, b.currentLevel);
          break;
        case 'gobeklitepe':
          _drawGobekliTepeTiers(canvas, bPos, b.currentLevel);
          break;
        case 'cami':
          _drawCamiTiers(canvas, bPos, b.currentLevel);
          break;
        case 'harrankulliye':
          _drawHarranKulliyeTiers(canvas, bPos, b.currentLevel);
          break;
        default:
          _drawDefaultBuildingTiers(canvas, bPos, b.currentLevel);
      }

      // Building Header Plaque & Level Badge
      _drawBuildingBadge(canvas, bPos, b);
    }
  }

  void _drawLevel0GroundPlot(Canvas canvas, Offset bPos, BuildingModel b) {
    // 1. Ground Drop Shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 8), width: 76, height: 36),
      Paint()..color = Colors.black38..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3),
    );

    // 2. Cobblestone / Dirt Construction Zone Base
    final plotBase = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 2), width: 72, height: 34),
      const Radius.circular(10),
    );
    canvas.drawRRect(plotBase, Paint()..color = const Color(0xFF5D4037));
    canvas.drawRRect(
      plotBase,
      Paint()
        ..color = const Color(0xFF8D6E63)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // 3. Wooden Corner Stakes & Yellow Caution Rope
    final List<Offset> corners = [
      Offset(bPos.dx - 30, bPos.dy - 10),
      Offset(bPos.dx + 30, bPos.dy - 10),
      Offset(bPos.dx + 30, bPos.dy + 10),
      Offset(bPos.dx - 30, bPos.dy + 10),
    ];

    // Caution Rope
    final ropePath = Path()..moveTo(corners[0].dx, corners[0].dy);
    for (int i = 1; i < corners.length; i++) {
      ropePath.lineTo(corners[i].dx, corners[i].dy);
    }
    ropePath.close();
    canvas.drawPath(
      ropePath,
      Paint()
        ..color = const Color(0xFFFFD54F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.0,
    );

    // Wooden Posts at Corners
    for (final corner in corners) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(corner.dx, corner.dy - 6), width: 5, height: 14), const Radius.circular(2)),
        Paint()..color = const Color(0xFF3E2723),
      );
    }

    // 4. Center Construction Plaque
    final plaqueRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(bPos.dx, bPos.dy - 4), width: 64, height: 20),
      const Radius.circular(5),
    );
    canvas.drawRRect(plaqueRect, Paint()..color = const Color(0xEE212121));
    canvas.drawRRect(plaqueRect, Paint()..color = const Color(0xFFFFB300)..style = PaintingStyle.stroke..strokeWidth = 1.2);

    final span = TextSpan(
      text: "🏗️ ${b.name}\nLvl 0 (BOŞ ARSA)",
      style: const TextStyle(
        color: Color(0xFFFFD54F),
        fontSize: 8.5,
        fontWeight: FontWeight.w800,
        height: 1.1,
      ),
    );
    final tp = TextPainter(text: span, textAlign: TextAlign.center, textDirection: TextDirection.ltr);
    tp.layout();
    tp.paint(canvas, Offset(bPos.dx - tp.width / 2, bPos.dy - 4 - tp.height / 2));
  }

  void _drawBalikliGolTiers(Canvas canvas, Offset bPos, int level) {
    // Ground Shadow
    canvas.drawOval(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 10), width: 80, height: 38), Paint()..color = Colors.black38);

    // Level 1: Stone Fountain Basin
    final poolRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 2), width: 68, height: 30),
      const Radius.circular(12),
    );
    canvas.drawRRect(poolRect, Paint()..color = const Color(0xFF8D6E63));
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 2), width: 60, height: 24), const Radius.circular(10)),
      Paint()..color = level >= 5 ? const Color(0xFF00E5FF) : const Color(0xFF0288D1),
    );

    // Fish Swimming
    final fishCount = level.clamp(1, 6);
    for (int i = 0; i < fishCount; i++) {
      final angle = animValue * pi * 2 + i * (pi * 2 / fishCount);
      final fx = bPos.dx + cos(angle) * (18 + i * 2);
      final fy = bPos.dy + 2 + sin(angle) * (6 + i);
      canvas.drawOval(Rect.fromCenter(center: Offset(fx, fy), width: 7, height: 4), Paint()..color = const Color(0xFFFF6D00));
    }

    if (level >= 2) {
      // Level 2: Wooden Bridge Arc over Water
      final bridgePath = Path()
        ..moveTo(bPos.dx - 18, bPos.dy + 6)
        ..quadraticBezierTo(bPos.dx, bPos.dy - 6, bPos.dx + 18, bPos.dy + 6);
      canvas.drawPath(bridgePath, Paint()..color = const Color(0xFF4E342E)..style = PaintingStyle.stroke..strokeWidth = 4.0);
    }

    if (level >= 3) {
      // Level 3: Stone Arched Pavilion Building
      final pavPath = Path()
        ..moveTo(bPos.dx - 26, bPos.dy - 10)
        ..lineTo(bPos.dx + 26, bPos.dy - 10)
        ..lineTo(bPos.dx + 20, bPos.dy - 26)
        ..lineTo(bPos.dx - 20, bPos.dy - 26)
        ..close();
      canvas.drawPath(pavPath, Paint()..color = const Color(0xFFD7CCC8));
    }

    if (level >= 4) {
      // Level 4: Minaret & Stone Pillars
      canvas.drawRect(Rect.fromLTWH(bPos.dx + 22, bPos.dy - 44, 7, 34), Paint()..color = const Color(0xFFBCAAA4));
      final minCap = Path()
        ..moveTo(bPos.dx + 20, bPos.dy - 44)
        ..lineTo(bPos.dx + 25.5, bPos.dy - 54)
        ..lineTo(bPos.dx + 31, bPos.dy - 44)
        ..close();
      canvas.drawPath(minCap, Paint()..color = level >= 5 ? const Color(0xFFFFD54F) : const Color(0xFF5D4037));
    }

    if (level >= 5) {
      // Level 5: Gold Aura & Glowing Crown
      canvas.drawOval(
        Rect.fromCenter(center: Offset(bPos.dx, bPos.dy - 10), width: 90, height: 70),
        Paint()..color = const Color(0xFFFFD54F).withValues(alpha: 0.25)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 10),
      );
    }
  }

  void _drawGobekliTepeTiers(Canvas canvas, Offset bPos, int level) {
    canvas.drawOval(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 10), width: 76, height: 34), Paint()..color = Colors.black38);

    // Stone Mound Base
    canvas.drawOval(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 4), width: 68, height: 28), Paint()..color = const Color(0xFF795548));

    // Level 1: Central T-Pillar
    _drawTPillar(canvas, Offset(bPos.dx, bPos.dy - 8), scale: 1.0, isGold: level >= 5);

    if (level >= 2) {
      // Level 2: Side T-Pillars
      _drawTPillar(canvas, Offset(bPos.dx - 18, bPos.dy - 2), scale: 0.75, isGold: level >= 5);
      _drawTPillar(canvas, Offset(bPos.dx + 18, bPos.dy - 2), scale: 0.75, isGold: level >= 5);
    }

    if (level >= 3) {
      // Level 3: Circular Stone Enclosure Wall
      canvas.drawOval(
        Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 2), width: 60, height: 22),
        Paint()..color = const Color(0xFFA1887F)..style = PaintingStyle.stroke..strokeWidth = 3.5,
      );
      // Fire Torches
      canvas.drawCircle(Offset(bPos.dx - 24, bPos.dy - 6), 3, Paint()..color = const Color(0xFFFF6D00));
      canvas.drawCircle(Offset(bPos.dx + 24, bPos.dy - 6), 3, Paint()..color = const Color(0xFFFF6D00));
    }

    if (level >= 4) {
      // Level 4: Ancient Timber Roof Framework
      final roofPath = Path()
        ..moveTo(bPos.dx - 28, bPos.dy - 12)
        ..lineTo(bPos.dx, bPos.dy - 34)
        ..lineTo(bPos.dx + 28, bPos.dy - 12);
      canvas.drawPath(roofPath, Paint()..color = const Color(0xFF4E342E)..style = PaintingStyle.stroke..strokeWidth = 3.0);
    }

    if (level >= 5) {
      // Level 5: Golden Mystic Aura Ring
      canvas.drawOval(
        Rect.fromCenter(center: Offset(bPos.dx, bPos.dy - 12), width: 84, height: 60),
        Paint()..color = const Color(0xFFFFD54F).withValues(alpha: 0.3)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
  }

  void _drawTPillar(Canvas canvas, Offset pos, {double scale = 1.0, bool isGold = false}) {
    final color = isGold ? const Color(0xFFFFC107) : const Color(0xFFBCAAA4);
    final shadowColor = isGold ? const Color(0xFFFF8F00) : const Color(0xFF795548);

    // Stem
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(pos.dx, pos.dy + 4 * scale), width: 8 * scale, height: 20 * scale), Radius.circular(2 * scale)),
      Paint()..color = shadowColor,
    );

    // T-Cap Top
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(pos.dx, pos.dy - 6 * scale), width: 20 * scale, height: 7 * scale), Radius.circular(2 * scale)),
      Paint()..color = color,
    );
  }

  void _drawCamiTiers(Canvas canvas, Offset bPos, int level) {
    canvas.drawOval(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 10), width: 78, height: 34), Paint()..color = Colors.black38);

    // Level 1: Stone Arch Entrance
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy - 4), width: 44, height: 26), const Radius.circular(6)),
      Paint()..color = const Color(0xFFD7CCC8),
    );

    if (level >= 2) {
      // Level 2: Mosque Walls & Arched Windows
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy - 12), width: 52, height: 28), const Radius.circular(6)),
        Paint()..color = const Color(0xFFBCAAA4),
      );
    }

    if (level >= 3) {
      // Level 3: Green Central Dome
      final domeColor = level >= 5 ? const Color(0xFFFFD54F) : const Color(0xFF2E7D32);
      canvas.drawArc(
        Rect.fromCenter(center: Offset(bPos.dx, bPos.dy - 26), width: 32, height: 28),
        pi,
        pi,
        true,
        Paint()..color = domeColor,
      );
    }

    if (level >= 4) {
      // Level 4: Minaret Tower
      canvas.drawRect(Rect.fromLTWH(bPos.dx - 30, bPos.dy - 44, 7, 36), Paint()..color = const Color(0xFFD7CCC8));
      final minCap = Path()
        ..moveTo(bPos.dx - 32, bPos.dy - 44)
        ..lineTo(bPos.dx - 26.5, bPos.dy - 56)
        ..lineTo(bPos.dx - 21, bPos.dy - 44)
        ..close();
      canvas.drawPath(minCap, Paint()..color = level >= 5 ? const Color(0xFFFFD54F) : const Color(0xFF2E7D32));
    }

    if (level >= 5) {
      // Level 5: Golden Light Aura & Crescent
      canvas.drawCircle(Offset(bPos.dx, bPos.dy - 42), 2.5, Paint()..color = const Color(0xFFFFD54F));
    }
  }

  void _drawHarranKulliyeTiers(Canvas canvas, Offset bPos, int level) {
    canvas.drawOval(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 10), width: 78, height: 34), Paint()..color = Colors.black38);

    // Level 1: Single Conical Beehive House (Kümbet Ev)
    _drawBeehiveDome(canvas, Offset(bPos.dx, bPos.dy - 6), scale: 1.0, isGold: level >= 5);

    if (level >= 2) {
      // Level 2: Double Beehive Domes
      _drawBeehiveDome(canvas, Offset(bPos.dx - 16, bPos.dy - 2), scale: 0.85, isGold: level >= 5);
      _drawBeehiveDome(canvas, Offset(bPos.dx + 16, bPos.dy - 2), scale: 0.85, isGold: level >= 5);
    }

    if (level >= 3) {
      // Level 3: Triple Beehive Domes & Academy Wall
      _drawBeehiveDome(canvas, Offset(bPos.dx, bPos.dy - 18), scale: 0.9, isGold: level >= 5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 2), width: 56, height: 12), const Radius.circular(4)),
        Paint()..color = const Color(0xFFA1887F),
      );
    }

    if (level >= 4) {
      // Level 4: Rasathane Astronomical Observatory Tower
      canvas.drawRect(Rect.fromLTWH(bPos.dx + 20, bPos.dy - 42, 8, 36), Paint()..color = const Color(0xFF8D6E63));
      canvas.drawCircle(Offset(bPos.dx + 24, bPos.dy - 44), 5, Paint()..color = level >= 5 ? const Color(0xFFFFD54F) : const Color(0xFF5D4037));
    }

    if (level >= 5) {
      // Level 5: Golden Scholar Aura
      canvas.drawOval(
        Rect.fromCenter(center: Offset(bPos.dx, bPos.dy - 12), width: 84, height: 60),
        Paint()..color = const Color(0xFFFFD54F).withValues(alpha: 0.25)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
      );
    }
  }

  void _drawBeehiveDome(Canvas canvas, Offset pos, {double scale = 1.0, bool isGold = false}) {
    final color = isGold ? const Color(0xFFFFC107) : const Color(0xFFD7CCC8);
    final baseColor = isGold ? const Color(0xFFFF8F00) : const Color(0xFF8D6E63);

    // Mud-brick Base
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(pos.dx, pos.dy + 4 * scale), width: 20 * scale, height: 12 * scale), Radius.circular(3 * scale)),
      Paint()..color = baseColor,
    );

    // Conical Beehive Dome
    final domePath = Path()
      ..moveTo(pos.dx - 10 * scale, pos.dy)
      ..quadraticBezierTo(pos.dx, pos.dy - 20 * scale, pos.dx + 10 * scale, pos.dy)
      ..close();
    canvas.drawPath(domePath, Paint()..color = color);
  }

  void _drawDefaultBuildingTiers(Canvas canvas, Offset bPos, int level) {
    canvas.drawOval(Rect.fromCenter(center: Offset(bPos.dx, bPos.dy + 10), width: 70, height: 30), Paint()..color = Colors.black38);
    final wallPaint = Paint()..color = const Color(0xFFD7CCC8);
    final roofPaint = Paint()..color = level >= 5 ? const Color(0xFFFFD54F) : const Color(0xFF795548);

    final housePath = Path()
      ..moveTo(bPos.dx - 24, bPos.dy - 8)
      ..lineTo(bPos.dx, bPos.dy - 24)
      ..lineTo(bPos.dx + 24, bPos.dy - 8)
      ..lineTo(bPos.dx + 24, bPos.dy + 10)
      ..lineTo(bPos.dx - 24, bPos.dy + 10)
      ..close();
    canvas.drawPath(housePath, wallPaint);

    final roofPath = Path()
      ..moveTo(bPos.dx - 26, bPos.dy - 8)
      ..lineTo(bPos.dx, bPos.dy - 36)
      ..lineTo(bPos.dx + 26, bPos.dy - 8)
      ..close();
    canvas.drawPath(roofPath, roofPaint);
  }

  void _drawBuildingBadge(Canvas canvas, Offset bPos, BuildingModel b) {
    final double nowMs = DateTime.now().millisecondsSinceEpoch.toDouble();

    // 1. CONSTRUCTION TIMER MODE
    if (b.isUnderConstruction) {
      final double remainingMs = (b.constructionEndTimeMs - nowMs).clamp(0.0, b.constructionDurationMs);
      final double secondsLeft = remainingMs / 1000.0;
      final double progress = 1.0 - (remainingMs / b.constructionDurationMs);

      final timerPlaque = RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(bPos.dx, bPos.dy - 60), width: 124, height: 30),
        const Radius.circular(8),
      );

      // Deep Amber Construction Badge Base
      canvas.drawRRect(timerPlaque, Paint()..color = const Color(0xEE2E1C0C));
      canvas.drawRRect(
        timerPlaque,
        Paint()
          ..color = const Color(0xFFFFB300)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.8,
      );

      // Progress Arc / Fill Ring
      final progressRect = Rect.fromCenter(center: Offset(bPos.dx - 46, bPos.dy - 60), width: 16, height: 16);
      canvas.drawArc(progressRect, -pi / 2, pi * 2 * progress, true, Paint()..color = const Color(0xFFFFD54F));

      final span = TextSpan(
        children: [
          const TextSpan(
            text: "⏱️ İNŞA EDİLİYOR...\n",
            style: TextStyle(
              color: Color(0xFFFFD54F),
              fontSize: 9.5,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
          TextSpan(
            text: "${secondsLeft.toStringAsFixed(1)}s KALDI",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 10.5,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
        ],
      );

      final tp = TextPainter(text: span, textAlign: TextAlign.center, textDirection: TextDirection.ltr);
      tp.layout();
      tp.paint(canvas, Offset(bPos.dx - tp.width / 2 + 6, bPos.dy - 60 - tp.height / 2));
      return;
    }

    // 2. NORMAL BADGE MODE
    final bool isMax = b.currentLevel >= b.maxLevel;
    final String levelStr = isMax ? "⭐ Lvl ${b.currentLevel} (MAX) ⭐" : "Lvl ${b.currentLevel}";

    final badgePlaque = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(bPos.dx, bPos.dy - 56), width: 110, height: 26),
      const Radius.circular(8),
    );

    canvas.drawRRect(badgePlaque, Paint()..color = isMax ? const Color(0xEE3E2723) : const Color(0xCC1A1A1A));
    canvas.drawRRect(
      badgePlaque,
      Paint()
        ..color = isMax ? const Color(0xFFFFD54F) : const Color(0xFF80DEEA)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    final TextSpan span = TextSpan(
      children: [
        TextSpan(
          text: "${b.name}\n",
          style: const TextStyle(
            color: Colors.white,
            fontSize: 10,
            fontWeight: FontWeight.w800,
            height: 1.1,
          ),
        ),
        TextSpan(
          text: levelStr,
          style: TextStyle(
            color: isMax ? const Color(0xFFFFD54F) : const Color(0xFF80DEEA),
            fontSize: 9.5,
            fontWeight: FontWeight.w900,
            height: 1.1,
          ),
        ),
      ],
    );

    final TextPainter tp = TextPainter(
      text: span,
      textAlign: TextAlign.center,
      textDirection: TextDirection.ltr,
    );
    tp.layout();
    tp.paint(canvas, Offset(bPos.dx - tp.width / 2, bPos.dy - 56 - tp.height / 2));
  }

  void _drawGrassGround3D(Canvas canvas, Size size, double cx, double cy) {
    final bgPaint = Paint()..color = const Color(0xFF43A047);
    canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), bgPaint);

    final gridPaint = Paint()
      ..color = const Color(0xFF388E3C).withValues(alpha: 0.4)
      ..strokeWidth = 1.0;

    for (double i = -10; i <= 10; i += 2.0) {
      final p1 = worldToScreen(i, -10, size, cameraOffsetX: cx, cameraOffsetY: cy);
      final p2 = worldToScreen(i, 10, size, cameraOffsetX: cx, cameraOffsetY: cy);
      canvas.drawLine(p1, p2, gridPaint);

      final p3 = worldToScreen(-10, i, size, cameraOffsetX: cx, cameraOffsetY: cy);
      final p4 = worldToScreen(10, i, size, cameraOffsetX: cx, cameraOffsetY: cy);
      canvas.drawLine(p3, p4, gridPaint);
    }
  }


  void _drawUpgradePads3D(Canvas canvas, Size size, double cx, double cy) {
    for (final b in buildings) {
      if (b.currentLevel >= b.maxLevel) continue;

      final padPos = worldToScreen(b.padX, b.padY, size, cameraOffsetX: cx, cameraOffsetY: cy);
      final double x = padPos.dx;
      final double y = padPos.dy;

      final bool isActive = activeTargetPadId == b.id;

      // 1. Bal Peteği (Honeycomb) 3D Hexagon Geometry
      final double R = 32.0;       // Hexagon Radius
      final double hR = R * 0.58;  // Isometric Height (18.5px)
      final double depth = 8.0;    // 3D Thickness

      final List<Offset> vertices = [
        Offset(x + R, y),             // 0: Right
        Offset(x + R * 0.5, y + hR),  // 1: Bottom-Right
        Offset(x - R * 0.5, y + hR),  // 2: Bottom-Left
        Offset(x - R, y),             // 3: Left
        Offset(x - R * 0.5, y - hR),  // 4: Top-Left
        Offset(x + R * 0.5, y - hR),  // 5: Top-Right
      ];

      // A. Ground Drop Shadow (Soft ambient shadow on grass)
      canvas.drawOval(
        Rect.fromCenter(center: Offset(x, y + depth + 3), width: R * 2.2, height: hR * 2.2),
        Paint()
          ..color = Colors.black.withValues(alpha: 0.32)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
      );

      // B. 3D Side Walls (Honey / Amber / Gold shading)
      // Front-Left Wall
      final wallLeft = Path()
        ..moveTo(vertices[3].dx, vertices[3].dy)
        ..lineTo(vertices[2].dx, vertices[2].dy)
        ..lineTo(vertices[2].dx, vertices[2].dy + depth)
        ..lineTo(vertices[3].dx, vertices[3].dy + depth)
        ..close();
      canvas.drawPath(
        wallLeft,
        Paint()..color = isActive ? const Color(0xFFE65100) : const Color(0xFFD84315),
      );

      // Front-Center Wall
      final wallCenter = Path()
        ..moveTo(vertices[2].dx, vertices[2].dy)
        ..lineTo(vertices[1].dx, vertices[1].dy)
        ..lineTo(vertices[1].dx, vertices[1].dy + depth)
        ..lineTo(vertices[2].dx, vertices[2].dy + depth)
        ..close();
      canvas.drawPath(
        wallCenter,
        Paint()..color = isActive ? const Color(0xFFF57C00) : const Color(0xFFE65100),
      );

      // Front-Right Wall
      final wallRight = Path()
        ..moveTo(vertices[1].dx, vertices[1].dy)
        ..lineTo(vertices[0].dx, vertices[0].dy)
        ..lineTo(vertices[0].dx, vertices[0].dy + depth)
        ..lineTo(vertices[1].dx, vertices[1].dy + depth)
        ..close();
      canvas.drawPath(
        wallRight,
        Paint()..color = isActive ? const Color(0xFFFF8F00) : const Color(0xFFF57C00),
      );

      // C. 3D Top Honeycomb Hexagon Face
      final topHexPath = Path();
      topHexPath.moveTo(vertices[0].dx, vertices[0].dy);
      for (int i = 1; i < 6; i++) {
        topHexPath.lineTo(vertices[i].dx, vertices[i].dy);
      }
      topHexPath.close();

      // Top color: Honey gold, animated pulsing highlight if active
      final Color topColor = isActive
          ? Color.lerp(const Color(0xFFFFD54F), const Color(0xFFFFF176), (sin(animValue * pi * 4) + 1) / 2)!
          : const Color(0xFFFFC107);

      canvas.drawPath(topHexPath, Paint()..color = topColor);

      // D. Inner Honeycomb Cell Line Pattern (Bal Peteği Dokusu)
      final innerHexPath = Path();
      final double scale = 0.72;
      innerHexPath.moveTo(x + (vertices[0].dx - x) * scale, y + (vertices[0].dy - y) * scale);
      for (int i = 1; i < 6; i++) {
        innerHexPath.lineTo(x + (vertices[i].dx - x) * scale, y + (vertices[i].dy - y) * scale);
      }
      innerHexPath.close();
      canvas.drawPath(
        innerHexPath,
        Paint()
          ..color = const Color(0xFFFFA000).withValues(alpha: 0.55)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );

      // E. Outer Honeycomb Border Line
      final borderPaint = Paint()
        ..color = isActive ? Colors.white : const Color(0xFFFF6F00)
        ..style = PaintingStyle.stroke
        ..strokeWidth = isActive ? 3.0 : 2.0;
      canvas.drawPath(topHexPath, borderPaint);

      // F. Deposit Progress Fill on Ground Face
      final double progress = (b.cost - b.costRemaining) / b.cost;
      if (progress > 0.0) {
        final progressHexPath = Path();
        final pScale = 0.88 * progress.clamp(0.0, 1.0);
        progressHexPath.moveTo(x + (vertices[0].dx - x) * pScale, y + (vertices[0].dy - y) * pScale);
        for (int i = 1; i < 6; i++) {
          progressHexPath.lineTo(x + (vertices[i].dx - x) * pScale, y + (vertices[i].dy - y) * pScale);
        }
        progressHexPath.close();
        canvas.drawPath(
          progressHexPath,
          Paint()..color = const Color(0xFF4CAF50).withValues(alpha: 0.65),
        );
      }

      // G. Ground Cost Text & Level Badge ("zeminde yazılı olsun")
      final darkGroundPlaque = RRect.fromLTRBR(
        x - 26,
        y - 12,
        x + 26,
        y + 12,
        const Radius.circular(6),
      );
      canvas.drawRRect(
        darkGroundPlaque,
        Paint()..color = const Color(0xCC2E1C0C), // Deep warm brown ground badge
      );
      canvas.drawRRect(
        darkGroundPlaque,
        Paint()
          ..color = const Color(0xFFFFD54F).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.0,
      );

      final TextSpan span = TextSpan(
        children: [
          TextSpan(
            text: "LVL ${b.currentLevel + 1}\n",
            style: const TextStyle(
              color: Color(0xFFFFD54F),
              fontSize: 8.5,
              fontWeight: FontWeight.w800,
              height: 1.1,
            ),
          ),
          TextSpan(
            text: "${b.costRemaining} 🪙",
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w900,
              height: 1.1,
            ),
          ),
        ],
      );

      final TextPainter tp = TextPainter(
        text: span,
        textAlign: TextAlign.center,
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(x - tp.width / 2, y - tp.height / 2));
    }
  }



  void _drawGroundCoins3D(Canvas canvas, Size size, double cx, double cy) {
    for (final coin in puzzleState.groundCoins) {
      if (coin.isCollected) continue;

      final coinPos = worldToScreen(coin.worldX, coin.worldY, size, cameraOffsetX: cx, cameraOffsetY: cy);
      final bounceY = sin(animValue * pi * 4) * 4;

      canvas.drawOval(
        Rect.fromCenter(center: coinPos, width: 16, height: 8),
        Paint()..color = Colors.black26,
      );

      final goldPaint = Paint()
        ..shader = const LinearGradient(
          colors: [Color(0xFFFFD54F), Color(0xFFFFB300), Color(0xFFFF8F00)],
        ).createShader(Rect.fromCircle(center: coinPos, radius: 8));

      canvas.drawCircle(Offset(coinPos.dx, coinPos.dy - 6 + bounceY), 8, goldPaint);
      canvas.drawCircle(
        Offset(coinPos.dx, coinPos.dy - 6 + bounceY),
        8,
        Paint()
          ..color = const Color(0xFFFF6F00)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.5,
      );
    }
  }

  void _drawHalilCharacter3D(Canvas canvas, Size size, double cx, double cy) {
    final hPos = worldToScreen(halilState.posX, halilState.posY, size, cameraOffsetX: cx, cameraOffsetY: cy);

    final isMoving = halilState.animState == HalilAnimState.walking || halilState.animState == HalilAnimState.running;
    final isRunning = halilState.animState == HalilAnimState.running;

    final bounceFreq = isRunning ? 4.5 : 2.5;
    final bounceHeight = isMoving ? sin(animValue * pi * bounceFreq).abs() * 6.0 : sin(animValue * pi * 1.2) * 1.5;
    final headTilt = isMoving ? sin(animValue * pi * bounceFreq) * 0.07 : sin(animValue * pi * 0.8) * 0.02;
    final legSwing = isMoving ? sin(animValue * pi * bounceFreq) * 9.0 : 0.0;
    final armSwing = isMoving ? cos(animValue * pi * bounceFreq) * 11.0 : 0.0;

    final blinkCycle = (animValue * 6.0) % 1.0;
    final isBlinking = blinkCycle > 0.92;

    // 1. Soft 3D Drop Shadow on Grass
    final shadowW = 32.0 - bounceHeight * 0.6;
    final shadowH = 14.0 - bounceHeight * 0.3;
    canvas.drawOval(
      Rect.fromCenter(center: Offset(hPos.dx, hPos.dy + 16), width: shadowW, height: shadowH),
      Paint()
        ..color = Colors.black.withValues(alpha: 0.35)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
    );

    // Player Cyan Aura Ring
    canvas.drawOval(
      Rect.fromCenter(center: Offset(hPos.dx, hPos.dy + 14), width: 36, height: 16),
      Paint()
        ..color = const Color(0xFF80DEEA).withValues(alpha: 0.75)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );

    final totalBounce = bounceHeight + (halilState.jumpOffsetY * 24.0);
    canvas.save();
    canvas.translate(hPos.dx, hPos.dy - totalBounce);

    // If 3D GLB model is rendered via ModelViewer stack overlay, canvas only renders shadow & aura
    if (draw3DModelHalilOverlay) {
      canvas.restore();
      return;
    }

    // 2. Proportional Pixar Legs, Light Blue Socks & Yellow Sneakers
    final sockPaint = Paint()..color = const Color(0xFF90CAF9); // Light Blue Socks
    final shoeYellowPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFF176), Color(0xFFFBC02D), Color(0xFFF57F17)],
      ).createShader(const Rect.fromLTWH(-15, 0, 30, 18));
    final shoeWhiteSolePaint = Paint()..color = Colors.white;

    // Left Foot & Sneaker
    final leftLegX = -5.5 + legSwing * 0.8;
    canvas.drawRRect(RRect.fromLTRBR(leftLegX - 2.5, 8, leftLegX + 2.5, 13, const Radius.circular(2)), sockPaint);
    final leftShoeRect = RRect.fromLTRBR(leftLegX - 5, 11, leftLegX + 4, 18, const Radius.circular(4));
    canvas.drawRRect(leftShoeRect, shoeYellowPaint);
    canvas.drawRRect(RRect.fromLTRBR(leftLegX - 5, 15, leftLegX + 4, 18, const Radius.circular(2)), shoeWhiteSolePaint);

    // Right Foot & Sneaker
    final rightLegX = 5.5 - legSwing * 0.8;
    canvas.drawRRect(RRect.fromLTRBR(rightLegX - 2.5, 8, rightLegX + 2.5, 13, const Radius.circular(2)), sockPaint);
    final rightShoeRect = RRect.fromLTRBR(rightLegX - 4, 11, rightLegX + 5, 18, const Radius.circular(4));
    canvas.drawRRect(rightShoeRect, shoeYellowPaint);
    canvas.drawRRect(RRect.fromLTRBR(rightLegX - 4, 15, rightLegX + 5, 18, const Radius.circular(2)), shoeWhiteSolePaint);

    // 3. Proportional Khaki Cargo Pants (y = -9 to y = +11)
    final pantsPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFD7CCC8), Color(0xFFBCAAA4), Color(0xFFA1887F)],
      ).createShader(const Rect.fromLTWH(-12, -9, 24, 20));

    final pantsPath = Path()
      ..moveTo(-9, -9)
      ..lineTo(9, -9)
      ..lineTo(7 + legSwing * 0.3, 10)
      ..lineTo(2, 10)
      ..lineTo(0, 0)
      ..lineTo(-2, 10)
      ..lineTo(-7 - legSwing * 0.3, 10)
      ..close();
    canvas.drawPath(pantsPath, pantsPaint);

    // Side Cargo Pockets
    final pocketPaint = Paint()..color = const Color(0xFF8D6E63);
    canvas.drawRRect(RRect.fromLTRBR(-10, -3, -7, 3, const Radius.circular(2)), pocketPaint);
    canvas.drawRRect(RRect.fromLTRBR(7, -3, 10, 3, const Radius.circular(2)), pocketPaint);

    // 4. Proportional Body: White Undershirt & Mustard Yellow Zip-Up Hoodie
    final shirtRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -22), width: 14, height: 22),
      const Radius.circular(4),
    );
    canvas.drawRRect(shirtRect, Paint()..color = const Color(0xFFFAFAFA));

    // Yellow Zip-Up Hoodie Jacket (y = -33 to y = -9)
    final hoodieRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -22), width: 22, height: 26),
      const Radius.circular(6),
    );
    final hoodiePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF176), Color(0xFFFBC02D), Color(0xFFF57F17)],
      ).createShader(hoodieRect.outerRect);

    canvas.drawRRect(hoodieRect, hoodiePaint);
    canvas.drawRRect(
      hoodieRect,
      Paint()
        ..color = const Color(0xFFE65100)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5,
    );

    // Hoodie Zipper & Strings
    canvas.drawLine(const Offset(0, -34), const Offset(0, -9), Paint()..color = const Color(0xFFFFF9C4)..strokeWidth = 1.8);
    final stringPaint = Paint()..color = Colors.white..strokeWidth = 1.3..strokeCap = StrokeCap.round;
    canvas.drawLine(const Offset(-4, -31), const Offset(-5, -20), stringPaint);
    canvas.drawLine(const Offset(4, -31), const Offset(5, -20), stringPaint);

    // Hoodie Arms & Hands
    final armPaint = Paint()
      ..color = const Color(0xFFFBC02D)
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    final handPaint = Paint()..color = const Color(0xFFFFCC80);

    final leftArmEnd = Offset(-13 - armSwing * 0.4, -15 + armSwing * 0.4);
    final rightArmEnd = Offset(13 + armSwing * 0.4, -15 - armSwing * 0.4);
    canvas.drawLine(const Offset(-9, -31), leftArmEnd, armPaint);
    canvas.drawLine(const Offset(9, -31), rightArmEnd, armPaint);
    canvas.drawCircle(leftArmEnd, 3.0, handPaint);
    canvas.drawCircle(rightArmEnd, 3.0, handPaint);

    // Slender Neck
    final neckRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -34), width: 7, height: 8),
      const Radius.circular(3),
    );
    canvas.drawRRect(neckRect, Paint()..color = const Color(0xFFFFE0B2));

    // 5. Proportional Pixar Head (Oval / Not Chubby Po Head!)
    canvas.save();
    canvas.translate(0, -45);
    canvas.rotate(headTilt);

    final headOvalRect = Rect.fromCenter(center: Offset.zero, width: 25, height: 27);
    final headRRect = RRect.fromRectAndRadius(headOvalRect, const Radius.circular(13.5));

    // 3D Spherical Skin Shader
    final headPaint = Paint()
      ..shader = const RadialGradient(
        center: Alignment(-0.3, -0.35),
        radius: 0.8,
        colors: [
          Color(0xFFFFF3E0), // Forehead highlight
          Color(0xFFFFE0B2), // Main skin tone
          Color(0xFFFFB74D), // Soft shadow
          Color(0xFFF57C00), // Occlusion edge
        ],
        stops: [0.0, 0.45, 0.85, 1.0],
      ).createShader(headOvalRect);

    canvas.drawRRect(headRRect, headPaint);

    // Cute Pixar Ears
    canvas.drawOval(Rect.fromCenter(center: const Offset(-13, -1), width: 5, height: 7), headPaint);
    canvas.drawOval(Rect.fromCenter(center: const Offset(13, -1), width: 5, height: 7), headPaint);

    // Cute Rosy Cheeks Blush
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(-7, 4), width: 6, height: 3.5),
      Paint()..color = const Color(0xFFFF8A80).withValues(alpha: 0.4),
    );
    canvas.drawOval(
      Rect.fromCenter(center: const Offset(7, 4), width: 6, height: 3.5),
      Paint()..color = const Color(0xFFFF8A80).withValues(alpha: 0.4),
    );

    // Cute Freckles on Nose/Cheeks
    final frecklePaint = Paint()..color = const Color(0xFF8D6E63).withValues(alpha: 0.65);
    canvas.drawCircle(const Offset(-3, 2), 0.7, frecklePaint);
    canvas.drawCircle(const Offset(-5, 3.5), 0.7, frecklePaint);
    canvas.drawCircle(const Offset(3, 2), 0.7, frecklePaint);
    canvas.drawCircle(const Offset(5, 3.5), 0.7, frecklePaint);
    canvas.drawCircle(const Offset(0, 1), 0.7, frecklePaint);

    // 6. Cute Pixar Eyes
    final double leftEyeX = -5.5;
    final double rightEyeX = 5.5;
    final double eyeY = -3.0;

    if (isBlinking) {
      // Cute Happy Closed Eyes ^ ^
      final blinkPaint = Paint()
        ..color = const Color(0xFF3E2723)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..strokeCap = StrokeCap.round;

      final leftBlink = Path()
        ..moveTo(leftEyeX - 3.5, eyeY)
        ..quadraticBezierTo(leftEyeX, eyeY - 3.5, leftEyeX + 3.5, eyeY);
      final rightBlink = Path()
        ..moveTo(rightEyeX - 3.5, eyeY)
        ..quadraticBezierTo(rightEyeX, eyeY - 3.5, rightEyeX + 3.5, eyeY);

      canvas.drawPath(leftBlink, blinkPaint);
      canvas.drawPath(rightBlink, blinkPaint);
    } else {
      // Large Cute Pixar Eye Sockets (Whites)
      final eyeWhitePaint = Paint()..color = Colors.white;
      final eyeOutlinePaint = Paint()
        ..color = const Color(0xFF4E342E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1;

      final leftEyeRect = Rect.fromCenter(center: Offset(leftEyeX, eyeY), width: 8.0, height: 10.0);
      final rightEyeRect = Rect.fromCenter(center: Offset(rightEyeX, eyeY), width: 8.0, height: 10.0);

      canvas.drawOval(leftEyeRect, eyeWhitePaint);
      canvas.drawOval(rightEyeRect, eyeWhitePaint);
      canvas.drawOval(leftEyeRect, eyeOutlinePaint);
      canvas.drawOval(rightEyeRect, eyeOutlinePaint);

      // Warm Brown Pixar Irises
      final irisPaint = Paint()
        ..shader = const RadialGradient(
          colors: [Color(0xFF8D6E63), Color(0xFF3E2723)],
        ).createShader(leftEyeRect);

      canvas.drawCircle(Offset(leftEyeX + 0.3, eyeY), 2.8, irisPaint);
      canvas.drawCircle(Offset(rightEyeX - 0.3, eyeY), 2.8, irisPaint);

      // Dark Pupils
      canvas.drawCircle(Offset(leftEyeX + 0.3, eyeY), 1.6, Paint()..color = Colors.black87);
      canvas.drawCircle(Offset(rightEyeX - 0.3, eyeY), 1.6, Paint()..color = Colors.black87);

      // Catchlight Sparks
      final catchlightPaint = Paint()..color = Colors.white;
      canvas.drawCircle(Offset(leftEyeX - 0.6, eyeY - 1.4), 1.1, catchlightPaint);
      canvas.drawCircle(Offset(leftEyeX + 1.2, eyeY + 1.1), 0.6, catchlightPaint);

      canvas.drawCircle(Offset(rightEyeX - 1.3, eyeY - 1.6), 1.1, catchlightPaint);
      canvas.drawCircle(Offset(rightEyeX + 0.5, eyeY + 1.2), 0.6, catchlightPaint);
    }

    // Cute Gentle Upbeat Pixar Smile Curve
    final smilePath = Path()
      ..moveTo(-3.5, 6.0)
      ..quadraticBezierTo(0, 9.5, 3.5, 6.0);
    canvas.drawPath(
      smilePath,
      Paint()
        ..color = const Color(0xFF4E342E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..strokeCap = StrokeCap.round,
    );

    // 7. Layered Golden Blonde Hair Tufts
    final hairPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFFF176), Color(0xFFFBC02D), Color(0xFFF57F17)],
      ).createShader(const Rect.fromLTWH(-16, -18, 32, 14));

    final hairPath = Path()
      ..moveTo(-14, -7)
      ..cubicTo(-16, -16, -9, -19, -3, -16)
      ..cubicTo(-1, -21, 6, -21, 9, -17)
      ..cubicTo(13, -19, 17, -13, 15, -7)
      ..cubicTo(12, -14, 6, -15, 0, -13)
      ..cubicTo(-6, -15, -11, -14, -14, -7)
      ..close();
    canvas.drawPath(hairPath, hairPaint);

    // 8. Mustard Yellow Baseball Cap & Visor (Pointing Upwards)
    final capDomePaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFFFF59D), Color(0xFFFBC02D), Color(0xFFF57F17)],
      ).createShader(const Rect.fromLTWH(-16, -26, 32, 16));

    final capDomePath = Path()
      ..moveTo(-15, -10)
      ..cubicTo(-16, -24, -9, -27, 0, -27)
      ..cubicTo(9, -27, 16, -24, 15, -10)
      ..lineTo(-15, -10)
      ..close();
    canvas.drawPath(capDomePath, capDomePaint);

    // Visor / Brim Pointing Upwards Over Forehead
    final visorPaint = Paint()
      ..shader = const LinearGradient(
        colors: [Color(0xFFFBC02D), Color(0xFFF57F17), Color(0xFFE65100)],
      ).createShader(const Rect.fromLTWH(-17, -13, 34, 8));

    final visorPath = Path()
      ..moveTo(-17, -10)
      ..quadraticBezierTo(0, -18, 17, -10)
      ..quadraticBezierTo(0, -12, -17, -10)
      ..close();
    canvas.drawPath(visorPath, visorPaint);

    // Cap Patch
    final patchRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: const Offset(0, -19), width: 8, height: 5),
      const Radius.circular(1.5),
    );
    canvas.drawRRect(patchRect, Paint()..color = const Color(0xFF3E2723));
    canvas.drawRRect(
      patchRect,
      Paint()
        ..color = const Color(0xFFFFD54F)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.8,
    );

    canvas.restore(); // Restore head transform
    canvas.restore(); // Restore main transform
  }

  void _drawFlyingCoins3D(Canvas canvas, Size size) {
    if (flyingCoins.isEmpty) return;

    final nowMs = DateTime.now().millisecondsSinceEpoch.toDouble();

    for (final particle in flyingCoins) {
      final progress = particle.getProgress(nowMs);
      if (progress <= 0.0 || progress >= 1.0) continue;

      final currentPos = particle.getPosition(progress);

      // Dynamic scale & rotation effect during flight
      final scale = 1.0 + sin(progress * pi) * 0.4;
      final radius = 10.0 * scale;

      // Glow aura behind flying coin
      canvas.drawCircle(
        currentPos,
        radius + 4.0,
        Paint()
          ..color = const Color(0xFFFFD54F).withValues(alpha: 0.45)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4.0),
      );

      // Gold Shimmer Shader Fill
      final coinPaint = Paint()
        ..shader = LinearGradient(
          colors: const [Color(0xFFFFF59D), Color(0xFFFFC107), Color(0xFFFF8F00)],
          transform: GradientRotation(progress * pi * 4),
        ).createShader(Rect.fromCircle(center: currentPos, radius: radius));

      canvas.drawCircle(currentPos, radius, coinPaint);

      // Outer Orange Stroke
      canvas.drawCircle(
        currentPos,
        radius,
        Paint()
          ..color = const Color(0xFFE65100)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );

      // Inner Coin Rim Highlight
      canvas.drawCircle(
        currentPos,
        radius * 0.65,
        Paint()
          ..color = const Color(0xFFFFF59D).withValues(alpha: 0.85)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.3,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _Arcade3DIsometricPainter oldDelegate) => true;
}

class _WallData {
  final double wx;
  final double wy;
  final double w;
  final double l;
  final double h;

  const _WallData(this.wx, this.wy, this.w, this.l, this.h);
}
