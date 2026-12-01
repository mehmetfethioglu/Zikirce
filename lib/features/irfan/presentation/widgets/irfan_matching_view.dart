import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/services/haptic_service.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/irfan_models.dart';

const Color _emeraldSuccess = Color(0xFF10B981);
const Color _gentleCoral = Color(0xFFD96B52);

/// Kavram eşleştirme (Matching) soru görünümü.
class IrfanMatchingView extends StatefulWidget {
  final String questionId;
  final MatchingPayload payload;
  final bool isAnswered;
  final ValueChanged<int> onCompleted;

  const IrfanMatchingView({
    super.key,
    required this.questionId,
    required this.payload,
    required this.isAnswered,
    required this.onCompleted,
  });

  @override
  State<IrfanMatchingView> createState() => _IrfanMatchingViewState();
}

class _IrfanMatchingViewState extends State<IrfanMatchingView>
    with SingleTickerProviderStateMixin {
  late List<int> _rightOrder;
  final Set<int> _matchedIndices = <int>{};
  int? _selectedLeftIndex;
  int? _wrongLeftIndex;
  int? _wrongRightPairIndex;
  int _mistakesCount = 0;
  late final AnimationController _mismatchController;

  @override
  void initState() {
    super.initState();
    _mismatchController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    )..addStatusListener((status) {
        if (status == AnimationStatus.completed && mounted) {
          setState(() {
            _wrongLeftIndex = null;
            _wrongRightPairIndex = null;
          });
        }
      });
    _resetForQuestion();
  }

  @override
  void didUpdateWidget(covariant IrfanMatchingView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.questionId != widget.questionId) _resetForQuestion();
  }

  void _resetForQuestion() {
    final len = widget.payload.pairs.length;
    final indices = List<int>.generate(len, (i) => i);
    if (len > 1) {
      indices.shuffle(math.Random(widget.questionId.hashCode));
      final allSame = List<int>.generate(len, (i) => i)
          .every((i) => indices[i] == i);
      if (allSame) indices.add(indices.removeAt(0));
    }
    _rightOrder = indices;
    _matchedIndices.clear();
    _selectedLeftIndex = null;
    _wrongLeftIndex = null;
    _wrongRightPairIndex = null;
    _mistakesCount = 0;
  }

  @override
  void dispose() {
    _mismatchController.dispose();
    super.dispose();
  }

  void _onTapLeft(int pairIndex) {
    if (widget.isAnswered || _matchedIndices.contains(pairIndex)) return;
    HapticService.selectionClick();
    setState(() {
      _selectedLeftIndex =
          (_selectedLeftIndex == pairIndex) ? null : pairIndex;
      _wrongLeftIndex = null;
      _wrongRightPairIndex = null;
    });
  }

  void _onTapRight(int pairIndex) {
    if (widget.isAnswered || _matchedIndices.contains(pairIndex)) return;
    final leftIdx = _selectedLeftIndex;
    if (leftIdx == null) {
      HapticService.selectionClick();
      return;
    }

    if (leftIdx == pairIndex) {
      HapticService.lightImpact();
      setState(() {
        _matchedIndices.add(pairIndex);
        _selectedLeftIndex = null;
        _wrongLeftIndex = null;
        _wrongRightPairIndex = null;
      });
      if (_matchedIndices.length == widget.payload.pairs.length) {
        widget.onCompleted(_mistakesCount);
      }
    } else {
      HapticService.error();
      setState(() {
        _mistakesCount++;
        _wrongLeftIndex = leftIdx;
        _wrongRightPairIndex = pairIndex;
        _selectedLeftIndex = null;
      });
      _mismatchController.forward(from: 0.0);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final isTr = context.l10n.isTurkish;
    final pairs = widget.payload.pairs;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          isTr
              ? 'Önce soldaki kavramı, ardından sağdaki karşılığını seçin:'
              : 'Tap a concept on the left, then its match on the right:',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
            color: colors.secondaryTextAlt,
          ),
        ),
        const SizedBox(height: 10),
        for (var row = 0; row < pairs.length; row++) ...[
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: _MatchCell(
                    text: pairs[row].left.resolve(isTr),
                    isMatched:
                        widget.isAnswered || _matchedIndices.contains(row),
                    isSelected: _selectedLeftIndex == row,
                    isWrongFlash: _wrongLeftIndex == row,
                    onTap: () => _onTapLeft(row),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: _MatchCell(
                    text: pairs[_rightOrder[row]].right.resolve(isTr),
                    isMatched: widget.isAnswered ||
                        _matchedIndices.contains(_rightOrder[row]),
                    isSelected: false,
                    isWrongFlash: _wrongRightPairIndex == _rightOrder[row],
                    onTap: () => _onTapRight(_rightOrder[row]),
                  ),
                ),
              ],
            ),
          ),
          if (row < pairs.length - 1) const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _MatchCell extends StatelessWidget {
  final String text;
  final bool isMatched;
  final bool isSelected;
  final bool isWrongFlash;
  final VoidCallback onTap;

  const _MatchCell({
    required this.text,
    required this.isMatched,
    required this.isSelected,
    required this.isWrongFlash,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    var borderColor = colors.borderStroke;
    var bgColor = colors.cardBackground;
    if (isMatched) {
      borderColor = _emeraldSuccess;
      bgColor = _emeraldSuccess.withValues(alpha: 0.11);
    } else if (isWrongFlash) {
      borderColor = _gentleCoral;
      bgColor = _gentleCoral.withValues(alpha: 0.12);
    } else if (isSelected) {
      borderColor = colors.accent;
      bgColor = colors.accent.withValues(alpha: 0.12);
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isMatched ? null : onTap,
        borderRadius: BorderRadius.circular(14),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: borderColor,
              width: (isSelected || isMatched || isWrongFlash) ? 1.5 : 1.0,
            ),
          ),
          alignment: Alignment.centerLeft,
          child: Row(
            children: [
              Expanded(
                child: Text(
                  text,
                  style: TextStyle(
                    fontSize: 13,
                    height: 1.32,
                    fontWeight: isSelected || isMatched
                        ? FontWeight.w600
                        : FontWeight.w500,
                    color: colors.primaryText,
                  ),
                ),
              ),
              if (isMatched) ...[
                const SizedBox(width: 4),
                const Icon(
                  Icons.check_circle_rounded,
                  size: 16,
                  color: _emeraldSuccess,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
