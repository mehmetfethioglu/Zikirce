import 'package:flutter/material.dart';
import 'qibla_3d_math.dart';
import 'qibla_3d_primitives.dart';
import 'qibla_3d_sculpt_primitives.dart';

class QiblaCharacterPalette {
  final Color skinTone;
  final Color kaftanPrimary;
  final Color creamFabric;
  final Color sashColor;
  final Color goldTrim;
  final Color headgearColor;
  final Color innerBonnetColor;
  final Color mestColor;

  const QiblaCharacterPalette({
    required this.skinTone,
    required this.kaftanPrimary,
    required this.creamFabric,
    required this.sashColor,
    required this.goldTrim,
    required this.headgearColor,
    required this.innerBonnetColor,
    required this.mestColor,
  });

  factory QiblaCharacterPalette.fromTheme({
    required bool isFemale,
    required bool isDark,
    required Color accentColor,
    required Color goldColor,
  }) {
    final kaftanPrimary = isFemale
        ? Color.lerp(accentColor, const Color(0xFF194B42), 0.34)!
        : Color.lerp(accentColor, const Color(0xFF143C32), 0.38)!;
    return QiblaCharacterPalette(
      skinTone: isDark ? const Color(0xFFEAD9C3) : const Color(0xFFF3E4D0),
      kaftanPrimary: kaftanPrimary,
      creamFabric: isDark ? const Color(0xFFEDE7DC) : const Color(0xFFF8F4EC),
      sashColor: isFemale
          ? Color.lerp(goldColor, kaftanPrimary, 0.42)!
          : Color.lerp(goldColor, const Color(0xFF8C6239), 0.35)!,
      goldTrim: Color.lerp(goldColor, const Color(0xFFF4D078), 0.42)!,
      headgearColor:
          isFemale ? const Color(0xFFF5EFE3) : const Color(0xFFFAF7F0),
      innerBonnetColor: Color.lerp(kaftanPrimary, Colors.black, 0.18)!,
      mestColor: const Color(0xFF38302A),
    );
  }
}

abstract final class Qibla3DCharacterBody {
  static const double baseY = -0.34;
  static const double baseZ = 0.030;

  static void appendFeetAndGarmentFaces(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required bool isFemale,
    required double breath,
    required QiblaCharacterPalette palette,
  }) {
    for (final side in const <double>[-1.0, 1.0]) {
      Qibla3DMeshPrimitives.addOrientedBox(
        faces,
        project: project,
        lightDir: lightDir,
        center: QiblaVec3(side * 0.045, baseY + 0.020, baseZ + 0.015),
        halfSize: const QiblaVec3(0.025, 0.052, 0.015),
        yawRad: -side * 0.06,
        baseColor: palette.mestColor,
      );
    }

    final waistZ = baseZ + 0.345 + breath * 0.35;
    final shoulderZ = baseZ + 0.505 + breath;
    if (isFemale) {
      _appendFemaleFeraceAndHimar(
        faces,
        project: project,
        lightDir: lightDir,
        waistZ: waistZ,
        shoulderZ: shoulderZ,
        palette: palette,
      );
    } else {
      _appendMaleJubbah(
        faces,
        project: project,
        lightDir: lightDir,
        waistZ: waistZ,
        shoulderZ: shoulderZ,
        palette: palette,
      );
    }
  }

  static void _appendFemaleFeraceAndHimar(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required double waistZ,
    required double shoulderZ,
    required QiblaCharacterPalette palette,
  }) {
    Qibla3DSculptPrimitives.addSculptedLoft(
      faces,
      project: project,
      lightDir: lightDir,
      center: const QiblaVec3(0.0, baseY, 0.0),
      segments: 24,
      pleatCount: 6,
      includeTopCap: false,
      rings: <QiblaLoftRing>[
        QiblaLoftRing(
          z: baseZ + 0.028,
          rx: 0.146,
          ry: 0.118,
          pleatAmp: 0.008,
          bandColor: palette.goldTrim,
        ),
        QiblaLoftRing(
          z: baseZ + 0.044,
          rx: 0.144,
          ry: 0.116,
          pleatAmp: 0.008,
          bandColor: palette.goldTrim,
        ),
        QiblaLoftRing(
          z: baseZ + 0.185,
          rx: 0.118,
          ry: 0.092,
          pleatAmp: 0.005,
          bandColor: palette.kaftanPrimary,
        ),
        QiblaLoftRing(
          z: waistZ - 0.012,
          rx: 0.095,
          ry: 0.074,
          pleatAmp: 0.002,
          bandColor: palette.kaftanPrimary,
        ),
        QiblaLoftRing(
          z: waistZ + 0.018,
          rx: 0.096,
          ry: 0.075,
          bandColor: palette.sashColor,
        ),
        QiblaLoftRing(
          z: shoulderZ - 0.010,
          rx: 0.108,
          ry: 0.072,
          bandColor: palette.kaftanPrimary,
        ),
        QiblaLoftRing(
          z: shoulderZ + 0.016,
          rx: 0.056,
          ry: 0.052,
          bandColor: palette.headgearColor,
        ),
      ],
    );

    Qibla3DSculptPrimitives.addSculptedLoft(
      faces,
      project: project,
      lightDir: lightDir,
      center: const QiblaVec3(0.0, baseY - 0.006, 0.0),
      segments: 24,
      pleatCount: 6,
      includeTopCap: false,
      rings: <QiblaLoftRing>[
        QiblaLoftRing(
          z: waistZ + 0.024,
          rx: 0.126,
          ry: 0.094,
          pleatAmp: 0.004,
          bandColor: palette.goldTrim,
        ),
        QiblaLoftRing(
          z: waistZ + 0.036,
          rx: 0.124,
          ry: 0.092,
          pleatAmp: 0.004,
          bandColor: palette.goldTrim,
        ),
        QiblaLoftRing(
          z: shoulderZ - 0.025,
          rx: 0.120,
          ry: 0.088,
          pleatAmp: 0.002,
          bandColor: palette.headgearColor,
        ),
        QiblaLoftRing(
          z: shoulderZ + 0.038,
          rx: 0.064,
          ry: 0.062,
          bandColor: palette.headgearColor,
        ),
      ],
    );
  }

  static void _appendMaleJubbah(
    List<QiblaFace3D> faces, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required double waistZ,
    required double shoulderZ,
    required QiblaCharacterPalette palette,
  }) {
    Qibla3DSculptPrimitives.addSculptedLoft(
      faces,
      project: project,
      lightDir: lightDir,
      center: const QiblaVec3(0.0, baseY, 0.0),
      segments: 24,
      pleatCount: 6,
      includeTopCap: false,
      rings: <QiblaLoftRing>[
        QiblaLoftRing(
          z: baseZ + 0.032,
          rx: 0.106,
          ry: 0.084,
          pleatAmp: 0.003,
          bandColor: palette.creamFabric,
        ),
        QiblaLoftRing(
          z: baseZ + 0.072,
          rx: 0.108,
          ry: 0.085,
          pleatAmp: 0.003,
          bandColor: palette.creamFabric,
        ),
        QiblaLoftRing(
          z: baseZ + 0.074,
          rx: 0.125,
          ry: 0.096,
          pleatAmp: 0.006,
          bandColor: palette.goldTrim,
        ),
        QiblaLoftRing(
          z: baseZ + 0.089,
          rx: 0.123,
          ry: 0.095,
          pleatAmp: 0.006,
          bandColor: palette.goldTrim,
        ),
        QiblaLoftRing(
          z: baseZ + 0.225,
          rx: 0.108,
          ry: 0.083,
          pleatAmp: 0.004,
          bandColor: palette.kaftanPrimary,
        ),
        QiblaLoftRing(
          z: waistZ - 0.006,
          rx: 0.098,
          ry: 0.076,
          pleatAmp: 0.001,
          bandColor: palette.kaftanPrimary,
        ),
        QiblaLoftRing(
          z: waistZ + 0.030,
          rx: 0.100,
          ry: 0.078,
          bandColor: palette.sashColor,
        ),
        QiblaLoftRing(
          z: shoulderZ - 0.045,
          rx: 0.112,
          ry: 0.080,
          pleatAmp: 0.001,
          bandColor: palette.kaftanPrimary,
        ),
        QiblaLoftRing(
          z: shoulderZ - 0.006,
          rx: 0.122,
          ry: 0.078,
          bandColor: palette.kaftanPrimary,
        ),
        QiblaLoftRing(
          z: shoulderZ + 0.010,
          rx: 0.076,
          ry: 0.056,
          bandColor: palette.goldTrim,
        ),
        QiblaLoftRing(
          z: shoulderZ + 0.032,
          rx: 0.046,
          ry: 0.044,
          bandColor: palette.creamFabric,
        ),
      ],
    );
  }
}
