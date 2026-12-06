import 'package:flutter/material.dart';

import '../../../core/widgets/modern_popup_dialog.dart';
import '../../../data/models/player_progress.dart';
import '../../../data/models/puzzle_level.dart';
import '../../lobby/domain/medrese_catalog.dart';
import '../../lobby/world_25d/town_twilight_palette.dart';

/// Displays all 23 historical Medrese stages in a clean scrollable directory popup
/// after retiring the 2.5D Sanliurfa overview map.
Future<void> showMedreseDirectorySheet({
  required BuildContext context,
  required List<QuotePack> packs,
  required PlayerProgress progress,
  required bool isPlusActive,
  required List<PuzzleLevel> Function(String packId) levelsForPack,
  required void Function(QuotePack pack, MedreseSpec spec, bool unlocked) onSelect,
}) {
  return showModernPopup<void>(
    context: context,
    maxWidth: 420,
    builder: (ctx) => _MedreseDirectoryCard(
      packs: packs,
      progress: progress,
      isPlusActive: isPlusActive,
      levelsForPack: levelsForPack,
      onSelect: (pack, spec, unlocked) {
        Navigator.of(ctx).pop();
        onSelect(pack, spec, unlocked);
      },
    ),
  );
}

class _MedreseDirectoryCard extends StatelessWidget {
  const _MedreseDirectoryCard({
    required this.packs,
    required this.progress,
    required this.isPlusActive,
    required this.levelsForPack,
    required this.onSelect,
  });

  final List<QuotePack> packs;
  final PlayerProgress progress;
  final bool isPlusActive;
  final List<PuzzleLevel> Function(String packId) levelsForPack;
  final void Function(QuotePack pack, MedreseSpec spec, bool unlocked) onSelect;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: TownTwilightPalette.gold, width: 1.5),
      ),
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            children: [
              const Icon(Icons.mosque_rounded, color: TownTwilightPalette.gold, size: 20),
              const SizedBox(width: 8),
              const Expanded(
                child: Text(
                  'Medrese Menzilleri (23 Eser)',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: TownTwilightPalette.hudText,
                  ),
                ),
              ),
              IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded, color: TownTwilightPalette.hudTextMuted),
                visualDensity: VisualDensity.compact,
              ),
            ],
          ),
          const SizedBox(height: 8),
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              itemCount: packs.length,
              separatorBuilder: (_, _) => const SizedBox(height: 8),
              itemBuilder: (_, index) {
                final pack = packs[index];
                final spec = MedreseCatalog.forPack(pack, index: index);
                final unlocked = isPlusActive || progress.unlockedPackIds.contains(pack.id);
                final levels = levelsForPack(pack.id);
                final solved = levels
                    .where((l) => progress.completedLevelIds.contains(l.id))
                    .length;
                final isSelected = pack.id == progress.selectedPackId;

                return InkWell(
                  key: Key('medrese_dir_${pack.id}'),
                  borderRadius: BorderRadius.circular(16),
                  onTap: () => onSelect(pack, spec, unlocked),
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? TownTwilightPalette.emerald.withValues(alpha: 0.28)
                          : TownTwilightPalette.hudSurface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: isSelected
                            ? TownTwilightPalette.gold
                            : TownTwilightPalette.hudBorder,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: unlocked
                                ? TownTwilightPalette.gold.withValues(alpha: 0.2)
                                : TownTwilightPalette.courtyardTop,
                          ),
                          child: Icon(
                            unlocked ? Icons.menu_book_rounded : Icons.lock_rounded,
                            size: 17,
                            color: unlocked
                                ? TownTwilightPalette.gold
                                : TownTwilightPalette.hudTextMuted,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                spec.name,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w900,
                                  color: TownTwilightPalette.hudText,
                                ),
                              ),
                              Text(
                                '${pack.title} • ${spec.city} • $solved/${levels.length}',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: const TextStyle(
                                  fontSize: 11.5,
                                  color: TownTwilightPalette.hudTextMuted,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 6),
                        Text(
                          unlocked ? 'Gir' : '${pack.price} Akçe',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w900,
                            color: unlocked
                                ? TownTwilightPalette.emeraldGlow
                                : TownTwilightPalette.goldSoft,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
