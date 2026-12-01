import 'dart:math';
import 'package:flutter/material.dart';
import '../../providers/dashboard_providers.dart';

/// Binlik ayırıcılı tam sayı biçimlendirici.
String formatDistributionNumber(int number) {
  final str = number.toString();
  final buffer = StringBuffer();
  for (var i = 0; i < str.length; i++) {
    if (i > 0 && (str.length - i) % 3 == 0) {
      buffer.write('.');
    }
    buffer.write(str[i]);
  }
  return buffer.toString();
}

/// Zikir dağılım halkası özel çizicisi.
class InteractiveZikirDonutPainter extends CustomPainter {
  final List<ZikirDistributionItem> items;
  final int? selectedIndex;
  final bool isDark;

  const InteractiveZikirDonutPainter({
    required this.items,
    required this.selectedIndex,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final baseRadius = (min(size.width, size.height) - 40) / 2;
    var startAngle = -pi / 2;
    const gapAngle = 0.045;

    for (var i = 0; i < items.length; i++) {
      final item = items[i];
      final isSelected = selectedIndex == i;
      final sweepAngle = max(0.01, (item.ratio * 2 * pi) - gapAngle);
      final strokeWidth = isSelected ? 26.0 : 20.0;
      final radius = isSelected ? baseRadius + 2.0 : baseRadius;

      if (isSelected) {
        final glowPaint = Paint()
          ..color = item.color.withValues(alpha: 0.35)
          ..style = PaintingStyle.stroke
          ..strokeWidth = strokeWidth + 6
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6);
        canvas.drawArc(
          Rect.fromCircle(center: center, radius: radius),
          startAngle + (gapAngle / 2),
          sweepAngle,
          false,
          glowPaint,
        );
      }

      final paint = Paint()
        ..color = item.color
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth
        ..strokeCap = StrokeCap.round;
      canvas.drawArc(
        Rect.fromCircle(center: center, radius: radius),
        startAngle + (gapAngle / 2),
        sweepAngle,
        false,
        paint,
      );

      startAngle += item.ratio * 2 * pi;
    }
  }

  @override
  bool shouldRepaint(covariant InteractiveZikirDonutPainter oldDelegate) {
    return oldDelegate.selectedIndex != selectedIndex ||
        oldDelegate.items != items ||
        oldDelegate.isDark != isDark;
  }
}
