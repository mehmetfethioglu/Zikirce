import 'package:flutter/material.dart';

import '../../../lobby/world_25d/town_twilight_palette.dart';
import '../../../runner/domain/runner_economy_controller.dart';
import '../../../runner/domain/runner_predator_catalog.dart';

/// Displays the player's 3D bridge runner career metrics inside the Profile tab.
class ProfileRunnerCareerCard extends StatelessWidget {
  const ProfileRunnerCareerCard({super.key, required this.economy});

  final RunnerEconomyState economy;

  @override
  Widget build(BuildContext context) {
    final totalMeters = economy.totalRunMeters;
    final activePredator = PredatorCatalog.activeForDistance(totalMeters.toDouble());
    final nextInfo = PredatorCatalog.nextPredatorInfo(totalMeters.toDouble());

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: TownTwilightPalette.gold.withValues(alpha: 0.55),
          width: 1.4,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.directions_run_rounded,
                size: 18,
                color: TownTwilightPalette.gold,
              ),
              const SizedBox(width: 7),
              const Expanded(
                child: Text(
                  'Koşu & Menzil Karnesi',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w900,
                    color: TownTwilightPalette.hudText,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
                decoration: BoxDecoration(
                  color: TownTwilightPalette.emerald.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: TownTwilightPalette.emeraldGlow),
                ),
                child: Text(
                  'Menzil ${economy.currentMenzilIndex + 1}/23',
                  style: const TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: TownTwilightPalette.goldSoft,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              _CareerMetricPill(
                label: 'Toplam Menzil',
                value: '${economy.totalRunMeters}m',
                color: TownTwilightPalette.goldSoft,
              ),
              const SizedBox(width: 8),
              _CareerMetricPill(
                label: 'En İyi Koşu',
                value: '${economy.bestRunMeters}m',
                color: TownTwilightPalette.gold,
              ),
              const SizedBox(width: 8),
              _CareerMetricPill(
                label: 'Oturum Bonusu',
                value: '+${economy.sessionBonusTimeSeconds}s',
                color: TownTwilightPalette.emeraldGlow,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
            decoration: BoxDecoration(
              color: TownTwilightPalette.hudSurface,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: activePredator.accentColor.withValues(alpha: 0.65),
              ),
            ),
            child: Row(
              children: [
                Icon(Icons.pets_rounded, size: 15, color: activePredator.glowColor),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    'Aktif Takipçi: ${activePredator.title} • ${nextInfo.metersRemaining}m sonra ${nextInfo.next.name}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      color: TownTwilightPalette.hudText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CareerMetricPill extends StatelessWidget {
  const _CareerMetricPill({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
        decoration: BoxDecoration(
          color: TownTwilightPalette.hudSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: TownTwilightPalette.hudBorder),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: TownTwilightPalette.hudTextMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
