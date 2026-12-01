import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/irfan_models.dart';

const Color _emeraldSuccess = Color(0xFF10B981);
const Color _gentleCoral = Color(0xFFD96B52);

/// Doğru / Yanlış soru görünümü.
class IrfanTrueFalseView extends StatelessWidget {
  final TrueFalsePayload payload;
  final bool isAnswered;
  final bool? selectedBoolAnswer;
  final ValueChanged<bool> onSelectAnswer;

  const IrfanTrueFalseView({
    super.key,
    required this.payload,
    required this.isAnswered,
    required this.selectedBoolAnswer,
    required this.onSelectAnswer,
  });

  @override
  Widget build(BuildContext context) {
    final isTr = context.l10n.isTurkish;
    return Row(
      children: [
        Expanded(
          child: _TrueFalseCard(
            label: isTr ? 'Doğru' : 'True',
            icon: Icons.check_rounded,
            isAnswered: isAnswered,
            isCorrectValue: payload.correctAnswer == true,
            isSelected: selectedBoolAnswer == true,
            onTap: () => onSelectAnswer(true),
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _TrueFalseCard(
            label: isTr ? 'Yanlış' : 'False',
            icon: Icons.close_rounded,
            isAnswered: isAnswered,
            isCorrectValue: payload.correctAnswer == false,
            isSelected: selectedBoolAnswer == false,
            onTap: () => onSelectAnswer(false),
          ),
        ),
      ],
    );
  }
}

class _TrueFalseCard extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isAnswered;
  final bool isCorrectValue;
  final bool isSelected;
  final VoidCallback onTap;

  const _TrueFalseCard({
    required this.label,
    required this.icon,
    required this.isAnswered,
    required this.isCorrectValue,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    var borderColor = colors.borderStroke;
    var bgColor = colors.cardBackground;
    var iconBg = colors.accent.withValues(alpha: 0.12);
    var iconColor = colors.accent;

    if (isAnswered) {
      if (isCorrectValue) {
        borderColor = _emeraldSuccess;
        bgColor = _emeraldSuccess.withValues(alpha: 0.12);
        iconBg = _emeraldSuccess;
        iconColor = Colors.white;
      } else if (isSelected) {
        borderColor = _gentleCoral;
        bgColor = _gentleCoral.withValues(alpha: 0.12);
        iconBg = _gentleCoral;
        iconColor = Colors.white;
      }
    }

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: isAnswered ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.symmetric(vertical: 22, horizontal: 14),
          decoration: BoxDecoration(
            color: bgColor,
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: borderColor,
              width: (isAnswered && (isCorrectValue || isSelected)) ? 1.6 : 1.0,
            ),
          ),
          child: Column(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(color: iconBg, shape: BoxShape.circle),
                alignment: Alignment.center,
                child: Icon(icon, color: iconColor, size: 24),
              ),
              const SizedBox(height: 10),
              Text(
                label,
                style: TextStyle(
                  fontSize: 15.5,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
