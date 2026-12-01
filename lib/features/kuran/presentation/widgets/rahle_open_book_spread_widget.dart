import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/layout/foldable_layout_info.dart';
import 'physical_book_spread_turn_transition.dart';
import 'rahle_spread_hud_bars.dart';
import 'rahle_wood_binding_painter.dart';

export 'physical_book_spread_turn_transition.dart';
export 'rahle_auto_fit_leaf_content.dart';
export 'rahle_page_text_chunker.dart';

/// Sedef kakmalı ahşap rahle üzerinde tam ekranda açık duran çift yaprak (Sol Yaprak + Sağ Yaprak)
/// görünümü ve Android TV Kumandası (D-Pad + OK) etkileşim sarmalayıcısı.
class RahleOpenBookSpreadWidget extends StatefulWidget {
  final Widget leftLeaf;
  final Widget rightLeaf;
  final String bookTitle;
  final String spreadSubtitle;
  final Color paperColor;
  final Color inkColor;
  final Color accentColor;
  final Color leatherColor;
  final bool isDark;
  final bool isRtl;
  final VoidCallback? onPreviousSpread;
  final VoidCallback? onNextSpread;
  final VoidCallback? onOpenTableOfContents;
  final VoidCallback? onToggleBookmark;
  final VoidCallback? onOpenSettings;
  final VoidCallback? onExitSpreadMode;
  final VoidCallback? onExit;
  final bool isBookmarked;

  const RahleOpenBookSpreadWidget({
    super.key,
    required this.leftLeaf,
    required this.rightLeaf,
    required this.bookTitle,
    required this.spreadSubtitle,
    this.paperColor = const Color(0xFFF6EFE0),
    this.inkColor = const Color(0xFF231911),
    this.accentColor = const Color(0xFFC59B27),
    this.leatherColor = const Color(0xFF3A1F14),
    this.isDark = false,
    this.isRtl = false,
    this.onPreviousSpread,
    this.onNextSpread,
    this.onOpenTableOfContents,
    this.onToggleBookmark,
    this.onOpenSettings,
    this.onExitSpreadMode,
    this.onExit,
    this.isBookmarked = false,
  });

  @override
  State<RahleOpenBookSpreadWidget> createState() =>
      _RahleOpenBookSpreadWidgetState();
}

class _RahleOpenBookSpreadWidgetState extends State<RahleOpenBookSpreadWidget> {
  late final FocusNode _spreadFocusNode;
  bool _showHud = true;
  int _turnDirection = 1; // 1: ileri, -1: geri

  @override
  void initState() {
    super.initState();
    _spreadFocusNode = FocusNode(debugLabel: 'RahleOpenBookSpreadFocus');
  }

  @override
  void dispose() {
    _spreadFocusNode.dispose();
    super.dispose();
  }

  void _triggerPrevious() {
    if (widget.onPreviousSpread == null) return;
    HapticFeedback.selectionClick();
    setState(() => _turnDirection = -1);
    widget.onPreviousSpread!();
  }

  void _triggerNext() {
    if (widget.onNextSpread == null) return;
    HapticFeedback.selectionClick();
    setState(() => _turnDirection = 1);
    widget.onNextSpread!();
  }

  void _toggleHud() {
    HapticFeedback.lightImpact();
    setState(() => _showHud = !_showHud);
  }

  KeyEventResult _handleKeyEvent(FocusNode node, KeyEvent event) {
    if (event is! KeyDownEvent) return KeyEventResult.ignored;
    final key = event.logicalKey;

    if (key == LogicalKeyboardKey.arrowLeft) {
      widget.isRtl ? _triggerNext() : _triggerPrevious();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowRight) {
      widget.isRtl ? _triggerPrevious() : _triggerNext();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.select ||
        key == LogicalKeyboardKey.enter ||
        key == LogicalKeyboardKey.numpadEnter ||
        key == LogicalKeyboardKey.space ||
        key == LogicalKeyboardKey.gameButtonA) {
      _toggleHud();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowUp && widget.onOpenTableOfContents != null) {
      HapticFeedback.selectionClick();
      widget.onOpenTableOfContents!();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.arrowDown && widget.onOpenSettings != null) {
      HapticFeedback.selectionClick();
      widget.onOpenSettings!();
      return KeyEventResult.handled;
    }
    if ((key == LogicalKeyboardKey.escape || key == LogicalKeyboardKey.goBack) &&
        widget.onExit != null) {
      widget.onExit!();
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  @override
  Widget build(BuildContext context) {
    final layout = FoldableLayoutInfo.of(context);
    final isCompactWide = layout.windowSize.width < 900.0;
    final outerHPad = isCompactWide ? 12.0 : 24.0;
    final innerHPad = isCompactWide ? 16.0 : 30.0;
    final effectiveSpineGap = math.max(
      28.0,
      layout.verticalHingeWidth(fallback: 28.0) + (layout.hingeBounds != null ? 10.0 : 0.0),
    );

    return Focus(
      focusNode: _spreadFocusNode,
      autofocus: true,
      onKeyEvent: _handleKeyEvent,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: _toggleHud,
        child: Container(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: Alignment.center,
              radius: 1.15,
              colors: widget.isDark
                  ? const [Color(0xFF1A1410), Color(0xFF0C0907)]
                  : const [Color(0xFF2C1D14), Color(0xFF150D09)],
            ),
          ),
          child: SafeArea(
            child: _RahleSpreadStackBody(
              widget: widget,
              layout: layout,
              showHud: _showHud,
              turnDirection: _turnDirection,
              outerHPad: outerHPad,
              innerHPad: innerHPad,
              effectiveSpineGap: effectiveSpineGap,
              onTriggerPrevious: _triggerPrevious,
              onTriggerNext: _triggerNext,
            ),
          ),
        ),
      ),
    );
  }
}

class _RahleSpreadStackBody extends StatelessWidget {
  final RahleOpenBookSpreadWidget widget;
  final FoldableLayoutInfo layout;
  final bool showHud;
  final int turnDirection;
  final double outerHPad;
  final double innerHPad;
  final double effectiveSpineGap;
  final VoidCallback onTriggerPrevious;
  final VoidCallback onTriggerNext;

  const _RahleSpreadStackBody({
    required this.widget,
    required this.layout,
    required this.showHud,
    required this.turnDirection,
    required this.outerHPad,
    required this.innerHPad,
    required this.effectiveSpineGap,
    required this.onTriggerPrevious,
    required this.onTriggerNext,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: AnimatedPadding(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeOutCubic,
            padding: EdgeInsets.fromLTRB(outerHPad, showHud ? 68 : 18, outerHPad, showHud ? 76 : 22),
            child: CustomPaint(
              painter: RahleWoodAndBindingPainter(
                paperColor: widget.paperColor,
                accentColor: widget.accentColor,
                leatherColor: widget.leatherColor,
                isDark: widget.isDark,
                isBookmarked: widget.isBookmarked,
              ),
              child: Padding(
                padding: EdgeInsets.fromLTRB(innerHPad, 20, innerHPad, 26),
                child: PhysicalBookSpreadTurnTransition(
                  spreadKey: widget.spreadSubtitle,
                  leftLeaf: widget.leftLeaf,
                  rightLeaf: widget.rightLeaf,
                  paperColor: widget.paperColor,
                  accentColor: widget.accentColor,
                  isRtl: widget.isRtl,
                  turnDirection: turnDirection,
                  spineGap: effectiveSpineGap,
                ),
              ),
            ),
          ),
        ),
        Positioned(
          top: 8,
          left: outerHPad,
          right: outerHPad,
          child: IgnorePointer(
            ignoring: !showHud,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: showHud ? 1.0 : 0.0,
              child: RahleTopHudBar(
                layout: layout,
                bookTitle: widget.bookTitle,
                spreadSubtitle: widget.spreadSubtitle,
                accentColor: widget.accentColor,
                isBookmarked: widget.isBookmarked,
                onExit: widget.onExit,
                onExitSpreadMode: widget.onExitSpreadMode,
                onOpenTableOfContents: widget.onOpenTableOfContents,
                onToggleBookmark: widget.onToggleBookmark,
                onOpenSettings: widget.onOpenSettings,
              ),
            ),
          ),
        ),
        Positioned(
          bottom: 8,
          left: outerHPad,
          right: outerHPad,
          child: IgnorePointer(
            ignoring: !showHud,
            child: AnimatedOpacity(
              duration: const Duration(milliseconds: 200),
              opacity: showHud ? 1.0 : 0.0,
              child: RahleBottomHudBar(
                layout: layout,
                accentColor: widget.accentColor,
                isRtl: widget.isRtl,
                onTriggerPrevious: onTriggerPrevious,
                onTriggerNext: onTriggerNext,
              ),
            ),
          ),
        ),
      ],
    );
  }
}
