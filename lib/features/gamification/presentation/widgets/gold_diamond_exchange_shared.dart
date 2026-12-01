import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../../../../core/theme/app_theme_colors.dart';

class ExchangeConfirmButton extends StatelessWidget {
  final bool enabled;
  final bool isProcessing;
  final Color activeColor;
  final String emoji;
  final String label;
  final VoidCallback onPressed;

  const ExchangeConfirmButton({
    super.key,
    required this.enabled,
    required this.isProcessing,
    required this.activeColor,
    required this.emoji,
    required this.label,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: enabled ? onPressed : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: activeColor,
          disabledBackgroundColor: colors.borderStroke,
          foregroundColor: Colors.white,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        child: isProcessing
            ? const SizedBox(
                width: 20,
                height: 20,
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 15)),
                  const SizedBox(width: 6),
                  Text(
                    label,
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class ExchangeAmountStepper extends StatelessWidget {
  final String title;
  final int amount;
  final String symbol;
  final VoidCallback? onDecrement;
  final VoidCallback? onIncrement;

  const ExchangeAmountStepper({
    super.key,
    required this.title,
    required this.amount,
    required this.symbol,
    required this.onDecrement,
    required this.onIncrement,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(fontSize: 11.5, color: colors.secondaryTextAlt),
              ),
              const SizedBox(height: 2),
              Row(
                children: [
                  Text(
                    '$amount',
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(symbol, style: const TextStyle(fontSize: 16)),
                ],
              ),
            ],
          ),
          Row(
            children: [
              IconButton.filledTonal(
                onPressed: onDecrement != null
                    ? () {
                        HapticFeedback.selectionClick();
                        onDecrement!();
                      }
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: colors.cardBackground,
                  foregroundColor: colors.primaryText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.remove_rounded, size: 18),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                onPressed: onIncrement != null
                    ? () {
                        HapticFeedback.selectionClick();
                        onIncrement!();
                      }
                    : null,
                style: IconButton.styleFrom(
                  backgroundColor: colors.cardBackground,
                  foregroundColor: colors.primaryText,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                icon: const Icon(Icons.add_rounded, size: 18),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ExchangeQuickPackChip extends StatelessWidget {
  final String label;
  final int amount;
  final int cost;
  final String currencySymbol;
  final bool isSelected;
  final int maxPossible;
  final bool isGoldTab;
  final VoidCallback onTap;

  const ExchangeQuickPackChip({
    super.key,
    required this.label,
    required this.amount,
    required this.cost,
    required this.currencySymbol,
    required this.isSelected,
    required this.maxPossible,
    required this.isGoldTab,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final canAfford = maxPossible >= amount && amount > 0;
    final activeColor =
        isGoldTab ? const Color(0xFF0284C7) : const Color(0xFF059669);

    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 8),
          decoration: BoxDecoration(
            color: isSelected ? activeColor : colors.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: isSelected
                  ? activeColor
                  : colors.borderStroke.withValues(alpha: 0.7),
              width: isSelected ? 1.5 : 1.0,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                  color: isSelected ? Colors.white : colors.primaryText,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '$cost $currencySymbol',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                  color: isSelected
                      ? Colors.white.withValues(alpha: 0.9)
                      : (canAfford
                          ? (isGoldTab
                              ? const Color(0xFFD97706)
                              : const Color(0xFF0284C7))
                          : colors.secondaryTextAlt),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
