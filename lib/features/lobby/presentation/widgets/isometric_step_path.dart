import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../domain/medrese_catalog.dart';
import 'medrese_callout_and_unlock.dart';
import 'medrese_isometric_painter.dart';

/// 3D extruded isometric stepping stones connecting Medrese pedestals along
/// the S-winding journey path.
class IsometricStepPathPainter extends CustomPainter {
  const IsometricStepPathPainter({
    required this.packs,
    required this.unlockedIds,
    required this.palette,
    required this.centerOf,
  });

  final List<QuotePack> packs;
  final Set<String> unlockedIds;
  final AppPalette palette;
  final Offset Function(int index) centerOf;

  @override
  void paint(Canvas canvas, Size size) {
    if (packs.length < 2) return;
    for (var i = 0; i < packs.length - 1; i++) {
      final p1 = centerOf(i);
      final p2 = centerOf(i + 1);
      final unlockedSeg = unlockedIds.contains(packs[i].id) &&
          unlockedIds.contains(packs[i + 1].id);
      const steps = 4;
      for (var s = 1; s < steps; s++) {
        _paintStepTile(canvas, Offset.lerp(p1, p2, s / steps)!, unlockedSeg);
      }
    }
  }

  void _paintStepTile(Canvas canvas, Offset c, bool unlocked) {
    final topColor = unlocked ? palette.accent : palette.surfaceMuted;
    final rimColor = unlocked
        ? Color.lerp(palette.accent, palette.ink, 0.30)!
        : palette.border;
    const rx = 16.0;
    const ry = 10.0;

    Path diamond(Offset o) => Path()
      ..moveTo(o.dx, o.dy - ry)
      ..lineTo(o.dx + rx, o.dy)
      ..lineTo(o.dx, o.dy + ry)
      ..lineTo(o.dx - rx, o.dy)
      ..close();

    canvas.drawPath(diamond(c + const Offset(0, 4.5)), Paint()..color = rimColor);
    canvas.drawPath(diamond(c), Paint()..color = topColor);
    canvas.drawCircle(
      c,
      2.6,
      Paint()
        ..color = unlocked
            ? Colors.white.withValues(alpha: 0.72)
            : palette.inkMuted.withValues(alpha: 0.4),
    );
  }

  @override
  bool shouldRepaint(covariant IsometricStepPathPainter oldDelegate) =>
      oldDelegate.packs.length != packs.length ||
      oldDelegate.unlockedIds.length != unlockedIds.length ||
      oldDelegate.palette != palette;
}

/// Interactive 3D isometric Medrese pedestal + systematic era/order caption.
class IsometricMedreseNodeTile extends StatelessWidget {
  const IsometricMedreseNodeTile({
    super.key,
    required this.pack,
    required this.spec,
    required this.unlocked,
    required this.selected,
    required this.showActiveCallout,
    required this.showUnlockCallout,
    required this.onTap,
  });

  final QuotePack pack;
  final MedreseSpec spec;
  final bool unlocked;
  final bool selected;
  final bool showActiveCallout;
  final bool showUnlockCallout;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final numTag = spec.orderNumber.toString().padLeft(2, '0');

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: SizedBox(
        width: 156,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (showActiveCallout)
              IsometricSpeechCallout(text: 'İçeri Gir →', onTap: onTap)
            else if (showUnlockCallout)
              IsometricSpeechCallout(text: '${pack.price} Akçe ile Aç', onTap: onTap)
            else
              const SizedBox(height: 18),
            SizedBox(
              width: 134,
              height: 122,
              child: CustomPaint(
                painter: MedreseIsometricPainter(
                  spec: spec,
                  palette: palette,
                  unlocked: unlocked,
                  selected: selected,
                  isDark: isDark,
                ),
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: palette.surface.withValues(alpha: unlocked ? 0.95 : 0.82),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: selected ? palette.warm : palette.border,
                  width: selected ? 1.5 : 1.0,
                ),
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    spec.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: unlocked ? palette.ink : palette.inkMuted,
                    ),
                  ),
                  Text(
                    unlocked
                        ? '#$numTag • ${spec.city} • ${spec.yearLabel}'
                        : '#$numTag • 🔒 ${pack.price} Akçe',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w800,
                      color: unlocked ? palette.accent : palette.coral,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
