import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'qibla_3d_math.dart';
import 'qibla_3d_primitives.dart';
import 'qibla_3d_sculpt_primitives.dart';

abstract final class Qibla3DRugMihrabGeometry {
  static void appendPrayerRugFaces(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required double alignedGlow,
    required bool isLockedVisual,
    required bool showFigureShadow,
    required Color accentColor,
    required Color goldColor,
  }) {
    final rugBase = isLockedVisual
        ? Color.lerp(accentColor, const Color(0xFF1F7A5C), 0.35)!
        : accentColor;
    final rugBorder = Color.lerp(rugBase, goldColor, 0.34)!;
    final rugTrim = isLockedVisual ? goldColor : const Color(0xFFE7C67E);
    final rugSurfaceDepth = project(const QiblaVec3(0.0, -0.12, 0.028)).depth;

    _appendRugBaseLayers(
      faces,
      project: project,
      lightDir: lightDir,
      rugBase: rugBase,
      rugBorder: rugBorder,
      rugTrim: rugTrim,
      goldColor: goldColor,
      alignedGlow: alignedGlow,
      rugSurfaceDepth: rugSurfaceDepth,
    );
    _appendRugFringesAndShadow(
      faces,
      project: project,
      lightDir: lightDir,
      rugTrim: rugTrim,
      rugSurfaceDepth: rugSurfaceDepth,
      showFigureShadow: showFigureShadow,
    );
  }

  static void _appendRugBaseLayers(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required Color rugBase,
    required Color rugBorder,
    required Color rugTrim,
    required Color goldColor,
    required double alignedGlow,
    required double rugSurfaceDepth,
  }) {
    Qibla3DMeshPrimitives.addOrientedBox(
      faces,
      project: project,
      lightDir: lightDir,
      center: const QiblaVec3(0.0, -0.12, 0.014),
      halfSize: const QiblaVec3(0.24, 0.52, 0.014),
      yawRad: 0.0,
      baseColor: rugBase,
      strokeColor: rugTrim.withValues(alpha: 0.40),
      depthBias: 0.02,
    );
    Qibla3DMeshPrimitives.addFlatQuad(
      faces,
      project: project,
      lightDir: lightDir,
      corners: const <QiblaVec3>[
        QiblaVec3(-0.20, -0.57, 0.029),
        QiblaVec3(0.20, -0.57, 0.029),
        QiblaVec3(0.20, 0.34, 0.029),
        QiblaVec3(-0.20, 0.34, 0.029),
      ],
      color: rugBorder,
      stroke: rugTrim.withValues(alpha: 0.65),
      depthOverride: rugSurfaceDepth - 0.01,
    );
    Qibla3DMeshPrimitives.addFlatQuad(
      faces,
      project: project,
      lightDir: lightDir,
      corners: const <QiblaVec3>[
        QiblaVec3(-0.155, -0.50, 0.030),
        QiblaVec3(0.155, -0.50, 0.030),
        QiblaVec3(0.155, 0.20, 0.030),
        QiblaVec3(-0.155, 0.20, 0.030),
      ],
      color: Color.lerp(rugBase, Colors.black, 0.14)!,
      depthOverride: rugSurfaceDepth - 0.02,
    );
    Qibla3DMeshPrimitives.addFlatTriangle(
      faces,
      project: project,
      lightDir: lightDir,
      a: const QiblaVec3(-0.135, 0.18, 0.031),
      b: const QiblaVec3(0.135, 0.18, 0.031),
      c: const QiblaVec3(0.0, 0.32, 0.031),
      color: Color.lerp(rugTrim, Colors.white, alignedGlow * 0.25)!,
      stroke: goldColor.withValues(alpha: 0.85),
      depthOverride: rugSurfaceDepth - 0.03,
    );
  }

  static void _appendRugFringesAndShadow(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required Color rugTrim,
    required double rugSurfaceDepth,
    required bool showFigureShadow,
  }) {
    for (var i = -3; i <= 3; i++) {
      final tx = i * 0.062;
      Qibla3DMeshPrimitives.addFlatQuad(
        faces,
        project: project,
        lightDir: lightDir,
        corners: <QiblaVec3>[
          QiblaVec3(tx - 0.010, 0.40, 0.012),
          QiblaVec3(tx + 0.010, 0.40, 0.012),
          QiblaVec3(tx + 0.008, 0.455, 0.004),
          QiblaVec3(tx - 0.008, 0.455, 0.004),
        ],
        color: rugTrim.withValues(alpha: 0.85),
        depthOverride: rugSurfaceDepth + 0.03,
      );
      Qibla3DMeshPrimitives.addFlatQuad(
        faces,
        project: project,
        lightDir: lightDir,
        corners: <QiblaVec3>[
          QiblaVec3(tx - 0.010, -0.64, 0.012),
          QiblaVec3(tx + 0.010, -0.64, 0.012),
          QiblaVec3(tx + 0.008, -0.695, 0.004),
          QiblaVec3(tx - 0.008, -0.695, 0.004),
        ],
        color: rugTrim.withValues(alpha: 0.85),
        depthOverride: rugSurfaceDepth + 0.03,
      );
    }

    if (showFigureShadow) {
      Qibla3DMeshPrimitives.addFlatDisc(
        faces,
        project: project,
        center: const QiblaVec3(0.0, -0.34, 0.031),
        rx: 0.145,
        ry: 0.105,
        segments: 16,
        color: Colors.black.withValues(alpha: 0.28),
        depthOverride: rugSurfaceDepth - 0.04,
      );
    }
  }

  static void appendMihrabArchFaces(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required double alignedGlow,
    required double breathPhase,
    required double takbirProgress,
    required Color goldColor,
  }) {
    final breath = math.sin(breathPhase * 2.0 * math.pi) * 0.012;
    final archColor = Color.lerp(
      goldColor,
      const Color(0xFFFFF3C4),
      0.25 + takbirProgress * 0.45,
    )!;
    const pillarBaseY = 0.24;

    for (final side in const <double>[-0.14, 0.14]) {
      Qibla3DSculptPrimitives.addTaperedCylinder(
        faces,
        project: project,
        lightDir: lightDir,
        start: QiblaVec3(side, pillarBaseY, 0.03),
        end: QiblaVec3(side, pillarBaseY, 0.34),
        rStart: 0.020,
        rEnd: 0.016,
        segments: 10,
        baseColor: archColor,
      );
      Qibla3DSculptPrimitives.addTaperedCylinder(
        faces,
        project: project,
        lightDir: lightDir,
        start: QiblaVec3(side, pillarBaseY, 0.335),
        end: QiblaVec3(0.0, pillarBaseY + 0.03, 0.47 + breath),
        rStart: 0.018,
        rEnd: 0.018,
        segments: 10,
        baseColor: archColor,
      );
    }

    final gemLift = 0.22 + takbirProgress * 0.10 + alignedGlow * 0.03 + breath;
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: QiblaVec3(0.0, -0.08, gemLift),
      radius: 0.052 + takbirProgress * 0.014,
      phiStart: -math.pi * 0.5,
      phiEnd: math.pi * 0.5,
      thetaStart: 0.0,
      thetaEnd: math.pi * 2.0,
      stacks: 6,
      slices: 12,
      baseColor: archColor,
    );
  }
}
