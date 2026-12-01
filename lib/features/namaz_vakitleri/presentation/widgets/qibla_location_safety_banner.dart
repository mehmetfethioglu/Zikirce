import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/qibla_models.dart';
import '../../providers/prayer_providers.dart';
import '../../providers/qibla_providers.dart';

/// GPS fallback uyarısı veya namaz vakti şehir eşleştirme bannerı.
class QiblaLocationSafetyBanner extends ConsumerWidget {
  final QiblaParams params;

  const QiblaLocationSafetyBanner({super.key, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final slice = ref.watch(
      qiblaControllerProvider(params).select(
        (s) => (
          cityName: s.cityName,
          needsLocationWarning: s.needsLocationWarning,
          locationStatus: s.locationStatus,
          suggestedPrayerCity: s.suggestedPrayerCity,
        ),
      ),
    );
    final controller = ref.read(qiblaControllerProvider(params).notifier);

    if (slice.needsLocationWarning) {
      final openSettings =
          slice.locationStatus == QiblaLocationStatus.permissionDeniedForever ||
              slice.locationStatus == QiblaLocationStatus.serviceDisabled;
      return _LocationWarningBannerCard(
        cityName: slice.cityName,
        openSettings: openSettings,
        onAction: openSettings
            ? controller.openLocationSettings
            : () => controller.refreshGpsLocation(requestPermission: true),
      );
    }

    final suggested = slice.suggestedPrayerCity;
    if (suggested != null) {
      return _PrayerCitySuggestionBannerCard(
        suggestedCity: suggested,
        onSync: () {
          ref.read(selectedCityProvider.notifier).setCity(suggested);
          controller.dismissPrayerCitySuggestion();
        },
        onDismiss: controller.dismissPrayerCitySuggestion,
      );
    }

    return const SizedBox.shrink();
  }
}

class _LocationWarningBannerCard extends StatelessWidget {
  final String cityName;
  final bool openSettings;
  final VoidCallback onAction;

  const _LocationWarningBannerCard({
    required this.cityName,
    required this.openSettings,
    required this.onAction,
  });

  @override
  Widget build(BuildContext context) {
    const amberColor = Color(0xFFD97706);
    final colors = context.colors;
    final l10n = context.l10n;
    final actionLabel = openSettings
        ? l10n.qiblaOpenSettingsAction
        : l10n.qiblaEnableLocationAction;

    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Container(
        key: const Key('qibla_location_warning_banner'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: amberColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: amberColor.withValues(alpha: 0.42),
            width: 0.9,
          ),
        ),
        child: Row(
          children: <Widget>[
            const Icon(Icons.location_off_rounded, size: 15, color: amberColor),
            const SizedBox(width: 7),
            Expanded(
              child: Text(
                l10n.qiblaGpsFallbackWarning.replaceAll('{0}', cityName),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  height: 1.25,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              key: const Key('qibla_enable_gps_btn'),
              borderRadius: BorderRadius.circular(9),
              onTap: onAction,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: amberColor,
                  borderRadius: BorderRadius.circular(9),
                ),
                child: Text(
                  actionLabel,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrayerCitySuggestionBannerCard extends StatelessWidget {
  final String suggestedCity;
  final VoidCallback onSync;
  final VoidCallback onDismiss;

  const _PrayerCitySuggestionBannerCard({
    required this.suggestedCity,
    required this.onSync,
    required this.onDismiss,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Container(
        key: const Key('qibla_prayer_city_suggestion_banner'),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colors.accent.withValues(alpha: 0.10),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: colors.accent.withValues(alpha: 0.35),
            width: 0.85,
          ),
        ),
        child: Row(
          children: <Widget>[
            Icon(Icons.sync_alt_rounded, size: 14, color: colors.accent),
            const SizedBox(width: 6),
            Expanded(
              child: Text(
                l10n.qiblaPrayerCityMismatch.replaceAll('{0}', suggestedCity),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
            ),
            const SizedBox(width: 6),
            InkWell(
              key: const Key('qibla_sync_prayer_city_btn'),
              borderRadius: BorderRadius.circular(8),
              onTap: onSync,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3.5),
                decoration: BoxDecoration(
                  color: colors.accent,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  l10n.qiblaUpdateCityAction,
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 4),
            InkWell(
              borderRadius: BorderRadius.circular(8),
              onTap: onDismiss,
              child: Padding(
                padding: const EdgeInsets.all(2),
                child: Icon(
                  Icons.close_rounded,
                  size: 14,
                  color: colors.secondaryTextAlt,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
