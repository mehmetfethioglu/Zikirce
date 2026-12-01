import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../providers/dashboard_providers.dart';

enum TrendPeriod { week, month, year }

class ActivityTrendChart extends ConsumerStatefulWidget {
  final Function(TrendPeriod period)? onPeriodChanged;

  const ActivityTrendChart({
    super.key,
    this.onPeriodChanged,
  });

  @override
  ConsumerState<ActivityTrendChart> createState() => _ActivityTrendChartState();
}

class _ActivityTrendChartState extends ConsumerState<ActivityTrendChart> {
  TrendPeriod _selectedPeriod = TrendPeriod.week;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final trendDataAsync = ref.watch(activityTrendDataProvider);

    const defaultTrendData = ActivityTrendData(
      weekDays: [
        WeeklyTrendDay(day: 'Pzt', count: 0, color: Color(0xFF29B6F6)),
        WeeklyTrendDay(day: 'Sal', count: 0, color: Color(0xFF4CAF50)),
        WeeklyTrendDay(day: 'Çar', count: 0, color: Color(0xFFFFA726)),
        WeeklyTrendDay(day: 'Per', count: 0, color: Color(0xFFAB47BC)),
        WeeklyTrendDay(day: 'Cum', count: 0, color: Color(0xFFEF5350)),
        WeeklyTrendDay(day: 'Cmt', count: 0, color: Color(0xFF00BCD4)),
        WeeklyTrendDay(day: 'Paz', count: 0, color: Color(0xFFEC407A)),
      ],
      monthlyDailyAverage: 0,
      yearlyTotal: 0,
    );

    final trendData = trendDataAsync.valueOrNull ?? defaultTrendData;
    final weekDays = trendData.weekDays;
    final maxVal = max(1, weekDays.map((e) => e.count).fold<int>(0, max));

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.borderStroke),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header Row: Icon + Title + Filter Segmented Tabs
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(
                    Icons.show_chart_rounded,
                    size: 20,
                    color: colors.accent,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Aktivite Trendleri',
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                ],
              ),
              // Segmented Tabs [ Hafta | Ay | Yıl ]
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  color: colors.cardBackgroundAlt,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    _TrendPeriodTabItem(
                      label: 'Hafta',
                      period: TrendPeriod.week,
                      isSelected: _selectedPeriod == TrendPeriod.week,
                      activeColor: colors.accent,
                      inactiveTextColor: colors.secondaryTextAlt,
                      onSelect: _selectPeriod,
                    ),
                    _TrendPeriodTabItem(
                      label: 'Ay',
                      period: TrendPeriod.month,
                      isSelected: _selectedPeriod == TrendPeriod.month,
                      activeColor: colors.accent,
                      inactiveTextColor: colors.secondaryTextAlt,
                      onSelect: _selectPeriod,
                    ),
                    _TrendPeriodTabItem(
                      label: 'Yıl',
                      period: TrendPeriod.year,
                      isSelected: _selectedPeriod == TrendPeriod.year,
                      activeColor: colors.accent,
                      inactiveTextColor: colors.secondaryTextAlt,
                      onSelect: _selectPeriod,
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Chart content
          if (_selectedPeriod == TrendPeriod.week)
            _WeeklyTrendBarsView(
              weekDays: weekDays,
              maxVal: maxVal,
              colors: colors,
            )
          else if (_selectedPeriod == TrendPeriod.month)
            _SummaryTrendMetricView(
              headline: '${trendData.monthlyDailyAverage} / gün',
              subtitle: 'Bu Ayın Günlük Zikir Ortalaması',
              headlineSize: 22,
              colors: colors,
            )
          else
            _SummaryTrendMetricView(
              headline: formatCompactNumber(trendData.yearlyTotal),
              subtitle: '${DateTime.now().year} Yıllık Toplam Zikir',
              headlineSize: 24,
              colors: colors,
            ),
        ],
      ),
    );
  }

  void _selectPeriod(TrendPeriod period) {
    setState(() => _selectedPeriod = period);
    widget.onPeriodChanged?.call(period);
  }
}

class _WeeklyTrendBarsView extends StatelessWidget {
  final List<WeeklyTrendDay> weekDays;
  final int maxVal;
  final AppThemeColors colors;

  const _WeeklyTrendBarsView({
    required this.weekDays,
    required this.maxVal,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(weekDays.length, (index) {
          final item = weekDays[index];
          final count = item.count;
          final day = item.day;
          final isToday = index == (DateTime.now().weekday - 1).clamp(0, 6);
          final barColor = count > 0
              ? (isToday ? colors.accent : colors.accent.withValues(alpha: 0.52))
              : colors.borderStroke.withValues(alpha: 0.5);
          final valueColor = count > 0
              ? (isToday ? colors.accentText : colors.accent.withValues(alpha: 0.85))
              : colors.secondaryTextAlt.withValues(alpha: 0.6);
          final heightFactor = (count / (maxVal * 1.15)).clamp(0.12, 1.0);

          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text(
                count > 0 ? (count >= 1000 ? formatCompactNumber(count) : '$count') : '0',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: valueColor,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: 22,
                height: 90 * heightFactor,
                decoration: BoxDecoration(
                  color: barColor,
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                day,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: isToday ? FontWeight.bold : FontWeight.w500,
                  color: isToday ? colors.primaryText : colors.secondaryTextAlt,
                ),
              ),
            ],
          );
        }),
      ),
    );
  }
}

class _SummaryTrendMetricView extends StatelessWidget {
  final String headline;
  final String subtitle;
  final double headlineSize;
  final AppThemeColors colors;

  const _SummaryTrendMetricView({
    required this.headline,
    required this.subtitle,
    required this.headlineSize,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 140,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              headline,
              style: TextStyle(
                fontSize: headlineSize,
                fontWeight: FontWeight.bold,
                color: colors.accent,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 13,
                color: colors.secondaryTextAlt,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TrendPeriodTabItem extends StatelessWidget {
  final String label;
  final TrendPeriod period;
  final bool isSelected;
  final Color activeColor;
  final Color inactiveTextColor;
  final ValueChanged<TrendPeriod> onSelect;

  const _TrendPeriodTabItem({
    required this.label,
    required this.period,
    required this.isSelected,
    required this.activeColor,
    required this.inactiveTextColor,
    required this.onSelect,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => onSelect(period),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: isSelected ? activeColor : Colors.transparent,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 11,
            fontWeight: isSelected ? FontWeight.bold : FontWeight.w600,
            color: isSelected ? Colors.white : inactiveTextColor,
          ),
        ),
      ),
    );
  }
}
