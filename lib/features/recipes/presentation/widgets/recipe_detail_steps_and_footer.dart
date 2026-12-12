import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';

/// Interactive preparation step card with completion toggle and optional countdown timer.
class RecipeDetailStepTile extends StatelessWidget {
  final int stepNumber;
  final String stepText;
  final bool isCompleted;
  final int? timerMinutes;
  final bool isTimerActive;
  final bool isTimerPaused;
  final int remainingSeconds;
  final VoidCallback onToggleComplete;
  final VoidCallback? onStartTimer;
  final VoidCallback? onTogglePauseTimer;
  final VoidCallback? onCancelTimer;

  const RecipeDetailStepTile({
    super.key,
    required this.stepNumber,
    required this.stepText,
    required this.isCompleted,
    required this.timerMinutes,
    required this.isTimerActive,
    required this.isTimerPaused,
    required this.remainingSeconds,
    required this.onToggleComplete,
    required this.onStartTimer,
    required this.onTogglePauseTimer,
    required this.onCancelTimer,
  });

  String _formatRemaining(int totalSeconds) {
    final mins = (totalSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (totalSeconds % 60).toString().padLeft(2, '0');
    return '$mins:$secs';
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: isTimerActive
            ? AppColors.primaryEmerald.withValues(alpha: 0.08)
            : context.surfaceColor,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isTimerActive
              ? AppColors.primaryEmerald
              : context.cardBorderColor,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          InkWell(
            onTap: onToggleComplete,
            borderRadius: BorderRadius.circular(10),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: isCompleted
                      ? AppColors.primaryMint
                      : AppColors.primaryEmerald,
                  child: isCompleted
                      ? const Icon(Icons.check_rounded, size: 15, color: Colors.white)
                      : Text(
                          '$stepNumber',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Text(
                    stepText,
                    style: TextStyle(
                      color: isCompleted
                          ? context.textSecondaryColor
                          : context.textPrimaryColor,
                      fontSize: 13.5,
                      height: 1.45,
                      decoration:
                          isCompleted ? TextDecoration.lineThrough : null,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (timerMinutes != null) ...[
            const SizedBox(height: 8),
            if (isTimerActive)
              _ActiveTimerBar(
                formattedTime: _formatRemaining(remainingSeconds),
                isPaused: isTimerPaused,
                onTogglePause: onTogglePauseTimer,
                onCancel: onCancelTimer,
              )
            else
              Padding(
                padding: const EdgeInsets.only(left: 37),
                child: InkWell(
                  onTap: onStartTimer,
                  borderRadius: BorderRadius.circular(8),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: context.subtleSurfaceColor,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: context.cardBorderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.timer_outlined, size: 14, color: AppColors.primaryEmerald),
                        const SizedBox(width: 5),
                        Text(
                          '$timerMinutes dk sayaç',
                          style: const TextStyle(
                            color: AppColors.primaryEmerald,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _ActiveTimerBar extends StatelessWidget {
  final String formattedTime;
  final bool isPaused;
  final VoidCallback? onTogglePause;
  final VoidCallback? onCancel;

  const _ActiveTimerBar({
    required this.formattedTime,
    required this.isPaused,
    required this.onTogglePause,
    required this.onCancel,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SizedBox(width: 37),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(
            color: AppColors.primaryEmerald.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '⏱️ $formattedTime',
            style: const TextStyle(
              color: AppColors.primaryEmerald,
              fontSize: 12.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
        const SizedBox(width: 8),
        TextButton.icon(
          onPressed: onTogglePause,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            visualDensity: VisualDensity.compact,
          ),
          icon: Icon(isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded, size: 17),
          label: Text(isPaused ? 'Devam' : 'Duraklat'),
        ),
        TextButton.icon(
          onPressed: onCancel,
          style: TextButton.styleFrom(
            foregroundColor: AppColors.dangerRed,
            padding: const EdgeInsets.symmetric(horizontal: 8),
            visualDensity: VisualDensity.compact,
          ),
          icon: const Icon(Icons.stop_rounded, size: 17),
          label: const Text('Sıfırla'),
        ),
      ],
    );
  }
}

/// Subtle chef tip callout card displayed beneath recipe preparation steps.
class RecipeDetailChefTipCard extends StatelessWidget {
  final String tip;

  const RecipeDetailChefTipCard({super.key, required this.tip});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: AppColors.primaryEmerald.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.25)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Icon(Icons.lightbulb_outline_rounded, size: 18, color: AppColors.primaryEmerald),
          const SizedBox(width: 9),
          Expanded(
            child: Text(
              'Şefin Notu: $tip',
              style: TextStyle(color: context.textPrimaryColor, fontSize: 12.5, height: 1.4),
            ),
          ),
        ],
      ),
    );
  }
}

/// Sticky bottom bar holding "Plana Ekle" and "Pişirdim (N Porsiyon)" CTAs.
class RecipeDetailStickyActionBar extends StatelessWidget {
  final bool cookedCompleted;
  final int servings;
  final VoidCallback onCook;
  final VoidCallback? onAddToMealPlan;

  const RecipeDetailStickyActionBar({
    super.key,
    required this.cookedCompleted,
    required this.servings,
    required this.onCook,
    required this.onAddToMealPlan,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: context.surfaceColor,
        border: Border(top: BorderSide(color: context.cardBorderColor)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
          child: Row(
            children: [
              if (onAddToMealPlan != null) ...[
                OutlinedButton.icon(
                  onPressed: onAddToMealPlan,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.primaryEmerald,
                    side: const BorderSide(color: AppColors.primaryEmerald),
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  icon: const Icon(Icons.calendar_today_rounded, size: 17),
                  label: const Text('Plana Ekle', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                ),
                const SizedBox(width: 10),
              ],
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: cookedCompleted ? null : onCook,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primaryEmerald,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 13),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(13)),
                  ),
                  icon: Icon(cookedCompleted ? Icons.check_circle_rounded : Icons.soup_kitchen_rounded),
                  label: Text(
                    cookedCompleted ? 'Stoktan Düşüldü' : 'Pişirdim ($servings Porsiyon)',
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13.5),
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
