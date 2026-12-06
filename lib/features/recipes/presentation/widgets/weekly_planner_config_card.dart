import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';

class WeeklyPlannerWeekNavigatorBar extends StatelessWidget {
  final DateTime monday;
  final VoidCallback onPreviousWeek;
  final VoidCallback onNextWeek;
  final VoidCallback? onGoToCurrentWeek;

  const WeeklyPlannerWeekNavigatorBar({
    super.key,
    required this.monday,
    required this.onPreviousWeek,
    required this.onNextWeek,
    required this.onGoToCurrentWeek,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BioMinimalUi.cardDecoration(context, radius: 18),
      child: Row(
        children: [
          IconButton(
            onPressed: onPreviousWeek,
            tooltip: 'Önceki Hafta',
            icon: const Icon(Icons.chevron_left_rounded),
          ),
          Expanded(
            child: Column(
              children: [
                Text(
                  'HAFTALIK YEMEK PLANI',
                  style: TextStyle(
                    color: AppColors.primaryEmerald,
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.1,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  MealDateUtils.weekRangeLabel(monday),
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 15,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
          if (onGoToCurrentWeek != null)
            TextButton(
              onPressed: onGoToCurrentWeek,
              style: TextButton.styleFrom(
                foregroundColor: AppColors.primaryEmerald,
                padding: const EdgeInsets.symmetric(horizontal: 8),
                visualDensity: VisualDensity.compact,
              ),
              child: const Text(
                'Bu Hafta',
                style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w800),
              ),
            ),
          IconButton(
            onPressed: onNextWeek,
            tooltip: 'Sonraki Hafta',
            icon: const Icon(Icons.chevron_right_rounded),
          ),
        ],
      ),
    );
  }
}

class WeeklySmartPlannerConfigCard extends StatelessWidget {
  static const List<int> _servingChoices = [1, 2, 4, 6, 8];

  final MealPlanPreset selectedPreset;
  final int planServings;
  final bool isLoading;
  final ValueChanged<MealPlanPreset> onPresetChanged;
  final ValueChanged<int> onServingsChanged;
  final VoidCallback onGenerateSmartWeek;

  const WeeklySmartPlannerConfigCard({
    super.key,
    required this.selectedPreset,
    required this.planServings,
    required this.isLoading,
    required this.onPresetChanged,
    required this.onServingsChanged,
    required this.onGenerateSmartWeek,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BioMinimalUi.cardDecoration(
        context,
        accentBorder: AppColors.primaryEmerald.withValues(alpha: 0.35),
        radius: 20,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Akıllı Haftalık Menü Modu',
            style: TextStyle(
              color: context.textPrimaryColor,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          SizedBox(
            height: 36,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: MealPlanPreset.values.length,
              separatorBuilder: (_, _) => const SizedBox(width: 7),
              itemBuilder: (context, index) {
                final preset = MealPlanPreset.values[index];
                final selected = preset == selectedPreset;
                return InkWell(
                  onTap: () => onPresetChanged(preset),
                  borderRadius: BorderRadius.circular(11),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 7,
                    ),
                    decoration: BoxDecoration(
                      color: selected
                          ? AppColors.primaryEmerald.withValues(alpha: 0.16)
                          : context.subtleSurfaceColor,
                      borderRadius: BorderRadius.circular(11),
                      border: Border.all(
                        color: selected
                            ? AppColors.primaryEmerald
                            : context.cardBorderColor,
                      ),
                    ),
                    child: Text(
                      '${preset.emoji} ${preset.label}',
                      style: TextStyle(
                        color: selected
                            ? AppColors.primaryEmerald
                            : context.textPrimaryColor,
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 6),
          Text(
            selectedPreset.description,
            style: TextStyle(color: context.textSecondaryColor, fontSize: 11.5),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Text(
                'Porsiyon:',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Wrap(
                  spacing: 6,
                  children: _servingChoices.map((count) {
                    final selected = planServings == count;
                    return InkWell(
                      onTap: () => onServingsChanged(count),
                      borderRadius: BorderRadius.circular(9),
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 5,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.primaryEmerald
                              : context.subtleSurfaceColor,
                          borderRadius: BorderRadius.circular(9),
                          border: Border.all(
                            color: selected
                                ? AppColors.primaryEmerald
                                : context.cardBorderColor,
                          ),
                        ),
                        child: Text(
                          '$count',
                          style: TextStyle(
                            color: selected
                                ? Colors.white
                                : context.textPrimaryColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: isLoading ? null : onGenerateSmartWeek,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primaryEmerald,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 13),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(13),
                ),
              ),
              icon: isLoading
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(Icons.auto_awesome_rounded, size: 18),
              label: const Text(
                'Akıllı Haftalık Liste Oluştur',
                style: TextStyle(fontWeight: FontWeight.w800, fontSize: 13.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
