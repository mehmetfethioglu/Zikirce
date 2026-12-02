import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../domain/medrese_catalog.dart';
import '../../world_25d/halil_sprite_direction.dart';
import 'valley_tree_painter.dart';

/// Returns the index of the first unlocked session with fewer than 3 stars
/// (skipping all 3-star trees), or `sessions.length` (Balıklıgöl) if every session has 3 stars.
int computeHalilValleyTargetIndex(List<MedreseSessionNodeData> sessions) {
  if (sessions.isEmpty) return 0;
  var i = 0;
  while (i < sessions.length && sessions[i].unlocked && sessions[i].earnedStars >= 3) {
    i++;
  }
  if (i < sessions.length && sessions[i].unlocked) return i;
  if (i >= sessions.length) return sessions.length;
  return math.max(0, i - 1);
}

/// Builds a smooth cobblestone road route from [startPos] past every skipped 3-star session
/// up to [targetIndex], ending at the shady spot under that tree.
List<Offset> buildHalilValleyRoute({
  required Offset startPos,
  required int startSessionIdx,
  required int targetIndex,
  required List<Offset> nodeCenters,
  required Offset summitCenter,
  required double width,
}) {
  final sitSpot = halilSitSpotForTarget(
    targetIndex: targetIndex,
    nodeCenters: nodeCenters,
    summitCenter: summitCenter,
    width: width,
  );
  if (nodeCenters.isEmpty) return [startPos, sitSpot];

  final clampedEnd = targetIndex.clamp(0, nodeCenters.length);
  final clampedStart = startSessionIdx.clamp(0, nodeCenters.length);
  final pts = <Offset>[startPos];

  if (clampedEnd >= clampedStart) {
    final lastNode = math.min(clampedEnd, nodeCenters.length - 1);
    for (var i = clampedStart; i <= lastNode; i++) {
      final nc = nodeCenters[i];
      if ((nc - pts.last).distance > 6.0) pts.add(nc);
    }
    if (targetIndex >= nodeCenters.length) {
      final approach = Offset(summitCenter.dx, summitCenter.dy + 42.0);
      if ((approach - pts.last).distance > 6.0) pts.add(approach);
    }
  } else {
    final firstNode = math.min(clampedStart, nodeCenters.length - 1);
    for (var i = firstNode; i >= clampedEnd; i--) {
      final nc = nodeCenters[i];
      if ((nc - pts.last).distance > 6.0) pts.add(nc);
    }
  }

  if ((sitSpot - pts.last).distance > 4.0) pts.add(sitSpot);
  return pts;
}

/// Projects [tap] onto the nearest point along the valley road polyline.
({Offset point, int nearestIdx, double distance}) projectTapOntoValleyRoad({
  required Offset tap,
  required List<Offset> nodeCenters,
  required Offset summitCenter,
}) {
  final anchors = [...nodeCenters, summitCenter];
  if (anchors.isEmpty) return (point: tap, nearestIdx: 0, distance: 0.0);
  if (anchors.length == 1) {
    return (point: anchors.first, nearestIdx: 0, distance: (tap - anchors.first).distance);
  }

  var bestPt = anchors.first;
  var bestIdx = 0;
  var bestDist = double.infinity;

  for (var i = 0; i < anchors.length - 1; i++) {
    final a = anchors[i];
    final b = anchors[i + 1];
    final midY = (a.dy + b.dy) * 0.5;
    // Sample cubic road segment cleanly to match painted cobblestone curve
    for (var s = 0; s <= 8; s++) {
      final t = s / 8.0;
      final inv = 1.0 - t;
      final pt = Offset(
        inv * inv * inv * a.dx +
            3 * inv * inv * t * a.dx +
            3 * inv * t * t * b.dx +
            t * t * t * b.dx,
        inv * inv * inv * a.dy +
            3 * inv * inv * t * midY +
            3 * inv * t * t * midY +
            t * t * t * b.dy,
      );
      final d = (tap - pt).distance;
      if (d < bestDist) {
        bestDist = d;
        bestPt = pt;
        bestIdx = t < 0.5 ? i : i + 1;
      }
    }
  }
  return (point: bestPt, nearestIdx: bestIdx, distance: bestDist);
}

/// Builds a road stroll route from [startPos] to [targetRoadPoint].
List<Offset> buildHalilRoadStrollRoute({
  required Offset startPos,
  required int startIdx,
  required Offset targetRoadPoint,
  required int targetIdx,
  required List<Offset> nodeCenters,
  required Offset summitCenter,
}) {
  final anchors = [...nodeCenters, summitCenter];
  if (anchors.isEmpty) return [startPos, targetRoadPoint];
  final pts = <Offset>[startPos];
  final sIdx = startIdx.clamp(0, anchors.length - 1);
  final eIdx = targetIdx.clamp(0, anchors.length - 1);

  if (eIdx > sIdx) {
    for (var i = sIdx + 1; i < eIdx; i++) {
      if ((anchors[i] - pts.last).distance > 6.0) pts.add(anchors[i]);
    }
  } else if (eIdx < sIdx) {
    for (var i = sIdx - 1; i > eIdx; i--) {
      if ((anchors[i] - pts.last).distance > 6.0) pts.add(anchors[i]);
    }
  }
  if ((targetRoadPoint - pts.last).distance > 4.0) pts.add(targetRoadPoint);
  return pts;
}

double valleyPolylineLength(List<Offset> points) {
  var total = 0.0;
  for (var i = 1; i < points.length; i++) {
    total += (points[i] - points[i - 1]).distance;
  }
  return total;
}

({Offset position, Offset tangent}) sampleValleyRoute(
  List<Offset> points,
  double t,
) {
  if (points.isEmpty) return (position: Offset.zero, tangent: const Offset(0, -1));
  if (points.length == 1) return (position: points.first, tangent: const Offset(0, -1));
  final total = valleyPolylineLength(points);
  if (total < 1e-4) return (position: points.last, tangent: const Offset(0, -1));

  final targetDist = t.clamp(0.0, 1.0) * total;
  var acc = 0.0;
  for (var i = 1; i < points.length; i++) {
    final seg = points[i] - points[i - 1];
    final segLen = seg.distance;
    if (acc + segLen >= targetDist || i == points.length - 1) {
      final localT = segLen > 1e-4 ? ((targetDist - acc) / segLen).clamp(0.0, 1.0) : 1.0;
      return (
        position: Offset.lerp(points[i - 1], points[i], localT)!,
        tangent: segLen > 1e-4 ? seg / segLen : const Offset(0, -1),
      );
    }
    acc += segLen;
  }
  final lastSeg = points.last - points[points.length - 2];
  return (position: points.last, tangent: lastSeg / math.max(1e-4, lastSeg.distance));
}

Future<({ui.Image? walk, ui.Image? idle})> loadValleyHalilSprites() async {
  return (
    walk: await _decodeSprite('assets/world_25d/halil_walk_sheet.webp'),
    idle: await _decodeSprite('assets/world_25d/halil_idle_sheet.webp'),
  );
}

Future<ui.Image?> _decodeSprite(String assetPath) async {
  try {
    final data = await rootBundle.load(assetPath);
    final codec = await ui.instantiateImageCodec(data.buffer.asUint8List());
    final frame = await codec.getNextFrame();
    codec.dispose();
    return frame.image;
  } catch (_) {
    return null;
  }
}

/// Paints Halil walking along the valley cobblestone road and sitting comfortably
/// on a woven Urfa kilim with an open book beneath the target session's shady tree.
class ValleyHalilPainter extends CustomPainter {
  const ValleyHalilPainter({
    required this.walkSheet,
    required this.idleSheet,
    required this.position,
    required this.direction,
    required this.isWalking,
    required this.walkFrame,
    required this.sitProgress,
    required this.sitSpot,
    required this.facingRightWhenSeated,
    this.destinationRipple,
  });

  final ui.Image? walkSheet;
  final ui.Image? idleSheet;
  final Offset position;
  final HalilDirection direction;
  final bool isWalking;
  final int walkFrame;
  final double sitProgress;
  final Offset sitSpot;
  final bool facingRightWhenSeated;
  final Offset? destinationRipple;

  @override
  void paint(Canvas canvas, Size size) {
    if (destinationRipple != null) {
      canvas.drawCircle(
        destinationRipple!,
        11,
        Paint()
          ..color = const Color(0x99F3C65F)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.2,
      );
    }
    if (sitProgress > 0.05) {
      _paintKilimAndBook(canvas, sitSpot, sitProgress, facingRightWhenSeated);
    }

    const drawH = 76.0;
    const drawW = 76.0;
    final foot = Offset(position.dx, position.dy + sitProgress * 6.0);

    // Contact shadow
    canvas.drawOval(
      Rect.fromCenter(center: Offset(foot.dx, foot.dy + 1.5), width: 28.0, height: 10.0),
      Paint()..color = const Color(0x5518120B),
    );

    final sheet = isWalking ? walkSheet : (idleSheet ?? walkSheet);
    if (sheet == null) {
      canvas.drawCircle(
        Offset(foot.dx, foot.dy - 20.0),
        10.0,
        Paint()..color = const Color(0xFFD99A3B),
      );
      return;
    }

    final frameCount = isWalking ? 8 : 4;
    final safeFrame = walkFrame % frameCount;
    final src = spriteSourceRect(
      dir: direction,
      frameIndex: safeFrame,
      frameWidth: 160,
      frameHeight: 160,
    );
    final rowInfo = spriteRowFor(direction);

    final squatScaleY = 1.0 - 0.18 * sitProgress;
    final scaledH = drawH * squatScaleY;
    final anchorOffsetX = drawW * 0.5;
    final anchorOffsetY = scaledH * 0.79;

    canvas.save();
    canvas.translate(foot.dx, foot.dy);
    if (rowInfo.flipX) canvas.scale(-1.0, 1.0);
    final dst = Rect.fromLTWH(-anchorOffsetX, -anchorOffsetY, drawW, scaledH);
    canvas.drawImageRect(sheet, src, dst, Paint()..filterQuality = FilterQuality.medium);
    canvas.restore();
  }

  void _paintKilimAndBook(Canvas canvas, Offset spot, double alpha, bool faceRight) {
    final rugRect = Rect.fromCenter(center: spot + const Offset(0, 6), width: 38, height: 18);
    canvas.drawOval(
      rugRect,
      Paint()..color = const Color(0xFF9C3C2D).withValues(alpha: 0.90 * alpha),
    );
    canvas.drawOval(
      rugRect.deflate(3.0),
      Paint()
        ..color = const Color(0xFFE7B654).withValues(alpha: 0.85 * alpha)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );

    // Tiny open book beside Halil's lap in the shade
    final bookCenter = spot + Offset(faceRight ? 11.0 : -11.0, 4.0);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: bookCenter, width: 11, height: 7),
        const Radius.circular(1.5),
      ),
      Paint()..color = const Color(0xFFFAF1DC).withValues(alpha: alpha),
    );
    canvas.drawLine(
      Offset(bookCenter.dx, bookCenter.dy - 3.0),
      Offset(bookCenter.dx, bookCenter.dy + 3.0),
      Paint()..color = const Color(0xFF8C6B42).withValues(alpha: alpha)..strokeWidth = 1.0,
    );
  }

  @override
  bool shouldRepaint(covariant ValleyHalilPainter oldDelegate) {
    return oldDelegate.walkSheet != walkSheet ||
        oldDelegate.idleSheet != idleSheet ||
        oldDelegate.position != position ||
        oldDelegate.direction != direction ||
        oldDelegate.isWalking != isWalking ||
        oldDelegate.walkFrame != walkFrame ||
        oldDelegate.sitProgress != sitProgress ||
        oldDelegate.sitSpot != sitSpot ||
        oldDelegate.destinationRipple != destinationRipple;
  }
}
