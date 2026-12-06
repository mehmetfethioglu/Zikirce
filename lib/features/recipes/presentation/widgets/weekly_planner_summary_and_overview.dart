import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';

class WeeklyDailySummaryAndModeCard extends StatelessWidget {
  final DateTime selectedDate;
  final DailyNutritionSummary summary;
  final bool showFullWeekOverview;
  final ValueChanged<bool> onToggleOverview;

  const WeeklyDailySummaryAndModeCard({
    super.key,
    required this.selectedDate,
    required this.summary,
    required this.showFullWeekOverview,
    required this.onToggleOverview,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BioMinimalUi.cardDecoration(context, radius: 18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      showFullWeekOverview
                          ? '7 Günlük Haftalık Özet'
                          : '${MealDateUtils.weekdayFullLabel(selectedDate)}, ${MealDateUtils.shortDayMonth(selectedDate)}',
                      style: TextStyle(
                        color: context.textPrimaryColor,
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    Text(
                      summary.plannedCount == 0
                          ? 'Bu gün için henüz öğün planlanmadı'
                          : '${summary.cookedCount}/${summary.plannedCount} öğün pişirildi • ${(summary.readyInPantryRatio * 100).round()}% evde hazır',
                      style: TextStyle(
                        color: context.textSecondaryColor,
                        fontSize: 11.5,
                      ),
                    ),
                  ],
                ),
              ),
              _ModeTogglePill(
                showFullWeekOverview: showFullWeekOverview,
                onToggle: onToggleOverview,
              ),
            ],
          ),
          if (!showFullWeekOverview && summary.plannedCount > 0) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: context.subtleSurfaceColor,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _SummaryStat(
                        label: 'Kalori',
                        value: '${summary.totalCalories} kcal',
                      ),
                    ),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _SummaryStat(
                        label: 'Protein',
                        value: '${summary.totalProtein} g',
                      ),
                    ),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _SummaryStat(
                        label: 'Lif',
                        value: '${summary.totalFiber} g',
                      ),
                    ),
                  ),
                  Expanded(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: _SummaryStat(
                        label: 'Ort. Skor',
                        value: '${summary.averageCleanScore}/100',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _ModeTogglePill extends StatelessWidget {
  final bool showFullWeekOverview;
  final ValueChanged<bool> onToggle;

  const _ModeTogglePill({
    required this.showFullWeekOverview,
    required this.onToggle,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
        color: context.subtleSurfaceColor,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: context.cardBorderColor),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _ToggleSegment(
            label: 'Detay',
            selected: !showFullWeekOverview,
            onTap: () => onToggle(false),
          ),
          _ToggleSegment(
            label: 'Özet',
            selected: showFullWeekOverview,
            onTap: () => onToggle(true),
          ),
        ],
      ),
    );
  }
}

class _ToggleSegment extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const _ToggleSegment({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(9),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: selected ? AppColors.primaryEmerald : Colors.transparent,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : context.textSecondaryColor,
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
          ),
        ),
      ),
    );
  }
}

class _SummaryStat extends StatelessWidget {
  final String label;
  final String value;

  const _SummaryStat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Text(
          value,
          style: TextStyle(
            color: context.textPrimaryColor,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        Text(
          label,
          style: TextStyle(color: context.textSecondaryColor, fontSize: 10),
        ),
      ],
    );
  }
}

class WeeklyFullWeekOverviewSection extends StatelessWidget {
  final List<DateTime> days;
  final MealModuleState state;
  final ValueChanged<String> onSelectDayDetail;

  const WeeklyFullWeekOverviewSection({
    super.key,
    required this.days,
    required this.state,
    required this.onSelectDayDetail,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: days.map((date) {
        final iso = MealDateUtils.toIsoDate(date);
        final dayEntries =
            state.weekEntries.where((e) => e.planDate == iso).toList();
        int totalCalories = 0;
        for (final entry in dayEntries) {
          totalCalories += state.recipeById[entry.recipeId]?.calories ?? 0;
        }

        return Padding(
          padding: const EdgeInsets.only(bottom: 10),
          child: InkWell(
            onTap: () => onSelectDayDetail(iso),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              padding: const EdgeInsets.all(13),
              decoration: BioMinimalUi.cardDecoration(
                context,
                accentBorder: iso == state.selectedDateIso
                    ? AppColors.primaryEmerald.withValues(alpha: 0.5)
                    : null,
                radius: 18,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        '${MealDateUtils.weekdayFullLabel(date)} • ${MealDateUtils.shortDayMonth(date)}',
                        style: TextStyle(
                          color: context.textPrimaryColor,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const Spacer(),
                      Text(
                        dayEntries.isEmpty
                            ? 'Plan yok'
                            : '${dayEntries.length} öğün • $totalCalories kcal',
                        style: TextStyle(
                          color: dayEntries.isEmpty
                              ? context.textSecondaryColor
                              : AppColors.primaryEmerald,
                          fontSize: 11.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ],
                  ),
                  if (dayEntries.isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: dayEntries.map((entry) {
                        final recipe = state.recipeById[entry.recipeId];
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: entry.isCooked
                                ? AppColors.primaryEmerald.withValues(
                                    alpha: 0.14,
                                  )
                                : context.subtleSurfaceColor,
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: context.cardBorderColor),
                          ),
                          child: Text(
                            '${entry.mealSlot.emoji} ${recipe?.title ?? entry.recipeId}${entry.isCooked ? ' ✓' : ''}',
                            style: TextStyle(
                              color: context.textPrimaryColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}
