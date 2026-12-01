import 'dart:math' as math;
import 'qibla_3d_character_body.dart';
import 'qibla_3d_math.dart';
import 'qibla_3d_sculpt_primitives.dart';

abstract final class Qibla3DCharacterHead {
  static void appendHeadFaces(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required bool isFemale,
    required double deltaDeg,
    required double takbirProgress,
    required double breath,
    required QiblaCharacterPalette palette,
  }) {
    const baseY = Qibla3DCharacterBody.baseY;
    final shoulderZ = Qibla3DCharacterBody.baseZ + 0.505 + breath;
    final glanceWeight = (1.0 - takbirProgress * 1.4).clamp(0.0, 1.0);
    final headYawRad =
        (deltaDeg.clamp(-34.0, 34.0) * glanceWeight) * Qibla3DProjection.degToRad;
    final headCenter = QiblaVec3(
      math.sin(headYawRad) * 0.008,
      baseY + takbirProgress * 0.016,
      shoulderZ + 0.105,
    );

    Qibla3DSculptPrimitives.addTaperedCylinder(
      faces,
      project: project,
      lightDir: lightDir,
      start: QiblaVec3(0.0, baseY, shoulderZ + 0.008),
      end: headCenter + const QiblaVec3(0.0, 0.0, -0.040),
      rStart: 0.038,
      rEnd: 0.034,
      segments: 12,
      baseColor: isFemale ? palette.headgearColor : palette.skinTone,
    );

    if (isFemale) {
      _appendFemaleHeadShells(
        faces,
        project: project,
        lightDir: lightDir,
        headCenter: headCenter,
        headYawRad: headYawRad,
        palette: palette,
      );
    } else {
      _appendMaleKufiShells(
        faces,
        project: project,
        lightDir: lightDir,
        headCenter: headCenter,
        headYawRad: headYawRad,
        palette: palette,
      );
    }
  }

  static void _appendFemaleHeadShells(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required QiblaVec3 headCenter,
    required double headYawRad,
    required QiblaCharacterPalette palette,
  }) {
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: headCenter,
      radius: 0.068,
      phiStart: -math.pi * 0.36,
      phiEnd: math.pi * 0.20,
      thetaStart: math.pi * 0.34,
      thetaEnd: math.pi * 0.66,
      yawOffsetRad: headYawRad,
      stacks: 4,
      slices: 6,
      baseColor: palette.skinTone,
    );
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: headCenter,
      radius: 0.070,
      phiStart: math.pi * 0.19,
      phiEnd: math.pi * 0.34,
      thetaStart: math.pi * 0.32,
      thetaEnd: math.pi * 0.68,
      yawOffsetRad: headYawRad,
      stacks: 2,
      slices: 6,
      baseColor: palette.innerBonnetColor,
    );
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: headCenter,
      radius: 0.072,
      phiStart: math.pi * 0.32,
      phiEnd: math.pi * 0.50,
      thetaStart: 0.0,
      thetaEnd: math.pi * 2.0,
      yawOffsetRad: headYawRad,
      stacks: 4,
      slices: 14,
      baseColor: palette.headgearColor,
    );
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: headCenter,
      radius: 0.072,
      phiStart: -math.pi * 0.42,
      phiEnd: math.pi * 0.33,
      thetaStart: math.pi * 0.65,
      thetaEnd: math.pi * 2.35,
      yawOffsetRad: headYawRad,
      stacks: 5,
      slices: 12,
      baseColor: palette.headgearColor,
    );
  }

  static void _appendMaleKufiShells(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required QiblaVec3 headCenter,
    required double headYawRad,
    required QiblaCharacterPalette palette,
  }) {
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: headCenter,
      radius: 0.062,
      phiStart: -math.pi * 0.50,
      phiEnd: 0.25,
      thetaStart: 0.0,
      thetaEnd: math.pi * 2.0,
      yawOffsetRad: headYawRad,
      stacks: 5,
      slices: 14,
      baseColor: palette.skinTone,
    );
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: headCenter,
      radius: 0.065,
      phiStart: 0.24,
      phiEnd: 0.40,
      thetaStart: 0.0,
      thetaEnd: math.pi * 2.0,
      yawOffsetRad: headYawRad,
      stacks: 2,
      slices: 14,
      baseColor: palette.goldTrim,
    );
    Qibla3DSculptPrimitives.addSphereShell(
      faces,
      project: project,
      lightDir: lightDir,
      center: headCenter,
      radius: 0.065,
      phiStart: 0.39,
      phiEnd: math.pi * 0.50,
      thetaStart: 0.0,
      thetaEnd: math.pi * 2.0,
      yawOffsetRad: headYawRad,
      stacks: 4,
      slices: 14,
      baseColor: palette.headgearColor,
    );
  }
}
