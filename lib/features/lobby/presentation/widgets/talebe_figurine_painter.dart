import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

/// Paints a charming 3D miniature Talebe adventurer wearing an emerald-and-gold
/// kaftan, Ottoman fes/sarık with swinging tassel, satchel, and brass lantern.
class TalebeFigurinePainter extends CustomPainter {
  const TalebeFigurinePainter({
    required this.palette,
    required this.companionStage,
    required this.isLanternLit,
    required this.walkPhase,
    required this.isDark,
  });

  final AppPalette palette;
  final int companionStage;
  final bool isLanternLit;
  final double walkPhase;
  final bool isDark;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width * 0.5;
    final baseY = size.height * 0.92;
    final u = size.width * 0.42;
    final stride = math.sin(walkPhase * math.pi * 2);

    _paintAuraAndStageRing(canvas, cx, baseY, u);
    _paintBoots(canvas, cx, baseY, u, stride);
    _paintKaftanBody(canvas, cx, baseY, u, stride);
    _paintSatchelAndLantern(canvas, cx, baseY, u, stride);
    _paintHeadAndFace(canvas, cx, baseY - u * 1.18, u);
    _paintHeadwearAndTassel(canvas, cx, baseY - u * 1.18, u, stride);
  }

  void _paintAuraAndStageRing(Canvas canvas, double cx, double baseY, double u) {
    if (companionStage >= 4 || isLanternLit) {
      final aura = Rect.fromCenter(
        center: Offset(cx, baseY - u * 0.85),
        width: u * 2.1,
        height: u * 2.1,
      );
      canvas.drawOval(
        aura,
        Paint()
          ..shader = RadialGradient(
            colors: [
              palette.warm.withValues(alpha: isLanternLit ? 0.34 : 0.18),
              Colors.transparent,
            ],
          ).createShader(aura),
      );
    }
  }

  void _paintBoots(Canvas canvas, double cx, double baseY, double u, double stride) {
    final bootColor = palette.ink;
    final leftY = baseY - (stride > 0 ? stride * u * 0.14 : 0);
    final rightY = baseY - (stride < 0 ? -stride * u * 0.14 : 0);

    for (final (dx, y) in [(-u * 0.24, leftY), (u * 0.24, rightY)]) {
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(cx + dx, y - u * 0.08), width: u * 0.28, height: u * 0.22),
          Radius.circular(u * 0.10),
        ),
        Paint()..color = bootColor,
      );
      canvas.drawCircle(
        Offset(cx + dx - u * 0.04, y - u * 0.11),
        u * 0.04,
        Paint()..color = Colors.white.withValues(alpha: 0.24),
      );
    }
  }

  void _paintKaftanBody(Canvas canvas, double cx, double baseY, double u, double stride) {
    final robeTop = Offset(cx, baseY - u * 0.94);
    final robeRect = Rect.fromLTWH(cx - u * 0.44, robeTop.dy, u * 0.88, u * 0.82);
    final robePath = Path()
      ..moveTo(cx - u * 0.28, robeTop.dy)
      ..lineTo(cx + u * 0.28, robeTop.dy)
      ..quadraticBezierTo(cx + u * 0.50, baseY - u * 0.34, cx + u * 0.44, baseY - u * 0.14)
      ..quadraticBezierTo(cx, baseY - u * 0.05, cx - u * 0.44, baseY - u * 0.14)
      ..quadraticBezierTo(cx - u * 0.50, baseY - u * 0.34, cx - u * 0.28, robeTop.dy)
      ..close();

    final primaryRobe = companionStage >= 5 ? palette.ink : palette.accent;
    final shadeRobe = Color.lerp(primaryRobe, palette.ink, 0.34)!;
    canvas.drawPath(
      robePath,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color.lerp(primaryRobe, Colors.white, 0.20)!, primaryRobe, shadeRobe],
        ).createShader(robeRect),
    );
    canvas.drawPath(
      robePath,
      Paint()
        ..color = palette.inkOutline.withValues(alpha: 0.65)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    // Ivory inner tunic & gold sash belt
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, baseY - u * 0.52), width: u * 0.22, height: u * 0.66),
        Radius.circular(u * 0.08),
      ),
      Paint()..color = palette.surface,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, baseY - u * 0.50), width: u * 0.72, height: u * 0.13),
        Radius.circular(u * 0.06),
      ),
      Paint()..color = palette.warm,
    );
    if (companionStage >= 3) {
      canvas.drawCircle(Offset(cx, baseY - u * 0.50), u * 0.06, Paint()..color = palette.coral);
    }

    // Swinging sleeves / arms
    for (final (sign, swing) in [(-1.0, stride), (1.0, -stride)]) {
      final armX = cx + sign * (u * 0.44 + swing * u * 0.05);
      final armY = baseY - u * 0.62 - swing * u * 0.04;
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(armX, armY), width: u * 0.22, height: u * 0.36),
          Radius.circular(u * 0.11),
        ),
        Paint()..color = sign < 0 ? primaryRobe : shadeRobe,
      );
      canvas.drawCircle(
        Offset(armX, armY + u * 0.16),
        u * 0.09,
        Paint()..color = const Color(0xFFF3C6A5),
      );
    }
  }

  void _paintSatchelAndLantern(Canvas canvas, double cx, double baseY, double u, double stride) {
    // Leather book satchel on left hip
    final bagCenter = Offset(cx - u * 0.48, baseY - u * 0.40 + stride * u * 0.04);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: bagCenter, width: u * 0.26, height: u * 0.24),
        const Radius.circular(4),
      ),
      Paint()..color = palette.coral,
    );

    // Brass lantern (kandil) held on right side
    final lamp = Offset(cx + u * 0.52, baseY - u * 0.34 - stride * u * 0.05);
    if (isLanternLit) {
      canvas.drawCircle(
        lamp,
        u * 0.24,
        Paint()..color = palette.warm.withValues(alpha: 0.45),
      );
    }
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: lamp, width: u * 0.17, height: u * 0.22),
        const Radius.circular(4),
      ),
      Paint()..color = isLanternLit ? palette.warm : palette.inkMuted,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: lamp, width: u * 0.17, height: u * 0.22),
        const Radius.circular(4),
      ),
      Paint()
        ..color = palette.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );
  }

  void _paintHeadAndFace(Canvas canvas, double cx, double headY, double u) {
    final headR = u * 0.38;
    final headRect = Rect.fromCircle(center: Offset(cx, headY), radius: headR);
    canvas.drawCircle(
      Offset(cx, headY),
      headR,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.3, -0.3),
          colors: const [Color(0xFFFFDFC4), Color(0xFFF2BE9B)],
        ).createShader(headRect),
    );
    canvas.drawCircle(
      Offset(cx, headY),
      headR,
      Paint()
        ..color = palette.inkOutline.withValues(alpha: 0.45)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0,
    );

    // Eyes with white catchlights + rosy cheeks + friendly smile
    for (final dx in [-headR * 0.34, headR * 0.34]) {
      final eye = Offset(cx + dx, headY + headR * 0.04);
      canvas.drawCircle(eye, headR * 0.13, Paint()..color = palette.ink);
      canvas.drawCircle(eye + Offset(-headR * 0.04, -headR * 0.04), headR * 0.045, Paint()..color = Colors.white);
      canvas.drawCircle(
        Offset(cx + dx * 1.45, headY + headR * 0.26),
        headR * 0.13,
        Paint()..color = palette.coral.withValues(alpha: 0.32),
      );
    }
    canvas.drawArc(
      Rect.fromCenter(center: Offset(cx, headY + headR * 0.28), width: headR * 0.46, height: headR * 0.28),
      0.15,
      math.pi - 0.3,
      false,
      Paint()
        ..color = palette.ink
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round,
    );
  }

  void _paintHeadwearAndTassel(Canvas canvas, double cx, double headY, double u, double stride) {
    final hatCenter = Offset(cx, headY - u * 0.36);
    // Ivory sarık wrap + burgundy/terracotta fes crown
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(cx, headY - u * 0.28), width: u * 0.72, height: u * 0.22),
        Radius.circular(u * 0.11),
      ),
      Paint()..color = palette.surface,
    );
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: hatCenter, width: u * 0.56, height: u * 0.30),
        Radius.circular(u * 0.09),
      ),
      Paint()..color = palette.coral,
    );
    // Animated swinging gold tassel (püskül)
    final tasselEnd = Offset(cx + u * 0.30 + stride * u * 0.07, headY - u * 0.20);
    canvas.drawLine(
      Offset(cx + u * 0.04, hatCenter.dy - u * 0.12),
      tasselEnd,
      Paint()
        ..color = palette.warm
        ..strokeWidth = 2.0
        ..strokeCap = StrokeCap.round,
    );
    canvas.drawCircle(tasselEnd, u * 0.055, Paint()..color = palette.warm);
  }

  @override
  bool shouldRepaint(covariant TalebeFigurinePainter oldDelegate) {
    return oldDelegate.walkPhase != walkPhase ||
        oldDelegate.companionStage != companionStage ||
        oldDelegate.isLanternLit != isLanternLit ||
        oldDelegate.isDark != isDark ||
        oldDelegate.palette != palette;
  }
}
