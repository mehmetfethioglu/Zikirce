import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import 'valley_tree_painter.dart';

/// Paints a sunlit 2.5D Şanlıurfa/Harran green valley with valley-side slopes,
/// a winding 3D cobblestone road connecting every session node up to the Balıklıgöl
/// limestone plaza, and sculpted roadside pistachio, olive, and cypress trees.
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
    _paintGreenValley(canvas, size);
    _paintCobblestoneRoad(canvas, size);

    final trees = buildValleyTreesForPath(
      nodeCenters: nodeCenters,
      summitCenter: summitCenter,
      width: size.width,
      threeStarIndices: threeStarIndices,
    );
    for (final tree in trees) {
      paintValleyTree(canvas, tree, isDark: isDark);
    }
  }

  void _paintGreenValley(Canvas canvas, Size size) {
    final fullRect = Offset.zero & size;
    final valleyShader = LinearGradient(
      begin: Alignment.topCenter,
      end: Alignment.bottomCenter,
      colors: isDark
          ? const [Color(0xFF1F2F21), Color(0xFF283A2A), Color(0xFF223123)]
          : const [Color(0xFF9EB171), Color(0xFFAEBE83), Color(0xFFA4B579)],
    ).createShader(fullRect);
    canvas.drawRect(fullRect, Paint()..shader = valleyShader);

    // Subtle darker undulating valley-side slopes along left & right edges
    final leftSlope = Path()..moveTo(0, 0);
    final rightSlope = Path()..moveTo(size.width, 0);
    for (var y = 0.0; y <= size.height + 60; y += 90.0) {
      final wave = math.sin(y * 0.011) * 14.0;
      leftSlope.lineTo(34.0 + wave, y);
      rightSlope.lineTo(size.width - 34.0 + wave, y);
    }
    leftSlope..lineTo(0, size.height)..close();
    rightSlope..lineTo(size.width, size.height)..close();

    final slopeColor = isDark ? const Color(0x44131E15) : const Color(0x337D914E);
    canvas.drawPath(leftSlope, Paint()..color = slopeColor);
    canvas.drawPath(rightSlope, Paint()..color = slopeColor);

    // Subtle warm sunlit patches across the meadow
    final sunColor = isDark ? const Color(0x149CC075) : const Color(0x28F6E8AE);
    for (var y = 140.0; y < size.height; y += 260.0) {
      final cx = size.width * (y % 520 < 260 ? 0.36 : 0.64);
      canvas.drawOval(
        Rect.fromCenter(center: Offset(cx, y), width: size.width * 0.65, height: 110),
        Paint()..color = sunColor,
      );
    }

    // Small meadow grass tufts along the valley floor
    final tuftPaint = Paint()
      ..color = isDark ? const Color(0x554B6E39) : const Color(0x556D8542)
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;
    for (var row = 0; row * 82.0 < size.height; row++) {
      final py = row * 82.0 + 36.0;
      final px = ((row * 97 + 41) % 78 + 11) * size.width / 100.0;
      canvas.drawLine(Offset(px, py), Offset(px - 3, py - 5), tuftPaint);
      canvas.drawLine(Offset(px, py), Offset(px + 3, py - 6), tuftPaint);
    }
  }

  void _paintCobblestoneRoad(Canvas canvas, Size size) {
    final anchors = <Offset>[
      if (nodeCenters.isNotEmpty) Offset(nodeCenters.first.dx, size.height + 28.0),
      ...nodeCenters,
      summitCenter,
    ];
    if (anchors.length < 2) return;

    final roadPath = _buildSmoothRoadPath(anchors);

    // 1. Soft 3D elevation drop shadow under road
    canvas.save();
    canvas.translate(-4.0, 6.0);
    canvas.drawPath(
      roadPath,
      Paint()
        ..color = Color.fromRGBO(28, 36, 18, isDark ? 0.36 : 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 72.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );
    canvas.restore();

    // 2. Outer weathered limestone curb
    canvas.drawPath(
      roadPath,
      Paint()
        ..color = isDark ? const Color(0xFF5C5446) : const Color(0xFFB5A488)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 66.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 3. Sandy mortar bed matching town_map.webp road
    canvas.drawPath(
      roadPath,
      Paint()
        ..color = isDark ? const Color(0xFF776C59) : const Color(0xFFD8C6A7)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 54.0
        ..strokeCap = StrokeCap.round
        ..strokeJoin = StrokeJoin.round,
    );

    // 4. Circular sanctuary limestone plaza beneath Balıklıgöl at the summit
    _paintSummitPlaza(canvas);

    // 5. Individual 3D cobblestone pavers sampled along the spline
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

    canvas.drawOval(plazaShadow, Paint()..color = const Color(0x331E2614));
    canvas.drawOval(
      plazaOuter,
      Paint()..color = isDark ? const Color(0xFF665E50) : const Color(0xFFC5B496),
    );
    canvas.drawOval(
      plazaInner,
      Paint()..color = isDark ? const Color(0xFF817663) : const Color(0xFFE4D5B8),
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
    final stoneLight = isUnlockedSeg
        ? (isDark ? const Color(0xFF9E9077) : const Color(0xFFEFE1C4))
        : (isDark ? const Color(0xFF817767) : const Color(0xFFD5C7AD));
    final stoneRim = isDark ? const Color(0xFF534A3C) : const Color(0xFFAA997D);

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
