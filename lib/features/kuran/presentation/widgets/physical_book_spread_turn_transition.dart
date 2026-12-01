import 'dart:math' as math;
import 'package:flutter/material.dart';

/// Rahlede açık duran çift yapraklı kitabın (Sol Yaprak + Sağ Yaprak)
/// orta sırt (cilt oluğu) ekseninde gerçek 3B fiziki sayfa çevirme (3D Page Turn / Curl)
/// animasyonunu yürüten bileşen.
class PhysicalBookSpreadTurnTransition extends StatefulWidget {
  final String spreadKey;
  final Widget leftLeaf;
  final Widget rightLeaf;
  final Color paperColor;
  final Color accentColor;
  final bool isRtl;
  final int turnDirection; // 1: ileri, -1: geri
  final double spineGap;

  const PhysicalBookSpreadTurnTransition({
    super.key,
    required this.spreadKey,
    required this.leftLeaf,
    required this.rightLeaf,
    this.paperColor = const Color(0xFFF6EFE0),
    this.accentColor = const Color(0xFFC59B27),
    this.isRtl = false,
    this.turnDirection = 1,
    this.spineGap = 28.0,
  });

  @override
  State<PhysicalBookSpreadTurnTransition> createState() =>
      _PhysicalBookSpreadTurnTransitionState();
}

class _PhysicalBookSpreadTurnTransitionState
    extends State<PhysicalBookSpreadTurnTransition>
    with SingleTickerProviderStateMixin {
  late final AnimationController _flipController;
  Widget? _prevLeftLeaf;
  Widget? _prevRightLeaf;
  int _activeDirection = 1;

  @override
  void initState() {
    super.initState();
    _flipController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 560),
    );
  }

  @override
  void didUpdateWidget(covariant PhysicalBookSpreadTurnTransition oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.spreadKey != widget.spreadKey) {
      _prevLeftLeaf = oldWidget.leftLeaf;
      _prevRightLeaf = oldWidget.rightLeaf;
      _activeDirection = widget.turnDirection;
      _flipController.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _flipController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _flipController,
      builder: (context, _) {
        final isFlipping = _flipController.isAnimating &&
            _prevLeftLeaf != null &&
            _prevRightLeaf != null;

        if (!isFlipping) {
          return _StaticSpreadLeaves(
            leftLeaf: widget.leftLeaf,
            rightLeaf: widget.rightLeaf,
            spineGap: widget.spineGap,
          );
        }

        final t = Curves.easeInOutCubic.transform(_flipController.value.clamp(0.0, 1.0));
        final flipRightToLeft = widget.isRtl ? (_activeDirection < 0) : (_activeDirection >= 0);
        final baseLeft = flipRightToLeft ? _prevLeftLeaf! : widget.leftLeaf;
        final baseRight = flipRightToLeft ? widget.rightLeaf : _prevRightLeaf!;
        final leftShadow = flipRightToLeft ? ((t - 0.35).clamp(0.0, 0.65) * 0.42) : ((1.0 - t) * 0.28);
        final rightShadow = flipRightToLeft ? ((1.0 - t) * 0.28) : ((t - 0.35).clamp(0.0, 0.65) * 0.42);

        return Stack(
          fit: StackFit.expand,
          children: [
            _UnderLeafShadowRow(
              baseLeft: baseLeft,
              baseRight: baseRight,
              spineGap: widget.spineGap,
              leftUnderShadowAlpha: leftShadow,
              rightUnderShadowAlpha: rightShadow,
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _FlippingHalfLeaf(
                    isLeftHalf: true,
                    t: t,
                    flipRightToLeft: flipRightToLeft,
                    paperColor: widget.paperColor,
                    activeLeaf: widget.leftLeaf,
                    prevLeaf: _prevLeftLeaf!,
                  ),
                ),
                SizedBox(width: widget.spineGap),
                Expanded(
                  child: _FlippingHalfLeaf(
                    isLeftHalf: false,
                    t: t,
                    flipRightToLeft: flipRightToLeft,
                    paperColor: widget.paperColor,
                    activeLeaf: widget.rightLeaf,
                    prevLeaf: _prevRightLeaf!,
                  ),
                ),
              ],
            ),
          ],
        );
      },
    );
  }
}

class _StaticSpreadLeaves extends StatelessWidget {
  final Widget leftLeaf;
  final Widget rightLeaf;
  final double spineGap;

  const _StaticSpreadLeaves({
    required this.leftLeaf,
    required this.rightLeaf,
    required this.spineGap,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)),
            child: leftLeaf,
          ),
        ),
        SizedBox(width: spineGap),
        Expanded(
          child: ClipRRect(
            borderRadius: const BorderRadius.only(topRight: Radius.circular(12), bottomRight: Radius.circular(12)),
            child: rightLeaf,
          ),
        ),
      ],
    );
  }
}

class _UnderLeafShadowRow extends StatelessWidget {
  final Widget baseLeft;
  final Widget baseRight;
  final double spineGap;
  final double leftUnderShadowAlpha;
  final double rightUnderShadowAlpha;

  const _UnderLeafShadowRow({
    required this.baseLeft,
    required this.baseRight,
    required this.spineGap,
    required this.leftUnderShadowAlpha,
    required this.rightUnderShadowAlpha,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                baseLeft,
                if (leftUnderShadowAlpha > 0.01)
                  IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.black.withValues(alpha: leftUnderShadowAlpha * 0.45),
                            Colors.black.withValues(alpha: leftUnderShadowAlpha),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SizedBox(width: spineGap),
        Expanded(
          child: ClipRRect(
            borderRadius: const BorderRadius.only(topRight: Radius.circular(12), bottomRight: Radius.circular(12)),
            child: Stack(
              fit: StackFit.expand,
              children: [
                baseRight,
                if (rightUnderShadowAlpha > 0.01)
                  IgnorePointer(
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          colors: [
                            Colors.black.withValues(alpha: rightUnderShadowAlpha),
                            Colors.black.withValues(alpha: rightUnderShadowAlpha * 0.45),
                          ],
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _FlippingHalfLeaf extends StatelessWidget {
  final bool isLeftHalf;
  final double t;
  final bool flipRightToLeft;
  final Color paperColor;
  final Widget activeLeaf;
  final Widget prevLeaf;

  const _FlippingHalfLeaf({
    required this.isLeftHalf,
    required this.t,
    required this.flipRightToLeft,
    required this.paperColor,
    required this.activeLeaf,
    required this.prevLeaf,
  });

  @override
  Widget build(BuildContext context) {
    final showSecondHalf = isLeftHalf ? flipRightToLeft : !flipRightToLeft;
    if (showSecondHalf ? t <= 0.5 : t > 0.5) return const SizedBox.shrink();

    final localProgress = showSecondHalf ? (t - 0.5) * 2.0 : t * 2.0;
    final magnitude = (showSecondHalf ? (1.0 - localProgress) : localProgress) * (math.pi / 2.0);
    final angle = isLeftHalf ? -magnitude : magnitude;
    final curlShadow = (showSecondHalf ? (1.0 - localProgress) : localProgress) * 0.35;
    final childLeaf = showSecondHalf ? activeLeaf : prevLeaf;

    final matrix = Matrix4.identity()
      ..setEntry(3, 2, 0.0014)
      ..rotateY(angle);

    return Transform(
      alignment: isLeftHalf ? Alignment.centerRight : Alignment.centerLeft,
      transform: matrix,
      child: _TurningPaperSheet(
        isLeftHalf: isLeftHalf,
        paperColor: paperColor,
        curlShadowAlpha: curlShadow,
        child: childLeaf,
      ),
    );
  }
}

class _TurningPaperSheet extends StatelessWidget {
  final bool isLeftHalf;
  final Color paperColor;
  final double curlShadowAlpha;
  final Widget child;

  const _TurningPaperSheet({
    required this.isLeftHalf,
    required this.paperColor,
    required this.curlShadowAlpha,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final radius = isLeftHalf
        ? const BorderRadius.only(topLeft: Radius.circular(12), bottomLeft: Radius.circular(12))
        : const BorderRadius.only(topRight: Radius.circular(12), bottomRight: Radius.circular(12));

    return Container(
      decoration: BoxDecoration(
        color: paperColor,
        borderRadius: radius,
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: 0.28), blurRadius: 18, offset: Offset(isLeftHalf ? 6 : -6, 4)),
        ],
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            child,
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: isLeftHalf ? Alignment.centerLeft : Alignment.centerRight,
                    end: isLeftHalf ? Alignment.centerRight : Alignment.centerLeft,
                    colors: [
                      Colors.white.withValues(alpha: curlShadowAlpha * 0.35),
                      Colors.transparent,
                      Colors.black.withValues(alpha: curlShadowAlpha),
                    ],
                    stops: const [0.0, 0.55, 1.0],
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
