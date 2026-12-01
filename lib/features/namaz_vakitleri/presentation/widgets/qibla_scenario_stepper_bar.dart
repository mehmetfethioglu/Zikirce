import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../domain/qibla_models.dart';
import '../../providers/qibla_providers.dart';
import 'qibla_3d_scene.dart';

/// 3D kıble sahnesi Riverpod bağlayıcısı.
class Qibla3DStage extends ConsumerWidget {
  final QiblaParams params;

  const Qibla3DStage({super.key, required this.params});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(qiblaControllerProvider(params));
    final notifier = ref.read(qiblaControllerProvider(params).notifier);
    return Qibla3DScene(
      state: state,
      isTurkish: context.l10n.isTurkish,
      onManualRotate: notifier.rotateManualBy,
      onTapAligned: notifier.replayTakbir,
    );
  }
}

/// 3 adımlı kıble hizalanma ilerleme çubuğu.
class QiblaScenarioStepperBar extends ConsumerWidget {
  final QiblaParams params;
  final bool compact;

  const QiblaScenarioStepperBar({
    super.key,
    required this.params,
    required this.compact,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final stepState = ref.watch(
      qiblaControllerProvider(params).select(
        (s) => (
          isFlatOrPreview: s.isInteractivePreview || s.isPhoneFlat,
          phase: s.phase,
        ),
      ),
    );
    final l10n = context.l10n;
    final isFlatDone = stepState.isFlatOrPreview;
    final isFaceDone = stepState.phase == QiblaAlignmentPhase.takbir ||
        stepState.phase == QiblaAlignmentPhase.qiyam;
    final isTakbirDone = stepState.phase == QiblaAlignmentPhase.qiyam;
    final isTakbirActive = stepState.phase == QiblaAlignmentPhase.takbir;

    return Row(
      key: const Key('qibla_scenario_stepper'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: <Widget>[
        _StepperStepNode(
          indexText: '1.',
          label: l10n.qiblaStepFlat,
          done: isFlatDone,
          active: !isFlatDone,
          isTakbirActive: isTakbirActive,
          compact: compact,
        ),
        _StepperConnector(lit: isFlatDone, compact: compact),
        _StepperStepNode(
          indexText: '2.',
          label: l10n.qiblaStepFace,
          done: isFaceDone,
          active: isFlatDone && !isFaceDone,
          isTakbirActive: isTakbirActive,
          compact: compact,
        ),
        _StepperConnector(lit: isFaceDone, compact: compact),
        _StepperStepNode(
          indexText: '3.',
          label: l10n.qiblaStepTakbir,
          done: isTakbirDone,
          active: isTakbirActive,
          isTakbirActive: isTakbirActive,
          compact: compact,
        ),
      ],
    );
  }
}

class _StepperStepNode extends StatelessWidget {
  final String indexText;
  final String label;
  final bool done;
  final bool active;
  final bool isTakbirActive;
  final bool compact;

  const _StepperStepNode({
    required this.indexText,
    required this.label,
    required this.done,
    required this.active,
    required this.isTakbirActive,
    required this.compact,
  });

  @override
  Widget build(BuildContext context) {
    const goldColor = Color(0xFFD4A574);
    const emeraldColor = Color(0xFF1F7A5C);
    final colors = context.colors;
    final tint = done
        ? emeraldColor
        : (active
            ? (isTakbirActive ? goldColor : colors.accent)
            : colors.secondaryTextAlt);

    return Flexible(
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: compact ? 7 : 10,
          vertical: 4,
        ),
        decoration: BoxDecoration(
          color: done || active
              ? tint.withValues(alpha: 0.13)
              : colors.cardBackground,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: done || active
                ? tint.withValues(alpha: 0.48)
                : colors.borderStroke,
            width: 0.85,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(
              done
                  ? Icons.check_circle_rounded
                  : Icons.radio_button_checked_rounded,
              size: compact ? 11.5 : 13,
              color: done || active
                  ? tint
                  : colors.secondaryTextAlt.withValues(alpha: 0.55),
            ),
            SizedBox(width: compact ? 3 : 4),
            Flexible(
              child: Text(
                '$indexText $label',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: compact ? 10 : 11,
                  fontWeight: done || active ? FontWeight.w700 : FontWeight.w500,
                  color: done || active
                      ? colors.primaryText
                      : colors.secondaryTextAlt,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StepperConnector extends StatelessWidget {
  final bool lit;
  final bool compact;

  const _StepperConnector({required this.lit, required this.compact});

  @override
  Widget build(BuildContext context) {
    const emeraldColor = Color(0xFF1F7A5C);
    final colors = context.colors;
    return Container(
      width: compact ? 6 : 12,
      height: 1.3,
      margin: const EdgeInsets.symmetric(horizontal: 2),
      color: (lit ? emeraldColor : colors.borderStroke)
          .withValues(alpha: lit ? 0.65 : 0.7),
    );
  }
}
