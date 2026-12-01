import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'qibla_3d_character_body.dart';
import 'qibla_3d_math.dart';
import 'qibla_3d_sculpt_primitives.dart';

abstract final class Qibla3DCharacterArms {
  static void appendArmFaces(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required bool isFemale,
    required double takbirProgress,
    required double breath,
    required QiblaCharacterPalette palette,
  }) {
    const baseY = Qibla3DCharacterBody.baseY;
    const baseZ = Qibla3DCharacterBody.baseZ;
    final shoulderZ = baseZ + 0.505 + breath;
    final shoulderHalfW = isFemale ? 0.106 : 0.120;
    final leftShoulder = QiblaVec3(-shoulderHalfW, baseY, shoulderZ - 0.026);
    final rightShoulder = QiblaVec3(shoulderHalfW, baseY, shoulderZ - 0.026);

    for (final sPt in <QiblaVec3>[leftShoulder, rightShoulder]) {
      Qibla3DSculptPrimitives.addSphereShell(
        faces,
        project: project,
        lightDir: lightDir,
        center: sPt,
        radius: 0.036,
        phiStart: -math.pi * 0.5,
        phiEnd: math.pi * 0.5,
        thetaStart: 0.0,
        thetaEnd: math.pi * 2.0,
        stacks: 5,
        slices: 10,
        baseColor: isFemale ? palette.headgearColor : palette.kaftanPrimary,
      );
    }

    final tRaise = Curves.easeInOutCubic.transform(
      (takbirProgress / 0.48).clamp(0.0, 1.0),
    );
    final tFold = Curves.easeInOutCubic.transform(
      ((takbirProgress - 0.56) / 0.44).clamp(0.0, 1.0),
    );
    QiblaVec3 lerp(QiblaVec3 a, QiblaVec3 b, double t) => a + (b - a) * t;

    final elbowL = lerp(
      lerp(
        QiblaVec3(-(shoulderHalfW + 0.028), baseY - 0.006, baseZ + 0.395 + breath),
        QiblaVec3(isFemale ? -0.175 : -0.205, baseY + 0.035, baseZ + (isFemale ? 0.475 : 0.545)),
        tRaise,
      ),
      QiblaVec3(-(shoulderHalfW + 0.032), baseY + 0.024, baseZ + 0.415 + breath),
      tFold,
    );
    final elbowR = lerp(
      lerp(
        QiblaVec3(shoulderHalfW + 0.028, baseY - 0.006, baseZ + 0.395 + breath),
        QiblaVec3(isFemale ? 0.175 : 0.205, baseY + 0.035, baseZ + (isFemale ? 0.475 : 0.545)),
        tRaise,
      ),
      QiblaVec3(shoulderHalfW + 0.032, baseY + 0.024, baseZ + 0.415 + breath),
      tFold,
    );
    final wristL = lerp(
      lerp(
        QiblaVec3(-(shoulderHalfW + 0.018), baseY + 0.032, baseZ + 0.255 + breath),
        QiblaVec3(isFemale ? -0.105 : -0.118, baseY + (isFemale ? 0.088 : 0.062), baseZ + (isFemale ? 0.555 : 0.635)),
        tRaise,
      ),
      QiblaVec3(-0.014, baseY + (isFemale ? 0.105 : 0.102), baseZ + (isFemale ? 0.455 : 0.375) + breath),
      tFold,
    );
    final wristR = lerp(
      lerp(
        QiblaVec3(shoulderHalfW + 0.018, baseY + 0.032, baseZ + 0.255 + breath),
        QiblaVec3(isFemale ? 0.105 : 0.118, baseY + (isFemale ? 0.088 : 0.062), baseZ + (isFemale ? 0.555 : 0.635)),
        tRaise,
      ),
      QiblaVec3(0.014, baseY + (isFemale ? 0.118 : 0.116), baseZ + (isFemale ? 0.464 : 0.384) + breath),
      tFold,
    );

    _appendSingleArm(
      faces,
      project: project,
      lightDir: lightDir,
      shoulder: leftShoulder,
      elbow: elbowL,
      wrist: wristL,
      isFemale: isFemale,
      palette: palette,
    );
    _appendSingleArm(
      faces,
      project: project,
      lightDir: lightDir,
      shoulder: rightShoulder,
      elbow: elbowR,
      wrist: wristR,
      isFemale: isFemale,
      palette: palette,
    );
  }

  static void _appendSingleArm(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required QiblaVec3 shoulder,
    required QiblaVec3 elbow,
    required QiblaVec3 wrist,
    required bool isFemale,
    required QiblaCharacterPalette palette,
  }) {
    final forearmDir = (wrist - elbow).normalized();
    final cuffStart = wrist - forearmDir * 0.022;
    final handEnd = wrist + forearmDir * 0.038;
    final upperColor = isFemale ? palette.headgearColor : palette.kaftanPrimary;

    Qibla3DSculptPrimitives.addTaperedCylinder(
      faces,
      project: project,
      lightDir: lightDir,
      start: shoulder,
      end: elbow,
      rStart: 0.035,
      rEnd: 0.036,
      segments: 12,
      baseColor: upperColor,
    );
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: elbow,
      radius: 0.036,
      phiStart: -math.pi * 0.5,
      phiEnd: math.pi * 0.5,
      thetaStart: 0.0,
      thetaEnd: math.pi * 2.0,
      stacks: 4,
      slices: 8,
      baseColor: palette.kaftanPrimary,
    );
    Qibla3DSculptPrimitives.addTaperedCylinder(
      faces,
      project: project,
      lightDir: lightDir,
      start: elbow,
      end: cuffStart,
      rStart: 0.036,
      rEnd: 0.032,
      segments: 12,
      baseColor: palette.kaftanPrimary,
    );
    Qibla3DSculptPrimitives.addTaperedCylinder(
      faces,
      project: project,
      lightDir: lightDir,
      start: cuffStart,
      end: wrist,
      rStart: 0.028,
      rEnd: 0.024,
      segments: 12,
      baseColor: isFemale ? palette.goldTrim : palette.creamFabric,
      strokeColor: palette.goldTrim.withValues(alpha: 0.55),
    );
    Qibla3DSculptPrimitives.addTaperedCylinder(
      faces,
      project: project,
      lightDir: lightDir,
      start: wrist,
      end: handEnd,
      rStart: 0.021,
      rEnd: 0.013,
      segments: 10,
      baseColor: palette.skinTone,
    );
  }
}
