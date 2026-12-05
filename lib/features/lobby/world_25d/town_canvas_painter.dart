import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'halil_sprite_direction.dart';
import 'town_asset_loader.dart';
import 'town_camera_helper.dart';
import 'town_loot_models.dart';
import 'town_loot_painter.dart';
import 'town_map_data.dart';
import 'town_twilight_palette.dart';

/// Paints the full-screen Şanlıurfa portrait 2.5D twilight scene, candlelit
/// landmark markers, collectible Bereket Hasadı drops, Halil sprite, and occluders.
class TownCanvasPainter extends CustomPainter {
  const TownCanvasPainter({
    required this.assets,
    required this.townRect,
    required this.halilNormPos,
    required this.halilDir,
    required this.isWalking,
    required this.spriteFrameIndex,
    this.entryFade = 0.0,
    this.destinationRipple,
    this.landmarks = const [],
    this.unlockedAnchorIds = const {},
    this.progressedAnchorIds = const {},
    this.completedAnchorIds = const {},
    this.selectedAnchorId,
    this.activePackAnchorId,
    this.daily27Completed = false,
    this.lootDrops = const [],
    this.lootSpawnScale = 1.0,
    this.floatingPops = const [],
    this.popProgress = 0.0,
  });

  final LoadedTownAssets assets;
  final Rect townRect;
  final Offset halilNormPos;
  final HalilDirection halilDir;
  final bool isWalking;
  final int spriteFrameIndex;
  final double entryFade;
  final Offset? destinationRipple;
  final List<TownBuildingAnchor> landmarks;
  final Set<String> unlockedAnchorIds;
  final Set<String> progressedAnchorIds;
  final Set<String> completedAnchorIds;
  final String? selectedAnchorId;
  final String? activePackAnchorId;
  final bool daily27Completed;
  final List<TownLootDrop> lootDrops;
  final double lootSpawnScale;
  final List<TownLootPop> floatingPops;
  final double popProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    paintTwilightValleyBase(canvas, fullRect);

    final mapImage = assets.townMap;
    if (mapImage != null) {
      final src = Rect.fromLTWH(0, 0, mapImage.width.toDouble(), mapImage.height.toDouble());
      canvas.drawImageRect(
        mapImage,
        src,
        townRect,
        Paint()
          ..filterQuality = FilterQuality.medium
          ..colorFilter = TownTwilightPalette.mapTwilightFilter,
      );
      paintTwilightEdgeBlend(canvas, townRect, fullRect);
    } else {
      _paintFallbackBackdrop(canvas, townRect);
    }

    paintTwilightLanternLandmarks(
      canvas: canvas,
      townRect: townRect,
      landmarks: landmarks,
      unlockedAnchorIds: unlockedAnchorIds,
      progressedAnchorIds: progressedAnchorIds,
      completedAnchorIds: completedAnchorIds,
      selectedAnchorId: selectedAnchorId,
      activePackAnchorId: activePackAnchorId,
      daily27Completed: daily27Completed,
    );

    if (destinationRipple != null) {
      final target = normToStage(destinationRipple!, townRect);
      canvas.drawCircle(
        target,
        12,
        Paint()
          ..color = TownTwilightPalette.gold.withValues(alpha: 0.65)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    paintTownLootDrops(
      canvas: canvas,
      townRect: townRect,
      drops: lootDrops,
      spawnScale: lootSpawnScale,
    );

    _paintHalil(canvas);
    _paintOccluders(canvas);

    paintFloatingLootPops(
      canvas: canvas,
      townRect: townRect,
      pops: floatingPops,
      popProgress: popProgress,
    );
  }

  void _paintFallbackBackdrop(Canvas canvas, Rect rect) {
    final roadPaint = Paint()
      ..color = const Color(0xFF475C62)
      ..strokeWidth = rect.width * 0.045
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    final nodes = {for (final n in assets.mapData.nodes) n.id: n.offset};
    for (final edge in assets.mapData.edges) {
      if (edge.length < 2) continue;
      final a = nodes[edge[0]];
      final b = nodes[edge[1]];
      if (a == null || b == null) continue;
      canvas.drawLine(normToStage(a, rect), normToStage(b, rect), roadPaint);
    }
  }

  void _paintHalil(Canvas canvas) {
    final foot = normToStage(halilNormPos, townRect);
    final halilMeta = assets.mapData.halil;

    final drawH = (assets.mapData.halilHeightNorm * townRect.height * 2.45).clamp(44.0, 118.0);
    final aspect = halilMeta.frameHeight > 0 ? halilMeta.frameWidth / halilMeta.frameHeight : 1.0;
    final drawW = drawH * aspect;
    final scaleOut = (1.0 - entryFade * 0.42).clamp(0.45, 1.0);
    final opacity = (1.0 - entryFade * 0.85).clamp(0.0, 1.0);

    paintHalilLanternGlow(canvas, foot, drawH * scaleOut, opacity);

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(foot.dx, foot.dy + 1.5),
        width: drawW * 0.36 * scaleOut,
        height: drawH * 0.12 * scaleOut,
      ),
      Paint()..color = Color.fromRGBO(12, 18, 20, 0.48 * opacity),
    );

    final ui.Image? sheet = isWalking ? assets.halilWalk : (assets.halilIdle ?? assets.halilWalk);
    if (sheet == null) {
      canvas.drawCircle(
        Offset(foot.dx, foot.dy - drawH * 0.32),
        drawW * 0.18,
        Paint()..color = TownTwilightPalette.gold.withValues(alpha: opacity),
      );
      return;
    }

    final frameCount = isWalking ? halilMeta.walkFrames : halilMeta.idleFrames;
    final safeFrame = spriteFrameIndex % (frameCount > 0 ? frameCount : 1);
    final src = spriteSourceRect(
      dir: halilDir,
      frameIndex: safeFrame,
      frameWidth: halilMeta.frameWidth,
      frameHeight: halilMeta.frameHeight,
    );
    final rowInfo = spriteRowFor(halilDir);
    final scaledW = drawW * scaleOut;
    final scaledH = drawH * scaleOut;

    canvas.save();
    canvas.translate(foot.dx, foot.dy + entryFade * scaledH * 0.18);
    if (rowInfo.flipX) canvas.scale(-1.0, 1.0);
    final dst = Rect.fromLTWH(
      -scaledW * halilMeta.anchorX,
      -scaledH * halilMeta.anchorY,
      scaledW,
      scaledH,
    );
    canvas.drawImageRect(
      sheet,
      src,
      dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, opacity),
    );
    canvas.restore();
  }

  void _paintOccluders(Canvas canvas) {
    final halilV = halilNormPos.dy;
    final paint = Paint()
      ..filterQuality = FilterQuality.medium
      ..colorFilter = TownTwilightPalette.mapTwilightFilter;
    for (final occ in assets.mapData.occluders) {
      if (occ.sortV <= halilV) continue;
      final img = assets.occluders[occ.id];
      if (img == null) continue;
      final src = Rect.fromLTWH(0, 0, img.width.toDouble(), img.height.toDouble());
      final tl = normToStage(Offset(occ.u0, occ.v0), townRect);
      final br = normToStage(Offset(occ.u1, occ.v1), townRect);
      canvas.drawImageRect(img, src, Rect.fromPoints(tl, br), paint);
    }
  }

  @override
  bool shouldRepaint(covariant TownCanvasPainter oldDelegate) {
    return oldDelegate.assets != assets ||
        oldDelegate.townRect != townRect ||
        oldDelegate.halilNormPos != halilNormPos ||
        oldDelegate.halilDir != halilDir ||
        oldDelegate.isWalking != isWalking ||
        oldDelegate.spriteFrameIndex != spriteFrameIndex ||
        oldDelegate.entryFade != entryFade ||
        oldDelegate.destinationRipple != destinationRipple ||
        oldDelegate.selectedAnchorId != selectedAnchorId ||
        oldDelegate.activePackAnchorId != activePackAnchorId ||
        oldDelegate.daily27Completed != daily27Completed ||
        oldDelegate.unlockedAnchorIds.length != unlockedAnchorIds.length ||
        oldDelegate.progressedAnchorIds.length != progressedAnchorIds.length ||
        oldDelegate.completedAnchorIds.length != completedAnchorIds.length ||
        oldDelegate.landmarks.length != landmarks.length ||
        oldDelegate.lootDrops.length != lootDrops.length ||
        oldDelegate.lootSpawnScale != lootSpawnScale ||
        oldDelegate.floatingPops.length != floatingPops.length ||
        oldDelegate.popProgress != popProgress;
  }
}
