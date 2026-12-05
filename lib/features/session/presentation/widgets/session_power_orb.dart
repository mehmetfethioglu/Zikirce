import 'package:flutter/material.dart';

/// Tactile 3D glossy power-up orb with specular sheen, 3.5px bevel lip and corner badge.
class SessionPowerOrb extends StatefulWidget {
  const SessionPowerOrb({
    super.key,
    required this.onPressed,
    required this.icon,
    required this.gradientColors,
    required this.bevelColor,
    this.badgeText,
    this.tooltip,
    this.size = 52,
  });

  final VoidCallback? onPressed;
  final IconData icon;
  final List<Color> gradientColors;
  final Color bevelColor;
  final String? badgeText;
  final String? tooltip;
  final double size;

  @override
  State<SessionPowerOrb> createState() => _SessionPowerOrbState();
}

class _SessionPowerOrbState extends State<SessionPowerOrb> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    const depth = 3.5;
    final offset = _pressed && enabled ? 2.5 : 0.0;

    final orb = GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
      onTapUp: enabled
          ? (_) {
              setState(() => _pressed = false);
              widget.onPressed?.call();
            }
          : null,
      onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
      child: SizedBox(
        width: widget.size + 10,
        height: widget.size + depth + 4,
        child: Stack(
          clipBehavior: Clip.none,
          alignment: Alignment.center,
          children: [
            _PowerOrbBody(
              size: widget.size,
              depth: depth,
              offset: offset,
              enabled: enabled,
              icon: widget.icon,
              gradientColors: widget.gradientColors,
              bevelColor: widget.bevelColor,
            ),
            if (widget.badgeText != null)
              Positioned(
                right: 0,
                top: offset,
                child: _OrbCornerBadge(text: widget.badgeText!),
              ),
          ],
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: orb);
    }
    return orb;
  }
}

class _PowerOrbBody extends StatelessWidget {
  const _PowerOrbBody({
    required this.size,
    required this.depth,
    required this.offset,
    required this.enabled,
    required this.icon,
    required this.gradientColors,
    required this.bevelColor,
  });

  final double size;
  final double depth;
  final double offset;
  final bool enabled;
  final IconData icon;
  final List<Color> gradientColors;
  final Color bevelColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 70),
      width: size,
      height: size,
      margin: EdgeInsets.only(top: offset, bottom: depth - offset),
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: enabled
              ? gradientColors
              : const [Color(0xFF3A5E68), Color(0xFF233E46)],
        ),
        border: Border.all(
          color: const Color(0xFFF6E2B3).withValues(alpha: 0.48),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: enabled ? bevelColor : const Color(0xFF13262C),
            offset: Offset(0, depth - offset),
            blurRadius: 0,
          ),
          if (enabled)
            BoxShadow(
              color: gradientColors.first.withValues(alpha: 0.35),
              blurRadius: 10,
              offset: const Offset(0, 3),
            ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Positioned(
            top: 4,
            child: Container(
              width: size * 0.54,
              height: size * 0.22,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.white.withValues(alpha: 0.55),
                    Colors.white.withValues(alpha: 0.0),
                  ],
                ),
              ),
            ),
          ),
          Icon(icon, size: size * 0.46, color: Colors.white),
        ],
      ),
    );
  }
}

class _OrbCornerBadge extends StatelessWidget {
  const _OrbCornerBadge({required this.text});

  final String text;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: const Color(0xFF1B363E),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: const Color(0xFFF6E2B3),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66000000),
            offset: Offset(0, 1.5),
            blurRadius: 2,
          ),
        ],
      ),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 10,
          fontWeight: FontWeight.w900,
          color: Color(0xFFF6E2B3),
          height: 1.1,
        ),
      ),
    );
  }
}

/// Frosted indigo 3D squircle header action orb (back / pause) for dark arenas.
class SessionHeaderOrb extends StatefulWidget {
  const SessionHeaderOrb({
    super.key,
    required this.onPressed,
    this.onLongPress,
    required this.icon,
    this.iconColor,
    this.tooltip,
    this.size = 40,
  });

  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final IconData icon;
  final Color? iconColor;
  final String? tooltip;
  final double size;

  @override
  State<SessionHeaderOrb> createState() => _SessionHeaderOrbState();
}

class _SessionHeaderOrbState extends State<SessionHeaderOrb> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onPressed != null;
    const depth = 2.5;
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
        width: widget.size,
        height: widget.size,
        margin: EdgeInsets.only(top: offset, bottom: depth - offset),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFFF6E2B3).withValues(alpha: 0.22),
              const Color(0xFF1B363E).withValues(alpha: 0.86),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFF6E2B3).withValues(alpha: 0.36),
            width: 1.4,
          ),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFF0E1F24),
              offset: Offset(0, depth - offset),
              blurRadius: 0,
            ),
          ],
        ),
        child: Icon(
          widget.icon,
          size: 20,
          color: widget.iconColor ?? Colors.white,
        ),
      ),
    );

    if (widget.tooltip != null) {
      return Tooltip(message: widget.tooltip!, child: button);
    }
    return button;
  }
}
