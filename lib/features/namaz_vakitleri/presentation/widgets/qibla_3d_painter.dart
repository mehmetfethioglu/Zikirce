import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../domain/qibla_math.dart';
import '../../domain/qibla_models.dart';
import 'qibla_3d_character_arms.dart';
import 'qibla_3d_character_body.dart';
import 'qibla_3d_character_head_arms.dart';
import 'qibla_3d_effects_layers.dart';
import 'qibla_3d_ground_layers.dart';
import 'qibla_3d_kaaba_geometry.dart';
import 'qibla_3d_math.dart';
import 'qibla_3d_rug_mihrab_geometry.dart';

/// Saf Flutter 3B projeksiyon motoru: pusula zemini, anıtsal Kâbe külliyesi,
/// dikişsiz katmanlı figür ve su terazisi senaryosunu çizer.
class Qibla3DPainter extends CustomPainter {
  /// Dünya birimi cinsinden orantı sabitleri (Kâbe her zaman figürden yüksek/anıtsaldır).
  static const double kaabaWorldHeight = 0.786;
  static const double characterWorldHeight = 0.680;

  final double displayHeadingDeg;
  final double qiblaBearingDeg;
  final double sunAzimuthDeg;
  final bool isSunVisible;
  final double tiltDeg;
  final double pitchDeg;
  final double rollDeg;
  final bool isPhoneFlat;
  final bool isInteractivePreview;
  final QiblaAlignmentPhase phase;
  final QiblaFigureMode figureMode;
  final double breathPhase;
  final double takbirProgress;
  final double cameraOrbitProgress;
  final double lockSnapProgress;
  final bool isTurkish;
  final bool isDark;
  final Color accentColor;
  final Color goldColor;
  final Color cardBackground;
  final Color primaryText;
  final Color secondaryText;

  Qibla3DPainter({
    required this.displayHeadingDeg,
    required this.qiblaBearingDeg,
    required this.sunAzimuthDeg,
    required this.isSunVisible,
    required this.tiltDeg,
    required this.pitchDeg,
    required this.rollDeg,
    required this.isPhoneFlat,
    required this.isInteractivePreview,
    required this.phase,
    required this.figureMode,
    required this.breathPhase,
    required this.takbirProgress,
    required this.cameraOrbitProgress,
    this.lockSnapProgress = 0.0,
    required this.isTurkish,
    required this.isDark,
    required this.accentColor,
    required this.goldColor,
    required this.cardBackground,
    required this.primaryText,
    required this.secondaryText,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (size.width <= 0 || size.height <= 0) return;

    final rawDeltaDeg = QiblaMath.shortestAngleDelta(
      displayHeadingDeg,
      qiblaBearingDeg,
    );
    final visualDeltaDeg = rawDeltaDeg * (1.0 - lockSnapProgress.clamp(0.0, 1.0));
    final visualHeadingDeg = QiblaMath.normalizeAngleDeg(
      qiblaBearingDeg - visualDeltaDeg,
    );
    final absDelta = visualDeltaDeg.abs();
    final relKaabaRad = visualDeltaDeg * Qibla3DProjection.degToRad;
    final alignedGlow = (1.0 - (absDelta / 25.0).clamp(0.0, 1.0)) *
        (isPhoneFlat || isInteractivePreview ? 1.0 : 0.35);
    final isLockedVisual = phase == QiblaAlignmentPhase.locked ||
        phase == QiblaAlignmentPhase.takbir ||
        phase == QiblaAlignmentPhase.qiyam;

    final projection = Qibla3DProjection.fromScene(size, cameraOrbitProgress);
    final lightDir = QiblaVec3(
      0.36 + math.sin(relKaabaRad) * 0.20 * (absDelta / 12.0).clamp(0.0, 1.0),
      -0.58,
      0.74,
    ).normalized();

    _paintGroundAndCorridorLayers(
      canvas,
      size,
      projection: projection,
      visualHeadingDeg: visualHeadingDeg,
      visualDeltaDeg: visualDeltaDeg,
      absDelta: absDelta,
      relKaabaRad: relKaabaRad,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
    );
    _paintSorted3DFaces(
      canvas,
      project: projection.project,
      lightDir: lightDir,
      visualDeltaDeg: visualDeltaDeg,
      relKaabaRad: relKaabaRad,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
    );
    _paintForegroundOverlays(
      canvas,
      project: projection.project,
      relKaabaRad: relKaabaRad,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
    );
  }

  void _paintGroundAndCorridorLayers(
    Canvas canvas,
    Size size, {
    required Qibla3DProjection projection,
    required double visualHeadingDeg,
    required double visualDeltaDeg,
    required double absDelta,
    required double relKaabaRad,
    required double alignedGlow,
    required bool isLockedVisual,
  }) {
    Qibla3DGroundLayers.paintAtmosphereBackdrop(
      canvas,
      size,
      projection.center,
      project: projection.project,
      relKaabaRad: relKaabaRad,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
      isDark: isDark,
      goldColor: goldColor,
      accentColor: accentColor,
    );
    Qibla3DGroundLayers.paintGroundCompassRing(
      canvas,
      project: projection.project,
      visualHeadingDeg: visualHeadingDeg,
      deltaDeg: visualDeltaDeg,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
      isDark: isDark,
      isTurkish: isTurkish,
      isSunVisible: isSunVisible,
      sunAzimuthDeg: sunAzimuthDeg,
      goldColor: goldColor,
      accentColor: accentColor,
      secondaryText: secondaryText,
    );
    if (absDelta <= QiblaMath.approachingThresholdDeg) {
      Qibla3DEffectsLayers.paintNurCorridor(
        canvas,
        project: projection.project,
        relKaabaRad: relKaabaRad,
        intensity: alignedGlow,
        isLockedVisual: isLockedVisual,
        goldColor: goldColor,
        accentColor: accentColor,
      );
    }
    if (takbirProgress > 0.05 && takbirProgress < 0.92) {
      Qibla3DEffectsLayers.paintTakbirGroundRipple(
        canvas,
        project: projection.project,
        takbirProgress: takbirProgress,
        goldColor: goldColor,
      );
    }
  }

  void _paintSorted3DFaces(
    Canvas canvas, {
    required QiblaProjectFn project,
    required QiblaVec3 lightDir,
    required double visualDeltaDeg,
    required double relKaabaRad,
    required double alignedGlow,
    required bool isLockedVisual,
  }) {
    final faces = <QiblaFace3D>[];
    Qibla3DRugMihrabGeometry.appendPrayerRugFaces(
      faces,
      project: project,
      lightDir: lightDir,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
      showFigureShadow: figureMode != QiblaFigureMode.prayerRugOnly,
      accentColor: accentColor,
      goldColor: goldColor,
    );
    Qibla3DKaabaGeometry.appendKaabaSanctuaryFaces(
      faces,
      project: project,
      lightDir: lightDir,
      relKaabaRad: relKaabaRad,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
      isDark: isDark,
      goldColor: goldColor,
    );

    if (figureMode != QiblaFigureMode.prayerRugOnly) {
      final isFemale = figureMode == QiblaFigureMode.female;
      final breath = math.sin(breathPhase * 2.0 * math.pi) * 0.006;
      final palette = QiblaCharacterPalette.fromTheme(
        isFemale: isFemale,
        isDark: isDark,
        accentColor: accentColor,
        goldColor: goldColor,
      );
      Qibla3DCharacterBody.appendFeetAndGarmentFaces(
        faces,
        project: project,
        lightDir: lightDir,
        isFemale: isFemale,
        breath: breath,
        palette: palette,
      );
      Qibla3DCharacterHead.appendHeadFaces(
        faces,
        project: project,
        lightDir: lightDir,
        isFemale: isFemale,
        deltaDeg: visualDeltaDeg,
        takbirProgress: takbirProgress,
        breath: breath,
        palette: palette,
      );
      Qibla3DCharacterArms.appendArmFaces(
        faces,
        project: project,
        lightDir: lightDir,
        isFemale: isFemale,
        takbirProgress: takbirProgress,
        breath: breath,
        palette: palette,
      );
    } else {
      Qibla3DRugMihrabGeometry.appendMihrabArchFaces(
        faces,
        project: project,
        lightDir: lightDir,
        alignedGlow: alignedGlow,
        breathPhase: breathPhase,
        takbirProgress: takbirProgress,
        goldColor: goldColor,
      );
    }

    faces.sort((a, b) => b.depth.compareTo(a.depth));
    final fillPaint = Paint()..style = PaintingStyle.fill;
    final strokePaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round;
    for (final face in faces) {
      if (face.points.length < 3) continue;
      final path = Path()..addPolygon(face.points, true);
      fillPaint.color = face.fill;
      canvas.drawPath(path, fillPaint);
      if (face.stroke != null) {
        strokePaint
          ..color = face.stroke!
          ..strokeWidth = face.strokeWidth;
        canvas.drawPath(path, strokePaint);
      }
    }
  }

  void _paintForegroundOverlays(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double relKaabaRad,
    required double alignedGlow,
    required bool isLockedVisual,
  }) {
    Qibla3DEffectsLayers.paintKaabaBeacon(
      canvas,
      project: project,
      relKaabaRad: relKaabaRad,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
      kaabaWorldHeight: kaabaWorldHeight,
      goldColor: goldColor,
    );
    if (takbirProgress > 0.08) {
      Qibla3DEffectsLayers.paintTakbirAuraAndCalligraphy(
        canvas,
        project: project,
        relKaabaRad: relKaabaRad,
        takbirProgress: takbirProgress,
        kaabaWorldHeight: kaabaWorldHeight,
        isDark: isDark,
        goldColor: goldColor,
        accentColor: accentColor,
      );
    }
    if (!isInteractivePreview && !isPhoneFlat) {
      Qibla3DEffectsLayers.paintSpiritLevelOverlay(
        canvas,
        project: project,
        pitchDeg: pitchDeg,
        rollDeg: rollDeg,
        cardBackground: cardBackground,
        secondaryText: secondaryText,
      );
    }
  }

  @override
  bool shouldRepaint(covariant Qibla3DPainter oldDelegate) {
    return oldDelegate.displayHeadingDeg != displayHeadingDeg ||
        oldDelegate.qiblaBearingDeg != qiblaBearingDeg ||
        oldDelegate.sunAzimuthDeg != sunAzimuthDeg ||
        oldDelegate.isSunVisible != isSunVisible ||
        oldDelegate.tiltDeg != tiltDeg ||
        oldDelegate.pitchDeg != pitchDeg ||
        oldDelegate.rollDeg != rollDeg ||
        oldDelegate.isPhoneFlat != isPhoneFlat ||
        oldDelegate.isInteractivePreview != isInteractivePreview ||
        oldDelegate.phase != phase ||
        oldDelegate.figureMode != figureMode ||
        oldDelegate.breathPhase != breathPhase ||
        oldDelegate.takbirProgress != takbirProgress ||
        oldDelegate.cameraOrbitProgress != cameraOrbitProgress ||
        oldDelegate.lockSnapProgress != lockSnapProgress ||
        oldDelegate.isDark != isDark ||
        oldDelegate.isTurkish != isTurkish ||
        oldDelegate.accentColor != accentColor;
  }
}
