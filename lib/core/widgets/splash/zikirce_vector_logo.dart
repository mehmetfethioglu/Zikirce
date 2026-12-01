import 'package:flutter/material.dart';
import 'zikirce_logo_beads_painter.dart';
import 'zikirce_logo_dome_painter.dart';

/// 1:1 Vektörel Zikirce Logosu (8 Dilimli Zümrüt-Altın Rozet, Kubbe-i Hadra ve Tesbih).
/// Her ekran boyutunda ve DPI değerinde sıfır pikselleşme ile çalışır.
class ZikirceVectorLogo extends StatelessWidget {
  final double size;
  final double haloProgress;
  final double haloRotation;
  final double shimmerProgress;
  final double tesbihSwingAngle;
  final Color haloColor;

  const ZikirceVectorLogo({
    super.key,
    this.size = 188.0,
    this.haloProgress = 0.0,
    this.haloRotation = 0.0,
    this.shimmerProgress = 0.0,
    this.tesbihSwingAngle = 0.0,
    this.haloColor = const Color(0xFFD4A574),
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(
          size: Size.square(size),
          painter: ZikirceLogoPainter(
            haloProgress: haloProgress,
            haloRotation: haloRotation,
            shimmerProgress: shimmerProgress,
            tesbihSwingAngle: tesbihSwingAngle,
            haloColor: haloColor,
          ),
        ),
      ),
    );
  }
}

class ZikirceLogoPainter extends CustomPainter {
  final double haloProgress;
  final double haloRotation;
  final double shimmerProgress;
  final double tesbihSwingAngle;
  final Color haloColor;

  const ZikirceLogoPainter({
    required this.haloProgress,
    required this.haloRotation,
    required this.shimmerProgress,
    required this.tesbihSwingAngle,
    required this.haloColor,
  });

  static const double _canonicalSize = 512.0;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / _canonicalSize;
    canvas.save();
    canvas.scale(scale, scale);

    if (haloProgress > 0.001) {
      ZikirceLogoBeadsPainter.paintSpiritualHalo(
        canvas,
        haloProgress: haloProgress,
        haloRotation: haloRotation,
        haloColor: haloColor,
      );
    }

    ZikirceLogoBeadsPainter.paintRosetteMedallion(
      canvas,
      shimmerProgress: shimmerProgress,
    );
    ZikirceLogoDomePainter.paintGreenDomeAndWindows(
      canvas,
      shimmerProgress: shimmerProgress,
    );
    ZikirceLogoBeadsPainter.paintPrayerBeads(
      canvas,
      tesbihSwingAngle: tesbihSwingAngle,
    );

    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant ZikirceLogoPainter oldDelegate) {
    return oldDelegate.haloProgress != haloProgress ||
        oldDelegate.haloRotation != haloRotation ||
        oldDelegate.shimmerProgress != shimmerProgress ||
        oldDelegate.tesbihSwingAngle != tesbihSwingAngle ||
        oldDelegate.haloColor != haloColor;
  }
}
