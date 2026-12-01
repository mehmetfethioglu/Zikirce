import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';

/// Hem +/- butonları hem de doğrudan klavye ile sayısal giriş destekleyen hedef sayaç bileşeni.
class SettingsEditableGoalCounter extends StatefulWidget {
  final int count;
  final int min;
  final int max;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  final ValueChanged<int>? onValueChanged;
  final AppThemeColors colors;

  const SettingsEditableGoalCounter({
    super.key,
    required this.count,
    required this.min,
    required this.max,
    required this.onMinus,
    required this.onPlus,
    required this.colors,
    this.onValueChanged,
  });

  @override
  State<SettingsEditableGoalCounter> createState() =>
      _SettingsEditableGoalCounterState();
}

class _SettingsEditableGoalCounterState
    extends State<SettingsEditableGoalCounter> {
  late final TextEditingController _controller;
  late final FocusNode _focusNode;
  bool _isFocused = false;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: '${widget.count}');
    _focusNode = FocusNode()..addListener(_onFocusChange);
  }

  void _onFocusChange() {
    if (!mounted) return;
    setState(() => _isFocused = _focusNode.hasFocus);
    if (!_focusNode.hasFocus) {
      _commitValue();
    } else {
      _controller.selection = TextSelection(
        baseOffset: 0,
        extentOffset: _controller.text.length,
      );
    }
  }

  @override
  void didUpdateWidget(covariant SettingsEditableGoalCounter oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.count != widget.count && !_focusNode.hasFocus) {
      _controller.text = '${widget.count}';
    }
  }

  void _commitValue() {
    final parsed = int.tryParse(_controller.text.trim());
    if (parsed == null) {
      _controller.text = '${widget.count}';
      return;
    }
    final clamped = parsed.clamp(widget.min, widget.max);
    _controller.text = '$clamped';
    if (clamped != widget.count) {
      widget.onValueChanged?.call(clamped);
    }
  }

  @override
  void dispose() {
    _focusNode.removeListener(_onFocusChange);
    _focusNode.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = widget.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: _isFocused ? colors.accent : colors.borderStroke,
          width: _isFocused ? 1.4 : 1.0,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          InkWell(
            onTap: () {
              if (_focusNode.hasFocus) _focusNode.unfocus();
              HapticService.selectionClick();
              widget.onMinus();
            },
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Icon(Icons.remove, size: 14, color: colors.primaryText),
            ),
          ),
          ConstrainedBox(
            constraints: const BoxConstraints(minWidth: 46, maxWidth: 68),
            child: IntrinsicWidth(
              child: TextField(
                controller: _controller,
                focusNode: _focusNode,
                keyboardType: TextInputType.number,
                textInputAction: TextInputAction.done,
                textAlign: TextAlign.center,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(6),
                ],
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
                decoration: const InputDecoration(
                  isDense: true,
                  contentPadding: EdgeInsets.symmetric(horizontal: 4, vertical: 4),
                  border: InputBorder.none,
                  focusedBorder: InputBorder.none,
                  enabledBorder: InputBorder.none,
                ),
                onSubmitted: (_) {
                  _commitValue();
                  _focusNode.unfocus();
                },
                onTapOutside: (_) {
                  if (_focusNode.hasFocus) _focusNode.unfocus();
                },
              ),
            ),
          ),
          InkWell(
            onTap: () {
              if (_focusNode.hasFocus) _focusNode.unfocus();
              HapticService.selectionClick();
              widget.onPlus();
            },
            borderRadius: BorderRadius.circular(6),
            child: Padding(
              padding: const EdgeInsets.all(5),
              child: Icon(Icons.add, size: 14, color: colors.primaryText),
            ),
          ),
        ],
      ),
    );
  }
}
