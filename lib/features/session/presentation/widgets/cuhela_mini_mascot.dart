import 'package:flutter/material.dart';

/// Reactive mini scholar-lantern companion displayed in the session word tray.
class CuhelaMiniMascot extends StatelessWidget {
  const CuhelaMiniMascot({
    super.key,
    required this.isComboHot,
    required this.isUrgent,
    required this.hasProgress,
  });

  final bool isComboHot;
  final bool isUrgent;
  final bool hasProgress;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 44,
      height: 50,
      child: CustomPaint(
        painter: _MiniMascotPainter(
          isComboHot: isComboHot,
          isUrgent: isUrgent,
          hasProgress: hasProgress,
        ),
      ),
    );
  }
}

class _MiniMascotPainter extends CustomPainter {
  const _MiniMascotPainter({
    required this.isComboHot,
    required this.isUrgent,
    required this.hasProgress,
  });

  final bool isComboHot;
  final bool isUrgent;
  final bool hasProgress;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    _drawAntennaAndTunic(canvas, cx);
    _drawHeadAndFace(canvas, cx);
  }

  void _drawAntennaAndTunic(Canvas canvas, double cx) {
    final haloColor = isUrgent
        ? const Color(0xFFD96C2C)
        : (isComboHot ? const Color(0xFFE7A84E) : const Color(0xFF3E8E7E));
    canvas.drawCircle(
      Offset(cx, 7),
      hasProgress || isComboHot ? 9 : 6,
      Paint()..color = haloColor.withValues(alpha: 0.34),
    );
    canvas.drawLine(
      Offset(cx, 15),
      Offset(cx, 7),
      Paint()
        ..color = const Color(0xFFE7A84E)
        ..strokeWidth = 2.4
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(Offset(cx, 6.5), 4.2, Paint()..color = haloColor);

    final bodyRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(cx, 38), width: 24, height: 18),
      const Radius.circular(9),
    );
    canvas.drawRRect(
      bodyRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFE7A84E), Color(0xFFD96C2C)],
        ).createShader(bodyRect.outerRect),
    );
  }

  void _drawHeadAndFace(Canvas canvas, double cx) {
    final headRect = Rect.fromCenter(
      center: Offset(cx, 23),
      width: 28,
      height: 22,
    );
    canvas.drawOval(
      headRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFFFFFDF8), Color(0xFFF6E2B3)],
        ).createShader(headRect),
    );

    final capPaint = Paint()..color = const Color(0xFF3E8E7E);
    for (final dx in [-14.5, 14.5]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx + dx, 23), width: 5, height: 11),
          const Radius.circular(3),
        ),
        capPaint,
      );
    }

    final eyePaint = Paint()..color = const Color(0xFF1B363E);
    final glint = Paint()..color = Colors.white;
    for (final ex in [-5.2, 5.2]) {
      canvas.drawCircle(Offset(cx + ex, 22), 2.5, eyePaint);
      canvas.drawCircle(Offset(cx + ex - 0.7, 21.1), 0.9, glint);
    }

    final mouthPaint = Paint()
      ..color = const Color(0xFF1B363E)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.7
      ..strokeCap = StrokeCap.round;
    final mouthPath = Path();
    if (isUrgent) {
      mouthPath.moveTo(cx - 3.5, 29);
      mouthPath.quadraticBezierTo(cx, 26.8, cx + 3.5, 29);
    } else {
      mouthPath.moveTo(cx - 4, 27.5);
      mouthPath.quadraticBezierTo(cx, isComboHot ? 31 : 29.8, cx + 4, 27.5);
    }
    canvas.drawPath(mouthPath, mouthPaint);
  }

  @override
  bool shouldRepaint(covariant _MiniMascotPainter oldDelegate) {
    return oldDelegate.isComboHot != isComboHot ||
        oldDelegate.isUrgent != isUrgent ||
        oldDelegate.hasProgress != hasProgress;
  }
}
