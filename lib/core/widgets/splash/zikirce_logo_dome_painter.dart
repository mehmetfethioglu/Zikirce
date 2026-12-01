import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Paints the Green Dome (Kubbe-i Hadra), golden finial, and 12 shimmering arched windows.
class ZikirceLogoDomePainter {
  ZikirceLogoDomePainter._();

  static const double dcx = 252.2;

  static const List<(double, double)> _domeProfile = [
    (186.5, 9.2), (189.0, 12.8), (192.0, 17.0), (195.0, 21.2), (198.0, 25.5),
    (201.0, 29.8), (204.0, 33.8), (207.0, 37.8), (210.0, 41.6), (213.0, 45.2),
    (216.0, 49.0), (219.0, 52.2), (222.0, 54.8), (225.0, 57.2), (228.0, 59.3),
    (231.0, 61.0), (234.0, 62.4), (237.0, 63.6), (240.0, 64.8), (243.0, 65.8),
    (246.0, 66.6), (249.0, 67.3), (252.0, 68.0), (255.0, 68.5), (258.0, 69.0),
    (261.0, 69.3), (264.0, 69.5), (268.0, 69.8), (272.0, 70.0),
  ];

  static const List<(double, double, double, double)> _upperWindows = [
    (189.5, 293.0, 5.8, 9.0),
    (211.0, 291.2, 6.2, 9.5),
    (237.0, 289.8, 6.4, 9.8),
    (267.5, 289.8, 6.4, 9.8),
    (293.0, 291.2, 6.2, 9.5),
    (314.5, 293.0, 5.8, 9.0),
  ];

  static const List<(double, double, double, double)> _lowerWindows = [
    (187.5, 312.5, 7.2, 11.2),
    (210.0, 310.8, 7.8, 11.8),
    (236.5, 309.5, 8.2, 12.0),
    (268.0, 309.5, 8.2, 12.0),
    (294.0, 310.8, 7.8, 11.8),
    (317.0, 312.5, 7.2, 11.2),
  ];

  static Path createArchedBandPath(
    double xLeft,
    double xRight,
    double yTopEdge,
    double yBotEdge, {
    double archLift = 4.2,
    int steps = 28,
  }) {
    final path = Path();
    for (int i = 0; i <= steps; i++) {
      final t = i / steps;
      final x = xLeft + (xRight - xLeft) * t;
      final lift = archLift * (1.0 - 4.0 * (t - 0.5) * (t - 0.5));
      if (i == 0) {
        path.moveTo(x, yTopEdge - lift);
      } else {
        path.lineTo(x, yTopEdge - lift);
      }
    }
    for (int i = steps; i >= 0; i--) {
      final t = i / steps;
      final x = xLeft + (xRight - xLeft) * t;
      final lift = archLift * (1.0 - 4.0 * (t - 0.5) * (t - 0.5));
      path.lineTo(x, yBotEdge - lift);
    }
    path.close();
    return path;
  }

  static void paintGreenDomeAndWindows(
    Canvas canvas, {
    required double shimmerProgress,
  }) {
    _paintFinial(canvas, shimmerProgress);
    _paintDomeBodyAndTieredBase(canvas);
    for (int i = 0; i < _upperWindows.length; i++) {
      final (wcx, yt, w, h) = _upperWindows[i];
      _drawArchedWindow(canvas, wcx, yt, w, h, i / 6.0, shimmerProgress);
    }
    for (int i = 0; i < _lowerWindows.length; i++) {
      final (wcx, yt, w, h) = _lowerWindows[i];
      _drawArchedWindow(canvas, wcx, yt, w, h, (i + 0.5) / 6.0, shimmerProgress);
    }
  }

  static void _paintFinial(Canvas canvas, double shimmerProgress) {
    final goldMain = Paint()..color = const Color(0xFFC59E4F)..style = PaintingStyle.fill..isAntiAlias = true;
    final goldLight = Paint()..color = const Color(0xFFDAB562)..style = PaintingStyle.fill..isAntiAlias = true;
    final goldDark = Paint()..color = const Color(0xFFA68138)..style = PaintingStyle.fill..isAntiAlias = true;

    final spirePath = Path()
      ..moveTo(dcx, 146.0)..lineTo(dcx + 1.4, 155.5)..lineTo(dcx + 2.2, 176.5)
      ..lineTo(dcx + 10.5, 187.5)..lineTo(dcx - 10.5, 187.5)..lineTo(dcx - 2.2, 176.5)
      ..lineTo(dcx - 1.4, 155.5)..close();
    canvas.drawPath(spirePath, goldMain);

    final pedLeft = Path()
      ..moveTo(dcx, 176.5)..lineTo(dcx - 3.8, 177.5)..lineTo(dcx - 10.5, 187.5)..lineTo(dcx, 187.5)..close();
    final pedRight = Path()
      ..moveTo(dcx, 176.5)..lineTo(dcx + 3.8, 177.5)..lineTo(dcx + 10.5, 187.5)..lineTo(dcx, 187.5)..close();
    canvas.drawPath(pedLeft, goldLight);
    canvas.drawPath(pedRight, goldDark);

    const upperSphere = Rect.fromLTRB(dcx - 3.8, 155.9, dcx + 3.8, 163.1);
    canvas.drawOval(upperSphere, goldMain);
    canvas.drawArc(upperSphere, math.pi / 2, math.pi, true, goldLight);

    const lowerSphere = Rect.fromLTRB(dcx - 4.6, 165.1, dcx + 4.6, 173.9);
    canvas.drawOval(lowerSphere, goldMain);
    canvas.drawArc(lowerSphere, math.pi / 2, math.pi, true, goldLight);

    canvas.drawOval(const Rect.fromLTRB(dcx - 4.2, 175.3, dcx + 4.2, 178.3), goldMain);

    final finialGlowAlpha = math.sin(shimmerProgress * math.pi).clamp(0.0, 1.0);
    if (finialGlowAlpha > 0.01) {
      const finialCenter = Offset(dcx, 158.0);
      canvas.drawCircle(
        finialCenter,
        22.0,
        Paint()
          ..shader = RadialGradient(
            colors: [
              const Color(0xFFFFE599).withValues(alpha: 0.65 * finialGlowAlpha),
              const Color(0xFFD4A574).withValues(alpha: 0.0),
            ],
          ).createShader(Rect.fromCircle(center: finialCenter, radius: 22.0)),
      );
    }
  }

  static void _paintDomeBodyAndTieredBase(Canvas canvas) {
    final leftDomePath = Path()..moveTo(dcx, 186.5);
    final rightDomePath = Path()..moveTo(dcx, 186.5);
    for (final (y, hw) in _domeProfile) {
      leftDomePath.lineTo(dcx - hw, y);
      rightDomePath.lineTo(dcx + hw, y);
    }
    leftDomePath..lineTo(dcx, 272.0)..close();
    rightDomePath..lineTo(dcx, 272.0)..close();

    final emeraldLeft = Paint()..color = const Color(0xFF2D683F)..style = PaintingStyle.fill..isAntiAlias = true;
    final emeraldRight = Paint()..color = const Color(0xFF154B31)..style = PaintingStyle.fill..isAntiAlias = true;
    canvas.drawPath(leftDomePath, emeraldLeft);
    canvas.drawPath(rightDomePath, emeraldRight);

    final capPath = Path()
      ..moveTo(dcx - 9.2, 186.5)..lineTo(dcx + 9.2, 186.5)
      ..lineTo(dcx + 12.8, 189.0)..lineTo(dcx - 12.8, 189.0)..close();
    canvas.drawPath(capPath, Paint()..color = const Color(0xFF0D3724));

    final emeraldDarkBand = Paint()..color = const Color(0xFF113F29)..style = PaintingStyle.fill..isAntiAlias = true;
    final emeraldMidBand = Paint()..color = const Color(0xFF245A37)..style = PaintingStyle.fill..isAntiAlias = true;

    canvas.drawPath(createArchedBandPath(dcx - 70.5, dcx + 70.5, 269.0, 274.0, archLift: 4.0), emeraldMidBand);
    canvas.drawPath(createArchedBandPath(dcx, dcx + 70.5, 269.0, 274.0, archLift: 4.0), Paint()..color = const Color(0xFF184F32));
    canvas.drawPath(createArchedBandPath(dcx - 73.0, dcx + 73.0, 274.0, 286.0, archLift: 4.2), emeraldDarkBand);
    canvas.drawPath(createArchedBandPath(dcx - 74.2, dcx + 74.2, 285.5, 304.0, archLift: 4.4), emeraldLeft);

    final upperRightShade = Path()
      ..moveTo(dcx + 25.0, 282.0)..lineTo(dcx + 74.2, 285.5)
      ..lineTo(dcx + 74.2, 304.0)..lineTo(dcx + 25.0, 300.5)..close();
    canvas.drawPath(upperRightShade, Paint()..color = const Color(0xFF1B5435));
    canvas.drawPath(createArchedBandPath(dcx - 76.5, dcx + 76.5, 302.5, 307.0, archLift: 4.5), emeraldDarkBand);
    canvas.drawPath(createArchedBandPath(dcx - 76.5, dcx + 76.5, 306.5, 328.5, archLift: 4.6), Paint()..color = const Color(0xFF164C32));

    final leftButtress = Path()
      ..moveTo(dcx - 83.0, 310.0)..lineTo(dcx - 75.5, 309.5)..lineTo(dcx - 75.5, 329.5)..lineTo(dcx - 83.0, 330.0)..close();
    final rightButtress = Path()
      ..moveTo(dcx + 75.5, 309.5)..lineTo(dcx + 83.0, 310.0)..lineTo(dcx + 83.0, 330.0)..lineTo(dcx + 75.5, 329.5)..close();
    canvas.drawPath(leftButtress, Paint()..color = const Color(0xFF14482F));
    canvas.drawPath(rightButtress, emeraldDarkBand);
    canvas.drawPath(createArchedBandPath(dcx - 88.0, dcx + 88.0, 326.5, 331.2, archLift: 4.8), Paint()..color = const Color(0xFF12442D));
  }

  static void _drawArchedWindow(
    Canvas canvas,
    double wcx,
    double yTop,
    double w,
    double h,
    double phaseOffset,
    double shimmerProgress,
  ) {
    final r = w / 2.0;
    final wave = math.sin((shimmerProgress * 1.4 - phaseOffset * 0.45) * math.pi);
    final glowFactor = wave.clamp(0.0, 1.0);
    final winColor = Color.lerp(const Color(0xFFCDA856), const Color(0xFFFFE494), glowFactor * 0.75)!;

    final winPath = Path()
      ..addOval(Rect.fromLTRB(wcx - r, yTop, wcx + r, yTop + w))
      ..addRect(Rect.fromLTRB(wcx - r, yTop + r, wcx + r, yTop + h));

    if (glowFactor > 0.05) {
      canvas.drawPath(
        winPath,
        Paint()
          ..color = const Color(0xFFFFDF85).withValues(alpha: 0.35 * glowFactor)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.0),
      );
    }

    canvas.drawPath(
      winPath,
      Paint()..color = winColor..isAntiAlias = true,
    );
  }
}
