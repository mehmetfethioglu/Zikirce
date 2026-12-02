import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import 'halil_sprite_direction.dart';
import 'town_asset_loader.dart';
import 'town_camera_helper.dart';
import 'town_map_data.dart';

/// Paints the full-screen Şanlıurfa portrait 2.5D valley scene, subtle zero-text
/// landmark markers, Halil sprite, and foreground occluders.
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
    this.selectedAnchorId,
    this.daily27Completed = false,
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
  final String? selectedAnchorId;
  final bool daily27Completed;

  @override
  void paint(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    _paintExtendedValley(canvas, fullRect);

    final mapImage = assets.townMap;
    if (mapImage != null) {
      final src = Rect.fromLTWH(0, 0, mapImage.width.toDouble(), mapImage.height.toDouble());
      canvas.drawImageRect(mapImage, src, townRect, Paint()..filterQuality = FilterQuality.medium);
      _paintTownEdgeBlend(canvas, townRect, fullRect);
    } else {
      _paintFallbackBackdrop(canvas, townRect);
    }

    _paintLandmarkMarkers(canvas);

    if (destinationRipple != null) {
      final target = normToStage(destinationRipple!, townRect);
      canvas.drawCircle(
        target,
        12,
        Paint()
          ..color = const Color(0x88E0B45C)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.0,
      );
    }

    _paintHalil(canvas);
    _paintOccluders(canvas);
  }

  void _paintExtendedValley(Canvas canvas, Rect fullRect) {
    final bgShader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [Color(0xFFA0AF73), Color(0xFFA9B87D), Color(0xFFACB981), Color(0xFF9EAD72)],
    ).createShader(fullRect);
    canvas.drawRect(fullRect, Paint()..shader = bgShader);
  }

  void _paintTownEdgeBlend(Canvas canvas, Rect rect, Rect fullRect) {
    if (rect.top > 2.0) {
      final r = Rect.fromLTWH(rect.left, rect.top, rect.width, 28);
      canvas.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFA6B479), Color(0x00A6B479)],
          ).createShader(r),
      );
    }
    if (rect.bottom < fullRect.bottom - 2.0) {
      final r = Rect.fromLTWH(rect.left, rect.bottom - 28, rect.width, 28);
      canvas.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Color(0xFFA3B277), Color(0x00A3B277)],
          ).createShader(r),
      );
    }
    if (rect.left > 2.0) {
      final r = Rect.fromLTWH(rect.left, rect.top, 28, rect.height);
      canvas.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: [Color(0xFFA6B479), Color(0x00A6B479)],
          ).createShader(r),
      );
    }
    if (rect.right < fullRect.right - 2.0) {
      final r = Rect.fromLTWH(rect.right - 28, rect.top, 28, rect.height);
      canvas.drawRect(
        r,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.centerRight,
            end: Alignment.centerLeft,
            colors: [Color(0xFFA6B479), Color(0x00A6B479)],
          ).createShader(r),
      );
    }
  }

  void _paintFallbackBackdrop(Canvas canvas, Rect rect) {
    final roadPaint = Paint()
      ..color = const Color(0xFFB5A58E)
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

  void _paintLandmarkMarkers(Canvas canvas) {
    for (final anchor in landmarks) {
      final center = normToStage(anchor.baseOffset, townRect);
      if (anchor.id == selectedAnchorId) {
        final rx = (anchor.hitRadius * townRect.width * 0.92).clamp(14.0, 52.0);
        final ry = (anchor.hitRadius * townRect.width * 0.65).clamp(11.0, 42.0);
        final ringRect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
        canvas.drawOval(ringRect, Paint()..color = const Color(0x28F6D365));
        canvas.drawOval(
          ringRect,
          Paint()
            ..color = const Color(0xFFF3C65F)
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.4,
        );
      }

      if (anchor.kind == TownLandmarkKind.daily27) {
        final ringColor = daily27Completed ? const Color(0xAA43AA8B) : const Color(0xAA29B6D8);
        canvas.drawOval(
          Rect.fromCenter(center: center, width: 30, height: 19),
          Paint()
            ..color = ringColor
            ..style = PaintingStyle.stroke
            ..strokeWidth = 2.0,
        );
        canvas.drawCircle(
          Offset(center.dx, center.dy - 12),
          4.0,
          Paint()..color = daily27Completed ? const Color(0xFF43AA8B) : const Color(0xFFE9B949),
        );
      } else if (anchor.kind == TownLandmarkKind.medrese) {
        final unlocked = unlockedAnchorIds.contains(anchor.id);
        final beadCenter = Offset(center.dx, center.dy - 6.0);
        if (unlocked) {
          canvas.drawCircle(beadCenter, 5.5, Paint()..color = const Color(0x55E9B949));
          canvas.drawCircle(beadCenter, 3.2, Paint()..color = const Color(0xFFF4C552));
        } else {
          canvas.drawCircle(beadCenter, 2.8, Paint()..color = const Color(0x553A3128));
        }
      }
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

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(foot.dx, foot.dy + 1.5),
        width: drawW * 0.36 * scaleOut,
        height: drawH * 0.12 * scaleOut,
      ),
      Paint()..color = Color.fromRGBO(22, 18, 12, 0.38 * opacity),
    );

    final ui.Image? sheet = isWalking ? assets.halilWalk : (assets.halilIdle ?? assets.halilWalk);
    if (sheet == null) {
      canvas.drawCircle(
        Offset(foot.dx, foot.dy - drawH * 0.32),
        drawW * 0.18,
        Paint()..color = const Color(0xFFD99A3B).withValues(alpha: opacity),
      );
      return;
    }

    final frameCount = isWalking ? halilMeta.walkFrames : halilMeta.idleFrames;
    final safeFrame = spriteFrameIndex % (frameCount > 0 ? frameCount : 1);
    final src = spriteSourceRect(
      dir: halilDir, frameIndex: safeFrame,
      frameWidth: halilMeta.frameWidth, frameHeight: halilMeta.frameHeight,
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
      sheet, src, dst,
      Paint()
        ..filterQuality = FilterQuality.medium
        ..color = Color.fromRGBO(255, 255, 255, opacity),
    );
    canvas.restore();
  }

  void _paintOccluders(Canvas canvas) {
    final halilV = halilNormPos.dy;
    final paint = Paint()..filterQuality = FilterQuality.medium;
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
        oldDelegate.daily27Completed != daily27Completed ||
        oldDelegate.unlockedAnchorIds.length != unlockedAnchorIds.length ||
        oldDelegate.landmarks.length != landmarks.length;
  }
}
