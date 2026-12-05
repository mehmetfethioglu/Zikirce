import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Playful tilted 6-tile "C Ü H E L A" wordmark inspired by physical letter tiles.
class CuhelaTileLogo extends StatelessWidget {
  const CuhelaTileLogo({
    super.key,
    this.tileSize = 30.0,
    this.compact = false,
  });

  final double tileSize;
  final bool compact;

  static const List<String> _letters = ['C', 'Ü', 'H', 'E', 'L', 'A'];
  static const List<double> _angles = [-0.07, 0.05, -0.04, 0.06, -0.05, 0.06];

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final colors = [
      palette.surface,
      palette.accent,
      palette.surface,
      palette.coral,
      palette.sand,
      palette.surface,
    ];
    final textColors = [
      palette.ink,
      Colors.white,
      palette.ink,
      Colors.white,
      Colors.white,
      palette.ink,
    ];

    return Semantics(
      label: 'cühela',
      container: true,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (var i = 0; i < _letters.length; i++)
            Padding(
              padding: EdgeInsets.only(
                right: i == _letters.length - 1 ? 0 : (compact ? 2.5 : 3.5),
              ),
              child: Transform.rotate(
                angle: _angles[i],
                child: Container(
                  width: tileSize,
                  height: tileSize,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: colors[i],
                    borderRadius: BorderRadius.circular(tileSize * 0.28),
                    border: Border.all(
                      color: palette.inkOutline.withValues(alpha: 0.85),
                      width: compact ? 1.2 : 1.5,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: palette.inkOutline.withValues(alpha: 0.22),
                        offset: const Offset(0, 2),
                        blurRadius: 0,
                      ),
                    ],
                  ),
                  child: Text(
                    _letters[i],
                    style: TextStyle(
                      fontSize: tileSize * 0.52,
                      fontWeight: FontWeight.w900,
                      color: textColors[i],
                      height: 1.0,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Squircle tactile keycap button for icons or compact action labels.
class GameKeycapButton extends StatefulWidget {
  const GameKeycapButton({
    super.key,
    required this.onPressed,
    this.onLongPress,
    required this.icon,
    this.label,
    this.tooltip,
    this.backgroundColor,
    this.foregroundColor,
    this.size = 42.0,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final IconData icon;
  final String? label;
  final String? tooltip;
  final Color? backgroundColor;
  final Color? foregroundColor;
  final double size;

  @override
  State<GameKeycapButton> createState() => _GameKeycapButtonState();
}

class _GameKeycapButtonState extends State<GameKeycapButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final enabled = widget.onPressed != null;
    final bg = widget.backgroundColor ?? palette.surface;
    final fg = widget.foregroundColor ?? palette.ink;
    const depth = 3.0;
    final offset = _pressed && enabled ? 2.0 : 0.0;

    final button = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      onLongPress: enabled && widget.onLongPress != null
          ? () {
              setState(() => _pressed = false);
              widget.onLongPress?.call();
            }
          : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 65),
        height: widget.size,
        constraints: BoxConstraints(minWidth: widget.size),
        margin: EdgeInsets.only(top: offset, bottom: depth - offset),
        padding: EdgeInsets.symmetric(
          horizontal: widget.label == null ? 0 : 12,
        ),
        decoration: BoxDecoration(
          color: enabled ? bg : palette.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: enabled ? palette.inkOutline : palette.border,
            width: 1.5,
          ),
          boxShadow: [
            BoxShadow(
              color: (enabled ? palette.inkOutline : palette.border)
                  .withValues(alpha: 0.85),
              offset: Offset(0, depth - offset),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              widget.icon,
              size: widget.label == null ? 20 : 17,
              color: enabled ? fg : palette.inkMuted,
            ),
            if (widget.label != null) ...[
              const SizedBox(width: 5),
              Text(
                widget.label!,
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: enabled ? fg : palette.inkMuted,
                ),
              ),
            ],
          ],
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}
