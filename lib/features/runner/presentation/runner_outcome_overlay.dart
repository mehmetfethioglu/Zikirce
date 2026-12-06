import 'package:flutter/material.dart';

import '../../../core/widgets/tactile_game_button.dart';
import '../../lobby/world_25d/town_twilight_palette.dart';
import '../domain/runner_engine.dart';
import '../domain/runner_predator_catalog.dart';

/// Result card displayed when Halil reaches the Medrese sanctuary, gets caught,
/// or runs out of escape fuel.
class RunnerOutcomeOverlay extends StatelessWidget {
  const RunnerOutcomeOverlay({
    super.key,
    required this.phase,
    required this.distanceMeters,
    required this.earnedBonusSeconds,
    required this.totalBankedBonusSeconds,
    required this.predator,
    required this.onEnterMedrese,
    required this.onReplayRun,
  });

  final RunnerPhase phase;
  final int distanceMeters;
  final int earnedBonusSeconds;
  final int totalBankedBonusSeconds;
  final PredatorProfile predator;
  final VoidCallback onEnterMedrese;
  final VoidCallback onReplayRun;

  @override
  Widget build(BuildContext context) {
    final escaped = phase == RunnerPhase.reachedSanctuary;
    final title = switch (phase) {
      RunnerPhase.reachedSanctuary => 'Medreseye Sığındın!',
      RunnerPhase.caughtByBeast => '${predator.title} Yakaladı!',
      RunnerPhase.outOfTime => 'Koşu Süresi Doldu!',
      _ => 'Koşu Tamamlandı',
    };
    final subtitle = escaped
        ? 'Cehalet yırtıcılarını kapıda bıraktın. Altınların oturum sürene işlendi.'
        : 'Medrese kapısında soluklanıp kelime çözerek yeniden koşu süresi kazan.';

    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 18),
        decoration: BoxDecoration(
          color: TownTwilightPalette.hudBg,
          borderRadius: BorderRadius.circular(26),
          border: Border.all(
            color: escaped ? TownTwilightPalette.gold : TownTwilightPalette.coral,
            width: 1.6,
          ),
          boxShadow: const [
            BoxShadow(color: Color(0x99040C0F), blurRadius: 24, offset: Offset(0, 10)),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              escaped ? Icons.mosque_rounded : Icons.shield_rounded,
              size: 40,
              color: escaped ? TownTwilightPalette.gold : TownTwilightPalette.coral,
            ),
            const SizedBox(height: 8),
            Text(
              title,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 19,
                fontWeight: FontWeight.w900,
                color: TownTwilightPalette.hudText,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              subtitle,
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 12.5, color: TownTwilightPalette.hudTextMuted),
            ),
            const SizedBox(height: 12),
            Text(
              '$distanceMeters m • +${earnedBonusSeconds}s Oturum Süresi (Toplam +${totalBankedBonusSeconds}s)',
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: TownTwilightPalette.goldSoft,
              ),
            ),
            const SizedBox(height: 14),
            TactileGameButton(
              key: const Key('runner_outcome_medrese_btn'),
              expanded: true,
              color: TownTwilightPalette.emerald,
              icon: Icons.menu_book_rounded,
              label: totalBankedBonusSeconds > 0
                  ? 'Medreseye Gir (+${totalBankedBonusSeconds}s ile)'
                  : 'Medreseye Gir',
              onPressed: onEnterMedrese,
            ),
            const SizedBox(height: 8),
            TextButton(
              onPressed: onReplayRun,
              child: const Text(
                'Tekrar Koş',
                style: TextStyle(fontWeight: FontWeight.w800, color: TownTwilightPalette.goldSoft),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
