import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/recipe_models.dart';

class WeeklyCompactPlannerToolbar extends StatelessWidget {
  final bool showSetup;
  final int gapsCount;
  final VoidCallback onToggleSetup;
  final VoidCallback? onTransferMissing;
  final VoidCallback onShareWeek;
  final VoidCallback onClearWeek;

  const WeeklyCompactPlannerToolbar({
    super.key,
    required this.showSetup,
    required this.gapsCount,
    required this.onToggleSetup,
    required this.onTransferMissing,
    required this.onShareWeek,
    required this.onClearWeek,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BioMinimalUi.cardDecoration(context, radius: 16),
      child: Row(
        children: [
          Flexible(
            child: OutlinedButton.icon(
              onPressed: onToggleSetup,
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primaryEmerald,
                backgroundColor: showSetup
                    ? AppColors.primaryEmerald.withValues(alpha: 0.14)
                    : null,
                side: BorderSide(
                  color: AppColors.primaryEmerald.withValues(alpha: 0.55),
                ),
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 7),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              icon: Icon(
                showSetup
                    ? Icons.expand_less_rounded
                    : Icons.auto_awesome_rounded,
                size: 15,
              ),
              label: Text(
                showSetup ? 'Kapat' : 'Otomatik Plan',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: OutlinedButton(
              onPressed: onTransferMissing,
              style: OutlinedButton.styleFrom(
                foregroundColor: gapsCount > 0
                    ? AppColors.cautionGold
                    : context.textSecondaryColor,
                side: BorderSide(
                  color: gapsCount > 0
                      ? AppColors.cautionGold
                      : context.cardBorderColor,
                ),
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 7),
                minimumSize: Size.zero,
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.add_shopping_cart_rounded, size: 14),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      'Eksikler ($gapsCount)',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: onShareWeek,
            tooltip: 'Paylaş',
            style: IconButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(30, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            color: AppColors.primaryEmerald,
            icon: const Icon(Icons.share_rounded, size: 19),
          ),
          IconButton(
            onPressed: onClearWeek,
            tooltip: 'Haftayı Temizle',
            style: IconButton.styleFrom(
              padding: EdgeInsets.zero,
              minimumSize: const Size(30, 30),
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
            ),
            color: AppColors.dangerRed,
            icon: const Icon(Icons.delete_sweep_rounded, size: 19),
          ),
        ],
      ),
    );
  }
}

class WeeklySevenDayStrip extends StatelessWidget {
  final List<DateTime> days;
  final String selectedDateIso;
  final String todayIso;
  final int Function(String dateIso) countForDate;
  final ValueChanged<String> onSelectDate;

  const WeeklySevenDayStrip({
    super.key,
    required this.days,
    required this.selectedDateIso,
    required this.todayIso,
    required this.countForDate,
    required this.onSelectDate,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 74,
      child: Row(
        children: days.map((date) {
          final iso = MealDateUtils.toIsoDate(date);
          final selected = iso == selectedDateIso;
          final isToday = iso == todayIso;
          final count = countForDate(iso);

          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2.5),
              child: InkWell(
                onTap: () => onSelectDate(iso),
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 6),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.primaryEmerald
                        : context.surfaceColor,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? AppColors.primaryEmerald
                          : isToday
                              ? AppColors.primaryEmerald.withValues(alpha: 0.55)
                              : context.cardBorderColor,
                      width: isToday && !selected ? 1.5 : 1.0,
                    ),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        MealDateUtils.weekdayShortLabel(date),
                        style: TextStyle(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.9)
                              : context.textSecondaryColor,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        '${date.day}',
                        style: TextStyle(
                          color: selected
                              ? Colors.white
                              : context.textPrimaryColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 5,
                          vertical: 1,
                        ),
                        decoration: BoxDecoration(
                          color: selected
                              ? Colors.white.withValues(alpha: 0.24)
                              : count > 0
                                  ? AppColors.primaryEmerald.withValues(
                                      alpha: 0.14,
                                    )
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: Text(
                          count > 0 ? '$count' : '·',
                          style: TextStyle(
                            color: selected
                                ? Colors.white
                                : count > 0
                                    ? AppColors.primaryEmerald
                                    : context.textSecondaryColor,
                            fontSize: 10,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}
