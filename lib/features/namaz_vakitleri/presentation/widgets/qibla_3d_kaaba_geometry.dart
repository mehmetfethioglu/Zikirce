import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'qibla_3d_math.dart';
import 'qibla_3d_primitives.dart';
import 'qibla_3d_sculpt_primitives.dart';

abstract final class Qibla3DKaabaGeometry {
  static void appendKaabaSanctuaryFaces(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required double relKaabaRad,
    required double alignedGlow,
    required bool isLockedVisual,
    required bool isDark,
    required Color goldColor,
  }) {
    final kx = Qibla3DProjection.kaabaRadius * math.sin(relKaabaRad);
    final ky = Qibla3DProjection.kaabaRadius * math.cos(relKaabaRad);
    final cosK = math.cos(relKaabaRad);
    final sinK = math.sin(relKaabaRad);

    QiblaVec3 localToKaaba(double lx, double ly, double lz) => QiblaVec3(
          kx + lx * cosK + ly * sinK,
          ky - lx * sinK + ly * cosK,
          lz,
        );

    final marbleLight =
        isDark ? const Color(0xFFE4E0D8) : const Color(0xFFF6F2E9);
    final marbleTrim = goldColor.withValues(alpha: 0.45);

    _appendMatafHatimShadervan(
      faces,
      project: project,
      lightDir: lightDir,
      kx: kx,
      ky: ky,
      relKaabaRad: relKaabaRad,
      localToKaaba: localToKaaba,
      marbleLight: marbleLight,
      marbleTrim: marbleTrim,
      goldColor: goldColor,
    );
    _appendKaabaCubeAndGate(
      faces,
      project: project,
      lightDir: lightDir,
      relKaabaRad: relKaabaRad,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
      goldColor: goldColor,
      localToKaaba: localToKaaba,
    );
    _appendHajarAndMaqam(
      faces,
      project: project,
      lightDir: lightDir,
      relKaabaRad: relKaabaRad,
      marbleLight: marbleLight,
      marbleTrim: marbleTrim,
      localToKaaba: localToKaaba,
    );
  }

  static void _appendMatafHatimShadervan(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required double kx,
    required double ky,
    required double relKaabaRad,
    required QiblaVec3 Function(double, double, double) localToKaaba,
    required Color marbleLight,
    required Color marbleTrim,
    required Color goldColor,
  }) {
    Qibla3DSculptPrimitives.addSculptedLoft(
      faces,
      project: project,
      lightDir: lightDir,
      center: QiblaVec3(kx, ky, 0.0),
      segments: 16,
      depthBias: 0.03,
      includeTopCap: true,
      rings: <QiblaLoftRing>[
        QiblaLoftRing(z: 0.000, rx: 0.46, ry: 0.46, bandColor: marbleLight),
        QiblaLoftRing(z: 0.036, rx: 0.44, ry: 0.44, bandColor: marbleLight),
      ],
      topCapColor: marbleLight,
      strokeColor: marbleTrim,
    );

    const hatimSegs = 7;
    for (var i = 0; i < hatimSegs; i++) {
      final a = math.pi * 0.62 + (i / (hatimSegs - 1)) * (math.pi * 0.76);
      final hx = 0.37 * math.cos(a) - 0.04;
      final hy = 0.37 * math.sin(a);
      Qibla3DMeshPrimitives.addOrientedBox(
        faces,
        project: project,
        lightDir: lightDir,
        center: localToKaaba(hx, hy, 0.068),
        halfSize: const QiblaVec3(0.030, 0.042, 0.032),
        yawRad: relKaabaRad + a,
        baseColor: marbleLight,
        strokeColor: goldColor.withValues(alpha: 0.35),
      );
    }

    Qibla3DMeshPrimitives.addOrientedBox(
      faces,
      project: project,
      lightDir: lightDir,
      center: localToKaaba(0.0, 0.0, 0.071),
      halfSize: const QiblaVec3(0.312, 0.312, 0.035),
      yawRad: relKaabaRad,
      baseColor: marbleLight,
      strokeColor: marbleTrim,
    );
  }

  static void _appendKaabaCubeAndGate(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required double relKaabaRad,
    required double alignedGlow,
    required bool isLockedVisual,
    required Color goldColor,
    required QiblaVec3 Function(double, double, double) localToKaaba,
  }) {
    final stoneColor =
        isLockedVisual ? const Color(0xFF1A1E26) : const Color(0xFF14171D);
    final edgeStroke = Color.lerp(
      goldColor.withValues(alpha: 0.45),
      const Color(0xFFFFE599).withValues(alpha: 0.85),
      alignedGlow,
    )!;
    Qibla3DMeshPrimitives.addOrientedBox(
      faces,
      project: project,
      lightDir: lightDir,
      center: localToKaaba(0.0, 0.0, 0.446),
      halfSize: const QiblaVec3(0.285, 0.285, 0.340),
      yawRad: relKaabaRad,
      baseColor: stoneColor,
      strokeColor: edgeStroke,
      strokeWidth: 0.8,
    );
    final frontDepth = project(localToKaaba(0.0, -0.285, 0.446)).depth;

    Qibla3DMeshPrimitives.addOrientedBox(
      faces,
      project: project,
      lightDir: lightDir,
      center: localToKaaba(0.0, 0.0, 0.600),
      halfSize: const QiblaVec3(0.292, 0.292, 0.036),
      yawRad: relKaabaRad,
      baseColor: const Color(0xFFE5B84B),
      strokeColor: const Color(0xFFFFE8A3).withValues(alpha: 0.78),
      depthBias: -0.02,
    );
    Qibla3DMeshPrimitives.addFlatQuad(
      faces,
      project: project,
      lightDir: lightDir,
      corners: <QiblaVec3>[
        localToKaaba(0.015, -0.289, 0.215),
        localToKaaba(0.125, -0.289, 0.215),
        localToKaaba(0.125, -0.289, 0.475),
        localToKaaba(0.015, -0.289, 0.475),
      ],
      color: const Color(0xFFF3C65F),
      stroke: const Color(0xFFFFF4C2),
      depthOverride: frontDepth - 0.018,
      cullBackface: true,
    );
    Qibla3DMeshPrimitives.addFlatQuad(
      faces,
      project: project,
      lightDir: lightDir,
      corners: <QiblaVec3>[
        localToKaaba(0.032, -0.292, 0.235),
        localToKaaba(0.108, -0.292, 0.235),
        localToKaaba(0.108, -0.292, 0.455),
        localToKaaba(0.032, -0.292, 0.455),
      ],
      color: const Color(0xFFD99E30),
      stroke: const Color(0xFFFFF1B8),
      depthOverride: frontDepth - 0.024,
      cullBackface: true,
    );
    for (final mx in const <double>[-0.14, 0.14]) {
      Qibla3DMeshPrimitives.addFlatQuad(
        faces,
        project: project,
        lightDir: lightDir,
        corners: <QiblaVec3>[
          localToKaaba(mx - 0.022, -0.290, 0.500),
          localToKaaba(mx + 0.022, -0.290, 0.500),
          localToKaaba(mx + 0.022, -0.290, 0.535),
          localToKaaba(mx - 0.022, -0.290, 0.535),
        ],
        color: const Color(0xFFE5B84B),
        stroke: const Color(0xFFFFE8A3).withValues(alpha: 0.75),
        depthOverride: frontDepth - 0.018,
        cullBackface: true,
      );
    }
  }

  static void _appendHajarAndMaqam(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required double relKaabaRad,
    required Color marbleLight,
    required Color marbleTrim,
    required QiblaVec3 Function(double, double, double) localToKaaba,
  }) {
    Qibla3DMeshPrimitives.addOrientedBox(
      faces,
      project: project,
      lightDir: lightDir,
      center: localToKaaba(0.285, -0.285, 0.255),
      halfSize: const QiblaVec3(0.022, 0.022, 0.042),
      yawRad: relKaabaRad,
      baseColor: const Color(0xFFD9E2EC),
      strokeColor: const Color(0xFF94A3B8),
      depthBias: -0.15,
    );
    Qibla3DSculptPrimitives.addTaperedCylinder(
      faces,
      project: project,
      lightDir: lightDir,
      start: localToKaaba(0.32, -0.34, 0.036),
      end: localToKaaba(0.32, -0.34, 0.125),
      rStart: 0.036,
      rEnd: 0.030,
      segments: 10,
      baseColor: marbleLight,
      strokeColor: marbleTrim,
    );
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: localToKaaba(0.32, -0.34, 0.126),
      radius: 0.034,
      phiStart: 0.0,
      phiEnd: math.pi * 0.5,
      thetaStart: 0.0,
      thetaEnd: math.pi * 2.0,
      stacks: 4,
      slices: 10,
      baseColor: const Color(0xFFE8B949),
    );
  }
}
