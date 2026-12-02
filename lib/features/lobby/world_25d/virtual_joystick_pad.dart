import 'package:flutter/material.dart';

/// Compact circular virtual joystick emitting normalized velocity in [-1, 1].
class VirtualJoystickPad extends StatefulWidget {
  const VirtualJoystickPad({
    super.key,
    required this.onChanged,
    this.size = 108.0,
    this.accentColor = const Color(0xFF2A6B5C),
  });

  final ValueChanged<Offset> onChanged;
  final double size;
  final Color accentColor;

  @override
  State<VirtualJoystickPad> createState() => _VirtualJoystickPadState();
}

class _VirtualJoystickPadState extends State<VirtualJoystickPad> {
  Offset _knobOffset = Offset.zero;

  double get _maxRadius => widget.size * 0.34;

  void _updateFromLocal(Offset localPos) {
    final center = Offset(widget.size * 0.5, widget.size * 0.5);
    final delta = localPos - center;
    final dist = delta.distance;
    final clamped = dist > _maxRadius
        ? Offset.fromDirection(delta.direction, _maxRadius)
        : delta;
    setState(() => _knobOffset = clamped);

    final normX = (_maxRadius > 0 ? clamped.dx / _maxRadius : 0.0).clamp(-1.0, 1.0);
    final normY = (_maxRadius > 0 ? clamped.dy / _maxRadius : 0.0).clamp(-1.0, 1.0);
    widget.onChanged(Offset(normX, normY));
  }

  void _reset() {
    if (_knobOffset == Offset.zero) return;
    setState(() => _knobOffset = Offset.zero);
    widget.onChanged(Offset.zero);
  }

  @override
  Widget build(BuildContext context) {
    final radius = widget.size * 0.5;
    final knobSize = widget.size * 0.38;

    return Semantics(
      label: 'Halil yürütme kumandası',
      child: GestureDetector(
        onPanStart: (details) => _updateFromLocal(details.localPosition),
        onPanUpdate: (details) => _updateFromLocal(details.localPosition),
        onPanEnd: (_) => _reset(),
        onPanCancel: _reset,
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: Stack(
            alignment: Alignment.center,
            children: [
              Container(
                width: widget.size,
                height: widget.size,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: const Color(0xCC1E2623),
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.32),
                    width: 1.5,
                  ),
                  boxShadow: const [
                    BoxShadow(
                      color: Color(0x55000000),
                      blurRadius: 10,
                      offset: Offset(0, 4),
                    ),
                  ],
                ),
              ),
              Container(
                width: radius * 1.1,
                height: radius * 1.1,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: Colors.white.withValues(alpha: 0.14),
                    width: 1.0,
                  ),
                ),
              ),
              Transform.translate(
                offset: _knobOffset,
                child: Container(
                  width: knobSize,
                  height: knobSize,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: widget.accentColor,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.85),
                      width: 2.0,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x66000000),
                        blurRadius: 6,
                        offset: Offset(0, 2),
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.open_with_rounded,
                    size: 18,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
