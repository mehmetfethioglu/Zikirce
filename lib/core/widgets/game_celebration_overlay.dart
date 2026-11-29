import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Fires an upward celebration confetti/sparkle burst whenever [burstNonce] increments.
class GameCelebrationOverlay extends StatefulWidget {
  const GameCelebrationOverlay({
    super.key,
    required this.burstNonce,
    this.accentColor,
  });

  final int burstNonce;
  final Color? accentColor;

  @override
  State<GameCelebrationOverlay> createState() => _GameCelebrationOverlayState();
}

class _GameCelebrationOverlayState extends State<GameCelebrationOverlay>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late List<_SparkParticle> _particles;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 850),
    );
    _particles = _makeParticles(widget.burstNonce);
    if (widget.burstNonce > 0) {
      _controller.forward(from: 0);
    }
  }

  @override
  void didUpdateWidget(covariant GameCelebrationOverlay oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.burstNonce != oldWidget.burstNonce && widget.burstNonce > 0) {
      _particles = _makeParticles(widget.burstNonce);
      _controller.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  List<_SparkParticle> _makeParticles(int seed) {
    final rng = math.Random(seed * 7919);
    const palette = [
      Color(0xFF2A6B5C),
      Color(0xFFE09B4B),
      Color(0xFF4DA58E),
      Color(0xFFF4B88E),
      Color(0xFF8CC0FF),
    ];
    return List.generate(22, (i) {
      final angle = -math.pi / 2 + (rng.nextDouble() - 0.5) * math.pi * 0.9;
      final speed = 130.0 + rng.nextDouble() * 190.0;
      return _SparkParticle(
        vx: math.cos(angle) * speed,
        vy: math.sin(angle) * speed,
        size: 5.0 + rng.nextDouble() * 5.0,
        spin: (rng.nextDouble() - 0.5) * 8.0,
        color: i == 0 && widget.accentColor != null
            ? widget.accentColor!
            : palette[i % palette.length],
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    return IgnorePointer(
      child: AnimatedBuilder(
        animation: _controller,
        builder: (context, _) {
          if (_controller.value == 0 || _controller.isDismissed) {
            return const SizedBox.expand();
          }
          return CustomPaint(
            painter: _CelebrationPainter(
              progress: _controller.value,
              particles: _particles,
            ),
            child: const SizedBox.expand(),
          );
        },
      ),
    );
  }
}

class _SparkParticle {
  const _SparkParticle({
    required this.vx,
    required this.vy,
    required this.size,
    required this.spin,
    required this.color,
  });

  final double vx;
  final double vy;
  final double size;
  final double spin;
  final Color color;
}

class _CelebrationPainter extends CustomPainter {
  const _CelebrationPainter({
    required this.progress,
    required this.particles,
  });

  final double progress;
  final List<_SparkParticle> particles;

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.5, size.height * 0.56);
    final alpha = (1.0 - Curves.easeIn.transform(progress)).clamp(0.0, 1.0);
    final t = progress;
    const gravity = 380.0;

    for (final p in particles) {
      final dx = origin.dx + p.vx * t;
      final dy = origin.dy + p.vy * t + 0.5 * gravity * t * t;
      final paint = Paint()..color = p.color.withValues(alpha: alpha);

      canvas.save();
      canvas.translate(dx, dy);
      canvas.rotate(p.spin * t);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.65),
          const Radius.circular(2),
        ),
        paint,
      );
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant _CelebrationPainter oldDelegate) =>
      oldDelegate.progress != progress;
}
