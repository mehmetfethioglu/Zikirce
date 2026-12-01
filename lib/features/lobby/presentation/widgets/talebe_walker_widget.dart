import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/utils/turkish_text.dart';
import '../../../../data/models/player_progress.dart';
import '../../../stats/state/companion_evolution.dart';
import 'talebe_figurine_painter.dart';

/// Expressive 3D Talebe mascot figurine that hops along stepping tiles
/// and dives Mario-pipe-style into a Medrese doorway arch.
class TalebeWalkerWidget extends StatelessWidget {
  const TalebeWalkerWidget({
    super.key,
    required this.nickname,
    required this.progress,
    this.size = 56.0,
    this.hopPhase = 0.0,
    this.pipeEntryProgress = 0.0,
  });

  final String nickname;
  final PlayerProgress progress;
  final double size;
  final double hopPhase;
  final double pipeEntryProgress;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final todayKey = TurkishText.dateKey(DateTime.now());
    final stage = CompanionEvaluator.evaluate(progress, todayKey);

    final hopHeight = math.sin(hopPhase * math.pi).abs() * 14.0;
    final squashY = pipeEntryProgress > 0 && pipeEntryProgress < 0.25
        ? 0.88
        : (1.0 + math.sin(hopPhase * math.pi).abs() * 0.08);
    final squashX = 2.0 - squashY;

    // Mario pipe-entry phase: 0.25..0.85 sinks smoothly into clipped arch portal
    final diveT = ((pipeEntryProgress - 0.25) / 0.60).clamp(0.0, 1.0);
    final sinkOffset = Curves.easeInCubic.transform(diveT) * (size * 1.18);
    final diveScale = 1.0 - Curves.easeInQuad.transform(diveT) * 0.44;
    final burstT = ((pipeEntryProgress - 0.78) / 0.22).clamp(0.0, 1.0);

    return Semantics(
      label: 'Talebe karakteri: $nickname',
      child: SizedBox(
        width: size + 24,
        height: size + 30,
        child: Stack(
          alignment: Alignment.bottomCenter,
          clipBehavior: Clip.none,
          children: [
            Opacity(
              opacity: (1.0 - diveT).clamp(0.0, 1.0),
              child: Container(
                width: (size * 0.74) * (1.0 - hopHeight / 44.0),
                height: size * 0.20,
                margin: const EdgeInsets.only(bottom: 4),
                decoration: BoxDecoration(
                  color: palette.ink.withValues(alpha: 0.34),
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            ClipRect(
              child: Align(
                alignment: Alignment.bottomCenter,
                child: Transform.translate(
                  offset: Offset(0, -hopHeight - 6 + sinkOffset),
                  child: Transform.scale(
                    scaleX: squashX * diveScale,
                    scaleY: squashY * diveScale,
                    child: SizedBox(
                      width: size,
                      height: size + 10,
                      child: CustomPaint(
                        painter: TalebeFigurinePainter(
                          palette: palette,
                          companionStage: stage.stageIndex,
                          isLanternLit: stage.isLanternLit,
                          walkPhase: hopPhase,
                          isDark: isDark,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            if (burstT > 0)
              Positioned.fill(
                child: IgnorePointer(
                  child: CustomPaint(
                    painter: _PortalSparklePainter(
                      progress: burstT,
                      color: palette.warm,
                      accent: palette.accent,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _PortalSparklePainter extends CustomPainter {
  const _PortalSparklePainter({
    required this.progress,
    required this.color,
    required this.accent,
  });

  final double progress;
  final Color color;
  final Color accent;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height * 0.62);
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final radius = 10.0 + progress * 26.0;
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..color = color.withValues(alpha: alpha * 0.55)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5,
    );
    for (var i = 0; i < 6; i++) {
      final angle = (i / 6.0) * math.pi * 2 + progress * 0.6;
      final dist = 8.0 + progress * 24.0;
      final pt = Offset(
        center.dx + math.cos(angle) * dist,
        center.dy + math.sin(angle) * dist * 0.72,
      );
      canvas.drawCircle(
        pt,
        2.8 * alpha,
        Paint()..color = (i.isEven ? color : accent).withValues(alpha: alpha),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _PortalSparklePainter oldDelegate) =>
      oldDelegate.progress != progress;
}
