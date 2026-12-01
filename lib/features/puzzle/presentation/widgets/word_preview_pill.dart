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
    this.darkArena = false,
  });

  final String activeWord;
  final PuzzleFeedback feedback;
  final int invalidShakeNonce;
  final bool darkArena;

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
      child = widget.darkArena
          ? Container(
              key: const ValueKey('active_word'),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 5),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Color(0xFFE7A84E), Color(0xFFD96C2C)],
                ),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: const Color(0xFFF6E2B3), width: 1.5),
                boxShadow: const [
                  BoxShadow(
                    color: Color(0x66D96C2C),
                    blurRadius: 10,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Text(
                widget.activeWord.split('').join(' '),
                style: const TextStyle(
                  fontSize: 18.5,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2.0,
                  color: Colors.white,
                  height: 1.1,
                ),
              ),
            )
          : Text(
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
      final (bg, fg, borderCol) =
          _feedbackColors(palette, widget.feedback.kind, widget.darkArena);
      child = Container(
        key: ValueKey('feedback_${widget.feedback.nonce}'),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: borderCol, width: 1.3),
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

  (Color, Color, Color) _feedbackColors(
    AppPalette palette,
    WordFeedbackKind kind,
    bool darkArena,
  ) {
    if (darkArena) {
      return switch (kind) {
        WordFeedbackKind.found => (
            const Color(0xFF1B4540),
            const Color(0xFF7BE0C3),
            const Color(0xFF3E8E7E),
          ),
        WordFeedbackKind.bonus => (
            const Color(0xFF4A3716),
            const Color(0xFFF6E2B3),
            const Color(0xFFE7A84E),
          ),
        WordFeedbackKind.invalid => (
            const Color(0xFF5A2512),
            const Color(0xFFF6E2B3),
            const Color(0xFFD96C2C),
          ),
        WordFeedbackKind.alreadyFound || WordFeedbackKind.hintUsed => (
            const Color(0xFF1B363E),
            const Color(0xFFF6E2B3),
            const Color(0xFFF6E2B3).withValues(alpha: 0.32),
          ),
        WordFeedbackKind.none => (
            Colors.transparent,
            Colors.white,
            Colors.transparent,
          ),
      };
    }
    return switch (kind) {
      WordFeedbackKind.found => (
          palette.accentSoft,
          palette.accent,
          palette.inkOutline.withValues(alpha: 0.5),
        ),
      WordFeedbackKind.bonus => (
          palette.warmSoft,
          palette.warm,
          palette.inkOutline.withValues(alpha: 0.5),
        ),
      WordFeedbackKind.invalid => (
          palette.danger.withValues(alpha: 0.12),
          palette.danger,
          palette.inkOutline.withValues(alpha: 0.5),
        ),
      WordFeedbackKind.alreadyFound || WordFeedbackKind.hintUsed => (
          palette.surfaceMuted,
          palette.inkMuted,
          palette.inkOutline.withValues(alpha: 0.5),
        ),
      WordFeedbackKind.none => (
          Colors.transparent,
          palette.inkMuted,
          Colors.transparent,
        ),
    };
  }
}
