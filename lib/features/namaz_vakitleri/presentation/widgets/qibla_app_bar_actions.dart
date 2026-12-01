import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/qibla_models.dart';
import '../../providers/qibla_providers.dart';

/// Kıble figür modu için yerelleştirilmiş etiket.
String qiblaFigureModeLabel(QiblaFigureMode mode, AppLocalizations l10n) {
  switch (mode) {
    case QiblaFigureMode.male:
      return l10n.qiblaModeMale;
    case QiblaFigureMode.female:
      return l10n.qiblaModeFemale;
    case QiblaFigureMode.prayerRugOnly:
      return l10n.qiblaModeRugOnly;
  }
}

class _BadgeMeta {
  final IconData icon;
  final String label;
  final Color accentTint;
  final VoidCallback? onTap;
  final bool highlighted;

  const _BadgeMeta({
    required this.icon,
    required this.label,
    required this.accentTint,
    required this.onTap,
    required this.highlighted,
  });
}

/// Üst çubuk GPS / şehir konumu rozeti.
class QiblaAppBarLocationBadge extends ConsumerWidget {
  final QiblaParams params;

  const QiblaAppBarLocationBadge({super.key, required this.params});

  _BadgeMeta _resolveBadgeMeta({
    required String cityName,
    required QiblaLocationSource locationSource,
    required QiblaLocationStatus locationStatus,
    required AppThemeColors colors,
    required AppLocalizations l10n,
    required QiblaController controller,
  }) {
    const emeraldColor = Color(0xFF1F7A5C);
    const amberColor = Color(0xFFD97706);

    final isGps = locationSource == QiblaLocationSource.gps;
    final isResolving = locationSource == QiblaLocationSource.fallbackCity &&
        locationStatus == QiblaLocationStatus.resolving;
    final isFallback =
        locationSource == QiblaLocationSource.fallbackCity && !isResolving;

    if (isGps) {
      return _BadgeMeta(
        icon: Icons.my_location_rounded,
        label: l10n.qiblaGpsActiveTag.replaceAll('{0}', cityName),
        accentTint: emeraldColor,
        onTap: () => controller.refreshGpsLocation(requestPermission: true),
        highlighted: true,
      );
    }
    if (isResolving) {
      return _BadgeMeta(
        icon: Icons.gps_not_fixed_rounded,
        label: l10n.qiblaGpsLocating,
        accentTint: colors.accent,
        onTap: null,
        highlighted: false,
      );
    }
    if (isFallback) {
      final denied =
          locationStatus == QiblaLocationStatus.permissionDeniedForever ||
              locationStatus == QiblaLocationStatus.serviceDisabled;
      return _BadgeMeta(
        icon: Icons.location_off_rounded,
        label: cityName,
        accentTint: amberColor,
        onTap: denied
            ? controller.openLocationSettings
            : () => controller.refreshGpsLocation(requestPermission: true),
        highlighted: true,
      );
    }
    return _BadgeMeta(
      icon: Icons.location_on_rounded,
      label: cityName,
      accentTint: colors.accent,
      onTap: null,
      highlighted: false,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final loc = ref.watch(
      qiblaControllerProvider(params).select(
        (s) => (
          cityName: s.cityName,
          locationSource: s.locationSource,
          locationStatus: s.locationStatus,
        ),
      ),
    );
    final colors = context.colors;
    final meta = _resolveBadgeMeta(
      cityName: loc.cityName,
      locationSource: loc.locationSource,
      locationStatus: loc.locationStatus,
      colors: colors,
      l10n: context.l10n,
      controller: ref.read(qiblaControllerProvider(params).notifier),
    );

    return InkWell(
      key: const Key('qibla_location_badge'),
      borderRadius: BorderRadius.circular(12),
      onTap: meta.onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
        decoration: BoxDecoration(
          color: meta.highlighted
              ? meta.accentTint.withValues(alpha: 0.12)
              : colors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: meta.highlighted
                ? meta.accentTint.withValues(alpha: 0.42)
                : colors.borderStroke,
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(meta.icon, size: 13, color: meta.accentTint),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                meta.label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w600,
                  color: colors.primaryText,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Üst çubuk 3D figür modu değiştirme butonu.
class QiblaFigureModeAction extends ConsumerWidget {
  final QiblaParams params;

  const QiblaFigureModeAction({super.key, required this.params});

  IconData _iconFor(QiblaFigureMode mode) {
    switch (mode) {
      case QiblaFigureMode.male:
        return Icons.person_outline_rounded;
      case QiblaFigureMode.female:
        return Icons.person_2_outlined;
      case QiblaFigureMode.prayerRugOnly:
        return Icons.mosque_outlined;
    }
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final mode = ref.watch(
      qiblaControllerProvider(params).select((s) => s.figureMode),
    );
    final colors = context.colors;
    return IconButton(
      key: const Key('qibla_figure_mode_btn'),
      tooltip: qiblaFigureModeLabel(mode, context.l10n),
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      onPressed: () =>
          ref.read(qiblaControllerProvider(params).notifier).cycleFigureMode(),
      icon: Icon(_iconFor(mode), color: colors.accent, size: 21),
    );
  }
}

/// Üst çubuk tekbir / hizalanma sesi aç-kapat butonu.
class QiblaSoundToggleAction extends ConsumerWidget {
  final QiblaParams params;

  const QiblaSoundToggleAction({super.key, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSoundEnabled = ref.watch(
      qiblaControllerProvider(params).select((s) => s.isSoundEnabled),
    );
    final colors = context.colors;
    final l10n = context.l10n;
    return IconButton(
      key: const Key('qibla_sound_toggle_btn'),
      tooltip: isSoundEnabled ? l10n.qiblaSoundOn : l10n.qiblaSoundOff,
      constraints: const BoxConstraints(minWidth: 38, minHeight: 38),
      padding: const EdgeInsets.symmetric(horizontal: 6),
      onPressed: () =>
          ref.read(qiblaControllerProvider(params).notifier).toggleSound(),
      icon: Icon(
        isSoundEnabled ? Icons.volume_up_rounded : Icons.volume_off_rounded,
        color: isSoundEnabled ? colors.accent : colors.secondaryTextAlt,
        size: 20,
      ),
    );
  }
}
