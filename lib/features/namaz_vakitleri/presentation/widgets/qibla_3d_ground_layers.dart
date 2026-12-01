import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../domain/qibla_math.dart';
import 'qibla_3d_math.dart';

abstract final class Qibla3DGroundLayers {
  static void paintAtmosphereBackdrop(
    Canvas canvas,
    Size size,
    Offset center, {
    required QiblaProjectFn project,
    required double relKaabaRad,
    required double alignedGlow,
    required bool isLockedVisual,
    required bool isDark,
    required Color goldColor,
    required Color accentColor,
  }) {
    final radius = size.longestSide * 0.65;
    final glowColor = isLockedVisual
        ? goldColor.withValues(alpha: isDark ? 0.22 : 0.16)
        : accentColor.withValues(alpha: 0.07 + alignedGlow * 0.12);

    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.9,
          colors: <Color>[
            glowColor,
            accentColor.withValues(alpha: 0.025),
            Colors.transparent,
          ],
        ).createShader(Rect.fromCircle(center: center, radius: radius)),
    );

    if (alignedGlow > 0.08) {
      final kx = Qibla3DProjection.kaabaRadius * math.sin(relKaabaRad);
      final ky = Qibla3DProjection.kaabaRadius * math.cos(relKaabaRad);
      final kaabaGlowPt = project(QiblaVec3(kx, ky, 0.38));
      final glowR = size.shortestSide * (0.20 + 0.10 * alignedGlow);
      canvas.drawCircle(
        kaabaGlowPt.offset,
        glowR,
        Paint()
          ..shader = RadialGradient(
            colors: <Color>[
              goldColor.withValues(
                alpha: (isDark ? 0.24 : 0.18) * alignedGlow,
              ),
              goldColor.withValues(alpha: 0.0),
            ],
          ).createShader(
            Rect.fromCircle(center: kaabaGlowPt.offset, radius: glowR),
          ),
      );
    }
  }

  static void paintGroundCompassRing(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double visualHeadingDeg,
    required double deltaDeg,
    required double alignedGlow,
    required bool isLockedVisual,
    required bool isDark,
    required bool isTurkish,
    required bool isSunVisible,
    required double sunAzimuthDeg,
    required Color goldColor,
    required Color accentColor,
    required Color secondaryText,
  }) {
    _paintCompassDiscAndBorders(
      canvas,
      project: project,
      alignedGlow: alignedGlow,
      isLockedVisual: isLockedVisual,
      isDark: isDark,
      goldColor: goldColor,
      accentColor: accentColor,
      secondaryText: secondaryText,
    );
    _paintCompassTicksAndCardinals(
      canvas,
      project: project,
      visualHeadingDeg: visualHeadingDeg,
      isTurkish: isTurkish,
      secondaryText: secondaryText,
    );
    if (deltaDeg.abs() > QiblaMath.alignmentEnterDeg) {
      paintGuidanceArc(
        canvas,
        project: project,
        deltaDeg: deltaDeg,
        goldColor: goldColor,
        accentColor: accentColor,
      );
    }
    if (isSunVisible) {
      _paintSunMarker(
        canvas,
        project: project,
        visualHeadingDeg: visualHeadingDeg,
        sunAzimuthDeg: sunAzimuthDeg,
      );
    }
  }

  static void _paintCompassDiscAndBorders(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double alignedGlow,
    required bool isLockedVisual,
    required bool isDark,
    required Color goldColor,
    required Color accentColor,
    required Color secondaryText,
  }) {
    final ringPath = Path();
    final innerRingPath = Path();
    const segments = 72;
    const r = Qibla3DProjection.ringRadius;
    for (var i = 0; i <= segments; i++) {
      final angle = (i / segments) * 2.0 * math.pi;
      final cosA = math.cos(angle);
      final sinA = math.sin(angle);
      final pOuter = project(QiblaVec3(r * sinA, r * cosA, 0.0));
      final pInner = project(QiblaVec3((r - 0.17) * sinA, (r - 0.17) * cosA, 0.0));
      if (i == 0) {
        ringPath.moveTo(pOuter.offset.dx, pOuter.offset.dy);
        innerRingPath.moveTo(pInner.offset.dx, pInner.offset.dy);
      } else {
        ringPath.lineTo(pOuter.offset.dx, pOuter.offset.dy);
        innerRingPath.lineTo(pInner.offset.dx, pInner.offset.dy);
      }
    }
    final baseFillColor = isDark
        ? Colors.white.withValues(alpha: 0.035)
        : accentColor.withValues(alpha: 0.04);
    canvas.drawPath(ringPath, Paint()..color = baseFillColor);
    paintSeljukFloorRosette(
      canvas,
      project: project,
      isDark: isDark,
      goldColor: goldColor,
    );
    canvas.drawPath(
      ringPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = isLockedVisual ? 2.4 : 1.5
        ..color = (isLockedVisual ? goldColor : accentColor)
            .withValues(alpha: 0.38 + alignedGlow * 0.45),
    );
    canvas.drawPath(
      innerRingPath,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 0.9
        ..color = secondaryText.withValues(alpha: 0.18),
    );
  }

  static void _paintCompassTicksAndCardinals(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double visualHeadingDeg,
    required bool isTurkish,
    required Color secondaryText,
  }) {
    const r = Qibla3DProjection.ringRadius;
    final northOffsetRad = -visualHeadingDeg * Qibla3DProjection.degToRad;
    final tickPaint = Paint()..style = PaintingStyle.stroke;
    for (var deg = 0; deg < 360; deg += 5) {
      final a = northOffsetRad + deg * Qibla3DProjection.degToRad;
      final isMajor = deg % 45 == 0;
      final isMedium = deg % 15 == 0;
      final rIn = isMajor ? r - 0.13 : (isMedium ? r - 0.085 : r - 0.04);
      final p1 = project(QiblaVec3(rIn * math.sin(a), rIn * math.cos(a), 0.0));
      final p2 = project(QiblaVec3(r * math.sin(a), r * math.cos(a), 0.0));
      tickPaint
        ..strokeWidth = isMajor ? 1.8 : 0.85
        ..color = deg == 0
            ? const Color(0xFFD1495B).withValues(alpha: 0.88)
            : secondaryText.withValues(alpha: isMajor ? 0.52 : 0.20);
      canvas.drawLine(p1.offset, p2.offset, tickPaint);
    }

    final cardinals = isTurkish
        ? const <(int, String)>[(0, 'K'), (90, 'D'), (180, 'G'), (270, 'B')]
        : const <(int, String)>[(0, 'N'), (90, 'E'), (180, 'S'), (270, 'W')];
    for (final item in cardinals) {
      final a = northOffsetRad + item.$1 * Qibla3DProjection.degToRad;
      final p = project(
        QiblaVec3((r + 0.17) * math.sin(a), (r + 0.17) * math.cos(a), 0.01),
      );
      drawQiblaTextLabel(
        canvas,
        text: item.$2,
        center: p.offset,
        color: item.$1 == 0
            ? const Color(0xFFD1495B)
            : secondaryText.withValues(alpha: 0.85),
        fontSize: item.$1 == 0 ? 12.0 : 10.5,
        fontWeight: FontWeight.w800,
      );
    }
  }

  static void _paintSunMarker(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double visualHeadingDeg,
    required double sunAzimuthDeg,
  }) {
    final sunRelRad =
        QiblaMath.shortestAngleDelta(visualHeadingDeg, sunAzimuthDeg) *
            Qibla3DProjection.degToRad;
    const r = Qibla3DProjection.ringRadius - 0.02;
    final sunPos = project(
      QiblaVec3(r * math.sin(sunRelRad), r * math.cos(sunRelRad), 0.06),
    );
    final centerGround = project(const QiblaVec3(0.0, -0.34, 0.01));
    canvas.drawLine(
      centerGround.offset,
      sunPos.offset,
      Paint()
        ..color = const Color(0xFFF59E0B).withValues(alpha: 0.16)
        ..strokeWidth = 1.0,
    );
    canvas.drawCircle(
      sunPos.offset,
      9.5,
      Paint()..color = const Color(0xFFF59E0B).withValues(alpha: 0.22),
    );
    canvas.drawCircle(
      sunPos.offset,
      5.0,
      Paint()..color = const Color(0xFFFBBF24),
    );
    canvas.drawCircle(
      sunPos.offset,
      5.0,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.1
        ..color = Colors.white.withValues(alpha: 0.85),
    );
  }

  static void paintSeljukFloorRosette(
    Canvas canvas, {
    required QiblaProjectFn project,
    required bool isDark,
    required Color goldColor,
  }) {
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.85
      ..color = goldColor.withValues(alpha: isDark ? 0.22 : 0.26);

    for (final offsetRad in const <double>[0.0, math.pi / 4.0]) {
      final path = Path();
      const r = 0.88;
      for (var i = 0; i < 4; i++) {
        final a = offsetRad + i * (math.pi / 2.0) + math.pi / 4.0;
        final pt = project(
          QiblaVec3(r * math.sin(a), r * math.cos(a) - 0.14, 0.0),
        );
        if (i == 0) {
          path.moveTo(pt.offset.dx, pt.offset.dy);
        } else {
          path.lineTo(pt.offset.dx, pt.offset.dy);
        }
      }
      path.close();
      canvas.drawPath(path, paint);
    }
  }

  static void paintGuidanceArc(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double deltaDeg,
    required Color goldColor,
    required Color accentColor,
  }) {
    const steps = 28;
    final path = Path();
    const r = Qibla3DProjection.ringRadius - 0.08;
    Offset? prevTip;
    Offset? endTip;
    for (var i = 0; i <= steps; i++) {
      final a = (deltaDeg * (i / steps)) * Qibla3DProjection.degToRad;
      final pt = project(QiblaVec3(r * math.sin(a), r * math.cos(a), 0.015));
      if (i == 0) {
        path.moveTo(pt.offset.dx, pt.offset.dy);
      } else {
        path.lineTo(pt.offset.dx, pt.offset.dy);
      }
      if (i == steps - 1) prevTip = pt.offset;
      if (i == steps) endTip = pt.offset;
    }

    final arcColor = deltaDeg.abs() <= QiblaMath.approachingThresholdDeg
        ? goldColor
        : accentColor;
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 3.2
        ..strokeCap = StrokeCap.round
        ..color = arcColor.withValues(alpha: 0.82),
    );

    if (prevTip != null && endTip != null) {
      final dir = endTip - prevTip;
      final len = dir.distance;
      if (len > 0.5) {
        final ux = dir.dx / len;
        final uy = dir.dy / len;
        const headLen = 8.5;
        const spread = 5.0;
        final arrow = Path()
          ..moveTo(endTip.dx, endTip.dy)
          ..lineTo(
            endTip.dx - ux * headLen - uy * spread,
            endTip.dy - uy * headLen + ux * spread,
          )
          ..lineTo(
            endTip.dx - ux * headLen + uy * spread,
            endTip.dy - uy * headLen - ux * spread,
          )
          ..close();
        canvas.drawPath(
          arrow,
          Paint()..color = arcColor.withValues(alpha: 0.92),
        );
      }
    }
  }
}
