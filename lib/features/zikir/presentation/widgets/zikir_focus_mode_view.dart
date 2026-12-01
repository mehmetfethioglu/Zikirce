import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import '../../../../core/layout/foldable_two_pane.dart';
import '../../../../core/localization/app_localizations.dart';

class ZikirFocusModeScaffold extends StatelessWidget {
  final FoldableLayoutInfo layout;
  final int currentCount;
  final Animation<double> scaleAnimation;
  final AppLocalizations l10n;
  final VoidCallback onTapCounter;
  final VoidCallback onExitFocusMode;

  const ZikirFocusModeScaffold({
    super.key,
    required this.layout,
    required this.currentCount,
    required this.scaleAnimation,
    required this.l10n,
    required this.onTapCounter,
    required this.onExitFocusMode,
  });

  double _getFocusCounterFontSize(int count) {
    if (count < 1000) return 120;
    if (count < 10000) return 100;
    if (count < 100000) return 84;
    return 68;
  }

  @override
  Widget build(BuildContext context) {
    final returnToWorldPill = _ReturnToWorldPill(
      label: l10n.translate('Zikir_ReturnToWorld'),
      onTap: () {
        HapticFeedback.selectionClick();
        onExitFocusMode();
      },
    );

    final countDisplay = AnimatedBuilder(
      animation: scaleAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: scaleAnimation.value,
          child: Text(
            '$currentCount',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: _getFocusCounterFontSize(currentCount),
              fontWeight: FontWeight.bold,
              color: Colors.white,
              letterSpacing: -1.0,
            ),
          ),
        );
      },
    );

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onExitFocusMode();
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: layout.isTabletopPosture
              ? FoldableTwoPane(
                  axis: FoldableSplitAxis.vertical,
                  paneSpacing: 8,
                  minVerticalPaneHeight: 110,
                  startPane: Center(child: countDisplay),
                  endPane: GestureDetector(
                    behavior: HitTestBehavior.opaque,
                    onTap: onTapCounter,
                    child: Stack(
                      children: [
                        Center(
                          child: Text(
                            l10n.isTurkish ? 'DOKUN' : 'TAP',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                              letterSpacing: 4.0,
                              color: Colors.white.withValues(alpha: 0.35),
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 16,
                          left: 0,
                          right: 0,
                          child: Center(child: returnToWorldPill),
                        ),
                      ],
                    ),
                  ),
                )
              : GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: onTapCounter,
                  child: Stack(
                    children: [
                      Positioned(
                        top: 14,
                        left: 0,
                        right: 0,
                        child: Center(child: returnToWorldPill),
                      ),
                      Center(child: countDisplay),
                    ],
                  ),
                ),
        ),
      ),
    );
  }
}

class _ReturnToWorldPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;

  const _ReturnToWorldPill({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          decoration: BoxDecoration(
            color: const Color(0xFF1F1F1F),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white24, width: 1),
          ),
          child: Text(
            label,
            style: const TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: Colors.white,
              letterSpacing: 0.3,
            ),
          ),
        ),
      ),
    );
  }
}
