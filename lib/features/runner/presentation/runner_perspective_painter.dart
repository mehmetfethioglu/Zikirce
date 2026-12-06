import 'dart:ui' as ui;

import 'package:flutter/material.dart';

import '../domain/runner_engine.dart';

/// Minimalist twilight stone-bridge & Medrese preview painter used solely for
/// onboarding story preview and headless widget test fallback (Option C uses Three.js).
class RunnerPerspectivePainter extends CustomPainter {
  const RunnerPerspectivePainter({
    required this.state,
    this.halilWalkSheet,
  });

  final RunnerState state;
  final ui.Image? halilWalkSheet;

  @override
  void paint(Canvas canvas, Size size) {
    final bgRect = Offset.zero & size;
    canvas.drawRect(
      bgRect,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFF0A1D25), Color(0xFF153844), Color(0xFF1F3C45)],
        ).createShader(bgRect),
    );

    final horizonY = size.height * 0.36;
    final roadPath = Path()
      ..moveTo(size.width * 0.41, horizonY)
      ..lineTo(size.width * 0.59, horizonY)
      ..lineTo(size.width * 0.94, size.height)
      ..lineTo(size.width * 0.06, size.height)
      ..close();
    canvas.drawPath(roadPath, Paint()..color = const Color(0xFF213C44));

    // Distant Medrese glowing portal silhouette.
    final gateRect = RRect.fromRectAndRadius(
      Rect.fromCenter(center: Offset(size.width * 0.5, horizonY - 12), width: 34, height: 32),
      const Radius.circular(8),
    );
    canvas.drawRRect(gateRect, Paint()..color = const Color(0xFF4F6970));
    canvas.drawCircle(
      Offset(size.width * 0.5, horizonY - 8),
      9,
      Paint()..color = const Color(0xFFFFD67E),
    );

    // Stylized coins & runner token.
    for (final c in state.coins) {
      if (c.collected) continue;
      final t = (1.0 - c.z).clamp(0.0, 1.0);
      final cy = horizonY + (size.height - horizonY) * t;
      final cx = size.width * 0.5 + (c.lane - 1) * (18 + 38 * t);
      canvas.drawCircle(Offset(cx, cy), 5 + 5 * t, Paint()..color = const Color(0xFFF2B94B));
    }

    final rx = size.width * 0.5 + (state.laneVisualX - 1.0) * 56;
    final ry = size.height * 0.80 - state.jumpHeight * 42;
    final hScale = state.slideRemaining > 0 ? 0.65 : 1.0;
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromCenter(center: Offset(rx, ry), width: 26, height: 34 * hScale),
        const Radius.circular(8),
      ),
      Paint()..color = const Color(0xFF1D625B),
    );
    canvas.drawCircle(Offset(rx, ry - 22 * hScale), 10, Paint()..color = const Color(0xFFF2B94B));
  }

  @override
  bool shouldRepaint(covariant RunnerPerspectivePainter oldDelegate) =>
      oldDelegate.state != state || oldDelegate.halilWalkSheet != halilWalkSheet;
}
