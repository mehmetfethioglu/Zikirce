import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Paints the spiritual halo, 8-lobed rosette medallion, and swinging prayer beads.
class ZikirceLogoBeadsPainter {
  ZikirceLogoBeadsPainter._();

  static const double cx = 255.5;
  static const double cy = 256.0;
  static const double rc = 88.0;

  static const Color _beadDarkColor = Color(0xFF442410);
  static const Color _beadMidColor = Color(0xFF62371A);
  static const Color _beadLightColor = Color(0xFF86522B);

  static const List<(double, double, double)> _leftBeads = [
    (314.5, 148.5, 4.6),
    (310.5, 157.5, 4.7),
    (308.5, 167.0, 4.7),
    (308.5, 176.8, 4.7),
    (309.5, 186.6, 4.7),
    (312.5, 196.4, 4.7),
    (317.2, 206.0, 4.7),
    (323.2, 215.2, 4.7),
    (330.5, 223.8, 4.7),
    (338.8, 231.8, 4.7),
  ];

  static const List<(double, double, double)> _rightBeads = [
    (371.2, 202.0, 4.6),
    (370.5, 211.8, 4.7),
    (367.5, 221.5, 4.7),
    (361.8, 230.2, 4.7),
    (354.8, 236.8, 4.6),
  ];

  static void paintSpiritualHalo(
    Canvas canvas, {
    required double haloProgress,
    required double haloRotation,
    required Color haloColor,
  }) {
    const center = Offset(cx, cy);
    final pulse = math.sin(haloProgress * math.pi);
    final outerRadius = 175.0 + 28.0 * haloProgress + 6.0 * pulse;

    final glowPaint = Paint()
      ..shader = RadialGradient(
        colors: [
          haloColor.withValues(alpha: 0.34 * pulse),
          const Color(0xFF236B56).withValues(alpha: 0.16 * pulse),
          haloColor.withValues(alpha: 0.0),
        ],
        stops: const [0.45, 0.78, 1.0],
      ).createShader(Rect.fromCircle(center: center, radius: outerRadius));
    canvas.drawCircle(center, outerRadius, glowPaint);

    canvas.save();
    canvas.translate(cx, cy);
    canvas.rotate(haloRotation);

    final ringOpacity = (0.28 * pulse).clamp(0.0, 1.0);
    final geoPaint = Paint()
      ..color = haloColor.withValues(alpha: ringOpacity)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;

    final starSide = (158.0 + 12.0 * haloProgress) * math.sqrt(2);
    final rect = Rect.fromCenter(center: Offset.zero, width: starSide, height: starSide);
    final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(14));
    canvas.drawRRect(rrect, geoPaint);
    canvas.rotate(math.pi / 4);
    canvas.drawRRect(rrect, geoPaint);

    final orbitPaint = Paint()
      ..color = haloColor.withValues(alpha: ringOpacity * 0.7)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    canvas.drawCircle(Offset.zero, 168.0 + 14.0 * haloProgress, orbitPaint);
    canvas.restore();
  }

  static Path createRosettePath(double rLobe) {
    final sin225 = math.sin(22.5 * math.pi / 180.0);
    final cos225 = math.cos(22.5 * math.pi / 180.0);
    final rCusp = rc * cos225 +
        math.sqrt(math.max(0.0, rLobe * rLobe - (rc * sin225) * (rc * sin225))) -
        0.5;

    Path path = Path()
      ..addOval(Rect.fromCircle(center: const Offset(cx, cy), radius: rCusp));
    for (int k = 0; k < 8; k++) {
      final ang = k * (math.pi / 4.0);
      final lx = cx + rc * math.cos(ang);
      final ly = cy + rc * math.sin(ang);
      final lobePath = Path()
        ..addOval(Rect.fromCircle(center: Offset(lx, ly), radius: rLobe));
      path = Path.combine(PathOperation.union, path, lobePath);
    }
    return path;
  }

  static void paintRosetteMedallion(
    Canvas canvas, {
    required double shimmerProgress,
  }) {
    final greenPath = createRosettePath(68.5);
    final goldPath = createRosettePath(52.0);
    final creamPath = createRosettePath(40.0);

    canvas.drawShadow(greenPath, Colors.black.withValues(alpha: 0.28), 10.0, false);

    canvas.drawPath(
      greenPath,
      Paint()
        ..color = const Color(0xFF174D35)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    const goldBounds = Rect.fromLTWH(100, 100, 312, 312);
    final shimmerAngle = (shimmerProgress * 2.0 - 0.5) * math.pi;
    canvas.drawPath(
      goldPath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment(math.cos(shimmerAngle), math.sin(shimmerAngle)),
          end: Alignment(-math.cos(shimmerAngle), -math.sin(shimmerAngle)),
          colors: const [Color(0xFFC29C4D), Color(0xFFE0BF73), Color(0xFFC8A353)],
          stops: const [0.0, 0.5, 1.0],
        ).createShader(goldBounds)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );

    canvas.drawPath(
      creamPath,
      Paint()
        ..color = const Color(0xFFF1EACA)
        ..style = PaintingStyle.fill
        ..isAntiAlias = true,
    );
  }

  static void paintPrayerBeads(
    Canvas canvas, {
    required double tesbihSwingAngle,
  }) {
    const pivotX = 326.0;
    const pivotY = 140.0;
    canvas.save();
    canvas.translate(pivotX, pivotY);
    canvas.rotate(tesbihSwingAngle);
    canvas.translate(-pivotX, -pivotY);

    final darkFill = Paint()..color = _beadDarkColor..style = PaintingStyle.fill..isAntiAlias = true;
    final midFill = Paint()..color = _beadMidColor..style = PaintingStyle.fill..isAntiAlias = true;
    final lightFill = Paint()..color = _beadLightColor..style = PaintingStyle.fill..isAntiAlias = true;

    _drawStrapAndCords(canvas, darkFill);
    for (final (bx, by, br) in _leftBeads) {
      _drawSingleBead(canvas, bx, by, br, darkFill, midFill, lightFill);
    }
    for (final (bx, by, br) in _rightBeads) {
      _drawSingleBead(canvas, bx, by, br, darkFill, midFill, lightFill);
    }
    _drawImameAndTassel(canvas, darkFill, midFill, lightFill);
    canvas.restore();
  }

  static void _drawStrapAndCords(Canvas canvas, Paint darkFill) {
    final strapPath = Path()
      ..moveTo(315.5, 146.0)..lineTo(319.0, 140.0)..lineTo(324.5, 137.8)
      ..lineTo(331.5, 139.5)..lineTo(336.0, 143.0)..lineTo(329.5, 143.2)
      ..lineTo(323.5, 143.8)..lineTo(318.5, 147.8)..close();
    canvas.drawPath(strapPath, darkFill);

    final cordPaint = Paint()
      ..color = _beadDarkColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;

    final leftCord = Path()
      ..moveTo(316.0, 146.0)..lineTo(310.5, 156.5)..lineTo(308.5, 166.5)
      ..lineTo(308.5, 177.0)..lineTo(309.5, 187.0)..lineTo(312.5, 197.0)
      ..lineTo(317.5, 207.0)..lineTo(323.5, 216.0)..lineTo(330.5, 224.5)
      ..lineTo(338.5, 232.0)..lineTo(348.0, 240.0);
    canvas.drawPath(leftCord, cordPaint);

    final rightCord = Path()
      ..moveTo(371.5, 199.0)..lineTo(371.0, 202.0)..lineTo(370.5, 212.0)
      ..lineTo(367.5, 222.0)..lineTo(361.5, 231.0)..lineTo(354.5, 236.5)
      ..lineTo(348.0, 240.0);
    canvas.drawPath(rightCord, cordPaint);
  }

  static void _drawSingleBead(
    Canvas canvas,
    double bx,
    double by,
    double br,
    Paint darkFill,
    Paint midFill,
    Paint lightFill,
  ) {
    canvas.drawCircle(Offset(bx, by), br, darkFill);
    canvas.drawOval(
      Rect.fromLTRB(bx - br * 0.78, by - br * 0.78, bx + br * 0.65, by + br * 0.65),
      midFill,
    );
    canvas.drawOval(
      Rect.fromLTRB(bx - br * 0.45, by - br * 0.45, bx + br * 0.15, by + br * 0.15),
      lightFill,
    );
  }

  static void _drawImameAndTassel(
    Canvas canvas,
    Paint darkFill,
    Paint midFill,
    Paint lightFill,
  ) {
    _drawSingleBead(canvas, 348.0, 242.5, 5.0, darkFill, midFill, lightFill);
    final imamePath = Path()
      ..moveTo(346.0, 246.5)..lineTo(350.0, 246.5)
      ..lineTo(349.5, 256.5)..lineTo(346.5, 256.5)..close();
    canvas.drawPath(imamePath, midFill);
    _drawSingleBead(canvas, 348.0, 256.8, 2.8, darkFill, midFill, lightFill);

    final tasselPath = Path()
      ..moveTo(345.8, 258.5)..lineTo(350.2, 258.5)..lineTo(354.5, 275.5)
      ..lineTo(352.0, 278.5)..lineTo(348.0, 279.2)..lineTo(344.0, 278.5)
      ..lineTo(341.5, 275.5)..close();
    canvas.drawPath(tasselPath, darkFill);

    final threadPaint = Paint()
      ..color = _beadMidColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2
      ..strokeCap = StrokeCap.round
      ..isAntiAlias = true;
    for (final txOff in const [-2.2, 0.0, 2.2]) {
      canvas.drawLine(Offset(348.0 + txOff * 0.4, 260.0), Offset(348.0 + txOff, 277.0), threadPaint);
    }
  }
}
