import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'qibla_3d_math.dart';

abstract final class Qibla3DSculptPrimitives {
  static void addTaperedCylinder(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required QiblaVec3 start,
    required QiblaVec3 end,
    required double rStart,
    required double rEnd,
    required int segments,
    required Color baseColor,
    Color? strokeColor,
  }) {
    final axis = end - start;
    if (axis.length < 1e-5) return;
    final dir = axis.normalized();
    final ref =
        dir.z.abs() < 0.9 ? const QiblaVec3(0, 0, 1) : const QiblaVec3(0, 1, 0);
    final u = dir.cross(ref).normalized();
    final v = dir.cross(u).normalized();

    final bottomRing = <QiblaVec3>[];
    final topRing = <QiblaVec3>[];
    for (var i = 0; i < segments; i++) {
      final a = (i / segments) * 2.0 * math.pi;
      final radial = u * math.cos(a) + v * math.sin(a);
      bottomRing.add(start + radial * rStart);
      topRing.add(end + radial * rEnd);
    }

    _appendRingStrip(
      faces,
      project: project,
      lightDir: lightDir,
      bottomRing: bottomRing,
      topRing: topRing,
      segments: segments,
      bandColor: baseColor,
      strokeColor: strokeColor,
      strokeWidth: 0.45,
    );

    _appendRingCap(
      faces,
      project: project,
      lightDir: lightDir,
      ring: topRing,
      segments: segments,
      normal: dir,
      capColor: baseColor,
      strokeColor: strokeColor,
    );
  }

  /// Çok halkalı sürekli dikişsiz 3B kumaş / platform loft motoru (arka yüz elemeli).
  static void addSculptedLoft(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required QiblaVec3 center,
    required List<QiblaLoftRing> rings,
    int segments = 24,
    int pleatCount = 0,
    Color? topCapColor,
    Color? strokeColor,
    bool includeTopCap = true,
    double depthBias = 0.0,
  }) {
    if (rings.length < 2) return;
    final sampledRings = <List<QiblaVec3>>[];
    for (final ring in rings) {
      final pts = <QiblaVec3>[];
      for (var i = 0; i < segments; i++) {
        final a = (i / segments) * 2.0 * math.pi;
        final pleatWave = pleatCount > 0 ? math.cos(pleatCount * a) : 0.0;
        final rx = ring.rx + ring.pleatAmp * pleatWave;
        final ry = ring.ry + ring.pleatAmp * pleatWave;
        pts.add(
          QiblaVec3(
            center.x + rx * math.cos(a),
            center.y + ry * math.sin(a),
            center.z + ring.z,
          ),
        );
      }
      sampledRings.add(pts);
    }

    for (var r = 0; r < rings.length - 1; r++) {
      _appendRingStrip(
        faces,
        project: project,
        lightDir: lightDir,
        bottomRing: sampledRings[r],
        topRing: sampledRings[r + 1],
        segments: segments,
        bandColor: rings[r + 1].bandColor,
        strokeColor: strokeColor,
        strokeWidth: 0.55,
        depthBias: depthBias,
      );
    }

    if (includeTopCap) {
      _appendRingCap(
        faces,
        project: project,
        lightDir: lightDir,
        ring: sampledRings.last,
        segments: segments,
        normal: const QiblaVec3(0, 0, 1),
        capColor: topCapColor ?? rings.last.bandColor,
        strokeColor: strokeColor,
        depthBias: depthBias,
      );
    }
  }

  static void _appendRingStrip(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required List<QiblaVec3> bottomRing,
    required List<QiblaVec3> topRing,
    required int segments,
    required Color bandColor,
    required Color? strokeColor,
    required double strokeWidth,
    double depthBias = 0.0,
  }) {
    for (var i = 0; i < segments; i++) {
      final next = (i + 1) % segments;
      final a = bottomRing[i];
      final b = bottomRing[next];
      final c = topRing[next];
      final d = topRing[i];
      final pa = project(a, depthBias: depthBias);
      final pb = project(b, depthBias: depthBias);
      final pc = project(c, depthBias: depthBias);
      final pd = project(d, depthBias: depthBias);
      if (isQiblaBackface(pa.offset, pb.offset, pc.offset)) continue;
      final normal = (b - a).cross(d - a);
      final shaded = shadeQiblaColor(bandColor, normal, lightDir);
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

  static void _appendRingCap(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required List<QiblaVec3> ring,
    required int segments,
    required QiblaVec3 normal,
    required Color capColor,
    required Color? strokeColor,
    double depthBias = 0.0,
  }) {
    final capPts = <Offset>[];
    var depthSum = 0.0;
    for (final pt in ring) {
      final p = project(pt, depthBias: depthBias);
      capPts.add(p.offset);
      depthSum += p.depth;
    }
    final shaded = shadeQiblaColor(capColor, normal, lightDir);
    faces.add(
      QiblaFace3D(
        points: capPts,
        depth: depthSum / segments,
        fill: shaded,
        stroke: strokeColor ?? shaded,
        strokeWidth: 0.45,
      ),
    );
  }

  /// Arka yüz elemeli kısmi küre kabuğu.
  static void addSphereShell(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required QiblaVec3 center,
    required double radius,
    required double phiStart,
    required double phiEnd,
    required double thetaStart,
    required double thetaEnd,
    double yawOffsetRad = 0.0,
    required int stacks,
    required int slices,
    required Color baseColor,
  }) {
    QiblaVec3 spherePt(double phi, double theta) => QiblaVec3(
          center.x + radius * math.cos(phi) * math.cos(theta),
          center.y + radius * math.cos(phi) * math.sin(theta),
          center.z + radius * math.sin(phi),
        );

    for (var i = 0; i < stacks; i++) {
      final phi0 = phiStart + (i / stacks) * (phiEnd - phiStart);
      final phi1 = phiStart + ((i + 1) / stacks) * (phiEnd - phiStart);
      for (var j = 0; j < slices; j++) {
        final theta0 =
            thetaStart + (j / slices) * (thetaEnd - thetaStart) - yawOffsetRad;
        final theta1 = thetaStart +
            ((j + 1) / slices) * (thetaEnd - thetaStart) -
            yawOffsetRad;
        final p00 = spherePt(phi0, theta0);
        final p10 = spherePt(phi0, theta1);
        final p11 = spherePt(phi1, theta1);
        final p01 = spherePt(phi1, theta0);
        final s00 = project(p00);
        final s10 = project(p10);
        final s11 = project(p11);
        final s01 = project(p01);
        if (isQiblaBackface(s00.offset, s10.offset, s11.offset)) continue;
        final normal = ((p00 + p10 + p11 + p01) * 0.25 - center).normalized();
        final shaded = shadeQiblaColor(baseColor, normal, lightDir);
        faces.add(
          QiblaFace3D(
            points: <Offset>[s00.offset, s10.offset, s11.offset, s01.offset],
            depth: (s00.depth + s10.depth + s11.depth + s01.depth) * 0.25,
            fill: shaded,
            stroke: shaded,
            strokeWidth: 0.55,
          ),
        );
      }
    }
  }
}
