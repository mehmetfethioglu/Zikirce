import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/cloud_models.dart';
import '../../domain/leaderboard_engine.dart';

/// Displays the active ranking period and reset countdown below the scope bar.
class LeaderboardPeriodBanner extends StatelessWidget {
  const LeaderboardPeriodBanner({
    super.key,
    required this.scope,
    required this.summary,
    required this.now,
  });

  final String scope;
  final DailyLeaderboardSummary? summary;
  final DateTime now;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final (icon, text) = _labelFor();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.72),
        borderRadius: BorderRadius.circular(11),
        border: Border.all(
          color: palette.inkOutline.withValues(alpha: 0.25),
        ),
      ),
      child: Row(
        children: [
          Icon(icon, size: 14, color: palette.inkOutline),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: palette.inkOutline,
              ),
            ),
          ),
        ],
      ),
    );
  }

  (IconData, String) _labelFor() {
    if (scope == 'weekly') {
      final parsedStart = summary?.weekStartDate != null
          ? DateTime.tryParse(summary!.weekStartDate!)
          : null;
      final parsedEnd = summary?.weekEndDate != null
          ? DateTime.tryParse(summary!.weekEndDate!)
          : null;
      final range = parsedStart != null && parsedEnd != null
          ? (start: parsedStart, end: parsedEnd)
          : LeaderboardEngine.isoWeekDateRange(now);
      final rangeLabel =
          LeaderboardEngine.formatWeekRangeLabel(range.start, range.end);
      final remaining = LeaderboardEngine.formatRemaining(
        LeaderboardEngine.timeUntilWeekEnd(now),
      );
      return (
        Icons.date_range_rounded,
        '$rangeLabel • Sıfırlanmaya $remaining',
      );
    }
    if (scope == 'all') {
      return (
        Icons.all_inclusive_rounded,
        'Tüm Zamanlar • Birikimli İrfan Puanı',
      );
    }
    return (
      Icons.today_rounded,
      'Bugün • Gece 00:00\'da yenilenir',
    );
  }
}
