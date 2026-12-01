import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/irfan_models.dart';

export 'irfan_hikmet_card_view.dart' show IrfanHikmetCardView;
export 'irfan_matching_view.dart' show IrfanMatchingView;
export 'irfan_true_false_view.dart' show IrfanTrueFalseView;

const Color _emeraldSuccess = Color(0xFF10B981);
const Color _gentleCoral = Color(0xFFD96B52);

/// Çoktan seçmeli soru görünümü (%50 eleme jokeri ve sakin renk geri bildirimi ile).
class IrfanMultipleChoiceView extends StatelessWidget {
  final MultipleChoicePayload payload;
  final Set<int> eliminatedOptionIndices;
  final bool isAnswered;
  final int? selectedChoiceIndex;
  final ValueChanged<int> onSelectOption;

  const IrfanMultipleChoiceView({
    super.key,
    required this.payload,
    required this.eliminatedOptionIndices,
    required this.isAnswered,
    required this.selectedChoiceIndex,
    required this.onSelectOption,
  });

  static const List<String> _letters = ['A', 'B', 'C', 'D', 'E', 'F'];

  @override
  Widget build(BuildContext context) {
    final isTr = context.l10n.isTurkish;
    return Column(
      children: [
        for (var i = 0; i < payload.options.length; i++) ...[
          _ChoiceOptionTile(
            letter: i < _letters.length ? _letters[i] : '${i + 1}',
            text: payload.options[i].resolve(isTr),
            isEliminated: eliminatedOptionIndices.contains(i),
            isAnswered: isAnswered,
            isCorrectOption: i == payload.correctIndex,
            isSelectedOption: selectedChoiceIndex == i,
            onTap: () => onSelectOption(i),
          ),
          if (i < payload.options.length - 1) const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _ChoiceOptionTile extends StatelessWidget {
  final String letter;
  final String text;
  final bool isEliminated;
  final bool isAnswered;
  final bool isCorrectOption;
  final bool isSelectedOption;
  final VoidCallback onTap;

  const _ChoiceOptionTile({
    required this.letter,
    required this.text,
    required this.isEliminated,
    required this.isAnswered,
    required this.isCorrectOption,
    required this.isSelectedOption,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    var borderColor = colors.borderStroke;
    var bgColor = colors.cardBackground;
    var badgeColor = colors.accent.withValues(alpha: 0.12);
    var badgeTextColor = colors.accent;
    IconData? trailingIcon;
    Color? trailingColor;

    if (isAnswered) {
      if (isCorrectOption) {
        borderColor = _emeraldSuccess;
        bgColor = _emeraldSuccess.withValues(alpha: 0.10);
        badgeColor = _emeraldSuccess;
        badgeTextColor = Colors.white;
        trailingIcon = Icons.check_circle_rounded;
        trailingColor = _emeraldSuccess;
      } else if (isSelectedOption) {
        borderColor = _gentleCoral;
        bgColor = _gentleCoral.withValues(alpha: 0.10);
        badgeColor = _gentleCoral;
        badgeTextColor = Colors.white;
        trailingIcon = Icons.info_outline_rounded;
        trailingColor = _gentleCoral;
      }
    }

    return AnimatedOpacity(
      duration: const Duration(milliseconds: 220),
      opacity: (isEliminated && !isAnswered) ? 0.34 : 1.0,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: (isAnswered || isEliminated) ? null : onTap,
          borderRadius: BorderRadius.circular(16),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
            decoration: BoxDecoration(
              color: bgColor,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: borderColor,
                width: (isAnswered && (isCorrectOption || isSelectedOption))
                    ? 1.6
                    : 1.0,
              ),
            ),
            child: Row(
              children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                    color: badgeColor,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.bold,
                      color: badgeTextColor,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 14.5,
                      height: 1.38,
                      fontWeight: (isAnswered && isCorrectOption)
                          ? FontWeight.w600
                          : FontWeight.w500,
                      decoration: (isEliminated && !isAnswered)
                          ? TextDecoration.lineThrough
                          : null,
                      color: colors.primaryText,
                    ),
                  ),
                ),
                if (trailingIcon != null) ...[
                  const SizedBox(width: 8),
                  Icon(trailingIcon, color: trailingColor, size: 22),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
