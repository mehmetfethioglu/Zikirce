import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../providers/dashboard_providers.dart';
import 'annual_heatmap_painter.dart';
import 'annual_heatmap_sections.dart';

/// Responsive, tablet and desktop-optimized Annual Heatmap Widget
/// Ported from .NET MAUI HeatmapView with CustomPainter and adaptive scaling.
class AnnualHeatmapWidget extends ConsumerStatefulWidget {
  final Map<String, int>? dailyCounts;

  const AnnualHeatmapWidget({
    super.key,
    this.dailyCounts,
  });

  @override
  ConsumerState<AnnualHeatmapWidget> createState() =>
      _AnnualHeatmapWidgetState();
}

class _AnnualHeatmapWidgetState extends ConsumerState<AnnualHeatmapWidget> {
  DateTime? _selectedDate;
  int? _selectedCount;
  bool _selectedIsShielded = false;

  void _handleTap(
    Offset localPos,
    double step,
    double startX,
    double startY,
    Map<String, int> data,
    Set<String> shieldedDates,
  ) {
    final tapX = localPos.dx - startX;
    final tapY = localPos.dy - startY;
    if (tapX < 0 || tapY < 0) return;

    final col = (tapX / step).floor();
    final row = (tapY / step).floor();
    if (col < 0 || col >= 37 || row < 0 || row >= 10) return;

    final now = DateTime.now();
    final date = DateTime(now.year, 1, 1).add(Duration(days: col * 10 + row));
    if (date.year != now.year) return;

    if (_selectedDate != null &&
        _selectedDate!.year == date.year &&
        _selectedDate!.month == date.month &&
        _selectedDate!.day == date.day) {
      setState(() {
        _selectedDate = null;
        _selectedCount = null;
        _selectedIsShielded = false;
      });
      return;
    }

    final dateKey =
        '${date.year}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}';
    setState(() {
      _selectedDate = date;
      _selectedCount = data[dateKey] ?? 0;
      _selectedIsShielded = shieldedDates.contains(dateKey);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final contributionAsync = ref.watch(dailyZikirContributionProvider);
    final shieldedDatesAsync = ref.watch(shieldedDatesStreamProvider);
    final data = widget.dailyCounts ?? contributionAsync.valueOrNull ?? {};
    final shieldedDates = shieldedDatesAsync.valueOrNull ?? const <String>{};

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: colors.borderStroke),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeatmapHeaderRow(title: l10n.bismillahHeatmapTitle),
          const SizedBox(height: 12),
          LayoutBuilder(
            builder: (_, constraints) {
              final maxWidth = constraints.maxWidth;
              const startX = 4.0;
              const startY = 20.0;
              final step = ((maxWidth - (startX * 2)) / 37.0).clamp(7.5, 16.5);
              final gridWidth = (step * 37.0) + (startX * 2);
              final gridHeight = startY + (10 * step) + 4.0;

              return Center(
                child: SizedBox(
                  width: min(gridWidth, maxWidth),
                  child: SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    physics: const ClampingScrollPhysics(),
                    child: SizedBox(
                      width: gridWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (_selectedDate != null) ...[
                            AnnualHeatmapSelectedTooltip(
                              date: _selectedDate!,
                              count: _selectedCount ?? 0,
                              isShielded: _selectedIsShielded,
                              onClose: () => setState(() {
                                _selectedDate = null;
                                _selectedCount = null;
                                _selectedIsShielded = false;
                              }),
                            ),
                            const SizedBox(height: 10),
                          ],
                          MouseRegion(
                            cursor: SystemMouseCursors.click,
                            child: GestureDetector(
                              behavior: HitTestBehavior.opaque,
                              onTapUp: (details) => _handleTap(
                                details.localPosition,
                                step,
                                startX,
                                startY,
                                data,
                                shieldedDates,
                              ),
                              child: CustomPaint(
                                size: Size(gridWidth, gridHeight),
                                painter: AnnualHeatmapPainter(
                                  contributionData: data,
                                  shieldedDates: shieldedDates,
                                  isDark: isDark,
                                  isTurkish: l10n.isTurkish,
                                  selectedDate: _selectedDate,
                                  step: step,
                                  startX: startX,
                                  startY: startY,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(height: 10),
                          AnnualHeatmapLegendBar(step: step),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _HeatmapHeaderRow extends StatelessWidget {
  final String title;

  const _HeatmapHeaderRow({required this.title});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(Icons.calendar_month_rounded, size: 18, color: colors.accent),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
          ],
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
          decoration: BoxDecoration(
            color: colors.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: colors.borderStroke),
          ),
          child: Text(
            DateTime.now().year.toString(),
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: colors.accent,
            ),
          ),
        ),
      ],
    );
  }
}
