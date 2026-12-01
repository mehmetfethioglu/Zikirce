import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'qibla_3d_math.dart';

abstract final class Qibla3DEffectsLayers {
  static void paintNurCorridor(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double relKaabaRad,
    required double intensity,
    required bool isLockedVisual,
    required Color goldColor,
    required Color accentColor,
  }) {
    final dirX = math.sin(relKaabaRad);
    final dirY = math.cos(relKaabaRad);
    final perpX = dirY;
    final perpY = -dirX;
    const reach = Qibla3DProjection.kaabaRadius - 0.36;

    final startL = project(const QiblaVec3(-0.17, 0.42, 0.01));
    final startR = project(const QiblaVec3(0.17, 0.42, 0.01));
    final endL = project(
      QiblaVec3(reach * dirX - perpX * 0.28, reach * dirY - perpY * 0.28, 0.01),
    );
    final endR = project(
      QiblaVec3(reach * dirX + perpX * 0.28, reach * dirY + perpY * 0.28, 0.01),
    );

    final path = Path()
      ..moveTo(startL.offset.dx, startL.offset.dy)
      ..lineTo(startR.offset.dx, startR.offset.dy)
      ..lineTo(endR.offset.dx, endR.offset.dy)
      ..lineTo(endL.offset.dx, endL.offset.dy)
      ..close();

    final beamColor = isLockedVisual ? goldColor : accentColor;
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[
            beamColor.withValues(alpha: 0.14 + intensity * 0.30),
            goldColor.withValues(alpha: 0.06 + intensity * 0.22),
          ],
        ).createShader(path.getBounds()),
    );
  }

  static void paintTakbirGroundRipple(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double takbirProgress,
    required Color goldColor,
  }) {
    final t = (takbirProgress / 0.85).clamp(0.0, 1.0);
    final r = 0.32 + t * 0.78;
    final alpha = (1.0 - t) * 0.55;
    final path = Path();
    const segs = 36;
    for (var i = 0; i <= segs; i++) {
      final a = (i / segs) * 2.0 * math.pi;
      final pt = project(
        QiblaVec3(r * math.sin(a), -0.34 + r * math.cos(a), 0.015),
      );
      if (i == 0) {
        path.moveTo(pt.offset.dx, pt.offset.dy);
      } else {
        path.lineTo(pt.offset.dx, pt.offset.dy);
      }
    }
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.2
        ..color = goldColor.withValues(alpha: alpha),
    );
  }

  static void paintKaabaBeacon(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double relKaabaRad,
    required double alignedGlow,
    required bool isLockedVisual,
    required double kaabaWorldHeight,
    required Color goldColor,
  }) {
    if (alignedGlow <= 0.15 && !isLockedVisual) return;

    final kx = Qibla3DProjection.kaabaRadius * math.sin(relKaabaRad);
    final ky = Qibla3DProjection.kaabaRadius * math.cos(relKaabaRad);
    final pBase = project(QiblaVec3(kx, ky, kaabaWorldHeight));
    final pTop = project(
      QiblaVec3(kx, ky, kaabaWorldHeight + 0.48 + (isLockedVisual ? 0.16 : 0.0)),
    );

    final alpha = isLockedVisual ? 0.52 : alignedGlow * 0.36;
    canvas.drawLine(
      pBase.offset,
      pTop.offset,
      Paint()
        ..strokeWidth = isLockedVisual ? 11.0 : 7.5
        ..strokeCap = StrokeCap.round
        ..shader = LinearGradient(
          begin: Alignment.bottomCenter,
          end: Alignment.topCenter,
          colors: <Color>[
            goldColor.withValues(alpha: alpha),
            goldColor.withValues(alpha: 0.0),
          ],
        ).createShader(Rect.fromPoints(pBase.offset, pTop.offset)),
    );
  }

  static void paintTakbirAuraAndCalligraphy(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double relKaabaRad,
    required double takbirProgress,
    required double kaabaWorldHeight,
    required bool isDark,
    required Color goldColor,
    required Color accentColor,
  }) {
    final peakEnvelope = math.sin(
      (takbirProgress * math.pi).clamp(0.0, math.pi),
    );
    final auraCenter = project(const QiblaVec3(0.0, -0.34, 0.54));

    if (peakEnvelope > 0.05) {
      final auraRadius = 38.0 + peakEnvelope * 28.0;
      canvas.drawCircle(
        auraCenter.offset,
        auraRadius,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.9
          ..color = goldColor.withValues(alpha: peakEnvelope * 0.42),
      );
    }

    final kx = Qibla3DProjection.kaabaRadius * math.sin(relKaabaRad);
    final ky = Qibla3DProjection.kaabaRadius * math.cos(relKaabaRad);
    final badgePos = project(QiblaVec3(kx, ky, kaabaWorldHeight + 0.32));
    final textAlpha = (takbirProgress * 1.6).clamp(0.0, 1.0);
    drawQiblaTextLabel(
      canvas,
      text: 'اَللّٰهُ أَكْبَرُ  •  Allâhu Ekber',
      center: badgePos.offset - const Offset(0, 12),
      color: (isDark ? const Color(0xFFFFE599) : accentColor)
          .withValues(alpha: textAlpha),
      fontSize: 12.5,
      fontWeight: FontWeight.w700,
    );
  }

  static void paintSpiritLevelOverlay(
    Canvas canvas, {
    required QiblaProjectFn project,
    required double pitchDeg,
    required double rollDeg,
    required Color cardBackground,
    required Color secondaryText,
  }) {
    final centerPt = project(const QiblaVec3(0.0, -0.10, 0.04));
    final bubbleOffset = Offset(
      (rollDeg / 45.0).clamp(-1.0, 1.0) * 24.0,
      -(pitchDeg / 45.0).clamp(-1.0, 1.0) * 16.0,
    );

    canvas.drawCircle(
      centerPt.offset,
      30.0,
      Paint()..color = cardBackground.withValues(alpha: 0.78),
    );
    canvas.drawCircle(
      centerPt.offset,
      30.0,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.8
        ..color = const Color(0xFFF59E0B),
    );
    canvas.drawCircle(
      centerPt.offset,
      8.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2
        ..color = secondaryText.withValues(alpha: 0.55),
    );
    canvas.drawCircle(
      centerPt.offset + bubbleOffset,
      7.5,
      Paint()..color = const Color(0xFFF59E0B),
    );
  }
}
