import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../world_25d/town_twilight_palette.dart';
import 'valley_tree_painter.dart';

/// Paints a candlelit Yol A twilight stone courtyard inside a Medrese with a
/// winding weathered cobblestone road leading up to the Balıklıgöl sanctuary plaza.
class SessionBoardBackdropPainter extends CustomPainter {
  const SessionBoardBackdropPainter({
    required this.palette,
    required this.isDark,
    required this.nodeCenters,
    required this.summitCenter,
    required this.lastUnlockedIndex,
    this.threeStarIndices = const {},
  });

  final AppPalette palette;
  final bool isDark;
  final List<Offset> nodeCenters;
  final Offset summitCenter;
  final int lastUnlockedIndex;
  final Set<int> threeStarIndices;

  @override
  void paint(Canvas canvas, Size size) {
    _paintTwilightCourtyard(canvas, size);
    _paintCobblestoneRoad(canvas, size);
    _paintNodeLanternGlows(canvas);

    final trees = buildValleyTreesForPath(
      nodeCenters: nodeCenters,
      summitCenter: summitCenter,
      width: size.width,
      threeStarIndices: threeStarIndices,
    );
    for (final tree in trees) {
      paintValleyTree(canvas, tree, isDark: true);
    }
  }

  void _paintTwilightCourtyard(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final courtyardShader = const LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: [
        TownTwilightPalette.courtyardTop,
        TownTwilightPalette.courtyardMid,
        TownTwilightPalette.courtyardBottom,
      ],
    ).createShader(fullRect);
    canvas.drawRect(fullRect, Paint()..shader = courtyardShader);

    // Subtle stone colonnade borders along left & right edges
    final leftWall = Path()..moveTo(0, 0);
    final rightWall = Path()..moveTo(size.width, 0);
    for (var y = 0.0; y <= size.height + 60; y += 90.0) {
      final wave = math.sin(y * 0.011) * 12.0;
      leftWall.lineTo(32.0 + wave, y);
      rightWall.lineTo(size.width - 32.0 + wave, y);
    }
    leftWall..lineTo(0, size.height)..close();
    rightWall..lineTo(size.width, size.height)..close();

    final wallPaint = Paint()..color = const Color(0x440B171B);
    canvas.drawPath(leftWall, wallPaint);
    canvas.drawPath(rightWall, wallPaint);

    // Soft twilight ambient pools across the courtyard floor
    final moonPaint = Paint()..color = const Color(0x144FB09C);
    for (var y = 140.0; y < size.height; y += 260.0) {
      final cx = size.width * (y % 520 < 260 ? 0.36 : 0.64);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, y), width: size.width * 0.65, height: 110),
        moonPaint,
      );
    }

    // Subtle courtyard stone joints & twilight moss flecks
    final fleckPaint = Paint()
      ..color = const Color(0x384FB09C)
      ..strokeWidth = 1.5
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row * 82.0 < size.height; row++) {
      final py = row * 82.0 + 36.0;
      final px = ((row * 97 + 41) % 78 + 11) * size.width / 100.0;
      canvas.drawLine(Offset(px, py), Offset(px - 3, py - 4), fleckPaint);
      canvas.drawLine(Offset(px, py), Offset(px + 3, py - 5), fleckPaint);
    }
  }

  void _paintNodeLanternGlows(Canvas canvas) {
    final limit = math.min(lastUnlockedIndex, nodeCenters.length - 1);
    for (var i = 0; i <= limit; i++) {
      final c = nodeCenters[i];
      final isActive = i == lastUnlockedIndex;
      final radius = isActive ? 86.0 : 62.0;
      final glowColor = isActive ? TownTwilightPalette.gold : TownTwilightPalette.emeraldGlow;
      final alpha = isActive ? 0.24 : 0.14;
      canvas.drawCircle(
        c,
        radius,
        Paint()
          ..shader = RadialGradient(
            colors: [
              glowColor.withValues(alpha: alpha),
              Colors.transparent,
            ],
          ).createShader(Rect.fromCircle(center: c, radius: radius)),
      );
    }

    canvas.drawCircle(
      summitCenter,
      118.0,
      Paint()
        ..shader = RadialGradient(
          colors: [
            TownTwilightPalette.emeraldGlow.withValues(alpha: 0.22),
            TownTwilightPalette.gold.withValues(alpha: 0.08),
            Colors.transparent,
          ],
          stops: const [0.0, 0.52, 1.0],
        ).createShader(Rect.fromCircle(center: summitCenter, radius: 118.0)),
    );
  }

  void _paintCobblestoneRoad(Canvas canvas, Size size) {
    final anchors = <Offset>[
      if (nodeCenters.isNotEmpty) Offset(nodeCenters.first.dx, size.height + 28.0),
      ...nodeCenters,
      summitCenter,
    ];
    if (anchors.length < 2) return;

    final roadPath = _buildSmoothRoadPath(anchors);

    canvas.save();
    canvas.translate(-4.0, 6.0);
    canvas.drawPath(
      roadPath,
      Paint()
        ..color = const Color(0x55081317)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 72.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    canvas.drawPath(
      roadPath,
      Paint()
        ..color = const Color(0xFF283E45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 66.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    canvas.drawPath(
      roadPath,
      Paint()
        ..color = const Color(0xFF3E5056)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 54.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    _paintSummitPlaza(canvas);

    final unlockedLimitY = (lastUnlockedIndex >= 0 && lastUnlockedIndex < nodeCenters.length)
        ? nodeCenters[lastUnlockedIndex].dy - 24.0
        : size.height;

    final metrics = roadPath.computeMetrics();
    var idx = 0;
    for (final metric in metrics) {
      for (var d = 10.0; d < metric.length - 10.0; d += 18.0) {
        final tangent = metric.getTangentForOffset(d);
        if (tangent == null) continue;
        final isUnlockedSeg = tangent.position.dy >= unlockedLimitY;
        _paintCobbleCluster(canvas, tangent, idx++, isUnlockedSeg);
      }
    }
  }

  void _paintSummitPlaza(Canvas canvas) {
    final plazaShadow = Rect.fromCenter(
      center: summitCenter + const Offset(-3, 7),
      width: 176,
      height: 106,
    );
    final plazaOuter = Rect.fromCenter(center: summitCenter, width: 172, height: 102);
    final plazaInner = Rect.fromCenter(center: summitCenter, width: 154, height: 88);

    canvas.drawOval(plazaShadow, Paint()..color = const Color(0x55081317));
    canvas.drawOval(plazaOuter, Paint()..color = const Color(0xFF334B52));
    canvas.drawOval(plazaInner, Paint()..color = const Color(0xFF5A564B));
    canvas.drawOval(
      plazaInner,
      Paint()
        ..color = TownTwilightPalette.gold.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _paintCobbleCluster(
    Canvas canvas,
    ui.Tangent tangent,
    int index,
    bool isUnlockedSeg,
  ) {
    final p = tangent.position;
    final dir = tangent.vector;
    final len = dir.distance;
    if (len < 1e-4) return;
    final perp = Offset(-dir.dy / len, dir.dx / len);

    final lateralOffsets = index.isEven ? const [-13.0, 2.0, 15.0] : const [-8.0, 9.0];
    final stoneLight = isUnlockedSeg ? const Color(0xFFB5A17D) : const Color(0xFF56676D);
    final stoneRim = isUnlockedSeg ? const Color(0xFF5E5341) : const Color(0xFF2D3B40);

    for (var j = 0; j < lateralOffsets.length; j++) {
      final jitter = ((index * 17 + j * 13) % 5 - 2) * 1.4;
      final c = p + perp * (lateralOffsets[j] + jitter);
      final rx = 6.2 + ((index + j) % 3) * 1.2;
      final ry = 4.2 + ((index + j) % 2) * 0.9;

      canvas.drawOval(
        Rect.fromCenter(center: c + const Offset(-1.2, 2.2), width: rx * 2, height: ry * 2),
        Paint()..color = stoneRim,
      );
      canvas.drawOval(
        Rect.fromCenter(center: c, width: rx * 2, height: ry * 2),
        Paint()..color = stoneLight,
      );
    }
  }

  Path _buildSmoothRoadPath(List<Offset> pts) {
    final path = Path()..moveTo(pts.first.dx, pts.first.dy);
    for (var i = 0; i < pts.length - 1; i++) {
      final p0 = pts[i];
      final p1 = pts[i + 1];
      final midY = (p0.dy + p1.dy) * 0.5;
      path.cubicTo(p0.dx, midY, p1.dx, midY, p1.dx, p1.dy);
    }
    return path;
  }

  @override
  bool shouldRepaint(covariant SessionBoardBackdropPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.isDark != isDark ||
        oldDelegate.lastUnlockedIndex != lastUnlockedIndex ||
        oldDelegate.summitCenter != summitCenter ||
        oldDelegate.threeStarIndices.length != threeStarIndices.length ||
        oldDelegate.nodeCenters.length != nodeCenters.length;
  }
}
