import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';

class AnnualHeatmapSelectedTooltip extends StatelessWidget {
  final DateTime date;
  final int count;
  final bool isShielded;
  final VoidCallback onClose;

  const AnnualHeatmapSelectedTooltip({
    super.key,
    required this.date,
    required this.count,
    required this.isShielded,
    required this.onClose,
  });

  static String formatTooltipDate(
    DateTime date,
    int count,
    bool isShielded,
    AppLocalizations l10n,
  ) {
    const monthsTr = [
      '',
      'Ocak',
      'Şubat',
      'Mart',
      'Nisan',
      'Mayıs',
      'Haziran',
      'Temmuz',
      'Ağustos',
      'Eylül',
      'Ekim',
      'Kasım',
      'Aralık',
    ];
    const monthsEn = [
      '',
      'January',
      'February',
      'March',
      'April',
      'May',
      'June',
      'July',
      'August',
      'September',
      'October',
      'November',
      'December',
    ];
    final monthName =
        l10n.isTurkish ? monthsTr[date.month] : monthsEn[date.month];
    final datePrefix = '${date.day} $monthName ${date.year}';
    if (isShielded) {
      return count > 0
          ? '$datePrefix: $count zikir (🛡️ Kalkanla Korundu)'
          : '$datePrefix: 🛡️ Kalkanla Korundu / Kurtarıldı';
    }
    final countFormatted =
        count > 0 ? '$count' : (l10n.isTurkish ? 'Zikir yok' : 'No dhikr');
    final suffix = count > 0 ? (l10n.isTurkish ? ' zikir' : ' dhikr') : '';
    return '$datePrefix: $countFormatted$suffix';
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: colors.accent.withValues(alpha: 0.4)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            isShielded ? Icons.shield_rounded : Icons.touch_app_rounded,
            size: 14,
            color: isShielded
                ? (isDark ? const Color(0xFF38BDF8) : const Color(0xFF0284C7))
                : colors.accent,
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              formatTooltipDate(date, count, isShielded, l10n),
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
              overflow: TextOverflow.ellipsis,
            ),
          ),
          const SizedBox(width: 6),
          GestureDetector(
            onTap: onClose,
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              child: Icon(
                Icons.close_rounded,
                size: 14,
                color: colors.secondaryTextAlt,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AnnualHeatmapLegendBar extends StatelessWidget {
  final double step;

  const AnnualHeatmapLegendBar({super.key, required this.step});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final boxSize = (step * 0.58).clamp(7.0, 9.5);

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            _HeatmapLegendBox(
              color: isDark ? const Color(0xFFFFD700) : const Color(0xFFEAB308),
              size: boxSize,
            ),
            const SizedBox(width: 4),
            Text(
              l10n.isTurkish ? "1'i" : '1st',
              style: TextStyle(
                fontSize: 9.5,
                color: colors.secondaryTextAlt,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 10),
            _HeatmapLegendBox(
              color: isDark ? const Color(0xFF0284C7) : const Color(0xFF38BDF8),
              size: boxSize,
            ),
            const SizedBox(width: 4),
            Text(
              l10n.isTurkish ? 'Kalkanlı' : 'Shielded',
              style: TextStyle(
                fontSize: 9.5,
                color: colors.secondaryTextAlt,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
        Row(
          children: [
            Text(
              l10n.isTurkish ? 'Az' : 'Less',
              style: TextStyle(
                fontSize: 9.5,
                color: colors.secondaryTextAlt,
                fontWeight: FontWeight.w500,
              ),
            ),
            const SizedBox(width: 4),
            _HeatmapLegendBox(
              color: isDark ? const Color(0xFF161B22) : const Color(0xFFEBEDF0),
              size: boxSize,
            ),
            _HeatmapLegendBox(
              color: isDark ? const Color(0xFF0E4429) : const Color(0xFF9BE9A8),
              size: boxSize,
            ),
            _HeatmapLegendBox(
              color: isDark ? const Color(0xFF006D32) : const Color(0xFF40C463),
              size: boxSize,
            ),
            _HeatmapLegendBox(
              color: isDark ? const Color(0xFF26A641) : const Color(0xFF30A14E),
              size: boxSize,
            ),
            _HeatmapLegendBox(
              color: isDark ? const Color(0xFF39D353) : const Color(0xFF216E39),
              size: boxSize,
            ),
            const SizedBox(width: 4),
            Text(
              l10n.isTurkish ? 'Çok' : 'More',
              style: TextStyle(
                fontSize: 9.5,
                color: colors.secondaryTextAlt,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _HeatmapLegendBox extends StatelessWidget {
  final Color color;
  final double size;

  const _HeatmapLegendBox({required this.color, required this.size});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      margin: const EdgeInsets.symmetric(horizontal: 1.5),
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(1.5),
      ),
    );
  }
}
