import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/medrese_catalog.dart';
import 'medrese_arch_shapes.dart';

/// Paints a detailed 3D isometric Medrese diorama resting on a soft fading 3D
/// pedestal pillar, complete with stepped plinth, ogee arch portal, side revak
/// colonnade, cypress trees, and distinct historical architecture.
class MedreseIsometricPainter extends CustomPainter {
  const MedreseIsometricPainter({
    required this.spec,
    required this.palette,
    required this.unlocked,
    required this.selected,
    required this.isDark,
  });

  final MedreseSpec spec;
  final AppPalette palette;
  final bool unlocked;
  final bool selected;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final unit = size.width * 0.44;
    final cx = size.width * 0.5;
    final capY = size.height * 0.56;

    if (selected && unlocked) {
      _paintGlow(canvas, size, cx, capY);
    }
    _paintPedestalColumn(canvas, size, cx, capY, unit);
    _paintPlinthAndCypress(canvas, cx, capY, unit);
    _paintBuilding(canvas, cx, capY, unit);
  }

  void _paintGlow(Canvas canvas, Size size, double cx, double capY) {
    final glowRect = Rect.fromCenter(
      center: Offset(cx, capY + size.height * 0.14),
      width: size.width * 0.96,
      height: size.height * 0.50,
    );
    canvas.drawOval(
      glowRect,
      Paint()
        ..shader = RadialGradient(
          colors: [
            palette.warm.withValues(alpha: 0.46),
            palette.accent.withValues(alpha: 0.18),
            Colors.transparent,
          ],
        ).createShader(glowRect),
    );
  }

  void _paintPedestalColumn(
    Canvas canvas,
    Size size,
    double cx,
    double capY,
    double unit,
  ) {
    final topV = Offset(cx, capY - unit * 0.42);
    final rightV = Offset(cx + unit * 0.92, capY);
    final botV = Offset(cx, capY + unit * 0.42);
    final leftV = Offset(cx - unit * 0.92, capY);
    final drop = size.height * 0.38;

    final colBase = selected
        ? palette.warm
        : (unlocked
            ? Color.lerp(palette.accent, spec.primaryAccent, 0.45)!
            : (isDark ? const Color(0xFF33535D) : const Color(0xFFE7DEC9)));
    final leftColor = Color.lerp(colBase, palette.surface, 0.25)!;
    final rightColor = Color.lerp(colBase, palette.ink, 0.28)!;
    final alpha = unlocked ? 0.94 : 0.72;

    final leftCol = Path()
      ..moveTo(leftV.dx, leftV.dy)
      ..lineTo(botV.dx, botV.dy)
      ..lineTo(botV.dx, botV.dy + drop)
      ..lineTo(leftV.dx, leftV.dy + drop)
      ..close();
    canvas.drawPath(
      leftCol,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [leftColor.withValues(alpha: alpha), leftColor.withValues(alpha: 0)],
        ).createShader(leftCol.getBounds()),
    );

    final rightCol = Path()
      ..moveTo(botV.dx, botV.dy)
      ..lineTo(rightV.dx, rightV.dy)
      ..lineTo(rightV.dx, rightV.dy + drop)
      ..lineTo(botV.dx, botV.dy + drop)
      ..close();
    canvas.drawPath(
      rightCol,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [rightColor.withValues(alpha: alpha), rightColor.withValues(alpha: 0)],
        ).createShader(rightCol.getBounds()),
    );

    final capPath = Path()
      ..moveTo(topV.dx, topV.dy)
      ..lineTo(rightV.dx, rightV.dy)
      ..lineTo(botV.dx, botV.dy)
      ..lineTo(leftV.dx, leftV.dy)
      ..close();
    canvas.drawPath(
      capPath,
      Paint()..color = Color.lerp(colBase, palette.surface, unlocked ? 0.42 : 0.56)!,
    );
    canvas.drawPath(
      capPath,
      Paint()
        ..color = (selected ? palette.warm : palette.inkOutline)
            .withValues(alpha: selected ? 0.95 : 0.42)
        ..style = PaintingStyle.stroke
        ..strokeWidth = selected ? 2.0 : 1.2,
    );
  }

  void _paintPlinthAndCypress(Canvas canvas, double cx, double capY, double unit) {
    // Stepped stone terrace plinth
    final pLeft = Offset(cx - unit * 0.68, capY - unit * 0.01);
    final pRight = Offset(cx + unit * 0.68, capY - unit * 0.01);
    final pFront = Offset(cx, capY + unit * 0.30);
    final pBack = Offset(cx, capY - unit * 0.32);

    canvas.drawPath(
      Path()
        ..moveTo(pBack.dx, pBack.dy)
        ..lineTo(pRight.dx, pRight.dy)
        ..lineTo(pFront.dx, pFront.dy)
        ..lineTo(pLeft.dx, pLeft.dy)
        ..close(),
      Paint()..color = palette.border.withValues(alpha: unlocked ? 0.85 : 0.45),
    );

    if (!unlocked) return;
    // Tiny cypress trees flanking the terrace
    for (final pt in [Offset(cx - unit * 0.69, capY - unit * 0.06), Offset(cx + unit * 0.68, capY - unit * 0.08)]) {
      canvas.drawOval(
        Rect.fromCenter(center: pt + const Offset(0, -5), width: unit * 0.14, height: unit * 0.28),
        Paint()..color = palette.accent,
      );
      canvas.drawOval(
        Rect.fromCenter(center: pt + Offset(-unit * 0.02, -7), width: unit * 0.06, height: unit * 0.16),
        Paint()..color = Color.lerp(palette.accent, Colors.white, 0.25)!,
      );
    }
  }

  void _paintBuilding(Canvas canvas, double cx, double capY, double unit) {
    const bScale = 0.60;
    final bTopY = capY - unit * 0.42;
    final bLeft = Offset(cx - unit * bScale, capY - unit * 0.04);
    final bRight = Offset(cx + unit * bScale, capY - unit * 0.04);
    final bFront = Offset(cx, capY + unit * 0.26);
    final wallH = unit * 0.48;

    final wallLight = unlocked
        ? Color.lerp(palette.surface, spec.secondaryAccent, 0.18)!
        : (isDark ? const Color(0xFF3A5B65) : const Color(0xFFEBE4D4));
    final wallDark = unlocked
        ? Color.lerp(wallLight, palette.ink, 0.22)!
        : (isDark ? const Color(0xFF2B464F) : const Color(0xFFD5CCB8));
    final roofFill = unlocked
        ? Color.lerp(palette.accent, spec.primaryAccent, 0.55)!
        : (isDark ? const Color(0xFF47646E) : const Color(0xFFC4B9A2));
    final domeFill = unlocked
        ? Color.lerp(spec.primaryAccent, palette.accent, 0.38)!
        : (isDark ? const Color(0xFF53707A) : const Color(0xFFB7AC95));
    final archAccent =
        unlocked ? (selected ? palette.warm : spec.primaryAccent) : palette.inkMuted;

    final leftWall = Path()
      ..moveTo(bLeft.dx, bLeft.dy)
      ..lineTo(bFront.dx, bFront.dy)
      ..lineTo(bFront.dx, bFront.dy - wallH)
      ..lineTo(bLeft.dx, bLeft.dy - wallH)
      ..close();
    canvas.drawPath(leftWall, Paint()..color = wallLight);

    final rightWall = Path()
      ..moveTo(bFront.dx, bFront.dy)
      ..lineTo(bRight.dx, bRight.dy)
      ..lineTo(bRight.dx, bRight.dy - wallH)
      ..lineTo(bFront.dx, bFront.dy - wallH)
      ..close();
    canvas.drawPath(rightWall, Paint()..color = wallDark);

    // Cornice outline & roof diamond
    final roofPath = Path()
      ..moveTo(cx, bTopY - wallH + unit * 0.06)
      ..lineTo(bRight.dx, bRight.dy - wallH)
      ..lineTo(bFront.dx, bFront.dy - wallH)
      ..lineTo(bLeft.dx, bLeft.dy - wallH)
      ..close();
    canvas.drawPath(roofPath, Paint()..color = roofFill);
    canvas.drawPath(
      roofPath,
      Paint()
        ..color = palette.inkOutline.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    _paintPortalAndRevak(canvas, bLeft, bFront, bRight, wallH, unit);

    MedreseArchShapes.paintArchitecture(
      canvas: canvas,
      roofCenter: Offset(cx, bTopY - wallH + unit * 0.24),
      unit: unit * 0.80,
      style: spec.archStyle,
      wallLight: wallLight,
      wallDark: wallDark,
      roofColor: roofFill,
      domeColor: domeFill,
      accentColor: archAccent,
      trimColor: unlocked ? palette.warm : palette.border,
    );
  }

  void _paintPortalAndRevak(
    Canvas canvas,
    Offset bLeft,
    Offset bFront,
    Offset bRight,
    double wallH,
    double unit,
  ) {
    final doorCenter = Offset(
      (bLeft.dx + bFront.dx) * 0.5,
      (bLeft.dy + bFront.dy) * 0.5 - wallH * 0.02,
    );
    // Pointed ogee portal frame
    final frameRect = RRect.fromRectAndCorners(
      Rect.fromCenter(
        center: Offset(doorCenter.dx, doorCenter.dy - unit * 0.16),
        width: unit * 0.28,
        height: unit * 0.34,
      ),
      topLeft: Radius.circular(unit * 0.14),
      topRight: Radius.circular(unit * 0.14),
    );
    canvas.drawRRect(
      frameRect,
      Paint()
        ..color = unlocked ? palette.ink : palette.inkMuted.withValues(alpha: 0.72),
    );
    if (unlocked) {
      canvas.drawRRect(
        frameRect.deflate(2.2),
        Paint()
          ..color = (selected ? palette.warm : palette.accent)
              .withValues(alpha: selected ? 0.62 : 0.34),
      );
      // Warm threshold stairs
      canvas.drawRect(
        Rect.fromCenter(
          center: doorCenter + const Offset(-2, 3),
          width: unit * 0.22,
          height: 3.5,
        ),
        Paint()..color = palette.warm.withValues(alpha: 0.78),
      );
    }

    // 3-arch recessed revak windows on shaded right face
    for (var i = 0; i < 3; i++) {
      final t = 0.24 + i * 0.26;
      final wx = bFront.dx + (bRight.dx - bFront.dx) * t;
      final wy = bFront.dy + (bRight.dy - bFront.dy) * t - wallH * 0.46;
      canvas.drawRRect(
        RRect.fromRectAndCorners(
          Rect.fromCenter(center: Offset(wx, wy), width: unit * 0.08, height: unit * 0.15),
          topLeft: Radius.circular(unit * 0.04),
          topRight: Radius.circular(unit * 0.04),
        ),
        Paint()
          ..color = unlocked
              ? palette.warm.withValues(alpha: 0.80)
              : palette.inkMuted.withValues(alpha: 0.35),
      );
    }
  }

  @override
  bool shouldRepaint(covariant MedreseIsometricPainter oldDelegate) {
    return oldDelegate.spec.packId != spec.packId ||
        oldDelegate.unlocked != unlocked ||
        oldDelegate.selected != selected ||
        oldDelegate.isDark != isDark ||
        oldDelegate.palette != palette;
  }
}
