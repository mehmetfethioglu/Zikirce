import 'dart:math';
import 'package:flame/events.dart';
import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/isometric_map/domain/models/ancient_garden_models.dart';

class FlyingParticle {
  Vector2 position;
  Vector2 velocity;
  Color color;
  double life;
  final double maxLife;
  final double size;
  final String? text;

  FlyingParticle({
    required this.position,
    required this.velocity,
    required this.color,
    this.life = 1.0,
    double? maxLife,
    this.size = 4.0,
    this.text,
  }) : maxLife = maxLife ?? life;

  bool get isDead => life <= 0;

  void update(double dt) {
    life -= dt;
    position += velocity * dt;
    if (text != null) {
      velocity.y -= 30.0 * dt;
    }
  }
}

/// 🏛️ Balanced 3D Perspective Isometric Engine (30° Yaw, 45° Pitch, Pinch/Pan Controller)
class AncientSettlementGame extends FlameGame with TapCallbacks, DragCallbacks {
  // Callbacks
  final VoidCallback? onStateChanged;
  final Function(String chunkKey, String? itemId)? onTileSelected;
  final Function(int gx, int gy)? onGridCoordHovered;

  // External State getters
  Map<String, MapChunk> Function()? getChunks;
  String Function()? getSelectedChunkKey;
  String? Function()? getSelectedItemId;
  bool Function()? getIsPlacementMode;
  GardenCatalogItem? Function()? getPlacementItem;
  int Function()? getPlacementGridX;
  int Function()? getPlacementGridY;
  bool Function()? getCanPlace;
  bool Function()? getIsZoomedOut;
  bool Function()? getIsFrenzy;
  List<WorkerEntity> Function()? getWorkers;

  // 3D Perspective Camera Configuration (Balanced Standard Isometric with Horizon View)
  static const double tileSize = 40.0;
  static const double chunkTileCount = 20.0;
  static const double chunkWorldSize = tileSize * chunkTileCount; // 800.0 world units

  // Camera settings (38° Pitch for Horizon & Sky visibility)
  double fovFocal = 680.0;
  double pitch = 38.0 * pi / 180.0; // 38° Pitch (Natural Horizon & Sky Atmosphere)
  double yaw = 30.0 * pi / 180.0;   // 30° Yaw (Symmetric Balanced Isometric Avenues)
  double cameraDistance = 1220.0;   // Frames 20x20 plot comfortably with expansive surroundings
  Vector2 cameraTarget = Vector2(400.0, 400.0); // Exact Center of 20x20 plot (800 / 2)

  // Zoom range (Pinch & Orbit Controller)
  double zoomMultiplier = 1.0;
  final double minZoom = 0.80;
  final double maxZoom = 2.50;

  // Animation & Particle FX
  double _globalTime = 0.0;
  final List<FlyingParticle> _particles = [];

  // Directional Sunlight (Normalized Vector for Cast Shadows & Multi-face lighting)
  static const double sunShadowDx = -0.45;
  static const double sunShadowDy = -0.45;

  AncientSettlementGame({
    this.onStateChanged,
    this.onTileSelected,
    this.onGridCoordHovered,
    this.getChunks,
    this.getSelectedChunkKey,
    this.getSelectedItemId,
    this.getIsPlacementMode,
    this.getPlacementItem,
    this.getPlacementGridX,
    this.getPlacementGridY,
    this.getCanPlace,
    this.getIsZoomedOut,
    this.getIsFrenzy,
    this.getWorkers,
  });

  @override
  Color backgroundColor() => const Color(0xFF6C8EA4); // Soft antique sky blue base

  @override
  void onMount() {
    super.onMount();
    _centerCameraOnSettlement();
  }

  void _centerCameraOnSettlement() {
    cameraTarget = Vector2(chunkWorldSize * 0.5, chunkWorldSize * 0.5);
  }

  // -------------------------------------------------------------
  // 📐 3D PERSPECTIVE MATHEMATICAL PROJECTION PIPELINE
  // -------------------------------------------------------------

  /// Projects 3D World coordinates (x: East, y: North/Depth, z: Altitude) to 2D Screen Space
  Vector2 worldToScreen(double x, double y, double z) {
    // 1. Translation relative to camera focus target
    final dx = x - cameraTarget.x;
    final dy = y - cameraTarget.y;
    final dz = z;

    // 2. Yaw Rotation (30° standard isometric)
    final cosY = cos(yaw);
    final sinY = sin(yaw);
    final x1 = dx * cosY - dy * sinY;
    final y1 = dx * sinY + dy * cosY;

    // 3. Pitch Rotation (38° horizon tilt)
    final cosP = cos(pitch);
    final sinP = sin(pitch);

    final xCam = x1;
    final yCam = y1 * sinP - dz * cosP;
    final zDepth = (y1 * cosP + dz * sinP + cameraDistance) / zoomMultiplier;

    if (zDepth <= 15.0) return Vector2(-9999, -9999);

    // 4. Perspective Divide (Focal Length / Depth)
    final scale = fovFocal / zDepth;
    final sx = size.x * 0.5 + xCam * scale;
    final sy = (size.y * 0.46) + yCam * scale;

    return Vector2(sx, sy);
  }

  /// Calculates perspective depth scale at a 3D position
  double getDepthScale(double x, double y, double z) {
    final dx = x - cameraTarget.x;
    final dy = y - cameraTarget.y;
    final y1 = dx * sin(yaw) + dy * cos(yaw);
    final zDepth = (y1 * cos(pitch) + z * sin(pitch) + cameraDistance) / zoomMultiplier;
    return (fovFocal / max(zDepth, 30.0));
  }

  /// Converts 2D Grid coordinates of a chunk to 2D Screen Space
  Vector2 gridToScreen(double gx, double gy, {double chunkX = 0, double chunkY = 0, double z = 0}) {
    final wx = (chunkX * chunkTileCount + gx) * tileSize;
    final wy = (chunkY * chunkTileCount + gy) * tileSize;
    return worldToScreen(wx, wy, z);
  }

  /// Ray-Plane Intersection: Inverts 2D Screen Tap Pos onto 3D Ground Plane (z=0)
  Vector2 screenToGrid(Vector2 screenPos, {double chunkX = 0, double chunkY = 0}) {
    final sx = screenPos.x - size.x * 0.5;
    final sy = screenPos.y - size.y * 0.46;

    final sinP = sin(pitch);
    final cosP = cos(pitch);
    final cosY = cos(yaw);
    final sinY = sin(yaw);

    final effectiveDist = cameraDistance / zoomMultiplier;
    final denomY = sinP * fovFocal - sy * cosP;
    if (denomY.abs() < 0.001) return Vector2(-1, -1);

    final y1 = (sy * effectiveDist) / denomY;
    final zDepth = y1 * cosP + effectiveDist;
    if (zDepth <= 10.0) return Vector2(-1, -1);

    final x1 = (sx * zDepth) / fovFocal;

    final dx = x1 * cosY + y1 * sinY;
    final dy = -x1 * sinY + y1 * cosY;

    final wx = cameraTarget.x + dx;
    final wy = cameraTarget.y + dy;

    final totalGx = wx / tileSize;
    final totalGy = wy / tileSize;

    final localGx = totalGx - (chunkX * chunkTileCount);
    final localGy = totalGy - (chunkY * chunkTileCount);

    return Vector2(localGx, localGy);
  }

  // -------------------------------------------------------------
  // 🎮 GESTURES & PAN / PINCH CONTROLLER
  // -------------------------------------------------------------

  @override
  void onDragUpdate(DragUpdateEvent event) {
    super.onDragUpdate(event);
    applyPanDelta(Offset(event.canvasDelta.x, event.canvasDelta.y));
  }

  void applyPanDelta(Offset delta) {
    // Invert 3D perspective projection for direct, smooth 1:1 finger tracking
    final cosY = cos(yaw);
    final sinY = sin(yaw);
    final sinP = sin(pitch);

    final effScale = (fovFocal / (cameraDistance / zoomMultiplier));
    final dScreenX = delta.dx;
    final dScreenY = delta.dy;

    final dX1 = -dScreenX / effScale;
    final dY1 = -dScreenY / (effScale * sinP);

    final wx = dX1 * cosY + dY1 * sinY;
    final wy = -dX1 * sinY + dY1 * cosY;

    cameraTarget.x += wx;
    cameraTarget.y += wy;

    // Generous, free navigation across the continuous terrain
    cameraTarget.x = cameraTarget.x.clamp(-1200.0, 2000.0);
    cameraTarget.y = cameraTarget.y.clamp(-1200.0, 2000.0);
  }

  void applyZoomDelta(double scaleFactor) {
    zoomMultiplier = (zoomMultiplier * scaleFactor).clamp(minZoom, maxZoom);
  }

  @override
  void onTapDown(TapDownEvent event) {
    super.onTapDown(event);
    final tapPos = event.canvasPosition;
    final isZoomedOut = getIsZoomedOut?.call() ?? false;
    final chunks = getChunks?.call() ?? {};

    if (isZoomedOut) {
      for (final chunk in chunks.values) {
        final centerScreen = gridToScreen(10, 10, chunkX: chunk.chunkX.toDouble(), chunkY: chunk.chunkY.toDouble());
        if ((centerScreen - tapPos).length < 120 * zoomMultiplier) {
          onTileSelected?.call(chunk.key, null);
          return;
        }
      }
      return;
    }

    final selectedKey = getSelectedChunkKey?.call() ?? '0,0';
    final parts = selectedKey.split(',');
    final cx = double.tryParse(parts[0]) ?? 0.0;
    final cy = double.tryParse(parts[1]) ?? 0.0;

    final gridPos = screenToGrid(tapPos, chunkX: cx, chunkY: cy);
    final gx = gridPos.x.floor();
    final gy = gridPos.y.floor();

    if (gx >= 0 && gx < 20 && gy >= 0 && gy < 20) {
      onGridCoordHovered?.call(gx, gy);

      final activeChunk = chunks[selectedKey];
      if (activeChunk != null) {
        for (final item in activeChunk.placedItems) {
          if (gx >= item.localGridX &&
              gx < item.localGridX + item.sizeX &&
              gy >= item.localGridY &&
              gy < item.localGridY + item.sizeY) {
            onTileSelected?.call(selectedKey, item.id);
            return;
          }
        }
      }
      onTileSelected?.call(selectedKey, null);
      return;
    }

    // Tap on any neighboring chunk lock badge to inspect/unlock
    for (final chunk in chunks.values) {
      if (chunk.key != selectedKey) {
        final centerScreen = gridToScreen(10, 10, chunkX: chunk.chunkX.toDouble(), chunkY: chunk.chunkY.toDouble());
        if ((centerScreen - tapPos).length < 75 * zoomMultiplier) {
          onTileSelected?.call(chunk.key, null);
          return;
        }
      }
    }
  }

  void spawnWordSolveBoostParticles({bool isCritical = false}) {
    final selectedKey = getSelectedChunkKey?.call() ?? '0,0';
    final chunks = getChunks?.call() ?? {};
    final activeChunk = chunks[selectedKey];

    final targetScreen = activeChunk != null && activeChunk.placedItems.isNotEmpty
        ? gridToScreen(
            activeChunk.placedItems.first.localGridX.toDouble(),
            activeChunk.placedItems.first.localGridY.toDouble(),
            chunkX: activeChunk.chunkX.toDouble(),
            chunkY: activeChunk.chunkY.toDouble(),
          )
        : Vector2(size.x / 2, size.y * 0.4);

    final rng = Random();
    final count = isCritical ? 35 : 18;

    for (int i = 0; i < count; i++) {
      final startPos = Vector2(
        size.x * 0.5 + (rng.nextDouble() - 0.5) * 140,
        size.y * 0.95,
      );
      final angle = -pi / 2 + (rng.nextDouble() - 0.5) * 0.8;
      final speed = 260.0 + rng.nextDouble() * 220.0;
      final vel = Vector2(cos(angle) * speed, sin(angle) * speed);

      _particles.add(FlyingParticle(
        position: startPos,
        velocity: vel,
        color: isCritical ? AppColors.warmOchre : AppColors.warmAmber,
        life: 0.8 + rng.nextDouble() * 0.5,
        size: 4.0 + rng.nextDouble() * 4.0,
      ));
    }

    _particles.add(FlyingParticle(
      position: targetScreen + Vector2(-30, -20),
      velocity: Vector2(0, -60),
      color: Colors.greenAccent,
      life: 1.6,
      size: 14.0,
      text: isCritical ? '⚡ 2X HIZ & -30 DK!' : '⚡ -15 Dk Hızlanma!',
    ));
  }

  @override
  void update(double dt) {
    super.update(dt);
    _globalTime += dt;

    for (int i = _particles.length - 1; i >= 0; i--) {
      final p = _particles[i];
      p.update(dt);
      if (p.isDead) {
        _particles.removeAt(i);
      }
    }
  }

  // -------------------------------------------------------------
  // 🎨 3D RENDERING PIPELINE
  // -------------------------------------------------------------

  @override
  void render(Canvas canvas) {
    super.render(canvas);

    final chunks = getChunks?.call() ?? {};
    final selectedKey = getSelectedChunkKey?.call() ?? '0,0';
    final isFrenzy = getIsFrenzy?.call() ?? false;

    // 1. SKYBOX & HORIZON ATMOSPHERE (#6C8EA4 -> #B8C7CE)
    _renderSkyboxAndHorizon(canvas);

    // 2. FULL-SCREEN 2D BASE GROUND PLANE (#3E6B48) - 100% edge-to-edge, zero polygon cuts!
    _renderBaseGroundPlane(canvas);

    // 3. NEIGHBORING 3D CHUNKS (Soft dark shade overlay 0x551A2536 on continuous ground)
    for (final chunk in chunks.values) {
      if (chunk.key != selectedKey) {
        _render3DChunkTerrain(canvas, chunk, isSelected: false, isMistyFog: !chunk.isUnlocked);
      }
    }

    // 4. ACTIVE 3D SETTLEMENT CHUNK (Bright vibrant garden grass & stone avenues)
    final activeChunk = chunks[selectedKey] ?? chunks['0,0'];
    if (activeChunk != null) {
      _render3DChunkTerrain(canvas, activeChunk, isSelected: true, isMistyFog: false);
    }

    // 5. 3D MODELS, TREES, BUILDINGS & DIRECTIONAL CAST SHADOWS (Depth Sorted)
    _renderDepthSortedEntities(canvas, chunks, selectedKey);

    // 6. WORKERS
    _renderWorkers(canvas);

    // 7. PLACEMENT PREVIEW
    _renderPlacementPreview(canvas);

    // 8. HORIZON FOG FADE OVERLAY (Melts distant road ends & boundaries softly into horizon)
    _renderHorizonFogFade(canvas);

    // 9. DRIFTING CLOUDS & PARTICLES
    _renderAtmosphericClouds(canvas);
    _renderParticles(canvas);

    // 10. FRENZY GLOW
    if (isFrenzy) {
      _renderFrenzyGlow(canvas);
    }
  }

  /// 1. Atmosphere Gradient: Soft Antique Sky (#6C8EA4) -> Misty Horizon (#B8C7CE)
  void _renderSkyboxAndHorizon(Canvas canvas) {
    final skyPaint = Paint()
      ..shader = LinearGradient(
        colors: const [
          Color(0xFF6C8EA4), // Soft Antique Sky Blue
          Color(0xFF8FAAB9), // Cerulean Dawn Haze
          Color(0xFFB8C7CE), // Misty Warm Horizon
        ],
        stops: const [0.0, 0.50, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, 0, size.x, size.y));
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), skyPaint);

    // Distant mountain ridges
    final horizonY = size.y * 0.22;
    final mtnPaint1 = Paint()..color = const Color(0xFF7E97A6).withValues(alpha: 0.35);
    final mtnPaint2 = Paint()..color = const Color(0xFF96AEBC).withValues(alpha: 0.45);

    final farPath = Path()..moveTo(0, horizonY);
    for (double x = 0; x <= size.x; x += 30) {
      final peak = sin(x * 0.012 + 1.0) * 18.0 + cos(x * 0.030) * 10.0;
      farPath.lineTo(x, horizonY - 12 - peak);
    }
    farPath.lineTo(size.x, size.y);
    farPath.lineTo(0, size.y);
    farPath.close();
    canvas.drawPath(farPath, mtnPaint1);

    final nearPath = Path()..moveTo(0, horizonY);
    for (double x = 0; x <= size.x; x += 25) {
      final peak = sin(x * 0.018 + 2.2) * 12.0 + sin(x * 0.045) * 6.0;
      nearPath.lineTo(x, horizonY - 5 - peak);
    }
    nearPath.lineTo(size.x, size.y);
    nearPath.lineTo(0, size.y);
    nearPath.close();
    canvas.drawPath(nearPath, mtnPaint2);
  }

  /// 2. Solid 2D Screen-space Base Ground Plane (#3E6B48) - 100% edge-to-edge, zero polygon cuts!
  void _renderBaseGroundPlane(Canvas canvas) {
    final horizonY = size.y * 0.22;
    final groundPaint = Paint()
      ..shader = LinearGradient(
        colors: const [
          Color(0xFF335C3C), // Horizon edge tone
          Color(0xFF3E6B48), // Main rich valley ground plane (#3E6B48)
          Color(0xFF345D3E), // Foreground depth tone
        ],
        stops: const [0.0, 0.45, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTRB(0, horizonY, size.x, size.y));

    canvas.drawRect(Rect.fromLTRB(0, horizonY, size.x, size.y), groundPaint);
  }

  /// 3. Horizon Fog Fade: Melts distant geometry smoothly into the misty horizon
  void _renderHorizonFogFade(Canvas canvas) {
    final horizonY = size.y * 0.22;
    final fogPaint = Paint()
      ..shader = LinearGradient(
        colors: [
          const Color(0xFFB8C7CE), // Fully opaque horizon mist
          const Color(0xFFB8C7CE).withValues(alpha: 0.65),
          const Color(0xFFB8C7CE).withValues(alpha: 0.0), // Fades to completely transparent
        ],
        stops: const [0.0, 0.35, 1.0],
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
      ).createShader(Rect.fromLTWH(0, horizonY - 5, size.x, 85));

    canvas.drawRect(Rect.fromLTWH(0, horizonY - 5, size.x, 85), fogPaint);
  }

  /// Renders a 3D Chunk with organic grass or subtle dark shadow for locked chunks
  void _render3DChunkTerrain(Canvas canvas, MapChunk chunk, {required bool isSelected, required bool isMistyFog}) {
    final cx = chunk.chunkX.toDouble();
    final cy = chunk.chunkY.toDouble();

    final pTopLeft = gridToScreen(0, 0, chunkX: cx, chunkY: cy);
    final pTopRight = gridToScreen(20, 0, chunkX: cx, chunkY: cy);
    final pBottomRight = gridToScreen(20, 20, chunkX: cx, chunkY: cy);
    final pBottomLeft = gridToScreen(0, 20, chunkX: cx, chunkY: cy);

    final surfacePath = Path()
      ..moveTo(pTopLeft.x, pTopLeft.y)
      ..lineTo(pTopRight.x, pTopRight.y)
      ..lineTo(pBottomRight.x, pBottomRight.y)
      ..lineTo(pBottomLeft.x, pBottomLeft.y)
      ..close();

    if (!isMistyFog) {
      // Unlocked parcel: Brighter, vibrant garden grass standing out on base terrain
      final topPaint = Paint()
        ..shader = LinearGradient(
          colors: const [
            Color(0xFF4A8850),
            Color(0xFF3B7540),
          ],
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
        ).createShader(Rect.fromLTRB(pBottomLeft.x, pTopLeft.y, pTopRight.x, pBottomRight.y));
      canvas.drawPath(surfacePath, topPaint);

      // Paved Stone Plaza & Garden Avenues
      _renderAncientPlazaAndAvenues(canvas, cx, cy, const Color(0xFFD4C3A3));
    } else {
      // Locked parcel: Subtle dark shadow layer Color(0x551A2536) over the continuous green ground
      canvas.drawPath(surfacePath, Paint()..color = const Color(0x551A2536));

      // Centered stylish lock badge
      final center = gridToScreen(10, 10, chunkX: cx, chunkY: cy);
      _renderLockBadge(canvas, center, chunk);
    }
  }

  /// Paved marble plazas, terracotta borders, and garden walkways
  void _renderAncientPlazaAndAvenues(Canvas canvas, double cx, double cy, Color stoneColor) {
    final plazaPaint = Paint()..color = stoneColor.withValues(alpha: 0.92);
    final borderPaint = Paint()..color = const Color(0xFF5A442E).withValues(alpha: 0.8)..strokeWidth = 1.2..style = PaintingStyle.stroke;

    // Center Grand Plaza (8,8) to (12,12)
    final p0 = gridToScreen(8, 8, chunkX: cx, chunkY: cy);
    final p1 = gridToScreen(12, 8, chunkX: cx, chunkY: cy);
    final p2 = gridToScreen(12, 12, chunkX: cx, chunkY: cy);
    final p3 = gridToScreen(8, 12, chunkX: cx, chunkY: cy);

    final plazaPath = Path()
      ..moveTo(p0.x, p0.y)
      ..lineTo(p1.x, p1.y)
      ..lineTo(p2.x, p2.y)
      ..lineTo(p3.x, p3.y)
      ..close();
    canvas.drawPath(plazaPath, plazaPaint);
    canvas.drawPath(plazaPath, borderPaint);

    // North-South Main Boulevard
    final v0 = gridToScreen(9.3, 0, chunkX: cx, chunkY: cy);
    final v1 = gridToScreen(10.7, 0, chunkX: cx, chunkY: cy);
    final v2 = gridToScreen(10.7, 20, chunkX: cx, chunkY: cy);
    final v3 = gridToScreen(9.3, 20, chunkX: cx, chunkY: cy);

    final vPath = Path()
      ..moveTo(v0.x, v0.y)
      ..lineTo(v1.x, v1.y)
      ..lineTo(v2.x, v2.y)
      ..lineTo(v3.x, v3.y)
      ..close();
    canvas.drawPath(vPath, plazaPaint);
    canvas.drawPath(vPath, borderPaint);

    // East-West Main Boulevard
    final h0 = gridToScreen(0, 9.3, chunkX: cx, chunkY: cy);
    final h1 = gridToScreen(20, 9.3, chunkX: cx, chunkY: cy);
    final h2 = gridToScreen(20, 10.7, chunkX: cx, chunkY: cy);
    final h3 = gridToScreen(0, 10.7, chunkX: cx, chunkY: cy);

    final hPath = Path()
      ..moveTo(h0.x, h0.y)
      ..lineTo(h1.x, h1.y)
      ..lineTo(h2.x, h2.y)
      ..lineTo(h3.x, h3.y)
      ..close();
    canvas.drawPath(hPath, plazaPaint);
    canvas.drawPath(hPath, borderPaint);

    // Terracotta Fountain Basin at Plaza Center
    final basinCenter = gridToScreen(10, 10, chunkX: cx, chunkY: cy);
    final scale = getDepthScale(cx * chunkWorldSize + 400, cy * chunkWorldSize + 400, 0);

    canvas.drawOval(
      Rect.fromCenter(center: Offset(basinCenter.x, basinCenter.y), width: 34 * scale, height: 18 * scale),
      Paint()..color = const Color(0xFFD97706),
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(basinCenter.x, basinCenter.y), width: 26 * scale, height: 13 * scale),
      Paint()..color = const Color(0xFF06B6D4),
    );
  }

  void _renderLockBadge(Canvas canvas, Vector2 center, MapChunk chunk) {
    final badgeRect = Rect.fromCenter(center: Offset(center.x, center.y), width: 148, height: 50);
    final rrect = RRect.fromRectAndRadius(badgeRect, const Radius.circular(14));

    // Shadow & Background
    canvas.drawRRect(rrect.shift(const Offset(0, 3)), Paint()..color = Colors.black26..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF1E293B).withValues(alpha: 0.94));
    canvas.drawRRect(rrect, Paint()..color = AppColors.warmOchre.withValues(alpha: 0.85)..style = PaintingStyle.stroke..strokeWidth = 1.5);

    final tpTitle = TextPainter(
      text: TextSpan(
        text: '🔒 ${chunk.title}',
        style: const TextStyle(color: Colors.white, fontSize: 11.5, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpTitle.paint(canvas, Offset(center.x - tpTitle.width / 2, center.y - 18));

    final tpCost = TextPainter(
      text: TextSpan(
        text: '💰 ₺${chunk.unlockCost} • 📜 ${chunk.requiredPuzzleCount} Bulmaca',
        style: const TextStyle(color: AppColors.warmOchre, fontSize: 10.0, fontWeight: FontWeight.w600),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tpCost.paint(canvas, Offset(center.x - tpCost.width / 2, center.y + 3));
  }

  // -------------------------------------------------------------
  // 🌲 3D MODELS, DIRECTIONAL SHADOWS & LIGHTING
  // -------------------------------------------------------------

  void _renderDepthSortedEntities(Canvas canvas, Map<String, MapChunk> chunks, String selectedKey) {
    final activeChunk = chunks[selectedKey] ?? chunks['0,0'];
    if (activeChunk == null) return;

    final cx = activeChunk.chunkX.toDouble();
    final cy = activeChunk.chunkY.toDouble();

    final sortedItems = List<ConstructionItem>.from(activeChunk.placedItems)
      ..sort((a, b) {
        final aDepth = (a.localGridX + a.localGridY);
        final bDepth = (b.localGridX + b.localGridY);
        return aDepth.compareTo(bDepth);
      });

    for (final item in sortedItems) {
      _render3DConstructionItem(canvas, item, chunkX: cx, chunkY: cy);
    }
  }

  void _render3DConstructionItem(Canvas canvas, ConstructionItem item, {required double chunkX, required double chunkY}) {
    final wx = (chunkX * chunkTileCount + item.localGridX + item.sizeX * 0.5) * tileSize;
    final wy = (chunkY * chunkTileCount + item.localGridY + item.sizeY * 0.5) * tileSize;

    final basePos = worldToScreen(wx, wy, 0);
    final scale = getDepthScale(wx, wy, 0);

    final selectedId = getSelectedItemId?.call();
    final isSelected = item.id == selectedId;

    if (isSelected) {
      final p0 = gridToScreen(item.localGridX.toDouble(), item.localGridY.toDouble(), chunkX: chunkX, chunkY: chunkY);
      final p1 = gridToScreen((item.localGridX + item.sizeX).toDouble(), item.localGridY.toDouble(), chunkX: chunkX, chunkY: chunkY);
      final p2 = gridToScreen((item.localGridX + item.sizeX).toDouble(), (item.localGridY + item.sizeY).toDouble(), chunkX: chunkX, chunkY: chunkY);
      final p3 = gridToScreen(item.localGridX.toDouble(), (item.localGridY + item.sizeY).toDouble(), chunkX: chunkX, chunkY: chunkY);

      final footPath = Path()..moveTo(p0.x, p0.y)..lineTo(p1.x, p1.y)..lineTo(p2.x, p2.y)..lineTo(p3.x, p3.y)..close();
      canvas.drawPath(footPath, Paint()..color = AppColors.cyanAccent.withValues(alpha: 0.35));
      canvas.drawPath(footPath, Paint()..color = AppColors.cyanAccent..strokeWidth = 2.0..style = PaintingStyle.stroke);
    }

    // Directional Sunlight Cast Shadow
    _renderDirectionalGroundShadow(canvas, basePos, item.sizeX * 24.0 * scale, item.sizeY * 18.0 * scale);

    Color foliageColor;
    if (item.healthPercentage >= 0.70) {
      foliageColor = Color.lerp(const Color(0xFF48A14D), const Color(0xFF2E7D32), (1.0 - item.healthPercentage) / 0.30)!;
    } else if (item.healthPercentage >= 0.30) {
      foliageColor = Color.lerp(const Color(0xFF8D7B32), const Color(0xFFB58900), (0.70 - item.healthPercentage) / 0.40)!;
    } else {
      foliageColor = Color.lerp(const Color(0xFF5A3E26), const Color(0xFF7A4B29), (0.30 - item.healthPercentage) / 0.30)!;
    }

    if (item.isConstructing) {
      _renderScaffolding(canvas, basePos, scale, item);
      _renderProgressHUD(canvas, basePos, scale, item);
      return;
    }

    switch (item.catalogId) {
      case 'olive_tree':
        _render3DOliveTree(canvas, basePos, scale, foliageColor);
        break;
      case 'plane_tree':
        _render3DPlaneTree(canvas, basePos, scale, foliageColor);
        break;
      case 'date_palm':
        _render3DDatePalm(canvas, basePos, scale, foliageColor);
        break;
      case 'vineyard':
        _render3DVineyard(canvas, basePos, scale, foliageColor);
        break;
      case 'scribe_hut':
        _render3DScribeHut(canvas, basePos, scale, item.healthPercentage);
        break;
      case 'observatory':
        _render3DObservatory(canvas, basePos, scale, item.healthPercentage);
        break;
      case 'ancient_archive':
        _render3DAncientArchive(canvas, basePos, scale, item.healthPercentage);
        break;
      case 'holy_pool':
        _render3DHolyPool(canvas, basePos, scale);
        break;
      case 'marble_pillar':
        _render3DMarblePillar(canvas, basePos, scale);
        break;
      case 'worker_tent':
        _render3DWorkerTent(canvas, basePos, scale);
        break;
      default:
        _renderGenericBuilding(canvas, basePos, scale, item);
    }

    if (item.healthPercentage < 0.70) {
      _renderWitheringAlert(canvas, basePos, scale, item);
    }
  }

  void _renderDirectionalGroundShadow(Canvas canvas, Vector2 basePos, double width, double height) {
    final shadowOffset = Offset(sunShadowDx * width * 0.9, sunShadowDy * height * 0.9);
    final shadowCenter = Offset(basePos.x, basePos.y) + shadowOffset;

    final shadowPaint = Paint()
      ..color = Colors.black.withValues(alpha: 0.30)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);

    canvas.drawOval(Rect.fromCenter(center: shadowCenter, width: width * 1.3, height: height * 0.8), shadowPaint);
  }

  void _render3DOliveTree(Canvas canvas, Vector2 pos, double scale, Color foliageColor) {
    final trunkPaint = Paint()..color = const Color(0xFF4A3B2C);
    final sway = sin(_globalTime * 2.0) * 3.0 * scale;

    final trunkPath = Path()
      ..moveTo(pos.x - 7 * scale, pos.y)
      ..lineTo(pos.x + 7 * scale, pos.y)
      ..lineTo(pos.x + 4 * scale, pos.y - 34 * scale)
      ..lineTo(pos.x - 4 * scale, pos.y - 34 * scale)
      ..close();
    canvas.drawPath(trunkPath, trunkPaint);

    final litLeaves = Paint()..color = foliageColor;
    final shadedLeaves = Paint()..color = Color.lerp(foliageColor, Colors.black, 0.25)!;

    canvas.drawCircle(Offset(pos.x + sway - 10 * scale, pos.y - 44 * scale), 16 * scale, shadedLeaves);
    canvas.drawCircle(Offset(pos.x + sway + 10 * scale, pos.y - 44 * scale), 16 * scale, litLeaves);
    canvas.drawCircle(Offset(pos.x + sway, pos.y - 56 * scale), 20 * scale, litLeaves);

    final berryPaint = Paint()..color = const Color(0xFF3F2B56);
    canvas.drawCircle(Offset(pos.x - 6 * scale + sway, pos.y - 42 * scale), 3.0 * scale, berryPaint);
    canvas.drawCircle(Offset(pos.x + 8 * scale + sway, pos.y - 50 * scale), 3.0 * scale, berryPaint);
  }

  void _render3DPlaneTree(Canvas canvas, Vector2 pos, double scale, Color foliageColor) {
    final trunkPaint = Paint()..color = const Color(0xFF38291D);
    final sway = sin(_globalTime * 1.5) * 3.5 * scale;

    final trunkPath = Path()
      ..moveTo(pos.x - 12 * scale, pos.y)
      ..lineTo(pos.x + 12 * scale, pos.y)
      ..lineTo(pos.x + 7 * scale, pos.y - 48 * scale)
      ..lineTo(pos.x - 7 * scale, pos.y - 48 * scale)
      ..close();
    canvas.drawPath(trunkPath, trunkPaint);

    final litLeaves = Paint()..color = foliageColor;
    final shadedLeaves = Paint()..color = Color.lerp(foliageColor, Colors.black, 0.28)!;

    canvas.drawOval(Rect.fromCenter(center: Offset(pos.x + sway - 15 * scale, pos.y - 62 * scale), width: 44 * scale, height: 38 * scale), shadedLeaves);
    canvas.drawOval(Rect.fromCenter(center: Offset(pos.x + sway + 15 * scale, pos.y - 62 * scale), width: 44 * scale, height: 38 * scale), litLeaves);
    canvas.drawOval(Rect.fromCenter(center: Offset(pos.x + sway, pos.y - 78 * scale), width: 55 * scale, height: 44 * scale), litLeaves);
  }

  void _render3DDatePalm(Canvas canvas, Vector2 pos, double scale, Color foliageColor) {
    final trunkPaint = Paint()..color = const Color(0xFF6E5334);
    final sway = sin(_globalTime * 2.2) * 3.5 * scale;

    final trunkPath = Path()
      ..moveTo(pos.x - 5 * scale, pos.y)
      ..quadraticBezierTo(pos.x + 8 * scale, pos.y - 30 * scale, pos.x + sway, pos.y - 60 * scale)
      ..lineTo(pos.x + sway + 4 * scale, pos.y - 60 * scale)
      ..quadraticBezierTo(pos.x + 12 * scale, pos.y - 30 * scale, pos.x + 5 * scale, pos.y)
      ..close();
    canvas.drawPath(trunkPath, trunkPaint);

    final frondPaint = Paint()
      ..color = foliageColor
      ..strokeWidth = 3.0 * scale
      ..style = PaintingStyle.stroke;

    final top = Offset(pos.x + sway, pos.y - 60 * scale);
    for (int i = 0; i < 8; i++) {
      final angle = (i / 8) * pi * 2 + _globalTime * 0.2;
      final frondEnd = top + Offset(cos(angle) * 28 * scale, sin(angle) * 14 * scale + 8 * scale);
      canvas.drawLine(top, frondEnd, frondPaint);
    }
  }

  void _render3DVineyard(Canvas canvas, Vector2 pos, double scale, Color foliageColor) {
    final woodPaint = Paint()..color = const Color(0xFF5C4033)..strokeWidth = 2.5 * scale..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(pos.x - 22 * scale, pos.y), Offset(pos.x - 22 * scale, pos.y - 28 * scale), woodPaint);
    canvas.drawLine(Offset(pos.x + 22 * scale, pos.y), Offset(pos.x + 22 * scale, pos.y - 28 * scale), woodPaint);
    canvas.drawLine(Offset(pos.x - 24 * scale, pos.y - 28 * scale), Offset(pos.x + 24 * scale, pos.y - 28 * scale), woodPaint);

    final vinePaint = Paint()..color = foliageColor;
    canvas.drawCircle(Offset(pos.x - 10 * scale, pos.y - 26 * scale), 10 * scale, vinePaint);
    canvas.drawCircle(Offset(pos.x + 10 * scale, pos.y - 26 * scale), 10 * scale, vinePaint);
    canvas.drawCircle(Offset(pos.x, pos.y - 28 * scale), 9 * scale, vinePaint);

    final grapePaint = Paint()..color = const Color(0xFF6B2D5C);
    canvas.drawCircle(Offset(pos.x - 8 * scale, pos.y - 18 * scale), 3.5 * scale, grapePaint);
    canvas.drawCircle(Offset(pos.x + 8 * scale, pos.y - 18 * scale), 3.5 * scale, grapePaint);
  }

  void _render3DScribeHut(Canvas canvas, Vector2 pos, double scale, double health) {
    final stoneColor = Color.lerp(const Color(0xFF785B3C), const Color(0xFFD4AF37), health)!;
    final wallPaint = Paint()..color = stoneColor;
    final shadedWallPaint = Paint()..color = Color.lerp(stoneColor, Colors.black, 0.25)!;
    final domePaint = Paint()..color = const Color(0xFFB45309);

    final frontWall = Rect.fromCenter(center: Offset(pos.x, pos.y - 16 * scale), width: 38 * scale, height: 28 * scale);
    canvas.drawRRect(RRect.fromRectAndRadius(frontWall, Radius.circular(6 * scale)), wallPaint);

    final sideShadow = Rect.fromLTWH(frontWall.left, frontWall.top, 8 * scale, frontWall.height);
    canvas.drawRect(sideShadow, shadedWallPaint);

    final domePath = Path()
      ..moveTo(pos.x - 20 * scale, pos.y - 30 * scale)
      ..quadraticBezierTo(pos.x, pos.y - 62 * scale, pos.x + 20 * scale, pos.y - 30 * scale)
      ..close();
    canvas.drawPath(domePath, domePaint);

    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(pos.x, pos.y - 9 * scale), width: 12 * scale, height: 16 * scale), Radius.circular(3 * scale)),
      Paint()..color = const Color(0xFF382312),
    );
    canvas.drawCircle(Offset(pos.x + 12 * scale, pos.y - 18 * scale), 3.5 * scale, Paint()..color = Colors.amber);
  }

  void _render3DObservatory(Canvas canvas, Vector2 pos, double scale, double health) {
    final baseColor = Color.lerp(const Color(0xFF3B4152), const Color(0xFF6B7280), health)!;
    final basePaint = Paint()..color = baseColor;
    final domePaint = Paint()..color = const Color(0xFF1E3A8A);

    final rect1 = Rect.fromCenter(center: Offset(pos.x, pos.y - 14 * scale), width: 48 * scale, height: 26 * scale);
    canvas.drawRRect(RRect.fromRectAndRadius(rect1, Radius.circular(8 * scale)), basePaint);

    final rect2 = Rect.fromCenter(center: Offset(pos.x, pos.y - 28 * scale), width: 36 * scale, height: 18 * scale);
    canvas.drawRRect(RRect.fromRectAndRadius(rect2, Radius.circular(6 * scale)), basePaint);

    canvas.drawArc(
      Rect.fromCenter(center: Offset(pos.x, pos.y - 38 * scale), width: 30 * scale, height: 30 * scale),
      pi,
      pi,
      true,
      domePaint,
    );

    final brassPaint = Paint()..color = AppColors.warmOchre..strokeWidth = 2.0 * scale..style = PaintingStyle.stroke;
    canvas.drawOval(Rect.fromCenter(center: Offset(pos.x, pos.y - 46 * scale), width: 34 * scale, height: 12 * scale), brassPaint);

    final pulse = (sin(_globalTime * 4.0) + 1.0) / 2.0;
    canvas.drawCircle(Offset(pos.x, pos.y - 54 * scale), (3.5 + pulse * 2.0) * scale, Paint()..color = AppColors.cyanAccent.withValues(alpha: 0.7 + pulse * 0.3));
  }

  void _render3DAncientArchive(Canvas canvas, Vector2 pos, double scale, double health) {
    final marbleColor = Color.lerp(const Color(0xFF6B655B), const Color(0xFFDDD3C1), health)!;
    final marblePaint = Paint()..color = marbleColor;

    final baseRect = Rect.fromCenter(center: Offset(pos.x, pos.y - 7 * scale), width: 50 * scale, height: 14 * scale);
    canvas.drawRRect(RRect.fromRectAndRadius(baseRect, Radius.circular(4 * scale)), marblePaint);

    final colPaint = Paint()..color = marbleColor..strokeWidth = 3.5 * scale..style = PaintingStyle.stroke;
    for (int i = -3; i <= 3; i += 2) {
      final colX = pos.x + i * 7.0 * scale;
      canvas.drawLine(Offset(colX, pos.y - 14 * scale), Offset(colX, pos.y - 38 * scale), colPaint);
    }

    final roofPath = Path()
      ..moveTo(pos.x - 26 * scale, pos.y - 38 * scale)
      ..lineTo(pos.x, pos.y - 56 * scale)
      ..lineTo(pos.x + 26 * scale, pos.y - 38 * scale)
      ..close();
    canvas.drawPath(roofPath, marblePaint);

    canvas.drawCircle(Offset(pos.x, pos.y - 45 * scale), 3.5 * scale, Paint()..color = AppColors.warmOchre);
  }

  void _render3DHolyPool(Canvas canvas, Vector2 pos, double scale) {
    final rimPaint = Paint()..color = const Color(0xFF8C7E6A);
    canvas.drawOval(Rect.fromCenter(center: Offset(pos.x, pos.y - 5 * scale), width: 54 * scale, height: 26 * scale), rimPaint);

    final waterPaint = Paint()..color = const Color(0xFF00897B);
    final innerWater = Rect.fromCenter(center: Offset(pos.x, pos.y - 5 * scale), width: 46 * scale, height: 20 * scale);
    canvas.drawOval(innerWater, waterPaint);

    final waveShift = sin(_globalTime * 3.0) * 4.0 * scale;
    final wavePaint = Paint()..color = const Color(0xFF80CBC4).withValues(alpha: 0.7)..strokeWidth = 1.5 * scale..style = PaintingStyle.stroke;
    canvas.drawLine(Offset(pos.x - 12 * scale + waveShift, pos.y - 5 * scale), Offset(pos.x + 12 * scale + waveShift, pos.y - 5 * scale), wavePaint);
  }

  void _render3DMarblePillar(Canvas canvas, Vector2 pos, double scale) {
    final pillarPaint = Paint()..color = const Color(0xFFE2D9CC);
    final baseRect = Rect.fromCenter(center: Offset(pos.x, pos.y - 4 * scale), width: 14 * scale, height: 8 * scale);
    canvas.drawRRect(RRect.fromRectAndRadius(baseRect, Radius.circular(2 * scale)), pillarPaint);

    final shaftRect = Rect.fromCenter(center: Offset(pos.x, pos.y - 18 * scale), width: 8 * scale, height: 22 * scale);
    canvas.drawRRect(RRect.fromRectAndRadius(shaftRect, Radius.circular(2 * scale)), pillarPaint);

    final capRect = Rect.fromCenter(center: Offset(pos.x, pos.y - 30 * scale), width: 13 * scale, height: 6 * scale);
    canvas.drawRRect(RRect.fromRectAndRadius(capRect, Radius.circular(2 * scale)), pillarPaint);
  }

  void _render3DWorkerTent(Canvas canvas, Vector2 pos, double scale) {
    final tentPaint = Paint()..color = const Color(0xFFB45309);
    final tentPath = Path()
      ..moveTo(pos.x - 20 * scale, pos.y)
      ..lineTo(pos.x, pos.y - 30 * scale)
      ..lineTo(pos.x + 20 * scale, pos.y)
      ..close();
    canvas.drawPath(tentPath, tentPaint);

    final polePaint = Paint()..color = const Color(0xFF451A03)..strokeWidth = 2.0 * scale;
    canvas.drawLine(Offset(pos.x, pos.y - 30 * scale), Offset(pos.x, pos.y - 40 * scale), polePaint);

    final flagPaint = Paint()..color = AppColors.cyanAccent;
    final flagPath = Path()
      ..moveTo(pos.x, pos.y - 40 * scale)
      ..lineTo(pos.x + 9 * scale, pos.y - 35 * scale)
      ..lineTo(pos.x, pos.y - 30 * scale)
      ..close();
    canvas.drawPath(flagPath, flagPaint);
  }

  void _renderGenericBuilding(Canvas canvas, Vector2 pos, double scale, ConstructionItem item) {
    final paint = Paint()..color = AppColors.warmOchre;
    final rrect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(pos.x, pos.y - 18 * scale), width: 32 * scale, height: 26 * scale),
      Radius.circular(6 * scale),
    );
    canvas.drawRRect(rrect, paint);
  }

  void _renderScaffolding(Canvas canvas, Vector2 pos, double scale, ConstructionItem item) {
    final woodPaint = Paint()
      ..color = const Color(0xFFD97706)
      ..strokeWidth = 2.0 * scale
      ..style = PaintingStyle.stroke;

    final width = (item.sizeX * 18.0) * scale;
    final height = (item.sizeY * 20.0) * scale;

    canvas.drawRect(Rect.fromCenter(center: Offset(pos.x, pos.y - height / 2), width: width, height: height), woodPaint);
    canvas.drawLine(Offset(pos.x - width / 2, pos.y), Offset(pos.x + width / 2, pos.y - height), woodPaint);
    canvas.drawLine(Offset(pos.x + width / 2, pos.y), Offset(pos.x - width / 2, pos.y - height), woodPaint);

    canvas.drawCircle(Offset(pos.x, pos.y - height - 8 * scale), 5 * scale, Paint()..color = Colors.amber);
  }

  void _renderProgressHUD(Canvas canvas, Vector2 pos, double scale, ConstructionItem item) {
    final hudWidth = 74.0 * scale;
    final hudHeight = 22.0 * scale;
    final hudRect = Rect.fromCenter(center: Offset(pos.x, pos.y - 46 * scale), width: hudWidth, height: hudHeight);
    final rrect = RRect.fromRectAndRadius(hudRect, Radius.circular(5 * scale));

    canvas.drawRRect(rrect, Paint()..color = const Color(0xFF0F172A).withValues(alpha: 0.92));
    canvas.drawRRect(rrect, Paint()..color = AppColors.warmOchre..style = PaintingStyle.stroke..strokeWidth = 1.2);

    final progress = item.constructionProgress;
    final fillRect = Rect.fromLTWH(hudRect.left + 2 * scale, hudRect.top + 2 * scale, (hudWidth - 4 * scale) * progress, hudHeight - 4 * scale);
    canvas.drawRRect(RRect.fromRectAndRadius(fillRect, Radius.circular(3 * scale)), Paint()..color = AppColors.emeraldGreen);

    final remaining = item.remainingDuration;
    final timeStr = remaining.inHours > 0
        ? '${remaining.inHours}s ${remaining.inMinutes % 60}d'
        : (remaining.inMinutes > 0 ? '${remaining.inMinutes}d ${remaining.inSeconds % 60}sn' : '${remaining.inSeconds}sn');

    final tp = TextPainter(
      text: TextSpan(
        text: '🔨 $timeStr',
        style: TextStyle(color: Colors.white, fontSize: 9.0 * scale, fontWeight: FontWeight.bold),
      ),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, Offset(pos.x - tp.width / 2, pos.y - 46 * scale - tp.height / 2));
  }

  void _renderWitheringAlert(Canvas canvas, Vector2 pos, double scale, ConstructionItem item) {
    final alertOffset = Offset(pos.x, pos.y - 50 * scale);
    final bounce = sin(_globalTime * 4.0) * 3.5 * scale;

    canvas.drawCircle(alertOffset + Offset(0, bounce), 8 * scale, Paint()..color = const Color(0xFFEF4444));

    final tp = TextPainter(
      text: TextSpan(text: '💧', style: TextStyle(fontSize: 9.5 * scale)),
      textDirection: TextDirection.ltr,
    )..layout();
    tp.paint(canvas, alertOffset + Offset(-tp.width / 2, bounce - tp.height / 2));
  }

  void _renderWorkers(Canvas canvas) {
    final workers = getWorkers?.call() ?? [];
    final selectedKey = getSelectedChunkKey?.call() ?? '0,0';
    final parts = selectedKey.split(',');
    final cx = int.tryParse(parts[0]) ?? 0;
    final cy = int.tryParse(parts[1]) ?? 0;

    for (final worker in workers) {
      if (worker.currentChunkX == cx && worker.currentChunkY == cy) {
        final pos = gridToScreen(worker.worldX, worker.worldY, chunkX: cx.toDouble(), chunkY: cy.toDouble());
        final scale = getDepthScale((cx * 20 + worker.worldX) * tileSize, (cy * 20 + worker.worldY) * tileSize, 0);

        final workBounce = worker.status == WorkerStatus.working ? (sin(_globalTime * 6.0) * 3.5 * scale).abs() : 0.0;
        final bodyPaint = Paint()..color = const Color(0xFFF59E0B);
        final turbanPaint = Paint()..color = Colors.white;

        canvas.drawOval(Rect.fromCenter(center: Offset(pos.x, pos.y), width: 12 * scale, height: 6 * scale), Paint()..color = Colors.black38);

        canvas.drawRRect(
          RRect.fromRectAndRadius(Rect.fromCenter(center: Offset(pos.x, pos.y - 10 * scale - workBounce), width: 9 * scale, height: 14 * scale), Radius.circular(3 * scale)),
          bodyPaint,
        );

        canvas.drawCircle(Offset(pos.x, pos.y - 18 * scale - workBounce), 5.0 * scale, turbanPaint);

        if (worker.status == WorkerStatus.working) {
          final toolPaint = Paint()..color = Colors.white70..strokeWidth = 2.0 * scale;
          canvas.drawLine(
            Offset(pos.x + 4 * scale, pos.y - 10 * scale - workBounce),
            Offset(pos.x + 9 * scale, pos.y - 16 * scale - workBounce),
            toolPaint,
          );
        }
      }
    }
  }

  void _renderPlacementPreview(Canvas canvas) {
    final isPlacing = getIsPlacementMode?.call() ?? false;
    if (!isPlacing) return;

    final item = getPlacementItem?.call();
    if (item == null) return;

    final gx = getPlacementGridX?.call() ?? 0;
    final gy = getPlacementGridY?.call() ?? 0;
    final canPlace = getCanPlace?.call() ?? false;

    final selectedKey = getSelectedChunkKey?.call() ?? '0,0';
    final parts = selectedKey.split(',');
    final cx = double.tryParse(parts[0]) ?? 0.0;
    final cy = double.tryParse(parts[1]) ?? 0.0;

    final p0 = gridToScreen(gx.toDouble(), gy.toDouble(), chunkX: cx, chunkY: cy);
    final p1 = gridToScreen((gx + item.sizeX).toDouble(), gy.toDouble(), chunkX: cx, chunkY: cy);
    final p2 = gridToScreen((gx + item.sizeX).toDouble(), (gy + item.sizeY).toDouble(), chunkX: cx, chunkY: cy);
    final p3 = gridToScreen(gx.toDouble(), (gy + item.sizeY).toDouble(), chunkX: cx, chunkY: cy);

    final path = Path()..moveTo(p0.x, p0.y)..lineTo(p1.x, p1.y)..lineTo(p2.x, p2.y)..lineTo(p3.x, p3.y)..close();

    final fillPaint = Paint()..color = canPlace ? Colors.greenAccent.withValues(alpha: 0.45) : Colors.redAccent.withValues(alpha: 0.45);
    canvas.drawPath(path, fillPaint);

    final strokePaint = Paint()
      ..color = canPlace ? Colors.greenAccent : Colors.redAccent
      ..strokeWidth = 2.5
      ..style = PaintingStyle.stroke;
    canvas.drawPath(path, strokePaint);
  }

  void _renderAtmosphericClouds(Canvas canvas) {
    final cloudPaint = Paint()..color = Colors.white.withValues(alpha: 0.12);
    final t = _globalTime * 6.0;

    final c1X = ((t * 1.5) % (size.x + 300)) - 150;
    final c2X = (((t * 1.0) + 200) % (size.x + 300)) - 150;

    canvas.drawOval(Rect.fromCenter(center: Offset(c1X, size.y * 0.18), width: 160, height: 30), cloudPaint);
    canvas.drawOval(Rect.fromCenter(center: Offset(c2X, size.y * 0.26), width: 220, height: 38), cloudPaint);
  }

  void _renderParticles(Canvas canvas) {
    for (final p in _particles) {
      if (p.text != null) {
        final tp = TextPainter(
          text: TextSpan(
            text: p.text,
            style: TextStyle(
              color: p.color.withValues(alpha: (p.life / p.maxLife).clamp(0.0, 1.0)),
              fontSize: p.size,
              fontWeight: FontWeight.bold,
              shadows: const [Shadow(color: Colors.black54, blurRadius: 4)],
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(p.position.x - tp.width / 2, p.position.y - tp.height / 2));
      } else {
        final alpha = (p.life / p.maxLife).clamp(0.0, 1.0);
        final paint = Paint()..color = p.color.withValues(alpha: alpha);
        canvas.drawCircle(Offset(p.position.x, p.position.y), p.size * (p.life / p.maxLife), paint);
      }
    }
  }

  void _renderFrenzyGlow(Canvas canvas) {
    final glowPaint = Paint()
      ..color = AppColors.warmOchre.withValues(alpha: (sin(_globalTime * 4.0) + 1.0) * 0.18)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 8.0;
    canvas.drawRect(Rect.fromLTWH(0, 0, size.x, size.y), glowPaint);
  }
}
