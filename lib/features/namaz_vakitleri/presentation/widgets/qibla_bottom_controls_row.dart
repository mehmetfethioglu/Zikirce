import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/qibla_models.dart';
import '../../providers/qibla_providers.dart';
import 'qibla_app_bar_actions.dart';

/// Kıble pusulası alt kontrol çipleri (Figür, Canlı/Önizleme, Tekrar Tekbir).
class QiblaBottomControlsRow extends ConsumerWidget {
  final QiblaParams params;

  const QiblaBottomControlsRow({super.key, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final controls = ref.watch(
      qiblaControllerProvider(params).select(
        (s) => (
          figureMode: s.figureMode,
          isInteractivePreview: s.isInteractivePreview,
          phase: s.phase,
        ),
      ),
    );
    final colors = context.colors;
    final l10n = context.l10n;
    final controller = ref.read(qiblaControllerProvider(params).notifier);
    final modeLabel = qiblaFigureModeLabel(controls.figureMode, l10n);

    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 6,
      children: <Widget>[
        InkWell(
          onTap: controller.cycleFigureMode,
          borderRadius: BorderRadius.circular(14),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: colors.cardBackground,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: colors.borderStroke, width: 0.8),
            ),
            child: Text(
              modeLabel,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: colors.primaryText,
              ),
            ),
          ),
        ),
        _PreviewToggleChip(
          isInteractivePreview: controls.isInteractivePreview,
          onTap: controller.toggleInteractivePreview,
        ),
        if (controls.phase == QiblaAlignmentPhase.qiyam)
          _ReplayTakbirChip(onTap: controller.replayTakbir),
      ],
    );
  }
}

class _PreviewToggleChip extends StatelessWidget {
  final bool isInteractivePreview;
  final VoidCallback onTap;

  const _PreviewToggleChip({
    required this.isInteractivePreview,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return InkWell(
      key: const Key('qibla_preview_toggle_btn'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: isInteractivePreview
              ? colors.accent.withValues(alpha: 0.14)
              : colors.cardBackground,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isInteractivePreview
                ? colors.accent.withValues(alpha: 0.45)
                : colors.borderStroke,
            width: 0.8,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              isInteractivePreview ? Icons.sensors_rounded : Icons.touch_app_rounded,
              size: 13.5,
              color: isInteractivePreview ? colors.accent : colors.secondaryTextAlt,
            ),
            const SizedBox(width: 5),
            Text(
              isInteractivePreview
                  ? l10n.qiblaLiveCompassToggle
                  : l10n.qiblaPreviewToggle,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: isInteractivePreview
                    ? colors.accentText
                    : colors.secondaryTextAlt,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ReplayTakbirChip extends StatelessWidget {
  final VoidCallback onTap;

  const _ReplayTakbirChip({required this.onTap});

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    return InkWell(
      key: const Key('qibla_replay_takbir_btn'),
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: const Color(0xFFD4A574).withValues(alpha: 0.16),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: const Color(0xFFD4A574).withValues(alpha: 0.55),
            width: 0.85,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(
              Icons.replay_rounded,
              size: 13.5,
              color: Color(0xFFD4A574),
            ),
            const SizedBox(width: 5),
            Text(
              l10n.qiblaReplayTakbir,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w700,
                color: colors.primaryText,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
