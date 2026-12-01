import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../../../core/database/app_database.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/models/user_rank.dart';
import 'circular_counter_painter.dart';

class ZikirCircularCounterButton extends StatelessWidget {
  final FoldableLayoutInfo layout;
  final Zikir currentZikir;
  final int currentCount;
  final double progressValue;
  final Animation<double> scaleAnimation;
  final AnimationController birdLottieController;
  final BirdSelectionItem selectedBird;
  final Color buttonInnerBg;
  final AppThemeColors colors;
  final AppLocalizations l10n;
  final VoidCallback onTap;
  final void Function(Duration duration) onBirdLottieLoaded;

  const ZikirCircularCounterButton({
    super.key,
    required this.layout,
    required this.currentZikir,
    required this.currentCount,
    required this.progressValue,
    required this.scaleAnimation,
    required this.birdLottieController,
    required this.selectedBird,
    required this.buttonInnerBg,
    required this.colors,
    required this.l10n,
    required this.onTap,
    required this.onBirdLottieLoaded,
  });

  @override
  Widget build(BuildContext context) {
    final maxSide = layout.isMediumOrLarger ? 310.0 : 290.0;
    return LayoutBuilder(
      builder: (context, constraints) {
        final rawMax = math.min(
          constraints.maxWidth.isFinite ? constraints.maxWidth : 290.0,
          constraints.maxHeight.isFinite ? constraints.maxHeight : 290.0,
        );
        final targetBox = rawMax.clamp(120.0, maxSide);
        return Center(
          child: Semantics(
            button: true,
            liveRegion: true,
            label: currentZikir.name,
            value: '$currentCount / ${currentZikir.target}',
            child: GestureDetector(
              key: const Key('zikir_counter_circle'),
              behavior: HitTestBehavior.opaque,
              onTap: onTap,
              child: AnimatedBuilder(
                animation: scaleAnimation,
                builder: (context, child) {
                  return Transform.scale(
                    scale: scaleAnimation.value,
                    child: SizedBox(
                      width: targetBox,
                      height: targetBox,
                      child: FittedBox(
                        fit: BoxFit.contain,
                        child: _CircularCounterDial(
                          currentCount: currentCount,
                          progressValue: progressValue,
                          birdLottieController: birdLottieController,
                          selectedBird: selectedBird,
                          buttonInnerBg: buttonInnerBg,
                          colors: colors,
                          tapLabel: l10n.isTurkish ? 'DOKUN' : 'TAP',
                          onBirdLottieLoaded: onBirdLottieLoaded,
                        ),
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        );
      },
    );
  }
}

class _CircularCounterDial extends StatelessWidget {
  final int currentCount;
  final double progressValue;
  final AnimationController birdLottieController;
  final BirdSelectionItem selectedBird;
  final Color buttonInnerBg;
  final AppThemeColors colors;
  final String tapLabel;
  final void Function(Duration duration) onBirdLottieLoaded;

  const _CircularCounterDial({
    required this.currentCount,
    required this.progressValue,
    required this.birdLottieController,
    required this.selectedBird,
    required this.buttonInnerBg,
    required this.colors,
    required this.tapLabel,
    required this.onBirdLottieLoaded,
  });

  double _mainFontSize(int count) {
    if (count < 1000) return 82;
    if (count < 10000) return 70;
    if (count < 100000) return 58;
    return 48;
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 290,
      height: 290,
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(290, 290),
            painter: CircularCounterPainter(
              progress: progressValue,
              progressColor: colors.counterProgressColor,
              trackColor: Colors.transparent,
              strokeWidth: 9.0,
            ),
          ),
          Container(
            width: 256,
            height: 256,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: buttonInnerBg,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 14,
                  child: SizedBox(
                    width: 100,
                    height: 100,
                    child: Lottie.asset(
                      selectedBird.fileName,
                      controller: birdLottieController,
                      errorBuilder: (_, __, ___) => Center(
                        child: Text(
                          selectedBird.badge,
                          style: const TextStyle(fontSize: 48),
                        ),
                      ),
                      onLoaded: (comp) => onBirdLottieLoaded(comp.duration),
                    ),
                  ),
                ),
                Center(
                  child: Padding(
                    padding: const EdgeInsets.only(top: 18),
                    child: Text(
                      '$currentCount',
                      style: TextStyle(
                        fontSize: _mainFontSize(currentCount),
                        fontWeight: FontWeight.bold,
                        color: colors.counterValueColor,
                        height: 1.0,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  bottom: 20,
                  child: Text(
                    tapLabel,
                    style: const TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 3.0,
                      color: Color(0xFFD1495B),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
