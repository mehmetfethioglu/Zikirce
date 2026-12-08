import 'package:flutter/material.dart';

import '../../../core/widgets/tactile_game_button.dart';
import '../../lobby/domain/medrese_catalog.dart';
import '../../lobby/world_25d/town_twilight_palette.dart';
import '../domain/runner_economy_controller.dart';
import '../domain/runner_engine.dart';
import '../domain/runner_predator_catalog.dart';

export 'runner_outcome_overlay.dart';

/// Top floating Yol A petroleum-glass strip matching Option A HUD:
/// Menzil distance, remaining Run fuel seconds, and banked Session Bonus seconds.
class RunnerTopMetricsBar extends StatelessWidget {
  const RunnerTopMetricsBar({
    super.key,
    required this.distanceMeters,
    required this.remainingRunSeconds,
    required this.sessionBonusSeconds,
    required this.isLowTime,
  });

  final int distanceMeters;
  final int remainingRunSeconds;
  final int sessionBonusSeconds;
  final bool isLowTime;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isLowTime ? TownTwilightPalette.coral : TownTwilightPalette.hudBorderActive,
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66061114),
            blurRadius: 14,
            offset: Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _MetricCol(label: 'Menzil', value: '${distanceMeters}m', color: TownTwilightPalette.gold),
          _MetricCol(
            label: 'Koşu',
            value: '${remainingRunSeconds}s',
            color: isLowTime ? TownTwilightPalette.coral : TownTwilightPalette.goldSoft,
          ),
          _MetricCol(
            label: 'Oturum',
            value: '+${sessionBonusSeconds}s',
            color: TownTwilightPalette.emeraldGlow,
          ),
        ],
      ),
    );
  }
}

class _MetricCol extends StatelessWidget {
  const _MetricCol({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 10.5,
            fontWeight: FontWeight.w700,
            color: TownTwilightPalette.hudTextMuted,
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
      ],
    );
  }
}

class RunnerPredatorWarningBanner extends StatelessWidget {
  const RunnerPredatorWarningBanner({
    super.key,
    required this.phase,
    required this.predator,
  });

  final RunnerPhase phase;
  final PredatorProfile predator;

  @override
  Widget build(BuildContext context) {
    final approaching = phase == RunnerPhase.sanctuaryApproaching;
    final text = approaching
        ? 'Medrese Kapısı Göründü — Sığın!'
        : predator.warningText;
    final borderColor = approaching ? TownTwilightPalette.gold : predator.accentColor;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            approaching ? Icons.mosque_rounded : Icons.warning_amber_rounded,
            size: 15,
            color: borderColor,
          ),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
                color: TownTwilightPalette.hudText,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class RunnerIdleLaunchDock extends StatelessWidget {
  const RunnerIdleLaunchDock({
    super.key,
    required this.activeSpec,
    required this.economy,
    required this.onStartRun,
    required this.onEnterMedrese,
    required this.onEnterDaily27,
  });

  final MedreseSpec activeSpec;
  final RunnerEconomyState economy;
  final VoidCallback onStartRun;
  final VoidCallback onEnterMedrese;
  final VoidCallback onEnterDaily27;

  @override
  Widget build(BuildContext context) {
    final activePredator =
        PredatorCatalog.activeForDistance(economy.totalRunMeters.toDouble());
    final nextInfo =
        PredatorCatalog.nextPredatorInfo(economy.totalRunMeters.toDouble());

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: TownTwilightPalette.gold.withValues(alpha: 0.65), width: 1.4),
        boxShadow: const [
          BoxShadow(color: Color(0x77050F12), blurRadius: 18, offset: Offset(0, 6)),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.mosque_rounded, size: 17, color: TownTwilightPalette.gold),
              const SizedBox(width: 7),
              Expanded(
                child: Text(
                  '${activeSpec.name} • Menzil ${economy.currentMenzilIndex + 1}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w900,
                    color: TownTwilightPalette.hudText,
                  ),
                ),
              ),
              TextButton.icon(
                key: const Key('runner_daily27_button'),
                onPressed: onEnterDaily27,
                icon: const Icon(Icons.bolt_rounded, size: 16, color: TownTwilightPalette.gold),
                label: const Text(
                  '27 Soru',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: TownTwilightPalette.goldSoft,
                  ),
                ),
                style: TextButton.styleFrom(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  minimumSize: Size.zero,
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                ),
              ),
            ],
          ),
          const SizedBox(height: 4),
          Row(
            children: [
              Icon(Icons.pets_rounded, size: 13, color: activePredator.accentColor),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  'Takipçi: ${activePredator.name} • ${nextInfo.metersRemaining}m sonra ${nextInfo.next.name}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                    color: TownTwilightPalette.hudTextMuted,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                flex: 3,
                child: TactileGameButton(
                  key: const Key('runner_start_button'),
                  expanded: true,
                  compact: true,
                  color: TownTwilightPalette.gold,
                  foregroundColor: const Color(0xFF10232A),
                  icon: Icons.directions_run_rounded,
                  label: 'Koşuya Başla (${economy.effectiveNextRunSeconds}s)',
                  onPressed: onStartRun,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                flex: 2,
                child: TactileGameButton(
                  key: const Key('runner_enter_medrese_button'),
                  expanded: true,
                  compact: true,
                  color: TownTwilightPalette.emerald,
                  icon: Icons.menu_book_rounded,
                  label: 'Medrese',
                  onPressed: onEnterMedrese,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

