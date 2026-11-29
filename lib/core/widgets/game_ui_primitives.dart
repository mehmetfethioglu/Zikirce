import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

export 'game_keycaps.dart';

/// Golden curved top game arena inspired by playful tactile word games.
class CurvedArenaHeader extends StatelessWidget {
  const CurvedArenaHeader({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(18, 12, 18, 28),
    this.curveHeight = 22.0,
    this.drawOutline = true,
    this.seamOverlay,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final double curveHeight;
  final bool drawOutline;
  final Widget? seamOverlay;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Stack(
      clipBehavior: Clip.none,
      alignment: Alignment.bottomCenter,
      children: [
        Padding(
          padding: EdgeInsets.only(bottom: seamOverlay != null ? 14 : 0),
          child: CustomPaint(
            painter: _CurvedArenaPainter(
              topColor: palette.arenaGold,
              bottomColor: palette.arenaGoldDeep,
              outlineColor: drawOutline ? palette.inkOutline : null,
              curveHeight: curveHeight,
            ),
            child: Padding(
              padding: padding,
              child: SafeArea(bottom: false, child: child),
            ),
          ),
        ),
        if (seamOverlay != null) Positioned(bottom: 0, child: seamOverlay!),
      ],
    );
  }
}

class _CurvedArenaPainter extends CustomPainter {
  const _CurvedArenaPainter({
    required this.topColor,
    required this.bottomColor,
    required this.outlineColor,
    required this.curveHeight,
  });

  final Color topColor;
  final Color bottomColor;
  final Color? outlineColor;
  final double curveHeight;

  @override
  void paint(Canvas canvas, Size size) {
    final h = size.height;
    final w = size.width;
    final baseLine = (h - curveHeight).clamp(0.0, h);

    final path = Path()
      ..moveTo(0, 0)
      ..lineTo(w, 0)
      ..lineTo(w, baseLine)
      ..quadraticBezierTo(w / 2, h + curveHeight * 0.45, 0, baseLine)
      ..close();

    final fillPaint = Paint()
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [topColor, bottomColor],
      ).createShader(Rect.fromLTWH(0, 0, w, h));

    canvas.drawPath(path, fillPaint);

    if (outlineColor != null) {
      final strokePath = Path()
        ..moveTo(0, baseLine)
        ..quadraticBezierTo(w / 2, h + curveHeight * 0.45, w, baseLine);
      final strokePaint = Paint()
        ..color = outlineColor!
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.6;
      canvas.drawPath(strokePath, strokePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _CurvedArenaPainter oldDelegate) {
    return oldDelegate.topColor != topColor ||
        oldDelegate.bottomColor != bottomColor ||
        oldDelegate.outlineColor != outlineColor ||
        oldDelegate.curveHeight != curveHeight;
  }
}

/// Floating pill resting centered on the curved arena seam (e.g., timer or score).
class FloatingSeamPill extends StatelessWidget {
  const FloatingSeamPill({
    super.key,
    required this.label,
    this.icon,
    this.accentColor,
    this.backgroundColor,
  });

  final String label;
  final IconData? icon;
  final Color? accentColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final fg = accentColor ?? palette.ink;
    final bg = backgroundColor ?? palette.surface;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.inkOutline, width: 1.6),
        boxShadow: [
          BoxShadow(
            color: palette.inkOutline.withValues(alpha: 0.25),
            offset: const Offset(0, 2.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: fg),
            const SizedBox(width: 5),
          ],
          Text(
            label,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: fg,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
        ],
      ),
    );
  }
}

/// Tactile game card with crisp outline and solid bottom bevel lip.
class GameTactileCard extends StatelessWidget {
  const GameTactileCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(18),
    this.color,
    this.borderColor,
    this.borderRadius = 20.0,
    this.elevationDepth = 3.0,
  });

  final Widget child;
  final EdgeInsetsGeometry padding;
  final Color? color;
  final Color? borderColor;
  final double borderRadius;
  final double elevationDepth;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final edgeColor = borderColor ?? palette.border;

    return Container(
      decoration: BoxDecoration(
        color: color ?? palette.surface,
        borderRadius: BorderRadius.circular(borderRadius),
        border: Border.all(color: edgeColor, width: 1.5),
        boxShadow: elevationDepth <= 0
            ? null
            : [
                BoxShadow(
                  color: edgeColor.withValues(alpha: 0.7),
                  offset: Offset(0, elevationDepth),
                  blurRadius: 0,
                ),
              ],
      ),
      child: Material(
        type: MaterialType.transparency,
        borderRadius: BorderRadius.circular(borderRadius),
        clipBehavior: Clip.antiAlias,
        child: Padding(
          padding: padding,
          child: child,
        ),
      ),
    );
  }
}
