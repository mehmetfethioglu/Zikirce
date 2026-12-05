import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../domain/medrese_catalog.dart';
import '../../world_25d/town_twilight_palette.dart';

/// 3D extruded stone stepping medallion resting on the twilight courtyard cobblestone road.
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
    final topColor = node.unlocked ? TownTwilightPalette.emerald : const Color(0xFF364B52);
    final rimColor = node.unlocked ? const Color(0xFF1B4540) : const Color(0xFF1F2F34);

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
                top: 34,
                child: SizedBox(
                  width: 106,
                  height: 68,
                  child: CustomPaint(
                    painter: _StonePedestalPainter(
                      topColor: topColor,
                      rimColor: rimColor,
                      shadowColor: const Color(0x66081418),
                      highlightRing: node.isCurrent ? TownTwilightPalette.gold : null,
                    ),
                  ),
                ),
              ),
              if (node.unlocked)
                Positioned(
                  top: 52,
                  child: _StarCapsule(earnedStars: node.earnedStars, palette: palette),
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
        border: Border.all(color: palette.ink.withValues(alpha: 0.22), width: 1),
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
                color: i < earnedStars ? Colors.white : palette.ink.withValues(alpha: 0.28),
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
            color: TownTwilightPalette.courtyardTop,
            borderRadius: BorderRadius.circular(11),
            border: Border.all(
              color: isCurrent ? TownTwilightPalette.gold : TownTwilightPalette.hudBorder,
              width: 1.6,
            ),
            boxShadow: const [
              BoxShadow(
                color: Color(0x55081418),
                offset: Offset(0, 2),
                blurRadius: 6,
              ),
            ],
          ),
          child: unlocked
              ? Text(
                  '$number',
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: TownTwilightPalette.hudText,
                  ),
                )
              : const Icon(Icons.lock_rounded, size: 15, color: TownTwilightPalette.hudTextMuted),
        ),
        const CustomPaint(
          size: Size(10, 5),
          painter: _TailPainter(color: TownTwilightPalette.courtyardTop),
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
  bool shouldRepaint(covariant _TailPainter oldDelegate) => oldDelegate.color != color;
}

class _StonePedestalPainter extends CustomPainter {
  const _StonePedestalPainter({
    required this.topColor,
    required this.rimColor,
    required this.shadowColor,
    this.highlightRing,
  });

  final Color topColor;
  final Color rimColor;
  final Color shadowColor;
  final Color? highlightRing;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height * 0.42;
    final rx = size.width * 0.44;
    final ry = size.height * 0.34;

    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx - 3.5, cy + 12.5), width: rx * 2.08, height: ry * 2.08),
      Paint()..color = shadowColor,
    );
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy + 8.0), width: rx * 2, height: ry * 2),
      Paint()..color = rimColor,
    );
    final topRect = Rect.fromCenter(center: Offset(cx, cy), width: rx * 2, height: ry * 2);
    canvas.drawOval(topRect, Paint()..color = topColor);

    // Subtle sunlit upper rim & recessed inner border
    canvas.drawOval(
      topRect.deflate(3.5),
      Paint()
        ..color = Colors.white.withValues(alpha: 0.22)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.4,
    );
    if (highlightRing != null) {
      canvas.drawOval(
        topRect,
        Paint()
          ..color = highlightRing!
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.6,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _StonePedestalPainter oldDelegate) {
    return oldDelegate.topColor != topColor ||
        oldDelegate.rimColor != rimColor ||
        oldDelegate.highlightRing != highlightRing;
  }
}

/// 2.5D Balıklıgöl sanctuary monument replacing the old summit flag at the top of the valley.
class BalikligolFinishTile extends StatelessWidget {
  const BalikligolFinishTile({
    super.key,
    this.onTap,
    this.completed = false,
  });

  final VoidCallback? onTap;
  final bool completed;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Semantics(
      label: 'Balıklıgöl, son durak',
      button: onTap != null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: SizedBox(
          width: 176,
          height: 154,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Positioned(
                bottom: 12,
                child: Container(
                  width: 144,
                  height: 54,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(999),
                    boxShadow: [
                      BoxShadow(
                        color: TownTwilightPalette.emeraldGlow.withValues(alpha: 0.28),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      ),
                    ],
                    border: completed
                        ? Border.all(color: TownTwilightPalette.gold, width: 2.5)
                        : null,
                  ),
                ),
              ),
              Positioned.fill(
                child: ColorFiltered(
                  colorFilter: TownTwilightPalette.mapTwilightFilter,
                  child: Image.asset(
                    'assets/world_25d/occluder_balikligol.webp',
                    fit: BoxFit.contain,
                    filterQuality: FilterQuality.medium,
                    errorBuilder: (_, _, _) => CustomPaint(
                      painter: _BalikligolFallbackPainter(
                        warmColor: palette.warm,
                        completed: completed,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _BalikligolFallbackPainter extends CustomPainter {
  const _BalikligolFallbackPainter({required this.warmColor, required this.completed});
  final Color warmColor;
  final bool completed;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width * 0.5, size.height * 0.60);
    canvas.drawOval(
      Rect.fromCenter(center: c + const Offset(0, 8), width: 130, height: 74),
      Paint()..color = const Color(0xFFB59A74),
    );
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 126, height: 70),
      Paint()..color = const Color(0xFFE6CFA8),
    );
    canvas.drawOval(
      Rect.fromCenter(center: c, width: 102, height: 52),
      Paint()..color = const Color(0xFF28B5CA),
    );
    if (completed) {
      canvas.drawOval(
        Rect.fromCenter(center: c, width: 132, height: 76),
        Paint()
          ..color = warmColor
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2.5,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _BalikligolFallbackPainter oldDelegate) =>
      oldDelegate.completed != completed;
}
