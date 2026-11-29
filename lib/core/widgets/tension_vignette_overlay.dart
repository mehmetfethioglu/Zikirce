import 'package:flutter/material.dart';

/// Displays an atmospheric edge glow as the countdown enters urgent/critical seconds.
class TensionVignetteOverlay extends StatelessWidget {
  const TensionVignetteOverlay({
    super.key,
    required this.isUrgent,
    required this.isCritical,
  });

  final bool isUrgent;
  final bool isCritical;

  @override
  Widget build(BuildContext context) {
    final targetOpacity = isCritical ? 0.30 : (isUrgent ? 0.16 : 0.0);
    final glowColor =
        isCritical ? const Color(0xFFD94336) : const Color(0xFFE09B4B);

    return IgnorePointer(
      child: AnimatedOpacity(
        duration: const Duration(milliseconds: 350),
        opacity: targetOpacity,
        child: DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              radius: 1.08,
              colors: [
                Colors.transparent,
                glowColor.withValues(alpha: 0.14),
                glowColor.withValues(alpha: 0.65),
              ],
              stops: const [0.58, 0.82, 1.0],
            ),
          ),
          child: const SizedBox.expand(),
        ),
      ),
    );
  }
}
