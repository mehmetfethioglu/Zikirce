import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/repositories/level_repository.dart';
import '../../../lobby/domain/medrese_catalog.dart';
import '../../../lobby/world_25d/town_twilight_palette.dart';
import '../../../puzzle/presentation/screens/quote_share_studio_screen.dart';
import '../../../session/presentation/screens/session_screen.dart';
import 'level_browser_sheet.dart';

class StatsPackSection extends StatelessWidget {
  const StatsPackSection({
    super.key,
    required this.packs,
    required this.levelRepo,
    required this.progress,
    required this.onLockedPackTap,
    this.isPlusActive = false,
    this.twilightStyle = false,
  });

  final List<QuotePack> packs;
  final LevelRepository levelRepo;
  final PlayerProgress progress;
  final VoidCallback onLockedPackTap;
  final bool isPlusActive;
  final bool twilightStyle;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    if (packs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (!twilightStyle) const SizedBox(height: 24),
        Text(
          'Eser İlerlemesi',
          style: twilightStyle
              ? const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: TownTwilightPalette.hudText,
                )
              : theme.textTheme.titleLarge,
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < packs.length; i++) ...[
          _PackProgressTile(
            pack: packs[i],
            spec: MedreseCatalog.forPack(packs[i], index: i),
            packLevels: levelRepo.levelsInPack(packs[i].id),
            completedLevelIds: progress.completedLevelIds,
            unlocked: isPlusActive || progress.unlockedPackIds.contains(packs[i].id),
            palette: palette,
            twilightStyle: twilightStyle,
            onTap: () => _openPackBrowser(context, packs[i]),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }

  void _openPackBrowser(BuildContext context, QuotePack pack) {
    if (!isPlusActive && !progress.unlockedPackIds.contains(pack.id)) {
      onLockedPackTap();
      return;
    }
    final levelsInPack = levelRepo.levelsInPack(pack.id);
    showModernPopup<void>(
      context: context,
      builder: (_) => LevelBrowserSheet(
        pack: pack,
        packLevels: levelsInPack,
        completedLevelIds: progress.completedLevelIds,
        onSelectLevel: (levelId) {
          final lvl = levelRepo.getLevel(levelId);
          final solved = progress.completedLevelIds.contains(levelId);
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => solved
                  ? QuoteShareStudioScreen(level: lvl)
                  : SessionScreen(
                      packId: pack.id,
                      quoteCount: progress.selectedSessionQuoteCount,
                      anchorQuoteId: levelId,
                    ),
            ),
          );
        },
      ),
    );
  }
}

class _PackProgressTile extends StatelessWidget {
  const _PackProgressTile({
    required this.pack,
    required this.spec,
    required this.packLevels,
    required this.completedLevelIds,
    required this.unlocked,
    required this.palette,
    required this.twilightStyle,
    required this.onTap,
  });

  final QuotePack pack;
  final MedreseSpec spec;
  final List<PuzzleLevel> packLevels;
  final Set<int> completedLevelIds;
  final bool unlocked;
  final AppPalette palette;
  final bool twilightStyle;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = packLevels.length;
    final done =
        packLevels.where((l) => completedLevelIds.contains(l.id)).length;
    final ratio = total == 0 ? 0.0 : done / total;
    final cardBg = twilightStyle ? TownTwilightPalette.hudBg : palette.surface;
    final borderColor = twilightStyle
        ? spec.primaryAccent.withValues(alpha: 0.6)
        : palette.border;
    final titleColor = twilightStyle ? TownTwilightPalette.hudText : palette.ink;
    final subColor = twilightStyle ? TownTwilightPalette.hudTextMuted : palette.inkMuted;
    final countColor = unlocked
        ? (done == total && total > 0
            ? (twilightStyle ? TownTwilightPalette.emeraldGlow : palette.accent)
            : subColor)
        : (twilightStyle ? TownTwilightPalette.gold : palette.warm);

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: cardBg,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: borderColor, width: twilightStyle ? 1.3 : 1.0),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!unlocked) ...[
                  Icon(
                    Icons.lock_rounded,
                    size: 15,
                    color: twilightStyle ? TownTwilightPalette.gold : palette.warm,
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    twilightStyle ? '${spec.name} • ${pack.title}' : spec.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: (theme.textTheme.titleMedium ?? const TextStyle())
                        .copyWith(color: titleColor, fontWeight: FontWeight.w800),
                  ),
                ),
                Text(
                  unlocked ? '$done / $total' : '${pack.price} puan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w800,
                    color: countColor,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.chevron_right_rounded, size: 18, color: subColor),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              pack.subtitle,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: (theme.textTheme.bodyMedium ?? const TextStyle())
                  .copyWith(color: subColor, fontSize: 12.5),
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor:
                    twilightStyle ? TownTwilightPalette.courtyardTop : palette.surfaceMuted,
                valueColor: AlwaysStoppedAnimation<Color>(
                  twilightStyle ? TownTwilightPalette.gold : palette.accent,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
