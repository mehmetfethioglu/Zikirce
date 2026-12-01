import 'package:flutter/material.dart';

/// Sezonluk ana ekran widget önizlemeleri için paylaşılan atomik bileşenler.
class SeasonalMockThreeMonthsStepper extends StatelessWidget {
  final bool isDark;
  final bool isTr;
  final Color primaryText;
  final Color mutedText;

  const SeasonalMockThreeMonthsStepper({
    super.key,
    required this.isDark,
    required this.isTr,
    required this.primaryText,
    required this.mutedText,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    const emerald = Color(0xFF10B981);
    final stages = isTr
        ? const ['Recep', 'Şaban', 'Ramazan']
        : const ['Rajab', 'Sha\'ban', 'Ramadan'];

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF14221C) : const Color(0xFFF3EDE0),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          for (int i = 0; i < stages.length; i++) ...[
            _StepperStageDot(
              label: stages[i],
              active: i == 0,
              reached: i == 0,
              accent: gold,
              primaryText: primaryText,
              mutedText: mutedText,
            ),
            if (i < stages.length - 1)
              Expanded(
                child: Container(
                  height: 2.5,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  color: i == 0
                      ? gold.withValues(alpha: 0.45)
                      : mutedText.withValues(alpha: 0.25),
                ),
              ),
          ],
          const SizedBox(width: 8),
          Text(
            isTr ? '18/89 Gün • 🌙 4' : 'Day 18/89 • 🌙 4',
            style: const TextStyle(
              fontSize: 9.5,
              fontWeight: FontWeight.bold,
              color: emerald,
            ),
          ),
        ],
      ),
    );
  }
}

class _StepperStageDot extends StatelessWidget {
  final String label;
  final bool active;
  final bool reached;
  final Color accent;
  final Color primaryText;
  final Color mutedText;

  const _StepperStageDot({
    required this.label,
    required this.active,
    required this.reached,
    required this.accent,
    required this.primaryText,
    required this.mutedText,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: active ? 9 : 7,
          height: active ? 9 : 7,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: reached ? accent : mutedText.withValues(alpha: 0.35),
          ),
        ),
        const SizedBox(width: 4),
        Text(
          label,
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.bold,
            color: reached ? primaryText : mutedText,
          ),
        ),
      ],
    );
  }
}

class SeasonalMockUpcomingDayTile extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final String badge;
  final bool highlight;
  final bool isDark;
  final Color primaryText;
  final Color mutedText;

  const SeasonalMockUpcomingDayTile({
    super.key,
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.badge,
    required this.highlight,
    required this.isDark,
    required this.primaryText,
    required this.mutedText,
  });

  @override
  Widget build(BuildContext context) {
    const gold = Color(0xFFD4AF37);
    final bg = highlight
        ? (isDark ? const Color(0xFF183227) : const Color(0xFFE9F6F0))
        : (isDark ? const Color(0xFF131D18) : const Color(0xFFFAF6EC));

    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: highlight
              ? gold.withValues(alpha: 0.7)
              : gold.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '$emoji $title',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.bold,
                    color: primaryText,
                  ),
                ),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 9.5, color: mutedText),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: gold.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              badge,
              style: const TextStyle(
                fontSize: 9.5,
                fontWeight: FontWeight.bold,
                color: gold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class SeasonalMockTimetableRow extends StatelessWidget {
  final String dayLabel;
  final String dateLabel;
  final List<String> times;
  final bool isToday;
  final bool isKadir;
  final bool isDark;
  final Color primaryText;
  final Color mutedText;

  const SeasonalMockTimetableRow({
    super.key,
    required this.dayLabel,
    required this.dateLabel,
    required this.times,
    required this.isToday,
    this.isKadir = false,
    required this.isDark,
    required this.primaryText,
    required this.mutedText,
  });

  @override
  Widget build(BuildContext context) {
    const emerald = Color(0xFF10B981);
    const gold = Color(0xFFD4AF37);
    final bg = isToday
        ? (isDark ? const Color(0xFF183227) : const Color(0xFFE9F6F0))
        : (isDark ? const Color(0xFF131D18) : const Color(0xFFFAF6EC));

    return Container(
      margin: const EdgeInsets.only(bottom: 5),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isToday
              ? emerald.withValues(alpha: 0.75)
              : gold.withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            flex: 4,
            child: Text(
              '${isKadir ? "★ " : ""}$dayLabel · $dateLabel',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.bold,
                color: isToday ? emerald : primaryText,
              ),
            ),
          ),
          for (int i = 0; i < times.length; i++)
            Expanded(
              flex: 2,
              child: Text(
                times[i],
                textAlign: TextAlign.right,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  fontFeatures: const [FontFeature.tabularFigures()],
                  color: i == 0
                      ? emerald
                      : i == times.length - 1
                          ? primaryText
                          : (i == times.length - 2 ? gold : mutedText),
                ),
              ),
            ),
        ],
      ),
    );
  }
}
