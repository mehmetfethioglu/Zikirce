import 'dart:math' as math;

import 'package:flutter/material.dart';

enum ValleyTreeKind { pistachio, olive, cypress }

@immutable
class ValleyTreeSpot {
  const ValleyTreeSpot({
    required this.pos,
    required this.scale,
    required this.kind,
    this.hasThreeStars = false,
  });

  final Offset pos;
  final double scale;
  final ValleyTreeKind kind;
  final bool hasThreeStars;
}

/// Primary shady roadside tree beside session [index] where Halil can rest.
Offset primarySessionTreePos({
  required int index,
  required Offset nodeCenter,
  required double width,
}) {
  final placeLeft = nodeCenter.dx > width * 0.50;
  final dx = placeLeft
      ? (nodeCenter.dx - 86.0).clamp(30.0, width - 30.0)
      : (nodeCenter.dx + 86.0).clamp(30.0, width - 30.0);
  return Offset(dx, nodeCenter.dy - 14.0);
}

/// Shady spot directly beneath the tree for [targetIndex] (or Balıklıgöl if all 3★).
Offset halilSitSpotForTarget({
  required int targetIndex,
  required List<Offset> nodeCenters,
  required Offset summitCenter,
  required double width,
}) {
  if (nodeCenters.isEmpty || targetIndex >= nodeCenters.length) {
    return Offset(
      (summitCenter.dx - 88.0).clamp(32.0, width - 32.0),
      summitCenter.dy + 24.0,
    );
  }
  final idx = targetIndex.clamp(0, nodeCenters.length - 1);
  final nc = nodeCenters[idx];
  final tree = primarySessionTreePos(index: idx, nodeCenter: nc, width: width);
  final shiftTowardRoad = tree.dx < nc.dx ? 12.0 : -12.0;
  return Offset(
    (tree.dx + shiftTowardRoad).clamp(26.0, width - 26.0),
    tree.dy + 13.0,
  );
}

/// Builds 2–3 roadside trees flanking every session node plus framing trees around Balıklıgöl.
List<ValleyTreeSpot> buildValleyTreesForPath({
  required List<Offset> nodeCenters,
  required Offset summitCenter,
  required double width,
  Set<int> threeStarIndices = const {},
}) {
  final trees = <ValleyTreeSpot>[];
  const canopyKinds = [ValleyTreeKind.pistachio, ValleyTreeKind.olive];

  for (var i = 0; i < nodeCenters.length; i++) {
    final c = nodeCenters[i];
    final hasThree = threeStarIndices.contains(i);
    final primary = primarySessionTreePos(index: i, nodeCenter: c, width: width);
    trees.add(ValleyTreeSpot(
      pos: primary,
      scale: 1.06 + (i % 2) * 0.08,
      kind: canopyKinds[i % canopyKinds.length],
      hasThreeStars: hasThree,
    ));

    // Opposite-bank companion tree
    final oppOnLeft = primary.dx > c.dx;
    final oppSpace = oppOnLeft ? c.dx - 24.0 : width - 24.0 - c.dx;
    if (oppSpace >= 62.0) {
      final ox = oppOnLeft
          ? (c.dx - math.min(92.0, oppSpace * 0.75)).clamp(24.0, width - 24.0)
          : (c.dx + math.min(92.0, oppSpace * 0.75)).clamp(24.0, width - 24.0);
      trees.add(ValleyTreeSpot(
        pos: Offset(ox, c.dy + 12.0),
        scale: 0.90 + (i % 3) * 0.09,
        kind: ValleyTreeKind.values[(i + 1) % 3],
        hasThreeStars: hasThree,
      ));
    }

    // Outer valley grove tree where bank is wide
    final outerX = oppOnLeft
        ? (c.dx - 138.0).clamp(20.0, c.dx - 88.0)
        : (c.dx + 138.0).clamp(c.dx + 88.0, width - 20.0);
    if ((outerX - c.dx).abs() >= 86.0) {
      trees.add(ValleyTreeSpot(
        pos: Offset(outerX, c.dy - 36.0),
        scale: 1.02 + (i % 2) * 0.10,
        kind: ValleyTreeKind.values[(i + 2) % 3],
      ));
    }
  }

  // Twin cypresses + pistachio grove framing Balıklıgöl at the summit
  trees.addAll([
    ValleyTreeSpot(
      pos: Offset((summitCenter.dx - 108.0).clamp(22.0, width - 22.0), summitCenter.dy + 18.0),
      scale: 1.05,
      kind: ValleyTreeKind.cypress,
    ),
    ValleyTreeSpot(
      pos: Offset((summitCenter.dx + 108.0).clamp(22.0, width - 22.0), summitCenter.dy + 16.0),
      scale: 1.02,
      kind: ValleyTreeKind.cypress,
    ),
    ValleyTreeSpot(
      pos: Offset((summitCenter.dx - 126.0).clamp(22.0, width - 22.0), summitCenter.dy - 26.0),
      scale: 1.12,
      kind: ValleyTreeKind.pistachio,
    ),
    ValleyTreeSpot(
      pos: Offset((summitCenter.dx + 126.0).clamp(22.0, width - 22.0), summitCenter.dy - 28.0),
      scale: 1.10,
      kind: ValleyTreeKind.olive,
    ),
  ]);

  trees.sort((a, b) => a.pos.dy.compareTo(b.pos.dy));
  return trees;
}

/// Paints a 2.5D sculpted Şanlıurfa pistachio, olive, or cypress tree matching the top-right
/// sunlight and bottom-left ground shadows of the main town map.
void paintValleyTree(Canvas canvas, ValleyTreeSpot tree, {required bool isDark}) {
  final c = tree.pos;
  final s = tree.scale;

  canvas.save();
  canvas.translate(c.dx - 11.0 * s, c.dy + 5.0 * s);
  canvas.rotate(-0.34);
  canvas.drawOval(
    Rect.fromCenter(center: Offset.zero, width: 32.0 * s, height: 14.0 * s),
    Paint()..color = Color.fromRGBO(28, 38, 18, isDark ? 0.42 : 0.24),
  );
  canvas.restore();

  if (tree.kind == ValleyTreeKind.cypress) {
    _paintCypress(canvas, c, s, isDark);
  } else {
    _paintCanopyTree(canvas, c, s, tree.kind == ValleyTreeKind.olive, isDark);
  }

  if (tree.hasThreeStars) {
    final glints = [
      Offset(c.dx - 6.0 * s, c.dy - 23.0 * s),
      Offset(c.dx + 4.0 * s, c.dy - 28.0 * s),
      Offset(c.dx + 8.0 * s, c.dy - 18.0 * s),
    ];
    for (final g in glints) {
      canvas.drawCircle(g, 3.8 * s, Paint()..color = const Color(0x55F6D365));
      canvas.drawCircle(g, 1.9 * s, Paint()..color = const Color(0xFFFFE588));
    }
  }
}

void _paintCypress(Canvas canvas, Offset base, double s, bool isDark) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(base.dx, base.dy - 4.0 * s), width: 5.5 * s, height: 10.0 * s),
      const Radius.circular(2),
    ),
    Paint()..color = const Color(0xFF5D462E),
  );

  final tiers = [
    (dy: -14.0, rx: 10.0, ry: 12.0, col: isDark ? const Color(0xFF2D4722) : const Color(0xFF476B2B)),
    (dy: -25.0, rx: 8.5, ry: 11.5, col: isDark ? const Color(0xFF365529) : const Color(0xFF587F36)),
    (dy: -35.0, rx: 6.2, ry: 10.0, col: isDark ? const Color(0xFF426731) : const Color(0xFF6B9443)),
    (dy: -43.0, rx: 3.6, ry: 7.0, col: isDark ? const Color(0xFF517C3B) : const Color(0xFF83AB54)),
  ];
  for (final t in tiers) {
    canvas.drawOval(
      Rect.fromCenter(center: Offset(base.dx, base.dy + t.dy * s), width: t.rx * 2 * s, height: t.ry * 2 * s),
      Paint()..color = t.col,
    );
  }
}

void _paintCanopyTree(Canvas canvas, Offset base, double s, bool isOlive, bool isDark) {
  canvas.drawRRect(
    RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(base.dx, base.dy - 6.0 * s), width: 6.8 * s, height: 14.0 * s),
      const Radius.circular(3),
    ),
    Paint()..color = const Color(0xFF6A4E34),
  );

  final shadowCol = isDark
      ? const Color(0xFF284022)
      : (isOlive ? const Color(0xFF4C6834) : const Color(0xFF456626));
  final midCol = isDark
      ? const Color(0xFF395831)
      : (isOlive ? const Color(0xFF6E8D4F) : const Color(0xFF6A903B));
  final litCol = isDark
      ? const Color(0xFF4C7240)
      : (isOlive ? const Color(0xFF93AE6D) : const Color(0xFF93B656));

  canvas.drawCircle(Offset(base.dx - 7.5 * s, base.dy - 15.0 * s), 10.5 * s, Paint()..color = shadowCol);
  canvas.drawCircle(Offset(base.dx + 7.0 * s, base.dy - 15.5 * s), 10.0 * s, Paint()..color = midCol);
  canvas.drawCircle(Offset(base.dx - 1.5 * s, base.dy - 21.5 * s), 12.0 * s, Paint()..color = midCol);
  canvas.drawCircle(Offset(base.dx + 3.5 * s, base.dy - 24.5 * s), 9.2 * s, Paint()..color = litCol);
}
