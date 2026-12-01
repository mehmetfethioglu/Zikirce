import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Üst tanıtım kartında 8 köşeli Selçuklu yıldızı ve kubbe kemeri çizgilerini
/// hafif altın/zümrüt tonlarında çizen CustomPainter arka plan dokusu.
class SeljukGuideHeaderPainter extends CustomPainter {
  final Color accentColor;
  final bool isDark;

  const SeljukGuideHeaderPainter({
    required this.accentColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final strokePaint = Paint()
      ..color = accentColor.withValues(alpha: isDark ? 0.14 : 0.11)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final subtlePaint = Paint()
      ..color = accentColor.withValues(alpha: isDark ? 0.08 : 0.06)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;

    final center = Offset(size.width - 42, 44);
    _drawSeljukStar(canvas, center, 52, strokePaint);
    _drawSeljukStar(canvas, center, 34, subtlePaint);
    _drawSeljukStar(canvas, Offset(34, size.height - 22), 36, subtlePaint);

    final archPath = Path()
      ..moveTo(size.width * 0.55, size.height)
      ..quadraticBezierTo(
        size.width * 0.78,
        size.height * 0.18,
        size.width,
        size.height * 0.32,
      );
    canvas.drawPath(archPath, subtlePaint);
  }

  void _drawSeljukStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    const int points = 8;
    final path1 = Path();
    final path2 = Path();

    for (int i = 0; i < 4; i++) {
      final angle1 = i * math.pi / 2;
      final angle2 = angle1 + (math.pi / 4);
      final p1 = Offset(
        center.dx + radius * math.cos(angle1),
        center.dy + radius * math.sin(angle1),
      );
      final p2 = Offset(
        center.dx + radius * math.cos(angle2),
        center.dy + radius * math.sin(angle2),
      );
      if (i == 0) {
        path1.moveTo(p1.dx, p1.dy);
        path2.moveTo(p2.dx, p2.dy);
      } else {
        path1.lineTo(p1.dx, p1.dy);
        path2.lineTo(p2.dx, p2.dy);
      }
    }
    path1.close();
    path2.close();
    canvas.drawPath(path1, paint);
    canvas.drawPath(path2, paint);

    final innerPath = Path();
    final innerRadius = radius * 0.42;
    for (int i = 0; i < points; i++) {
      final angle = i * (2 * math.pi / points);
      final pt = Offset(
        center.dx + innerRadius * math.cos(angle),
        center.dy + innerRadius * math.sin(angle),
      );
      if (i == 0) {
        innerPath.moveTo(pt.dx, pt.dy);
      } else {
        innerPath.lineTo(pt.dx, pt.dy);
      }
    }
    innerPath.close();
    canvas.drawPath(innerPath, paint);
  }

  @override
  bool shouldRepaint(covariant SeljukGuideHeaderPainter oldDelegate) {
    return oldDelegate.accentColor != accentColor ||
        oldDelegate.isDark != isDark;
  }
}
