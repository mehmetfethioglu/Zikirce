import 'package:flutter/material.dart';

import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/medrese_catalog.dart';
import '../../world_25d/town_twilight_palette.dart';

/// Star counter pill and bottom launch dock
/// for [MedreseSessionsScreen], harmonized with Yol A petroleum-glass & gold.
class MedreseStarCounterPill extends StatelessWidget {
  const MedreseStarCounterPill({
    super.key,
    required this.earned,
    required this.maxStars,
  });

  final int earned;
  final int maxStars;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudSurface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: TownTwilightPalette.gold.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x55081418),
            offset: Offset(0, 3),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star_rounded, size: 20, color: TownTwilightPalette.gold),
          const SizedBox(width: 6),
          Text(
            '$earned',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: TownTwilightPalette.goldSoft,
            ),
          ),
          Text(
            ' / $maxStars',
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: TownTwilightPalette.hudTextMuted,
            ),
          ),
        ],
      ),
    );
  }
}

class MedreseSessionLaunchDock extends StatelessWidget {
  const MedreseSessionLaunchDock({
    super.key,
    required this.spec,
    required this.currentNode,
    required this.quoteCount,
    this.runnerBonusSeconds = 0,
    required this.onQuoteCountChanged,
    required this.onStart,
  });

  final MedreseSpec spec;
  final MedreseSessionNodeData currentNode;
  final int quoteCount;
  final int runnerBonusSeconds;
  final ValueChanged<int> onQuoteCountChanged;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: TownTwilightPalette.gold.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66081418),
            offset: Offset(0, 5),
            blurRadius: 14,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (runnerBonusSeconds > 0) ...[
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: TownTwilightPalette.gold.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: TownTwilightPalette.gold.withValues(alpha: 0.5)),
              ),
              child: Text(
                '+$runnerBonusSeconds sn Koşu Oturum Bonusu Hazır',
                style: const TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w800,
                  color: TownTwilightPalette.goldSoft,
                ),
              ),
            ),
            const SizedBox(height: 6),
          ],
          Row(
            children: [
              Expanded(
                child: Text(
                  spec.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13.5,
                    fontWeight: FontWeight.w900,
                    color: TownTwilightPalette.hudText,
                  ),
                ),
              ),
              for (final count in const [3, 4, 5, 6])
                Padding(
                  padding: const EdgeInsets.only(left: 4),
                  child: GestureDetector(
                    onTap: () => onQuoteCountChanged(count),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: quoteCount == count
                            ? TownTwilightPalette.emerald
                            : TownTwilightPalette.courtyardTop,
                        borderRadius: BorderRadius.circular(8),
                        border: Border.all(
                          color: quoteCount == count
                              ? TownTwilightPalette.emeraldGlow
                              : TownTwilightPalette.hudBorder,
                          width: 1.0,
                        ),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w900,
                          color: quoteCount == count
                              ? Colors.white
                              : TownTwilightPalette.hudTextMuted,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          TactileGameButton(
            expanded: true,
            compact: true,
            color: TownTwilightPalette.emerald,
            icon: Icons.play_arrow_rounded,
            label: 'Oturum #${currentNode.sessionNumber} Başlat ($quoteCount Vecize)',
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}
