import 'package:flutter/material.dart';

import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../domain/medrese_catalog.dart';
import '../../world_25d/town_twilight_palette.dart';

/// Shows a Yol A petroleum-glass modal sheet when tapping a locked historical Medrese.
Future<void> showLockedMedreseSheet({
  required BuildContext context,
  required QuotePack pack,
  required MedreseSpec spec,
  required int playerCoins,
  required int quoteCount,
  required Future<bool> Function() onPurchase,
  required VoidCallback onOpenAtelier,
}) {
  final canAfford = playerCoins >= pack.price;

  return showModernPopup<void>(
    context: context,
    builder: (ctx) => Container(
      padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: TownTwilightPalette.gold, width: 1.5),
        boxShadow: const [
          BoxShadow(
            color: Color(0x77071215),
            offset: Offset(0, 10),
            blurRadius: 24,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Align(
            alignment: Alignment.centerRight,
            child: IconButton(
              onPressed: () => Navigator.of(ctx).pop(),
              icon: const Icon(
                Icons.close_rounded,
                color: TownTwilightPalette.hudTextMuted,
              ),
              visualDensity: VisualDensity.compact,
            ),
          ),
          _LockedMedreseEmblem(accent: spec.primaryAccent),
          const SizedBox(height: 10),
          Text(
            spec.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.w900,
              color: TownTwilightPalette.hudText,
            ),
          ),
          const SizedBox(height: 3),
          Text(
            '${spec.city} • ${spec.yearLabel} • ${spec.eraLabel}',
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w800,
              color: TownTwilightPalette.gold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${spec.description} ($quoteCount vecize)',
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 13,
              color: TownTwilightPalette.hudTextMuted,
            ),
          ),
          const SizedBox(height: 16),
          TactileGameButton(
            expanded: true,
            color: canAfford ? TownTwilightPalette.emerald : TownTwilightPalette.coral,
            icon: canAfford ? Icons.lock_open_rounded : Icons.storefront_rounded,
            label: canAfford
                ? '${pack.price} Akçe ile Medreseyi Aç'
                : 'Atölyede İncele (${pack.price} Akçe)',
            onPressed: () async {
              if (canAfford) {
                final ok = await onPurchase();
                if (ok && ctx.mounted) Navigator.of(ctx).pop();
              } else {
                Navigator.of(ctx).pop();
                onOpenAtelier();
              }
            },
          ),
        ],
      ),
    ),
  );
}

class _LockedMedreseEmblem extends StatelessWidget {
  const _LockedMedreseEmblem({required this.accent});

  final Color accent;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 96,
      height: 96,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            TownTwilightPalette.gold.withValues(alpha: 0.28),
            accent.withValues(alpha: 0.24),
            TownTwilightPalette.courtyardTop,
          ],
          stops: const [0.0, 0.58, 1.0],
        ),
        border: Border.all(
          color: TownTwilightPalette.gold.withValues(alpha: 0.72),
          width: 1.6,
        ),
        boxShadow: [
          BoxShadow(
            color: TownTwilightPalette.gold.withValues(alpha: 0.24),
            blurRadius: 18,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          const Icon(
            Icons.mosque_rounded,
            size: 46,
            color: TownTwilightPalette.goldSoft,
          ),
          Positioned(
            right: 12,
            bottom: 12,
            child: Container(
              width: 26,
              height: 26,
              decoration: BoxDecoration(
                color: TownTwilightPalette.hudSurface,
                shape: BoxShape.circle,
                border: Border.all(color: TownTwilightPalette.gold, width: 1.2),
              ),
              child: const Icon(
                Icons.lock_rounded,
                size: 14,
                color: TownTwilightPalette.gold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
