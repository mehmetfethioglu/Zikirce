import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/cooking_timer_parser.dart';
import '../../domain/recipe_models.dart';

/// High-contrast step card designed for hands-free kitchen readability.
class CookingModeStepCard extends StatelessWidget {
  final int currentStepIndex;
  final int totalSteps;
  final String stepText;
  final bool isCompleted;
  final VoidCallback onToggleComplete;

  const CookingModeStepCard({
    super.key,
    required this.currentStepIndex,
    required this.totalSteps,
    required this.stepText,
    required this.isCompleted,
    required this.onToggleComplete,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isCompleted ? AppColors.primaryMint : AppColors.primaryEmerald.withValues(alpha: 0.45),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.primaryEmerald,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  'Adım ${currentStepIndex + 1} / $totalSteps',
                  style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.w800),
                ),
              ),
              const Spacer(),
              FilterChip(
                selected: isCompleted,
                onSelected: (_) => onToggleComplete(),
                selectedColor: AppColors.primaryEmerald.withValues(alpha: 0.16),
                checkmarkColor: AppColors.primaryEmerald,
                label: Text(
                  isCompleted ? 'Tamamlandı' : 'Tamamla',
                  style: TextStyle(
                    color: isCompleted ? AppColors.primaryEmerald : context.textSecondaryColor,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Expanded(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Text(
                stepText,
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 20,
                  height: 1.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive timer control panel for cooking mode with step preset chips & +1 min.
class CookingModeTimerPanel extends StatelessWidget {
  final List<Duration> stepPresets;
  final Duration? activeTotalDuration;
  final int remainingSeconds;
  final bool isRunning;
  final bool timerFinished;
  final ValueChanged<Duration> onSelectPreset;
  final VoidCallback onToggleRunPause;
  final VoidCallback onReset;
  final VoidCallback onAddOneMinute;

  const CookingModeTimerPanel({
    super.key,
    required this.stepPresets,
    required this.activeTotalDuration,
    required this.remainingSeconds,
    required this.isRunning,
    required this.timerFinished,
    required this.onSelectPreset,
    required this.onToggleRunPause,
    required this.onReset,
    required this.onAddOneMinute,
  });

  @override
  Widget build(BuildContext context) {
    final presets = stepPresets.isNotEmpty
        ? stepPresets
        : const [Duration(minutes: 3), Duration(minutes: 5), Duration(minutes: 10)];

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: timerFinished
            ? AppColors.cautionGold.withValues(alpha: 0.16)
            : context.subtleSurfaceColor,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: timerFinished
              ? AppColors.cautionGold
              : (isRunning ? AppColors.primaryEmerald : context.cardBorderColor),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.timer_outlined, size: 18, color: AppColors.primaryEmerald),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  timerFinished ? 'Süre doldu! 🍲' : 'Pişirme Zamanlayıcısı',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                CookingTimerParser.formatDuration(Duration(seconds: remainingSeconds)),
                style: TextStyle(
                  color: timerFinished ? AppColors.cautionGold : AppColors.primaryEmerald,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  fontFeatures: const [FontFeature.tabularFigures()],
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ...presets.map((d) => ActionChip(
                    avatar: const Icon(Icons.play_arrow_rounded, size: 16, color: AppColors.primaryEmerald),
                    label: Text(
                      CookingTimerParser.formatChipLabel(d),
                      style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
                    ),
                    onPressed: () => onSelectPreset(d),
                  )),
              ActionChip(
                label: const Text('+1 dk', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                onPressed: onAddOneMinute,
              ),
            ],
          ),
          if (activeTotalDuration != null || remainingSeconds > 0) ...[
            const SizedBox(height: 8),
            _TimerActionButtons(
              isRunning: isRunning,
              onToggleRunPause: onToggleRunPause,
              onReset: onReset,
            ),
          ],
        ],
      ),
    );
  }
}

class _TimerActionButtons extends StatelessWidget {
  final bool isRunning;
  final VoidCallback onToggleRunPause;
  final VoidCallback onReset;

  const _TimerActionButtons({
    required this.isRunning,
    required this.onToggleRunPause,
    required this.onReset,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: onToggleRunPause,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            icon: Icon(isRunning ? Icons.pause_rounded : Icons.play_arrow_rounded, size: 18),
            label: Text(isRunning ? 'Duraklat' : 'Başlat', maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: onReset,
            style: OutlinedButton.styleFrom(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 17),
            label: const Text('Sıfırla', maxLines: 1, overflow: TextOverflow.ellipsis),
          ),
        ),
      ],
    );
  }
}

/// Quick modal sheet displaying scaled recipe ingredients during cooking mode.
class CookingModeIngredientsSheet extends StatelessWidget {
  final KilerRecipe recipe;
  final int servings;

  const CookingModeIngredientsSheet({
    super.key,
    required this.recipe,
    required this.servings,
  });

  static Future<void> show(BuildContext context, {required KilerRecipe recipe, required int servings}) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.surfaceColor,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      builder: (_) => CookingModeIngredientsSheet(recipe: recipe, servings: servings),
    );
  }

  @override
  Widget build(BuildContext context) {
    final baseServings = recipe.defaultServings > 0 ? recipe.defaultServings : 2;
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.restaurant_menu_rounded, color: AppColors.primaryEmerald),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  'Malzemeler ($servings Porsiyon)',
                  style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.w800),
                ),
              ),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded)),
            ],
          ),
          const SizedBox(height: 8),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: recipe.ingredients.length,
              separatorBuilder: (_, _) => const SizedBox(height: 6),
              itemBuilder: (_, idx) {
                final ing = recipe.ingredients[idx];
                return Row(
                  children: [
                    const Icon(Icons.fiber_manual_record, size: 8, color: AppColors.primaryEmerald),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        ing.scaledLabel(servings, baseServings),
                        style: TextStyle(color: context.textPrimaryColor, fontSize: 14),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
