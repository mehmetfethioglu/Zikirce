import 'package:flutter/material.dart';

import '../../../../data/models/player_progress.dart';
import '../../../lobby/world_25d/town_twilight_palette.dart';
import '../../../progress/state/retention_engine.dart';

/// Compact league summary strip + Word Chest, Solved Quotes, Store and Plus
/// shortcuts harmonized with Twilight Petroleum-Glass styling.
class ProfileCollectionSection extends StatelessWidget {
  const ProfileCollectionSection({
    super.key,
    required this.progress,
    required this.solvedCount,
    required this.discoveredWordsCount,
    required this.isPlusActive,
    required this.onOpenQuotes,
    required this.onOpenWordChest,
    required this.onOpenAtelier,
    required this.onOpenPlus,
    required this.onOpenLeaderboard,
  });

  final PlayerProgress progress;
  final int solvedCount;
  final int discoveredWordsCount;
  final bool isPlusActive;
  final VoidCallback onOpenQuotes;
  final VoidCallback onOpenWordChest;
  final VoidCallback onOpenAtelier;
  final VoidCallback onOpenPlus;
  final VoidCallback onOpenLeaderboard;

  @override
  Widget build(BuildContext context) {
    final league = RetentionEngine.leagueFor(progress);

    return Column(
      children: [
        InkWell(
          onTap: onOpenLeaderboard,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            decoration: BoxDecoration(
              color: TownTwilightPalette.hudBg,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: TownTwilightPalette.gold.withValues(alpha: 0.55),
                width: 1.3,
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.leaderboard_rounded,
                  size: 19,
                  color: TownTwilightPalette.gold,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    'Haftalık Lig • ${league.leagueName}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w800,
                      color: TownTwilightPalette.hudText,
                    ),
                  ),
                ),
                const Text(
                  'Sıralamayı Gör →',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w900,
                    color: TownTwilightPalette.goldSoft,
                  ),
                ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _TwilightActionTile(
                icon: Icons.format_quote_rounded,
                title: 'Açılan Vecizeler',
                subtitle: '$solvedCount söz',
                onTap: onOpenQuotes,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _TwilightActionTile(
                icon: Icons.inventory_2_outlined,
                title: 'Kelime Sandığım',
                subtitle: '$discoveredWordsCount kelime',
                onTap: onOpenWordChest,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onOpenAtelier,
                style: OutlinedButton.styleFrom(
                  foregroundColor: TownTwilightPalette.hudText,
                  side: const BorderSide(color: TownTwilightPalette.hudBorder),
                ),
                icon: const Icon(Icons.storefront_outlined, size: 17),
                label: const Text('Atölye & Mağaza'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onOpenPlus,
                style: OutlinedButton.styleFrom(
                  foregroundColor: TownTwilightPalette.goldSoft,
                  side: const BorderSide(
                    color: TownTwilightPalette.gold,
                    width: 1.3,
                  ),
                ),
                icon: const Icon(Icons.workspace_premium_rounded, size: 17),
                label: Text(isPlusActive ? 'Plus Aktif' : 'Cühela Plus'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TwilightActionTile extends StatelessWidget {
  const _TwilightActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: TownTwilightPalette.hudBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: TownTwilightPalette.hudBorder, width: 1.2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: TownTwilightPalette.emeraldGlow),
            const SizedBox(height: 8),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w800,
                color: TownTwilightPalette.hudText,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              subtitle,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: TownTwilightPalette.hudTextMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
