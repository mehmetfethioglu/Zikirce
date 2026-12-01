import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/qibla_math.dart';
import '../../domain/qibla_models.dart';
import '../../providers/qibla_providers.dart';
import '../../utils/qibla_formatters.dart';

class _StatusPillMeta {
  final IconData icon;
  final String text;
  final Color tint;

  const _StatusPillMeta({
    required this.icon,
    required this.text,
    required this.tint,
  });
}

/// Canlı pusula yönlendirme durum kapsülü (Semantics liveRegion).
class QiblaStatusPillSection extends ConsumerWidget {
  final QiblaParams params;
  final bool showInteractiveHint;

  const QiblaStatusPillSection({
    super.key,
    required this.params,
    required this.showInteractiveHint,
  });

  _StatusPillMeta _resolveMeta({
    required QiblaSensorStatus sensorStatus,
    required bool isInteractivePreview,
    required bool isPhoneFlat,
    required QiblaAlignmentPhase phase,
    required int absRoundedDelta,
    required bool isRight,
    required AppThemeColors colors,
    required AppLocalizations l10n,
  }) {
    const goldColor = Color(0xFFD4A574);
    const emeraldColor = Color(0xFF1F7A5C);
    const amberColor = Color(0xFFD97706);

    if (sensorStatus == QiblaSensorStatus.interference) {
      return _StatusPillMeta(
        icon: Icons.warning_amber_rounded,
        text: l10n.qiblaInterferenceHint,
        tint: amberColor,
      );
    }
    if (!isInteractivePreview && !isPhoneFlat) {
      return _StatusPillMeta(
        icon: Icons.screen_rotation_alt_rounded,
        text: l10n.qiblaHoldFlatHint,
        tint: amberColor,
      );
    }
    if (phase == QiblaAlignmentPhase.takbir) {
      return _StatusPillMeta(
        icon: Icons.auto_awesome_rounded,
        text: l10n.qiblaTakbirStatus,
        tint: goldColor,
      );
    }
    if (phase == QiblaAlignmentPhase.qiyam) {
      return _StatusPillMeta(
        icon: Icons.check_circle_rounded,
        text: l10n.qiblaAlignedStatus,
        tint: emeraldColor,
      );
    }
    if (phase == QiblaAlignmentPhase.locked ||
        phase == QiblaAlignmentPhase.approaching) {
      return _StatusPillMeta(
        icon: Icons.explore_rounded,
        text: l10n.qiblaApproaching.replaceAll('{0}', '$absRoundedDelta'),
        tint: goldColor,
      );
    }
    return _StatusPillMeta(
      icon: isRight ? Icons.rotate_right_rounded : Icons.rotate_left_rounded,
      text: (isRight ? l10n.qiblaTurnRight : l10n.qiblaTurnLeft)
          .replaceAll('{0}', '$absRoundedDelta'),
      tint: colors.accent,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final s = ref.watch(
      qiblaControllerProvider(params).select(
        (v) => (
          sensorStatus: v.sensorStatus,
          isInteractivePreview: v.isInteractivePreview,
          isPhoneFlat: v.isPhoneFlat,
          phase: v.phase,
          absRoundedDelta: v.angleDeltaDeg.abs().round(),
          isRight: v.angleDeltaDeg >= 0,
        ),
      ),
    );
    final colors = context.colors;
    final l10n = context.l10n;
    final meta = _resolveMeta(
      sensorStatus: s.sensorStatus,
      isInteractivePreview: s.isInteractivePreview,
      isPhoneFlat: s.isPhoneFlat,
      phase: s.phase,
      absRoundedDelta: s.absRoundedDelta,
      isRight: s.isRight,
      colors: colors,
      l10n: l10n,
    );

    return Semantics(
      liveRegion: true,
      label: meta.text,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
            decoration: BoxDecoration(
              color: meta.tint.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: meta.tint.withValues(alpha: 0.45),
                width: 1.1,
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Icon(meta.icon, size: 18, color: meta.tint),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(
                    meta.text,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: colors.primaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
          if (showInteractiveHint && s.isInteractivePreview) ...<Widget>[
            const SizedBox(height: 4),
            Text(
              l10n.qiblaInteractiveHint,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w500,
                color: colors.secondaryTextAlt,
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Kıble açısı, Kâbe mesafesi ve güneş doğrulama kartları satırı.
class QiblaMetricsRow extends ConsumerWidget {
  final QiblaParams params;
  final bool compact;

  const QiblaMetricsRow({
    super.key,
    required this.params,
    required this.compact,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final metrics = ref.watch(
      qiblaControllerProvider(params).select(
        (s) => (
          qiblaBearingDeg: s.qiblaBearingDeg,
          distanceKm: s.distanceKm,
          sunAzimuthDeg: s.sunAzimuthDeg,
          isSunVisible: s.isSunVisible,
        ),
      ),
    );
    final colors = context.colors;
    final l10n = context.l10n;
    final isTr = l10n.isTurkish;
    final bearingCardinal = QiblaMath.cardinalDirectionLabel(
      metrics.qiblaBearingDeg,
      isTurkish: isTr,
    );
    final sunCardinal = QiblaMath.cardinalDirectionLabel(
      metrics.sunAzimuthDeg,
      isTurkish: isTr,
    );

    return Row(
      children: <Widget>[
        Expanded(
          child: _QiblaMetricCard(
            label: l10n.qiblaAngleLabel,
            value: '${metrics.qiblaBearingDeg.round()}° $bearingCardinal',
            icon: Icons.explore_outlined,
            colors: colors,
            compact: compact,
          ),
        ),
        SizedBox(width: compact ? 6 : 8),
        Expanded(
          child: _QiblaMetricCard(
            label: l10n.qiblaDistanceLabel,
            value: formatQiblaKm(metrics.distanceKm, isTurkish: isTr),
            icon: Icons.mosque_outlined,
            colors: colors,
            compact: compact,
          ),
        ),
        SizedBox(width: compact ? 6 : 8),
        Expanded(
          child: _QiblaMetricCard(
            label: l10n.qiblaSunVerifyLabel,
            value: metrics.isSunVisible
                ? '☀️ ${metrics.sunAzimuthDeg.round()}° $sunCardinal'
                : '🌙 ${l10n.qiblaSunNightLabel}',
            icon: metrics.isSunVisible
                ? Icons.wb_sunny_outlined
                : Icons.nightlight_round,
            colors: colors,
            compact: compact,
          ),
        ),
      ],
    );
  }
}

class _QiblaMetricCard extends StatelessWidget {
  final String label;
  final String value;
  final IconData icon;
  final AppThemeColors colors;
  final bool compact;

  const _QiblaMetricCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.colors,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: compact ? 8 : 10,
        vertical: compact ? 7 : 9,
      ),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: colors.borderStroke, width: 0.8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Icon(icon, size: 12.5, color: colors.accent),
              const SizedBox(width: 4),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    color: colors.secondaryTextAlt,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 3),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: compact ? 12 : 13,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
        ],
      ),
    );
  }
}
