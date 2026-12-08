import 'package:flutter/material.dart';

import '../../../../core/widgets/tactile_game_button.dart';
import '../../domain/medrese_catalog.dart';
import '../../domain/medrese_library_models.dart';
import '../../world_25d/town_twilight_palette.dart';
import 'medrese_sessions_chrome.dart';

/// Top bar floating over the 3D Medrese Bookshelf without blocking canvas drags.
class MedreseLibraryTopBar extends StatelessWidget {
  const MedreseLibraryTopBar({
    super.key,
    required this.spec,
    required this.shelfTitle,
    required this.shelfIndex,
    required this.totalShelves,
    required this.earnedStars,
    required this.maxStars,
    required this.onBack,
    required this.onOpenDirectory,
  });

  final MedreseSpec spec;
  final String shelfTitle;
  final int shelfIndex;
  final int totalShelves;
  final int earnedStars;
  final int maxStars;
  final VoidCallback onBack;
  final VoidCallback onOpenDirectory;

  @override
  Widget build(BuildContext context) {
    final titleUpper = spec.shortName
        .replaceAll('i', 'İ')
        .replaceAll('ı', 'I')
        .toUpperCase();

    return Row(
      children: [
        Container(
          decoration: BoxDecoration(
            color: TownTwilightPalette.hudBg,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: TownTwilightPalette.hudBorder,
              width: 1.2,
            ),
          ),
          child: IconButton(
            onPressed: onBack,
            tooltip: 'Medreseden çık',
            padding: EdgeInsets.zero,
            constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
            icon: const Icon(
              Icons.arrow_back_rounded,
              color: TownTwilightPalette.hudText,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: GestureDetector(
            onTap: onOpenDirectory,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                color: TownTwilightPalette.hudBg,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: spec.primaryAccent.withValues(alpha: 0.72),
                  width: 1.3,
                ),
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                titleUpper,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 12.5,
                                  fontWeight: FontWeight.w900,
                                  color: TownTwilightPalette.goldSoft,
                                  letterSpacing: 0.5,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                            Text(
                              'Raf ${shelfIndex + 1}/$totalShelves',
                              style: const TextStyle(
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                color: TownTwilightPalette.gold,
                              ),
                            ),
                          ],
                        ),
                        Text(
                          '$shelfTitle • ${spec.city} (${spec.yearLabel})',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                            color: TownTwilightPalette.hudTextMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 4),
                  const Icon(
                    Icons.menu_book_rounded,
                    size: 16,
                    color: TownTwilightPalette.gold,
                  ),
                ],
              ),
            ),
          ),
        ),
        const SizedBox(width: 8),
        MedreseStarCounterPill(earned: earnedStars, maxStars: maxStars),
      ],
    );
  }
}

/// Compact vertical shelf switcher rail along the right edge of the library.
class MedreseShelfNavRail extends StatelessWidget {
  const MedreseShelfNavRail({
    super.key,
    required this.canStepPrev,
    required this.canStepNext,
    required this.onStepPrev,
    required this.onStepNext,
  });

  final bool canStepPrev;
  final bool canStepNext;
  final VoidCallback onStepPrev;
  final VoidCallback onStepNext;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: TownTwilightPalette.hudBorder, width: 1.1),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Önceki Eser Rafı',
            onPressed: canStepPrev ? onStepPrev : null,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.keyboard_arrow_up_rounded,
              color: canStepPrev
                  ? TownTwilightPalette.goldSoft
                  : TownTwilightPalette.hudBorder,
            ),
          ),
          Container(
            width: 20,
            height: 1,
            color: TownTwilightPalette.hudBorder,
          ),
          IconButton(
            tooltip: 'Sonraki Eser Rafı',
            onPressed: canStepNext ? onStepNext : null,
            visualDensity: VisualDensity.compact,
            icon: Icon(
              Icons.keyboard_arrow_down_rounded,
              color: canStepNext
                  ? TownTwilightPalette.goldSoft
                  : TownTwilightPalette.hudBorder,
            ),
          ),
        ],
      ),
    );
  }
}

/// Positioned HUD overlay builder returning the floating top bar, shelf rail
/// and bottom launch/unlock dock without wrapping the center 3D viewport.
List<Widget> buildMedreseLibraryHudOverlays({
  required EdgeInsets padding,
  required MedreseSpec spec,
  required MedreseLibraryShelfDto shelf,
  required int shelfIdx,
  required int totalShelves,
  required MedreseSessionNodeData? currentNode,
  required int quoteCount,
  required int runnerBonusSeconds,
  required int playerCoins,
  required VoidCallback onBack,
  required VoidCallback onOpenDirectory,
  required VoidCallback onStepPrev,
  required VoidCallback onStepNext,
  required VoidCallback onUnlockShelf,
  required ValueChanged<int> onQuoteCountChanged,
  required VoidCallback onStartSession,
}) =>
    [
      Positioned(
        top: padding.top + 10,
        left: 12,
        right: 12,
        child: Material(
          type: MaterialType.transparency,
          child: MedreseLibraryTopBar(
            spec: spec,
            shelfTitle: shelf.title,
            shelfIndex: shelfIdx,
            totalShelves: totalShelves,
            earnedStars: shelf.earnedStars,
            maxStars: shelf.maxStars,
            onBack: onBack,
            onOpenDirectory: onOpenDirectory,
          ),
        ),
      ),
      Positioned(
        right: 10,
        top: padding.top + 96,
        child: Material(
          type: MaterialType.transparency,
          child: MedreseShelfNavRail(
            canStepPrev: shelfIdx > 0,
            canStepNext: shelfIdx + 1 < totalShelves,
            onStepPrev: onStepPrev,
            onStepNext: onStepNext,
          ),
        ),
      ),
      Positioned(
        left: 14,
        right: 14,
        bottom: padding.bottom + 12,
        child: Material(
          type: MaterialType.transparency,
          child: !shelf.unlocked
              ? MedreseLockedShelfDock(
                  shelf: shelf,
                  playerCoins: playerCoins,
                  onUnlock: onUnlockShelf,
                )
              : (currentNode == null
                  ? const SizedBox.shrink()
                  : MedreseSessionLaunchDock(
                      spec: spec,
                      currentNode: currentNode,
                      quoteCount: quoteCount,
                      runnerBonusSeconds: runnerBonusSeconds,
                      onQuoteCountChanged: onQuoteCountChanged,
                      onStart: onStartSession,
                    )),
        ),
      ),
    ];

/// Bottom unlock dock displayed when a locked Eser shelf is centered.
class MedreseLockedShelfDock extends StatelessWidget {
  const MedreseLockedShelfDock({
    super.key,
    required this.shelf,
    required this.playerCoins,
    required this.onUnlock,
  });

  final MedreseLibraryShelfDto shelf;
  final int playerCoins;
  final VoidCallback onUnlock;

  @override
  Widget build(BuildContext context) {
    final canAfford = playerCoins >= shelf.price;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: TownTwilightPalette.gold.withValues(alpha: 0.55),
          width: 1.4,
        ),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            '${shelf.medreseName} • ${shelf.title} Rafı Kilitli',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w900,
              color: TownTwilightPalette.hudText,
            ),
          ),
          const SizedBox(height: 8),
          TactileGameButton(
            expanded: true,
            compact: true,
            color: canAfford ? TownTwilightPalette.gold : TownTwilightPalette.coral,
            icon: Icons.lock_open_rounded,
            label: '${shelf.price} Akçe ile Eseri Aç',
            onPressed: onUnlock,
          ),
        ],
      ),
    );
  }
}
