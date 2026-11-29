import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../session/state/hunt_feedback_models.dart';

class WordPreviewPill extends StatefulWidget {
  const WordPreviewPill({
    super.key,
    required this.activeWord,
    required this.feedback,
    this.invalidShakeNonce = 0,
  });

  final String activeWord;
  final PuzzleFeedback feedback;
  final int invalidShakeNonce;

  @override
  State<WordPreviewPill> createState() => _WordPreviewPillState();
}

class _WordPreviewPillState extends State<WordPreviewPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _shakeController;
  Timer? _feedbackTimer;
  bool _showFeedback = false;
  int _lastNonce = 0;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 340),
    );
  }

  @override
  void didUpdateWidget(covariant WordPreviewPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.invalidShakeNonce != oldWidget.invalidShakeNonce &&
        widget.invalidShakeNonce > 0) {
      _shakeController.forward(from: 0);
    }

    if (widget.feedback.nonce != _lastNonce &&
        widget.feedback.kind != WordFeedbackKind.none) {
      _lastNonce = widget.feedback.nonce;
      _showFeedback = true;
      _feedbackTimer?.cancel();
      _feedbackTimer = Timer(const Duration(milliseconds: 1500), () {
        if (!mounted) return;
        setState(() => _showFeedback = false);
      });
    }
  }

  @override
  void dispose() {
    _feedbackTimer?.cancel();
    _shakeController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final hasActive = widget.activeWord.isNotEmpty;

    Widget child = const SizedBox.shrink();
    if (hasActive) {
      child = Text(
        key: const ValueKey('active_word'),
        widget.activeWord.split('').join(' '),
        style: TextStyle(
          fontSize: 23,
          fontWeight: FontWeight.w900,
          letterSpacing: 2.2,
          color: palette.ink,
        ),
      );
    } else if (_showFeedback) {
      final (bg, fg) = _feedbackColors(palette, widget.feedback.kind);
      child = Container(
        key: ValueKey('feedback_${widget.feedback.nonce}'),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.inkOutline.withValues(alpha: 0.5), width: 1.3),
        ),
        child: Text(
          widget.feedback.message,
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: fg,
          ),
        ),
      );
    }

    return SizedBox(
      height: 44,
      child: Center(
        child: AnimatedBuilder(
          animation: _shakeController,
          builder: (context, pill) {
            final t = _shakeController.value;
            final dx = t == 0 || t == 1
                ? 0.0
                : math.sin(t * math.pi * 6) * 7.0 * (1.0 - t);
            return Transform.translate(
              offset: Offset(dx, 0),
              child: pill,
            );
          },
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            child: child,
          ),
        ),
      ),
    );
  }

  (Color, Color) _feedbackColors(AppPalette palette, WordFeedbackKind kind) {
    return switch (kind) {
      WordFeedbackKind.found => (palette.accentSoft, palette.accent),
      WordFeedbackKind.bonus => (palette.warmSoft, palette.warm),
      WordFeedbackKind.invalid => (
          palette.danger.withValues(alpha: 0.12),
          palette.danger,
        ),
      WordFeedbackKind.alreadyFound || WordFeedbackKind.hintUsed => (
          palette.surfaceMuted,
          palette.inkMuted,
        ),
      WordFeedbackKind.none => (Colors.transparent, palette.inkMuted),
    };
  }
}
