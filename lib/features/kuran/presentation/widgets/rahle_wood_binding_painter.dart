import 'package:flutter/material.dart';

/// Ceviz/abanoz ahşap rahle kanatları, sedef kakma geometrik köşe motifleri,
/// deri cilt payı, katmanlı kitap yaprakları, orta cilt oluğu gölgesi (central spine shadow)
/// ve üstten sarkan kırmızı/altın ipek kitap ayracı kurdelesini çizen CustomPainter.
class RahleWoodAndBindingPainter extends CustomPainter {
  final Color paperColor;
  final Color accentColor;
  final Color leatherColor;
  final bool isDark;
  final bool isBookmarked;

  const RahleWoodAndBindingPainter({
    required this.paperColor,
    required this.accentColor,
    required this.leatherColor,
    required this.isDark,
    required this.isBookmarked,
  });

  @override
  void paint(Canvas canvas, Size size) {
    _paintWoodAndLeather(canvas, size);
    final spreadRect = Rect.fromLTWH(28, 16, size.width - 56, size.height - 36);
    _paintPagesAndFrame(canvas, size, spreadRect);
    _paintSpineAndRibbon(canvas, size, spreadRect);
  }

  void _paintWoodAndLeather(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final woodRect = RRect.fromRectAndRadius(Rect.fromLTWH(0, 4, w, h - 4), const Radius.circular(22));
    final woodPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [Color(0xFF3E2415), Color(0xFF26140B), Color(0xFF472918)],
      ).createShader(Rect.fromLTWH(0, 0, w, h));
    canvas.drawRRect(woodRect, woodPaint);

    _drawMotherOfPearlCorner(canvas, const Offset(16, 18));
    _drawMotherOfPearlCorner(canvas, Offset(w - 16, 18));
    _drawMotherOfPearlCorner(canvas, Offset(16, h - 18));
    _drawMotherOfPearlCorner(canvas, Offset(w - 16, h - 18));

    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(10, 8, w - 20, h - 18), const Radius.circular(18)),
      Paint()..color = leatherColor,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(Rect.fromLTWH(14, 12, w - 28, h - 26), const Radius.circular(15)),
      Paint()
        ..color = accentColor.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
  }

  void _paintPagesAndFrame(Canvas canvas, Size size, Rect spreadRect) {
    final w = size.width;
    final h = size.height;
    final pageStackPaint = Paint()
      ..color = paperColor.withValues(alpha: 0.82)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    for (int i = 0; i < 4; i++) {
      final inset = 18.0 + (i * 2.5);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(inset, 14 + (i * 1.0), w - (inset * 2), h - 30 - (i * 2.0)),
          const Radius.circular(13),
        ),
        pageStackPaint,
      );
    }

    canvas.drawRRect(RRect.fromRectAndRadius(spreadRect, const Radius.circular(12)), Paint()..color = paperColor);

    final innerFramePaint = Paint()
      ..color = accentColor.withValues(alpha: isDark ? 0.35 : 0.42)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.0;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(34, 22, (w * 0.5) - 48, h - 48), const Radius.circular(8)), innerFramePaint);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH((w * 0.5) + 14, 22, (w * 0.5) - 48, h - 48), const Radius.circular(8)), innerFramePaint);
  }

  void _paintSpineAndRibbon(Canvas canvas, Size size, Rect spreadRect) {
    final centerX = size.width * 0.5;
    final h = size.height;

    final spineShadowRect = Rect.fromLTWH(centerX - 26, spreadRect.top, 52, spreadRect.height);
    final spineShadowPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.centerLeft,
        end: Alignment.centerRight,
        colors: [
          Colors.black.withValues(alpha: 0.0),
          Colors.black.withValues(alpha: isDark ? 0.28 : 0.14),
          Colors.black.withValues(alpha: isDark ? 0.55 : 0.32),
          Colors.black.withValues(alpha: isDark ? 0.28 : 0.14),
          Colors.black.withValues(alpha: 0.0),
        ],
        stops: const [0.0, 0.32, 0.5, 0.68, 1.0],
      ).createShader(spineShadowRect);
    canvas.drawRect(spineShadowRect, spineShadowPaint);

    canvas.drawLine(
      Offset(centerX, spreadRect.top),
      Offset(centerX, spreadRect.bottom),
      Paint()
        ..color = leatherColor.withValues(alpha: 0.65)
        ..strokeWidth = 1.5,
    );

    final ribbonHeight = isBookmarked ? h * 0.32 : h * 0.14;
    final ribbonPath = Path()
      ..moveTo(centerX - 6, spreadRect.top - 4)
      ..lineTo(centerX + 6, spreadRect.top - 4)
      ..lineTo(centerX + 6, spreadRect.top + ribbonHeight)
      ..lineTo(centerX, spreadRect.top + ribbonHeight - 9)
      ..lineTo(centerX - 6, spreadRect.top + ribbonHeight)
      ..close();

    final ribbonPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Color(0xFFB71C1C), Color(0xFFD32F2F), Color(0xFF8E0000)],
      ).createShader(Rect.fromLTWH(centerX - 6, spreadRect.top - 4, 12, ribbonHeight + 4));
    canvas.drawPath(ribbonPath, ribbonPaint);

    canvas.drawPath(
      ribbonPath,
      Paint()
        ..color = accentColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  void _drawMotherOfPearlCorner(Canvas canvas, Offset center) {
    final pearlPaint = Paint()
      ..color = const Color(0xFFF3EFE6).withValues(alpha: 0.75)
      ..style = PaintingStyle.fill;
    final path = Path()
      ..moveTo(center.dx, center.dy - 5)
      ..lineTo(center.dx + 5, center.dy)
      ..lineTo(center.dx, center.dy + 5)
      ..lineTo(center.dx - 5, center.dy)
      ..close();
    canvas.drawPath(path, pearlPaint);
  }

  @override
  bool shouldRepaint(covariant RahleWoodAndBindingPainter oldDelegate) {
    return oldDelegate.paperColor != paperColor ||
        oldDelegate.accentColor != accentColor ||
        oldDelegate.leatherColor != leatherColor ||
        oldDelegate.isDark != isDark ||
        oldDelegate.isBookmarked != isBookmarked;
  }
}
