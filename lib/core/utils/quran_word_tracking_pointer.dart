import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Diyanet Kur'an Platformu style upward red tracking arrow pointer for "Ok ile Takip" mode.
/// Slides smoothly from right to left (`0% { right: 0 }` -> `100% { right: 100% }`) linearly
/// across the width of the active word over [durationMs] / [playbackSpeed].
class QuranWordTrackingPointer extends StatefulWidget {
  final bool isDark;
  final double height;
  final int durationMs;
  final double playbackSpeed;
  final bool isPlaying;
  final bool animate;
  final Object? wordIdentity;

  const QuranWordTrackingPointer({
    super.key,
    required this.isDark,
    this.height = 7.5,
    this.durationMs = 500,
    this.playbackSpeed = 1.0,
    this.isPlaying = true,
    this.animate = true,
    this.wordIdentity,
  });

  @override
  State<QuranWordTrackingPointer> createState() =>
      _QuranWordTrackingPointerState();
}

class _QuranWordTrackingPointerState extends State<QuranWordTrackingPointer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;

  Duration _computeEffectiveDuration() {
    final speed = widget.playbackSpeed <= 0.1 ? 1.0 : widget.playbackSpeed;
    final scaledMs = (widget.durationMs / speed).round().clamp(120, 8000);
    return Duration(milliseconds: scaledMs);
  }

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: _computeEffectiveDuration(),
      value: widget.animate ? 0.0 : 0.5,
    );
    if (widget.animate && widget.isPlaying) {
      _controller.forward();
    }
  }

  @override
  void didUpdateWidget(covariant QuranWordTrackingPointer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.animate) {
      _controller.stop();
      _controller.value = 0.5;
      return;
    }

    final identityChanged = widget.wordIdentity != oldWidget.wordIdentity;
    final timingChanged = widget.durationMs != oldWidget.durationMs ||
        (widget.playbackSpeed - oldWidget.playbackSpeed).abs() > 0.01;

    if (identityChanged) {
      _controller.duration = _computeEffectiveDuration();
      _controller.reset();
      if (widget.isPlaying) {
        _controller.forward();
      }
      return;
    }

    if (timingChanged) {
      final currentVal = _controller.value;
      _controller.duration = _computeEffectiveDuration();
      if (widget.isPlaying && currentVal < 1.0) {
        _controller.forward(from: currentVal);
      }
    }

    if (widget.isPlaying != oldWidget.isPlaying) {
      if (widget.isPlaying) {
        if (_controller.value < 1.0) {
          _controller.forward();
        }
      } else {
        _controller.stop();
      }
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: SizedBox(
        height: widget.height,
        width: double.infinity,
        child: AnimatedBuilder(
          animation: _controller,
          builder: (context, _) {
            return CustomPaint(
              painter: QuranTrackingArrowPainter(
                isDark: widget.isDark,
                progress: _controller.value,
              ),
            );
          },
        ),
      ),
    );
  }
}

class QuranTrackingArrowPainter extends CustomPainter {
  final bool isDark;
  final double progress;

  const QuranTrackingArrowPainter({
    required this.isDark,
    this.progress = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Diyanet CSS:
    // border-left: 5px solid transparent;
    // border-right: 5px solid transparent;
    // border-bottom: 7px solid rgba(255, 0, 0, .9);
    // @keyframes _slideWord { 0% { right: 0; } to { right: 100%; } }
    final arrowColor =
        isDark ? const Color(0xEBFF3B30) : const Color(0xEBE60000);
    final arrowHeight = size.height.clamp(6.0, 18.0);
    final halfBase = (arrowHeight * 0.78).clamp(5.0, 14.0);

    // At progress = 0.0, right edge of arrow is at right edge of word (right: 0).
    // At progress = 1.0, right edge of arrow reaches left edge of word (right: 100%).
    final t = progress.clamp(0.0, 1.0);
    final startCenterX =
        size.width > halfBase ? (size.width - halfBase) : (size.width / 2.0);
    final endCenterX = math.min(
      startCenterX,
      math.min(halfBase * 0.55, size.width * 0.3),
    );
    final centerX = startCenterX - ((startCenterX - endCenterX) * t);

    final arrowPath = Path()
      ..moveTo(centerX, 0.0) // Sharp upward tip pointing at the word
      ..lineTo(centerX - halfBase, arrowHeight)
      ..lineTo(centerX + halfBase, arrowHeight)
      ..close();

    final glowPaint = Paint()
      ..color = arrowColor.withValues(alpha: 0.28)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 1.5);
    canvas.drawPath(arrowPath, glowPaint);

    final arrowPaint = Paint()
      ..color = arrowColor
      ..style = PaintingStyle.fill
      ..isAntiAlias = true;
    canvas.drawPath(arrowPath, arrowPaint);
  }

  @override
  bool shouldRepaint(covariant QuranTrackingArrowPainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        (oldDelegate.progress - progress).abs() > 0.002;
  }
}
