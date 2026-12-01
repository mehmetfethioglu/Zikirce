import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'qibla_3d_math.dart';

abstract final class Qibla3DMeshPrimitives {
  static void addFlatQuad(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required List<QiblaVec3> corners,
    required Color color,
    Color? stroke,
    double depthBias = 0.0,
    double? depthOverride,
    bool cullBackface = false,
  }) {
    final normal = (corners[1] - corners[0]).cross(corners[2] - corners[0]);
    final pts = <Offset>[];
    var depthSum = 0.0;
    for (final c in corners) {
      final p = project(c, depthBias: depthBias);
      pts.add(p.offset);
      depthSum += p.depth;
    }
    if (cullBackface &&
        pts.length >= 3 &&
        isQiblaBackface(pts[0], pts[1], pts[2])) {
      return;
    }
    final shaded = shadeQiblaColor(color, normal, lightDir);
    faces.add(
      QiblaFace3D(
        points: pts,
        depth: depthOverride ?? (depthSum / corners.length),
        fill: shaded,
        stroke: stroke ?? shaded,
      ),
    );
  }

  static void addFlatTriangle(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required QiblaVec3 a,
    required QiblaVec3 b,
    required QiblaVec3 c,
    required Color color,
    Color? stroke,
    double depthBias = 0.0,
    double? depthOverride,
  }) {
    final normal = (b - a).cross(c - a);
    final pa = project(a, depthBias: depthBias);
    final pb = project(b, depthBias: depthBias);
    final pc = project(c, depthBias: depthBias);
    final shaded = shadeQiblaColor(color, normal, lightDir);
    faces.add(
      QiblaFace3D(
        points: <Offset>[pa.offset, pb.offset, pc.offset],
        depth: depthOverride ?? ((pa.depth + pb.depth + pc.depth) / 3.0),
        fill: shaded,
        stroke: stroke ?? shaded,
      ),
    );
  }

  static void addFlatDisc(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 center,
    required double rx,
    required double ry,
    required int segments,
    required Color color,
    double depthBias = 0.0,
    double? depthOverride,
  }) {
    final pts = <Offset>[];
    var depthSum = 0.0;
    for (var i = 0; i < segments; i++) {
      final a = (i / segments) * 2.0 * math.pi;
      final p = project(
        QiblaVec3(
          center.x + rx * math.cos(a),
          center.y + ry * math.sin(a),
          center.z,
        ),
        depthBias: depthBias,
      );
      pts.add(p.offset);
      depthSum += p.depth;
    }
    faces.add(
      QiblaFace3D(
        points: pts,
        depth: depthOverride ?? (depthSum / segments),
        fill: color,
      ),
    );
  }

  static void addOrientedBox(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required QiblaVec3 center,
    required QiblaVec3 halfSize,
    required double yawRad,
    required Color baseColor,
    Color? strokeColor,
    double strokeWidth = 0.55,
    double depthBias = 0.0,
  }) {
    final cosY = math.cos(yawRad);
    final sinY = math.sin(yawRad);
    QiblaVec3 toWorld(double lx, double ly, double lz) => QiblaVec3(
          center.x + lx * cosY + ly * sinY,
          center.y - lx * sinY + ly * cosY,
          center.z + lz,
        );

    final hx = halfSize.x;
    final hy = halfSize.y;
    final hz = halfSize.z;
    final v = <QiblaVec3>[
      toWorld(-hx, -hy, -hz),
      toWorld(hx, -hy, -hz),
      toWorld(hx, hy, -hz),
      toWorld(-hx, hy, -hz),
      toWorld(-hx, -hy, hz),
      toWorld(hx, -hy, hz),
      toWorld(hx, hy, hz),
      toWorld(-hx, hy, hz),
    ];

    const quads = <List<int>>[
      <int>[4, 5, 6, 7],
      <int>[0, 1, 5, 4],
      <int>[2, 3, 7, 6],
      <int>[1, 2, 6, 5],
      <int>[3, 0, 4, 7],
    ];

    for (final q in quads) {
      final a = v[q[0]];
      final b = v[q[1]];
      final c = v[q[2]];
      final d = v[q[3]];
      final normal = (b - a).cross(c - a);
      final pa = project(a, depthBias: depthBias);
      final pb = project(b, depthBias: depthBias);
      final pc = project(c, depthBias: depthBias);
      final pd = project(d, depthBias: depthBias);
      if (isQiblaBackface(pa.offset, pb.offset, pc.offset)) continue;
      final shaded = shadeQiblaColor(baseColor, normal, lightDir);
      faces.add(
        QiblaFace3D(
          points: <Offset>[pa.offset, pb.offset, pc.offset, pd.offset],
          depth: (pa.depth + pb.depth + pc.depth + pd.depth) * 0.25,
          fill: shaded,
          stroke: strokeColor ?? shaded,
          strokeWidth: strokeWidth,
        ),
      );
    }
  }
}
