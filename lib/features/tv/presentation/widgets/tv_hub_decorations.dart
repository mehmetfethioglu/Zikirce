import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';

/// Sağ Hero Kart içinde yer alan Tek Sayfa Tam Ekran Mushaf-ı Şerîf Minyatür İllüstrasyonu.
class MiniMushafSinglePageIllustration extends StatelessWidget {
  final int pageNo;

  const MiniMushafSinglePageIllustration({
    super.key,
    required this.pageNo,
  });

  @override
  Widget build(BuildContext context) {
    const primaryLeather = Color(0xFF144533);
    const secondaryLeather = Color(0xFF0B291E);
    const goldAccent = Color(0xFFD4AF37);

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [primaryLeather, secondaryLeather],
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: goldAccent.withValues(alpha: 0.75),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.28),
            blurRadius: 14,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: const Color(0xFFF6EFE0),
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: goldAccent.withValues(alpha: 0.55),
            width: 1.0,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              height: 14,
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: goldAccent.withValues(alpha: 0.26),
                borderRadius: BorderRadius.circular(4),
              ),
              child: const QuranStyleArabicText(
                text: 'سُورَةُ الْبَقَرَةِ',
                fontSize: 10,
                height: 1.35,
                color: Color(0xFF5A4638),
                textAlign: TextAlign.center,
                boldOverride: true,
                highlightDivineOverride: false,
              ),
            ),
            const SizedBox(height: 8),
            for (int i = 0; i < 7; i++)
              Container(
                height: 5,
                margin: const EdgeInsets.only(bottom: 5),
                decoration: BoxDecoration(
                  color: const Color(0xFF2C1E18).withValues(alpha: 0.38),
                  borderRadius: BorderRadius.circular(2.5),
                ),
              ),
            const Spacer(),
            Align(
              alignment: Alignment.bottomCenter,
              child: Text(
                'Sayfa $pageNo',
                style: const TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.w800,
                  color: Color(0xFF5A4638),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Zikirce Arka Plan Selçuklu Sekiz Köşeli Yıldız & Geometrik Desen Ressamı.
class ZikirceSeljukBackgroundPainter extends CustomPainter {
  final Color accentColor;
  final bool isDark;

  const ZikirceSeljukBackgroundPainter({
    required this.accentColor,
    required this.isDark,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = accentColor.withValues(alpha: isDark ? 0.045 : 0.055)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;

    final centers = <Offset>[
      Offset(size.width * 0.88, size.height * 0.18),
      Offset(size.width * 0.14, size.height * 0.82),
    ];

    for (final c in centers) {
      for (final radius in <double>[65, 115, 165]) {
        _drawEightPointedStar(canvas, c, radius, paint);
      }
    }
  }

  void _drawEightPointedStar(
    Canvas canvas,
    Offset center,
    double radius,
    Paint paint,
  ) {
    final path = Path();
    const points = 8;
    for (int i = 0; i < points * 2; i++) {
      final r = i.isEven ? radius : radius * 0.68;
      final angle = (i * math.pi) / points;
      final x = center.dx + r * math.cos(angle);
      final y = center.dy + r * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant ZikirceSeljukBackgroundPainter oldDelegate) {
    return oldDelegate.accentColor != accentColor ||
        oldDelegate.isDark != isDark;
  }
}
