import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'town_map_data.dart';

/// Computes the projected rect of `town_map.webp` inside [stageSize].
/// On portrait phones, frames the 1:2 portrait render edge-to-edge vertically
/// with minimal horizontal overscan so all 25 landmarks fit without panning.
Rect computeTownRect(Size stageSize, double mapAspect) {
  if (stageSize.width <= 0 || stageSize.height <= 0 || mapAspect <= 0) {
    return Rect.zero;
  }
  if (stageSize.width / stageSize.height < mapAspect) {
    final townW = stageSize.width * 1.06;
    final townH = townW / mapAspect;
    final left = (stageSize.width - townW) * 0.5;
    final top = (stageSize.height - townH) * 0.50;
    return Rect.fromLTWH(left, top, townW, townH);
  }
  final townH = stageSize.height;
  final townW = townH * mapAspect;
  final left = (stageSize.width - townW) * 0.5;
  return Rect.fromLTWH(left, 0.0, townW, townH);
}

Offset normToStage(Offset norm, Rect townRect) => Offset(
      townRect.left + norm.dx * townRect.width,
      townRect.top + norm.dy * townRect.height,
    );

Offset stageToNorm(Offset stagePos, Rect townRect) => Offset(
      ((stagePos.dx - townRect.left) / math.max(1.0, townRect.width)).clamp(0.0, 1.0),
      ((stagePos.dy - townRect.top) / math.max(1.0, townRect.height)).clamp(0.0, 1.0),
    );

/// Clamps [matrix] so the stage always covers 100% of the viewport with zero
/// exposed margin (prevents vertical upward drift on drag).
Matrix4 clampTownMatrix(
  Matrix4 matrix, {
  required double viewportW,
  required double viewportH,
  required double mapW,
  required double mapH,
}) {
  final scale = matrix.getMaxScaleOnAxis().clamp(1.0, 3.2);
  final minTx = math.min(0.0, viewportW - mapW * scale);
  final minTy = math.min(0.0, viewportH - mapH * scale);
  final tx = matrix.storage[12].clamp(minTx, 0.0);
  final ty = matrix.storage[13].clamp(minTy, 0.0);

  final clamped = Matrix4.diagonal3Values(scale, scale, 1.0);
  clamped.setTranslationRaw(tx, ty, 0.0);
  return clamped;
}

/// Computes initial camera transform at scale 1.0 centered on the stage.
Matrix4 computeCenteredTownMatrix({
  required double viewportW,
  required double viewportH,
  required double mapW,
  required double mapH,
  double topSafeInset = 0.0,
}) {
  const scale = 1.0;
  final tx = viewportW * 0.5 - (mapW * 0.50) * scale;
  final ty = viewportH * 0.5 - (mapH * 0.50) * scale;

  final m = Matrix4.diagonal3Values(scale, scale, 1.0);
  m.setTranslationRaw(tx, ty, 0.0);
  return clampTownMatrix(
    m,
    viewportW: viewportW,
    viewportH: viewportH,
    mapW: mapW,
    mapH: mapH,
  );
}

/// Computes a clamped camera matrix zoomed at [scale] focused on [normPoint].
Matrix4 computeFocusOnPointMatrix({
  required Offset normPoint,
  required double scale,
  required double viewportW,
  required double viewportH,
  required double mapW,
  required double mapH,
  Rect? townRect,
  double viewportAnchorY = 0.54,
}) {
  final rect = townRect ?? Rect.fromLTWH(0, 0, mapW, mapH);
  final stagePt = normToStage(normPoint, rect);
  final clampedScale = scale.clamp(1.0, 3.2);
  final tx = viewportW * 0.5 - stagePt.dx * clampedScale;
  final ty = viewportH * viewportAnchorY - stagePt.dy * clampedScale;

  final m = Matrix4.diagonal3Values(clampedScale, clampedScale, 1.0);
  m.setTranslationRaw(tx, ty, 0.0);
  return clampTownMatrix(
    m,
    viewportW: viewportW,
    viewportH: viewportH,
    mapW: mapW,
    mapH: mapH,
  );
}

/// Smoothly zooms from [startMatrix] to [targetScale] while keeping [halilNorm]
/// centered in the playable viewport and strictly clamped inside stage bounds.
Matrix4 lerpTownCameraToFollow({
  required Matrix4 startMatrix,
  required Offset halilNorm,
  required double zoomT,
  required double targetScale,
  required double viewportW,
  required double viewportH,
  required double mapW,
  required double mapH,
  Rect? townRect,
  double viewportAnchorY = 0.54,
}) {
  final t = zoomT.clamp(0.0, 1.0);
  final startScale = startMatrix.getMaxScaleOnAxis().clamp(1.0, 3.2);
  final scale = startScale + (targetScale.clamp(1.0, 3.2) - startScale) * t;
  final target = computeFocusOnPointMatrix(
    normPoint: halilNorm,
    scale: scale,
    viewportW: viewportW,
    viewportH: viewportH,
    mapW: mapW,
    mapH: mapH,
    townRect: townRect,
    viewportAnchorY: viewportAnchorY,
  );
  final tx = startMatrix.storage[12] + (target.storage[12] - startMatrix.storage[12]) * t;
  final ty = startMatrix.storage[13] + (target.storage[13] - startMatrix.storage[13]) * t;

  final m = Matrix4.diagonal3Values(scale, scale, 1.0);
  m.setTranslationRaw(tx, ty, 0.0);
  return clampTownMatrix(
    m,
    viewportW: viewportW,
    viewportH: viewportH,
    mapW: mapW,
    mapH: mapH,
  );
}

/// Linearly interpolates between two camera matrices [start] and [end] with bounds clamping.
Matrix4 interpolateTownMatrix(
  Matrix4 start,
  Matrix4 end,
  double t, {
  required double viewportW,
  required double viewportH,
  required double mapW,
  required double mapH,
}) {
  final s0 = start.getMaxScaleOnAxis();
  final s1 = end.getMaxScaleOnAxis();
  final s = s0 + (s1 - s0) * t;
  final tx = start.storage[12] + (end.storage[12] - start.storage[12]) * t;
  final ty = start.storage[13] + (end.storage[13] - start.storage[13]) * t;
  final m = Matrix4.diagonal3Values(s, s, 1.0)..setTranslationRaw(tx, ty, 0.0);
  return clampTownMatrix(
    m,
    viewportW: viewportW,
    viewportH: viewportH,
    mapW: mapW,
    mapH: mapH,
  );
}

/// Returns updated camera matrix if [halilNorm] walks near viewport margins.
Matrix4? followHalilInViewport({
  required Matrix4 current,
  required Offset halilNorm,
  required double viewportW,
  required double viewportH,
  required double mapW,
  required double mapH,
  Rect? townRect,
}) {
  final scale = current.getMaxScaleOnAxis();
  if (scale <= 0.01) return null;
  final rect = townRect ?? Rect.fromLTWH(0, 0, mapW, mapH);
  final stagePt = normToStage(halilNorm, rect);
  final tx = current.storage[12];
  final ty = current.storage[13];

  final sx = stagePt.dx * scale + tx;
  final sy = stagePt.dy * scale + ty;

  final marginX = viewportW * 0.24;
  final marginTop = viewportH * 0.26;
  final marginBot = viewportH * 0.28;

  var dx = 0.0;
  var dy = 0.0;
  if (sx < marginX) dx = marginX - sx;
  if (sx > viewportW - marginX) dx = (viewportW - marginX) - sx;
  if (sy < marginTop) dy = marginTop - sy;
  if (sy > viewportH - marginBot) dy = (viewportH - marginBot) - sy;

  if (dx.abs() < 1.0 && dy.abs() < 1.0) return null;

  final next = Matrix4.copy(current);
  next.storage[12] = tx + dx;
  next.storage[13] = ty + dy;
  return clampTownMatrix(
    next,
    viewportW: viewportW,
    viewportH: viewportH,
    mapW: mapW,
    mapH: mapH,
  );
}

/// Computes natural, unhurried walking duration in milliseconds for [routeLength].
int computeWalkDurationMs(double routeLength) {
  return (750 + routeLength * 3600).round().clamp(900, 4200);
}

/// Ensures Halil stands cleanly visible in front of foreground occluders when idle at a door.
Offset visibleDoorPosition(
  TownBuildingAnchor anchor,
  List<TownOccluder> occluders,
) {
  final targetOccId = anchor.occluderId ?? anchor.id;
  for (final occ in occluders) {
    if (occ.id == targetOccId) {
      return Offset(anchor.doorU, math.max(anchor.doorV, occ.sortV + 0.008));
    }
  }
  return anchor.doorOffset;
}

/// Returns the best matching landmark in [landmarks] whose [hitRadius] contains [tapNorm].
TownBuildingAnchor? findTappedLandmark({
  required Offset tapNorm,
  required List<TownBuildingAnchor> landmarks,
}) {
  TownBuildingAnchor? best;
  var bestScore = double.infinity;
  for (final b in landmarks) {
    final d = (b.baseOffset - tapNorm).distance;
    if (d <= b.hitRadius) {
      final score = d / math.max(0.001, b.hitRadius);
      if (score < bestScore) {
        bestScore = score;
        best = b;
      }
    }
  }
  return best;
}
