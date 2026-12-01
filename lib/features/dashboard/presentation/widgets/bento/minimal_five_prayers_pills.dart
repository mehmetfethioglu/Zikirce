import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../../core/localization/app_localizations.dart';
import '../../../../../core/theme/app_theme_colors.dart';
import '../../../../namaz_vakitleri/providers/prayer_providers.dart';

/// Compact countdown header for [MinimalFivePrayersCard].
class MinimalNextPrayerHeader extends ConsumerWidget {
  final bool isCompact;

  const MinimalNextPrayerHeader({super.key, required this.isCompact});

  String _localizedPrayerName(String name, bool isTurkish) {
    if (isTurkish) return name;
    switch (name) {
      case 'İmsak':
      case 'Sabah':
        return 'Fajr';
      case 'Güneş':
        return 'Sunrise';
      case 'Öğle':
        return 'Dhuhr';
      case 'İkindi':
        return 'Asr';
      case 'Akşam':
        return 'Maghrib';
      case 'Yatsı':
        return 'Isha';
      default:
        return name;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final info = ref.watch(
      nextPrayerInfoProvider.select(
        (i) => (
          name: i?.name ?? '',
          remaining: i?.formattedRemaining ?? '--:--:--',
        ),
      ),
    );

    final displayName = _localizedPrayerName(info.name, l10n.isTurkish);
    final title = displayName.isNotEmpty
        ? (l10n.isTurkish ? '$displayName Vaktine Kalan' : 'Until $displayName')
        : (l10n.isTurkish ? 'Sonraki Vakit' : 'Next Prayer');

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Row(
        children: [
          Icon(
            Icons.schedule_rounded,
            size: isCompact ? 11.0 : 12.0,
            color: colors.accent,
          ),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: isCompact ? 9.5 : 10.5,
                fontWeight: FontWeight.w600,
                color: colors.secondaryTextAlt,
                height: 1.1,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Text(
            info.remaining,
            key: const Key('minimal_prayer_countdown_text'),
            style: TextStyle(
              fontSize: isCompact ? 10.5 : 11.5,
              fontWeight: FontWeight.w800,
              color: colors.accent,
              fontFeatures: const [FontFeature.tabularFigures()],
              letterSpacing: -0.2,
              height: 1.1,
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive single prayer pill displaying time, status dot, and completion state.
class MinimalPrayerPill extends StatelessWidget {
  final String label;
  final String timeStr;
  final bool isDone;
  final bool isUpcoming;
  final bool isTimeEntered;
  final bool isCompact;
  final AppThemeColors colors;
  final bool isDark;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  const MinimalPrayerPill({
    super.key,
    required this.label,
    required this.timeStr,
    required this.isDone,
    required this.isUpcoming,
    required this.isTimeEntered,
    required this.isCompact,
    required this.colors,
    required this.isDark,
    required this.onTap,
    required this.onLongPress,
  });

  @override
  Widget build(BuildContext context) {
    final doneGreen = isDark ? const Color(0xFF34D399) : const Color(0xFF10B981);
    final bgColor = isDone
        ? (isDark ? const Color(0xFF064E3B) : const Color(0xFFD1FAE5))
            .withValues(alpha: 0.55)
        : (isUpcoming
            ? colors.accent.withValues(alpha: isDark ? 0.14 : 0.08)
            : colors.pageBackground);
    final borderColor = isDone
        ? doneGreen
        : (isUpcoming
            ? colors.accent.withValues(alpha: 0.6)
            : colors.borderStroke);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 2.0),
      child: Semantics(
        button: true,
        selected: isDone,
        label: '$label${timeStr.isNotEmpty ? ', $timeStr' : ''}',
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            onLongPress: onLongPress,
            borderRadius: BorderRadius.circular(11),
            child: Container(
              padding: EdgeInsets.symmetric(
                horizontal: 2.5,
                vertical: isCompact ? 2.0 : 3.0,
              ),
              decoration: BoxDecoration(
                color: bgColor,
                borderRadius: BorderRadius.circular(11),
                border: Border.all(
                  color: borderColor,
                  width: isDone || isUpcoming ? 1.15 : 0.8,
                ),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      label,
                      maxLines: 1,
                      style: TextStyle(
                        fontSize: isCompact ? 9.5 : 10.0,
                        fontWeight: FontWeight.w700,
                        color: isDone
                            ? (isDark
                                ? const Color(0xFF34D399)
                                : const Color(0xFF065F46))
                            : (isTimeEntered
                                ? colors.primaryText
                                : colors.secondaryTextAlt.withValues(alpha: 0.72)),
                        height: 1.08,
                      ),
                    ),
                  ),
                  if (timeStr.isNotEmpty) ...[
                    SizedBox(height: isCompact ? 1.0 : 1.5),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        timeStr,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: isCompact ? 8.5 : 9.0,
                          fontWeight: isUpcoming ? FontWeight.w700 : FontWeight.w500,
                          color: isUpcoming ? colors.accent : colors.secondaryTextAlt,
                          fontFeatures: const [FontFeature.tabularFigures()],
                          height: 1.08,
                        ),
                      ),
                    ),
                  ],
                  SizedBox(height: isCompact ? 2.0 : 3.0),
                  _PillStatusDot(
                    size: isCompact ? 13.0 : 14.5,
                    isDone: isDone,
                    isUpcoming: isUpcoming,
                    isTimeEntered: isTimeEntered,
                    isDark: isDark,
                    colors: colors,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _PillStatusDot extends StatelessWidget {
  final double size;
  final bool isDone;
  final bool isUpcoming;
  final bool isTimeEntered;
  final bool isDark;
  final AppThemeColors colors;

  const _PillStatusDot({
    required this.size,
    required this.isDone,
    required this.isUpcoming,
    required this.isTimeEntered,
    required this.isDark,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: isDone
            ? (isDark ? const Color(0xFF10B981) : const Color(0xFF059669))
            : (!isTimeEntered
                ? colors.secondaryTextAlt.withValues(alpha: 0.08)
                : Colors.transparent),
        border: Border.all(
          color: isDone
              ? Colors.transparent
              : (isUpcoming
                  ? colors.accent.withValues(alpha: 0.7)
                  : colors.secondaryTextAlt.withValues(
                      alpha: isTimeEntered ? 0.4 : 0.25,
                    )),
          width: 1.2,
        ),
      ),
      alignment: Alignment.center,
      child: isDone
          ? const Icon(Icons.check_rounded, size: 9, color: Colors.white)
          : (!isTimeEntered
              ? Icon(
                  Icons.schedule_rounded,
                  size: 8.5,
                  color: isUpcoming
                      ? colors.accent.withValues(alpha: 0.85)
                      : colors.secondaryTextAlt.withValues(alpha: 0.55),
                )
              : null),
    );
  }
}
