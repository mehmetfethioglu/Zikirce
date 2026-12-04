import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/daily_challenge_models.dart';
import '../../state/daily_challenge_state.dart';
import 'wheel_center_content.dart';

/// Circular 27-letter alphabet wheel and inner counter-clockwise timer ring
/// modeled after the "27 harf, 27 soru" daily challenge mechanic.
class AlphabetWheelWidget extends StatelessWidget {
  const AlphabetWheelWidget({
    super.key,
    required this.state,
    this.compactSummaryMode = false,
  });

  final DailyChallengeState state;
  final bool compactSummaryMode;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final maxSide = math.min(constraints.maxWidth, constraints.maxHeight);
        final side = maxSide.clamp(220.0, compactSummaryMode ? 270.0 : 360.0);
        final nodeSize = (side * 0.088).clamp(22.0, 31.0);
        final ringRadius = (side / 2) - (nodeSize / 2) - 4;
        final innerDiameter = (ringRadius * 2) - nodeSize - 20;

        return Semantics(
          container: true,
          label:
              '27 harfli bilgi çarkı, aktif harf ${state.activeQuestion.letter}, ${state.correctCount} doğru',
          child: Center(
          child: SizedBox(
            width: side,
            height: side,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (var i = 0; i < kDailyChallengeLetters.length; i++)
                  _PositionedLetterNode(
                    index: i,
                    letter: kDailyChallengeLetters[i],
                    status: state.statuses[i],
                    side: side,
                    ringRadius: ringRadius,
                    nodeSize: nodeSize,
                    palette: palette,
                  ),
                SizedBox(
                  width: innerDiameter,
                  height: innerDiameter,
                  child: CustomPaint(
                    painter: _InnerTimerRingPainter(
                      fraction: state.isFinished
                          ? 1.0
                          : (state.remainingSeconds / state.maxSeconds)
                              .clamp(0.0, 1.0),
                      trackColor: palette.border,
                      fillColor: state.isFinished
                          ? palette.accent
                          : (state.remainingSeconds <= 3.5
                              ? palette.danger
                              : palette.ink),
                      strokeWidth: compactSummaryMode ? 4.5 : 6.0,
                    ),
                    child: Padding(
                      padding: EdgeInsets.all(compactSummaryMode ? 14 : 18),
                      child: WheelCenterContent(
                        state: state,
                        compact: compactSummaryMode,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        );
      },
    );
  }
}

class _PositionedLetterNode extends StatelessWidget {
  const _PositionedLetterNode({
    required this.index,
    required this.letter,
    required this.status,
    required this.side,
    required this.ringRadius,
    required this.nodeSize,
    required this.palette,
  });

  final int index;
  final String letter;
  final LetterNodeStatus status;
  final double side;
  final double ringRadius;
  final double nodeSize;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    final angle = -math.pi / 2 + (index * 2 * math.pi / 27);
    final cx = (side / 2) + ringRadius * math.cos(angle);
    final cy = (side / 2) + ringRadius * math.sin(angle);
    final (bg, fg, border) = _nodeColors(status, palette);

    return Positioned(
      left: cx - nodeSize / 2,
      top: cy - nodeSize / 2,
      width: nodeSize,
      height: nodeSize,
      child: Semantics(
        excludeSemantics: true,
        label: '$letter harfi, ${status.name}',
        selected: status == LetterNodeStatus.active,
        child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: bg,
          border: Border.all(
            color: border,
            width: status == LetterNodeStatus.active ? 2.0 : 1.1,
          ),
          boxShadow: status == LetterNodeStatus.active
              ? [
                  BoxShadow(
                    color: palette.ink.withValues(alpha: 0.28),
                    blurRadius: 6,
                  ),
                ]
              : null,
        ),
        child: Text(
          letter,
          style: TextStyle(
            fontSize: nodeSize * 0.44,
            fontWeight: FontWeight.w800,
            color: fg,
            height: 1,
          ),
        ),
      ),
      ),
    );
  }

  (Color bg, Color fg, Color border) _nodeColors(
    LetterNodeStatus s,
    AppPalette p,
  ) {
    return switch (s) {
      LetterNodeStatus.upcoming => (p.surface, p.ink, p.border),
      LetterNodeStatus.active => (p.arenaGold, p.inkOutline, p.inkOutline),
      LetterNodeStatus.correct => (p.accent, Colors.white, p.inkOutline),
      LetterNodeStatus.passed => (p.sand, Colors.white, p.inkOutline),
      LetterNodeStatus.wrong => (p.coral, Colors.white, p.inkOutline),
    };
  }
}

class _InnerTimerRingPainter extends CustomPainter {
  const _InnerTimerRingPainter({
    required this.fraction,
    required this.trackColor,
    required this.fillColor,
    required this.strokeWidth,
  });

  final double fraction;
  final Color trackColor;
  final Color fillColor;
  final double strokeWidth;

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) / 2) - strokeWidth / 2;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawArc(rect, 0, math.pi * 2, false, trackPaint);

    if (fraction > 0) {
      final fillPaint = Paint()
        ..color = fillColor
        ..style = PaintingStyle.stroke
        ..strokeCap = StrokeCap.round
        ..strokeWidth = strokeWidth;
      canvas.drawArc(rect, -math.pi / 2, -math.pi * 2 * fraction, false, fillPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _InnerTimerRingPainter oldDelegate) {
    return oldDelegate.fraction != fraction ||
        oldDelegate.fillColor != fillColor ||
        oldDelegate.trackColor != trackColor;
  }
}
