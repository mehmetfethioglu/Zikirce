import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/medrese_catalog.dart';

/// 3D extruded isometric session diamond tile matching Reference Image 2,
/// adapted strictly to Cühela's emerald/gold/terracotta/ink palette.
class SessionIsometricTile extends StatelessWidget {
  const SessionIsometricTile({
    super.key,
    required this.node,
    required this.onTap,
  });

  final MedreseSessionNodeData node;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final topColor = node.unlocked ? palette.accent : palette.coral;
    final rimColor = Color.lerp(topColor, palette.ink, 0.30)!;

    return Semantics(
      label: 'Oturum ${node.sessionNumber}, '
          '${node.unlocked ? "${node.earnedStars} yıldız" : "kilitli"}',
      button: true,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 118,
          height: 112,
          child: Stack(
            clipBehavior: Clip.none,
            alignment: Alignment.center,
            children: [
              Positioned(
                top: 32,
                child: SizedBox(
                  width: 108,
                  height: 72,
                  child: CustomPaint(
                    painter: _ExtrudedDiamondPainter(
                      topColor: topColor,
                      rimColor: rimColor,
                      shadowColor: palette.ink.withValues(alpha: 0.16),
                      highlightRing: node.isCurrent ? palette.warm : null,
                    ),
                  ),
                ),
              ),
              if (node.unlocked)
                Positioned(
                  top: 52,
                  child: _StarCapsule(
                    earnedStars: node.earnedStars,
                    palette: palette,
                  ),
                ),
              Positioned(
                top: 4,
                child: _SpeechMarkerBadge(
                  unlocked: node.unlocked,
                  number: node.sessionNumber,
                  isCurrent: node.isCurrent,
                  palette: palette,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _StarCapsule extends StatelessWidget {
  const _StarCapsule({required this.earnedStars, required this.palette});

  final int earnedStars;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: palette.warm,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: palette.ink.withValues(alpha: 0.22),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < 3; i++)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 1),
              child: Icon(
                Icons.star_rounded,
                size: 13,
                color: i < earnedStars
                    ? Colors.white
                    : palette.ink.withValues(alpha: 0.28),
              ),
            ),
        ],
      ),
    );
  }
}

class _SpeechMarkerBadge extends StatelessWidget {
  const _SpeechMarkerBadge({
    required this.unlocked,
    required this.number,
    required this.isCurrent,
    required this.palette,
  });

  final bool unlocked;
  final int number;
  final bool isCurrent;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 34,
          height: 30,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: palette.ink,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: isCurrent ? palette.warm : Colors.transparent,
              width: 1.8,
            ),
            boxShadow: [
              BoxShadow(
                color: palette.ink.withValues(alpha: 0.26),
                offset: const Offset(0, 2),
                blurRadius: 5,
              ),
            ],
          ),
          child: unlocked
              ? Text(
                  '$number',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                )
              : const Icon(Icons.lock_rounded, size: 15, color: Colors.white),
        ),
        CustomPaint(
          size: const Size(10, 5),
          painter: _TailPainter(color: palette.ink),
        ),
      ],
    );
  }
}

class _TailPainter extends CustomPainter {
  const _TailPainter({required this.color});
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final p = Path()
      ..moveTo(0, 0)
      ..lineTo(size.width, 0)
      ..lineTo(size.width / 2, size.height)
      ..close();
    canvas.drawPath(p, Paint()..color = color);
  }

  @override
  bool shouldRepaint(covariant _TailPainter oldDelegate) =>
      oldDelegate.color != color;
}

class _ExtrudedDiamondPainter extends CustomPainter {
  const _ExtrudedDiamondPainter({
    required this.topColor,
    required this.rimColor,
    required this.shadowColor,
    this.highlightRing,
  });

  final Color topColor;
  final Color rimColor;
  final Color shadowColor;
  final Color? highlightRing;

  Path _diamond(Offset center, double rx, double ry) {
    return Path()
      ..moveTo(center.dx, center.dy - ry)
      ..quadraticBezierTo(center.dx + rx * 0.55, center.dy - ry * 0.55, center.dx + rx, center.dy)
      ..quadraticBezierTo(center.dx + rx * 0.55, center.dy + ry * 0.55, center.dx, center.dy + ry)
      ..quadraticBezierTo(center.dx - rx * 0.55, center.dy + ry * 0.55, center.dx - rx, center.dy)
      ..quadraticBezierTo(center.dx - rx * 0.55, center.dy - ry * 0.55, center.dx, center.dy - ry)
      ..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.44;
    final rx = size.width * 0.45;
    final ry = size.height * 0.36;

    canvas.drawPath(
      _diamond(Offset(cx + 3, cy + 12), rx, ry),
      Paint()..color = shadowColor,
    );
    canvas.drawPath(
      _diamond(Offset(cx, cy + 7.5), rx, ry),
      Paint()..color = rimColor,
    );
    final top = _diamond(Offset(cx, cy), rx, ry);
    canvas.drawPath(top, Paint()..color = topColor);
    if (highlightRing != null) {
      canvas.drawPath(
        top,
        Paint()
          ..color = highlightRing!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.4,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ExtrudedDiamondPainter oldDelegate) {
    return oldDelegate.topColor != topColor ||
        oldDelegate.rimColor != rimColor ||
        oldDelegate.highlightRing != highlightRing;
  }
}

/// Top finish pennant matching Image 2's goal flag at the summit of the board.
class IsometricFinishFlagTile extends StatelessWidget {
  const IsometricFinishFlagTile({super.key});

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return SizedBox(
      width: 78,
      height: 76,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            bottom: 4,
            child: SizedBox(
              width: 64,
              height: 40,
              child: CustomPaint(
                painter: _ExtrudedDiamondPainter(
                  topColor: palette.accent,
                  rimColor: Color.lerp(palette.accent, palette.ink, 0.30)!,
                  shadowColor: palette.ink.withValues(alpha: 0.16),
                  highlightRing: palette.warm,
                ),
              ),
            ),
          ),
          Positioned(
            top: 4,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.flag_rounded, size: 32, color: palette.warm),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
