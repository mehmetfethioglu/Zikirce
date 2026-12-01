import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';

/// Paints Reference Image 2's diagonal twilight/cream split, subtle diamond
/// floor tiles, and small 3D scholarly props adapted to Cühela's palette.
class SessionBoardBackdropPainter extends CustomPainter {
  const SessionBoardBackdropPainter({
    required this.palette,
    required this.isDark,
    required this.unlockedCutoffY,
  });

  final AppPalette palette;
  final bool isDark;
  final double unlockedCutoffY;

  @override
  void paint(Canvas canvas, Size size) {
    final warmCanvas = palette.canvas;
    final twilightCanvas = isDark
        ? Color.lerp(palette.canvas, const Color(0xFF0E1D22), 0.55)!
        : Color.lerp(palette.canvas, palette.inkMuted, 0.14)!;

    // 1. Base warm canvas + diagonal upper locked zone
    canvas.drawRect(Offset.zero & size, Paint()..color = warmCanvas);

    final splitPath = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width, (unlockedCutoffY - 65).clamp(0.0, size.height))
      ..lineTo(0, (unlockedCutoffY + 55).clamp(0.0, size.height))
      ..close();
    canvas.drawPath(splitPath, Paint()..color = twilightCanvas);

    // 2. Decorative isometric floor diamonds
    final tilePaintLight = palette.surfaceMuted.withValues(alpha: isDark ? 0.24 : 0.60);
    final tilePaintUpper = palette.accentSoft.withValues(alpha: isDark ? 0.18 : 0.45);
    const cols = 6;
    const stepY = 74.0;
    final stepX = size.width / cols;

    for (var row = 0; row * stepY < size.height; row++) {
      for (var col = 0; col <= cols; col++) {
        if ((row * 7 + col * 13) % 5 != 0) continue;
        final cx = col * stepX + (row.isOdd ? stepX * 0.45 : 0.0);
        final cy = row * stepY + 26.0;
        final inUpper = cy < unlockedCutoffY;
        _drawFlatDiamond(
          canvas,
          Offset(cx, cy),
          22.0,
          inUpper ? tilePaintUpper : tilePaintLight,
        );
      }
    }

    // 3. Small scholarly 3D props along margins (our lantern & book cubes)
    for (var i = 0; i < 6; i++) {
      final py = 120.0 + i * 210.0;
      if (py > size.height - 60) break;
      final px = i.isEven ? size.width * 0.14 : size.width * 0.86;
      _paintScholarlyCube(canvas, Offset(px, py), i.isEven);
    }
  }

  void _drawFlatDiamond(Canvas canvas, Offset c, double r, Color color) {
    final path = Path()
      ..moveTo(c.dx, c.dy - r * 0.58)
      ..lineTo(c.dx + r, c.dy)
      ..lineTo(c.dx, c.dy + r * 0.58)
      ..lineTo(c.dx - r, c.dy)
      ..close();
    canvas.drawPath(path, Paint()..color = color);
  }

  void _paintScholarlyCube(Canvas canvas, Offset c, bool isEmerald) {
    final base = isEmerald ? palette.accent : palette.warm;
    final top = Color.lerp(base, Colors.white, 0.24)!;
    final left = base;
    final right = Color.lerp(base, palette.ink, 0.30)!;
    const w = 15.0;
    const h = 9.0;
    const d = 14.0;

    // Shadow
    canvas.drawOval(
      Rect.fromCenter(center: c + const Offset(2, d + 3), width: w * 2.1, height: h * 1.4),
      Paint()..color = palette.ink.withValues(alpha: 0.14),
    );
    // Left face
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - w, c.dy)
        ..lineTo(c.dx, c.dy + h)
        ..lineTo(c.dx, c.dy + h + d)
        ..lineTo(c.dx - w, c.dy + d)
        ..close(),
      Paint()..color = left,
    );
    // Right face
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy + h)
        ..lineTo(c.dx + w, c.dy)
        ..lineTo(c.dx + w, c.dy + d)
        ..lineTo(c.dx, c.dy + h + d)
        ..close(),
      Paint()..color = right,
    );
    // Top diamond
    canvas.drawPath(
      Path()
        ..moveTo(c.dx, c.dy - h)
        ..lineTo(c.dx + w, c.dy)
        ..lineTo(c.dx, c.dy + h)
        ..lineTo(c.dx - w, c.dy)
        ..close(),
      Paint()..color = top,
    );
    // Tiny dots like Image 2's dice/tile motif
    for (var a = -1; a <= 1; a += 2) {
      canvas.drawCircle(
        c + Offset(a * 4.5, math.sin(a) * 0.5),
        1.7,
        Paint()..color = palette.surface.withValues(alpha: 0.85),
      );
    }
  }

  @override
  bool shouldRepaint(covariant SessionBoardBackdropPainter oldDelegate) {
    return oldDelegate.palette != palette ||
        oldDelegate.isDark != isDark ||
        oldDelegate.unlockedCutoffY != unlockedCutoffY;
  }
}
