import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Deep luminous petroleum-teal game arena backdrop matching Cuhela's palette
/// (#274C56, #3E8E7E, #E7A84E, #D96C2C, #F6E2B3).
class SessionArenaBackdrop extends StatelessWidget {
  const SessionArenaBackdrop({
    super.key,
    required this.child,
    this.isComboHot = false,
    this.isUrgent = false,
  });

  final Widget child;
  final bool isComboHot;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color(0xFF2F5E6A),
            Color(0xFF274C56),
            Color(0xFF162E35),
          ],
          stops: [0.0, 0.52, 1.0],
        ),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: CustomPaint(
              painter: _ArenaAtmospherePainter(
                isComboHot: isComboHot,
                isUrgent: isUrgent,
              ),
            ),
          ),
          child,
        ],
      ),
    );
  }
}

class _ArenaAtmospherePainter extends CustomPainter {
  const _ArenaAtmospherePainter({
    required this.isComboHot,
    required this.isUrgent,
  });

  final bool isComboHot;
  final bool isUrgent;

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    _drawSpotlightAndHexes(canvas, size, rect);
    _drawStardust(canvas, size);
    _drawEdgeAura(canvas, rect);
  }

  void _drawSpotlightAndHexes(Canvas canvas, Size size, Rect rect) {
    final centerGlow = Paint()
      ..shader = RadialGradient(
        center: const Alignment(0, -0.05),
        radius: 0.78,
        colors: [
          const Color(0xFF3E8E7E).withValues(alpha: 0.34),
          const Color(0xFFE7A84E).withValues(alpha: 0.08),
          Colors.transparent,
        ],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, centerGlow);

    const hexSpecs = [
      (0.10, 0.18, 44.0, 0.06),
      (0.90, 0.24, 58.0, 0.05),
      (0.14, 0.78, 52.0, 0.05),
      (0.88, 0.72, 38.0, 0.06),
    ];
    for (final (hx, hy, radius, alpha) in hexSpecs) {
      _drawHexSilhouette(
        canvas,
        Offset(size.width * hx, size.height * hy),
        radius,
        const Color(0xFFF6E2B3).withValues(alpha: alpha),
      );
    }
  }

  void _drawStardust(Canvas canvas, Size size) {
    final starPaint =
        Paint()..color = const Color(0xFFF6E2B3).withValues(alpha: 0.22);
    const stars = [
      (0.18, 0.11, 1.8),
      (0.82, 0.13, 2.1),
      (0.08, 0.44, 1.5),
      (0.93, 0.48, 1.9),
      (0.22, 0.86, 1.6),
      (0.76, 0.88, 2.0),
    ];
    for (final (sx, sy, r) in stars) {
      canvas.drawCircle(
        Offset(size.width * sx, size.height * sy),
        r,
        starPaint,
      );
    }
  }

  void _drawEdgeAura(Canvas canvas, Rect rect) {
    if (isComboHot) {
      final comboPaint = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.92,
          colors: [
            Colors.transparent,
            const Color(0xFFE7A84E).withValues(alpha: 0.20),
          ],
          stops: const [0.65, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, comboPaint);
    }
    if (isUrgent) {
      final urgentPaint = Paint()
        ..shader = RadialGradient(
          center: Alignment.center,
          radius: 0.95,
          colors: [
            Colors.transparent,
            const Color(0xFFD96C2C).withValues(alpha: 0.26),
          ],
          stops: const [0.62, 1.0],
        ).createShader(rect);
      canvas.drawRect(rect, urgentPaint);
    }
  }

  void _drawHexSilhouette(
    Canvas canvas,
    Offset center,
    double radius,
    Color color,
  ) {
    final path = Path();
    for (var i = 0; i < 6; i++) {
      final angle = (math.pi / 3) * i - math.pi / 6;
      final pt = Offset(
        center.dx + radius * math.cos(angle),
        center.dy + radius * math.sin(angle),
      );
      if (i == 0) {
        path.moveTo(pt.dx, pt.dy);
      } else {
        path.lineTo(pt.dx, pt.dy);
      }
    }
    path.close();
    canvas.drawPath(path, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _ArenaAtmospherePainter oldDelegate) {
    return oldDelegate.isComboHot != isComboHot ||
        oldDelegate.isUrgent != isUrgent;
  }
}
