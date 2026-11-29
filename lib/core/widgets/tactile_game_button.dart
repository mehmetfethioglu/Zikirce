import 'package:flutter/material.dart';

import '../theme/app_palette.dart';

/// Physical 3D tactile game button with double-outline keycap edge that depresses on press.
class TactileGameButton extends StatefulWidget {
  const TactileGameButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.icon,
    this.color,
    this.foregroundColor = Colors.white,
    this.expanded = false,
    this.compact = false,
  });

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final Color? color;
  final Color foregroundColor;
  final bool expanded;
  final bool compact;

  @override
  State<TactileGameButton> createState() => _TactileGameButtonState();
}

class _TactileGameButtonState extends State<TactileGameButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    final enabled = widget.onPressed != null;
    final baseColor = enabled
        ? (widget.color ?? scheme.primary)
        : scheme.outline.withValues(alpha: 0.45);
    final shadowColor = Color.lerp(baseColor, palette.inkOutline, 0.45)!;
    const depth = 4.0;
    final offset = _pressed && enabled ? 3.0 : 0.0;

    final child = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 70),
        curve: Curves.easeOut,
        margin: EdgeInsets.only(top: offset, bottom: depth - offset),
        padding: EdgeInsets.symmetric(
          horizontal: widget.compact ? 14 : 20,
          vertical: widget.compact ? 10 : 13,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Color.lerp(baseColor, Colors.white, 0.14)!,
              baseColor,
            ],
          ),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: enabled ? palette.inkOutline : palette.border,
            width: 1.6,
          ),
          boxShadow: [
            BoxShadow(
              color: shadowColor,
              offset: Offset(0, depth - offset),
              blurRadius: 0,
            ),
          ],
        ),
        child: Row(
          mainAxisSize: widget.expanded ? MainAxisSize.max : MainAxisSize.min,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            if (widget.icon != null) ...[
              Icon(
                widget.icon,
                size: widget.compact ? 17 : 20,
                color: widget.foregroundColor,
              ),
              const SizedBox(width: 8),
            ],
            Flexible(
              child: Text(
                widget.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: widget.foregroundColor,
                  fontSize: widget.compact ? 13 : 15,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.2,
                ),
              ),
            ),
          ],
        ),
      ),
    );

    return widget.expanded ? SizedBox(width: double.infinity, child: child) : child;
  }
}
