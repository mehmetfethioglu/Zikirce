import 'package:flutter/material.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/qibla_models.dart';

/// Kıble pusulası kalibrasyon & güneş/manyetik alan bilgi alt penceresi.
class QiblaCalibrationSheet {
  const QiblaCalibrationSheet._();

  static void show(BuildContext context, QiblaState state) {
    final colors = context.colors;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      backgroundColor: colors.bottomSheetBg,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => _QiblaCalibrationSheetBody(state: state),
    );
  }
}

class _QiblaCalibrationSheetBody extends StatelessWidget {
  final QiblaState state;

  const _QiblaCalibrationSheetBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final decSign = state.declinationDeg >= 0 ? '+' : '';
    final locationTag = state.isUsingTrueNorth
        ? '${state.cityName} (${l10n.qiblaTrueNorthLabel})'
        : '${state.cityName} ($decSign${state.declinationDeg.toStringAsFixed(1)}°)';

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Center(
            child: Container(
              width: 38,
              height: 4,
              decoration: BoxDecoration(
                color: colors.borderStroke,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: <Widget>[
              Icon(Icons.wb_sunny_outlined, color: colors.accent, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  l10n.qiblaCalibrateTitle,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: colors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            l10n.qiblaCalibrateDesc,
            style: TextStyle(
              fontSize: 13,
              height: 1.45,
              color: colors.secondaryTextAlt,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: <Widget>[
              QiblaInfoTag(label: locationTag, colors: colors),
              if (state.magneticFieldUt > 0)
                QiblaInfoTag(
                  label: '${state.magneticFieldUt.toStringAsFixed(0)} µT',
                  colors: colors,
                ),
              QiblaInfoTag(
                label: state.isSunVisible
                    ? '☀️ ${l10n.qiblaSunVerifyLabel}: ${state.sunAzimuthDeg.round()}°'
                    : '🌙 ${l10n.qiblaSunNightLabel}',
                colors: colors,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Küçük bilgi etiketi kapsülü.
class QiblaInfoTag extends StatelessWidget {
  final String label;
  final AppThemeColors colors;

  const QiblaInfoTag({
    super.key,
    required this.label,
    required this.colors,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: colors.borderStroke, width: 0.8),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 11.5,
          fontWeight: FontWeight.w600,
          color: colors.primaryText,
        ),
      ),
    );
  }
}
