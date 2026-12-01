import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/tv_focusable.dart';
import 'prayer_notification_settings_sheet.dart';

class PrayerCityNotificationHeader extends StatelessWidget {
  final String currentCity;
  final String? hijriDateLabel;
  final String? nextPrayerSummary;
  final VoidCallback onOpenCitySelection;
  final VoidCallback onOpenQiblaFinder;

  const PrayerCityNotificationHeader({
    super.key,
    required this.currentCity,
    this.hijriDateLabel,
    this.nextPrayerSummary,
    required this.onOpenCitySelection,
    required this.onOpenQiblaFinder,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        Expanded(
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: onOpenCitySelection,
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 6),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: Text(
                          currentCity,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.bold,
                            color: colors.primaryText,
                            letterSpacing: -0.5,
                          ),
                        ),
                      ),
                      const SizedBox(width: 4),
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: colors.accent,
                        size: 24,
                      ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(
                    hijriDateLabel != null && hijriDateLabel!.isNotEmpty
                        ? hijriDateLabel!
                        : l10n.namazTapToChangeCity,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      color: colors.accent,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  if (nextPrayerSummary != null &&
                      nextPrayerSummary!.isNotEmpty) ...[
                    const SizedBox(height: 2),
                    Text(
                      nextPrayerSummary!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 11,
                        color: colors.secondaryTextAlt.withValues(alpha: 0.85),
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
        _HeaderIconAction(
          buttonKey: const Key('prayer_header_qibla_btn'),
          icon: Icons.explore_rounded,
          onPressed: onOpenQiblaFinder,
        ),
        const SizedBox(width: 8),
        _HeaderIconAction(
          icon: Icons.notifications_outlined,
          onPressed: () => PrayerNotificationSettingsSheet.show(context),
        ),
      ],
    );
  }
}

class _HeaderIconAction extends StatelessWidget {
  final Key? buttonKey;
  final IconData icon;
  final VoidCallback onPressed;

  const _HeaderIconAction({
    this.buttonKey,
    required this.icon,
    required this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return TvFocusable(
      key: buttonKey,
      borderRadius: 16,
      onPressed: onPressed,
      child: Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.borderStroke, width: 0.8),
        ),
        child: Icon(icon, color: colors.accent, size: 22),
      ),
    );
  }
}
