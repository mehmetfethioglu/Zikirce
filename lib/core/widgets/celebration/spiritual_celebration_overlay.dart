import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../services/celebration_service.dart';
import '../../services/haptic_service.dart';
import '../../theme/app_theme_colors.dart';
import 'nur_particles_painter.dart';
import 'spiritual_celebration_cards.dart';

class SpiritualCelebrationOverlay extends ConsumerStatefulWidget {
  final Widget child;

  const SpiritualCelebrationOverlay({
    super.key,
    required this.child,
  });

  @override
  ConsumerState<SpiritualCelebrationOverlay> createState() =>
      _SpiritualCelebrationOverlayState();
}

class _SpiritualCelebrationOverlayState
    extends ConsumerState<SpiritualCelebrationOverlay>
    with TickerProviderStateMixin {
  late AnimationController _animController;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  late final List<NurParticle> _particles;
  CelebrationEvent? _currentEvent;
  bool _isVisible = false;

  @override
  void initState() {
    super.initState();
    _particles = NurParticlesPainter.generateParticles(count: 52);

    _animController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 2400),
    );

    _scaleAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.75, end: 1.05)
            .chain(CurveTween(curve: Curves.easeOutBack)),
        weight: 35,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.05, end: 1.0)
            .chain(CurveTween(curve: Curves.easeInOut)),
        weight: 25,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 1.15)
            .chain(CurveTween(curve: Curves.easeInQuad)),
        weight: 40,
      ),
    ]).animate(_animController);

    _fadeAnimation = TweenSequence<double>([
      TweenSequenceItem(
        tween: Tween<double>(begin: 0.0, end: 1.0)
            .chain(CurveTween(curve: Curves.easeOut)),
        weight: 20,
      ),
      TweenSequenceItem(
        tween: ConstantTween<double>(1.0),
        weight: 50,
      ),
      TweenSequenceItem(
        tween: Tween<double>(begin: 1.0, end: 0.0)
            .chain(CurveTween(curve: Curves.easeInQuad)),
        weight: 30,
      ),
    ]).animate(_animController);

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0.0, 0.12),
      end: const Offset(0.0, -0.08),
    ).animate(CurvedAnimation(
      parent: _animController,
      curve: Curves.easeOutCubic,
    ));

    _animController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        if (mounted) {
          setState(() {
            _isVisible = false;
            _currentEvent = null;
          });
          ref.read(celebrationProvider.notifier).clear();
        }
      }
    });
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  void _triggerCelebration(CelebrationEvent event) {
    if (!mounted) return;
    setState(() {
      _currentEvent = event;
      _isVisible = true;
    });

    _animController.reset();
    _animController.forward(from: 0.0);
  }

  @override
  Widget build(BuildContext context) {
    ref.listen<CelebrationEvent?>(celebrationProvider, (prev, next) {
      if (next != null && next != prev) {
        _triggerCelebration(next);
      }
    });

    final colors = context.colors;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,

        // Celebration Layer
        if (_isVisible && _currentEvent != null) ...[
          // For zikir target (non-blocking ambient overlay so taps pass through!)
          if (_currentEvent!.type == CelebrationType.zikirTarget)
            Positioned.fill(
              child: IgnorePointer(
                ignoring: true, // Non-blocking: Allows seamless continuous dhikr tapping!
                child: AnimatedBuilder(
                  animation: _animController,
                  builder: (context, _) {
                    return RepaintBoundary(
                      child: CustomPaint(
                        painter: NurParticlesPainter(
                          progress: _animController.value,
                          particles: _particles,
                          primaryGlowColor: const Color(0xFFEAB308),
                          secondaryGlowColor: colors.accent,
                        ),
                        child: Center(
                          child: FadeTransition(
                            opacity: _fadeAnimation,
                            child: SlideTransition(
                              position: _slideAnimation,
                              child: ScaleTransition(
                                scale: _scaleAnimation,
                                child: AmbientZikirBadgeCard(
                                  colors: colors,
                                  isDark: isDark,
                                  event: _currentEvent!,
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
              ),
            )
          else
            // For Daily Goals & Major Milestones (Dismissible soft card overlay)
            _MilestoneCelebrationLayer(
              animController: _animController,
              scaleAnimation: _scaleAnimation,
              fadeAnimation: _fadeAnimation,
              particles: _particles,
              colors: colors,
              isDark: isDark,
              event: _currentEvent!,
              onDismiss: () {
                _animController.stop();
                setState(() {
                  _isVisible = false;
                  _currentEvent = null;
                });
                ref.read(celebrationProvider.notifier).clear();
                HapticService.selectionClick();
              },
            ),
        ],
      ],
    );
  }
}

class _MilestoneCelebrationLayer extends StatelessWidget {
  final AnimationController animController;
  final Animation<double> scaleAnimation;
  final Animation<double> fadeAnimation;
  final List<NurParticle> particles;
  final AppThemeColors colors;
  final bool isDark;
  final CelebrationEvent event;
  final VoidCallback onDismiss;

  const _MilestoneCelebrationLayer({
    required this.animController,
    required this.scaleAnimation,
    required this.fadeAnimation,
    required this.particles,
    required this.colors,
    required this.isDark,
    required this.event,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    return Positioned.fill(
      child: GestureDetector(
        onTap: onDismiss,
        child: Container(
          color: Colors.black.withValues(alpha: 0.45 * fadeAnimation.value),
          alignment: Alignment.center,
          child: AnimatedBuilder(
            animation: animController,
            builder: (context, _) {
              return RepaintBoundary(
                child: CustomPaint(
                  painter: NurParticlesPainter(
                    progress: animController.value,
                    particles: particles,
                    primaryGlowColor: const Color(0xFFF59E0B),
                    secondaryGlowColor: colors.accent,
                  ),
                  child: Center(
                    child: FadeTransition(
                      opacity: fadeAnimation,
                      child: ScaleTransition(
                        scale: scaleAnimation,
                        child: MilestoneCelebrationCard(
                          colors: colors,
                          isDark: isDark,
                          event: event,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ),
    );
  }
}
