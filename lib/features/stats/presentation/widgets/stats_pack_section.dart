import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/modern_popup_dialog.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/repositories/level_repository.dart';
import '../../../lobby/domain/medrese_catalog.dart';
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
  });

  final List<QuotePack> packs;
  final LevelRepository levelRepo;
  final PlayerProgress progress;
  final VoidCallback onLockedPackTap;
  final bool isPlusActive;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    if (packs.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text('Eser İlerlemesi', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        for (var i = 0; i < packs.length; i++) ...[
          _PackProgressTile(
            pack: packs[i],
            spec: MedreseCatalog.forPack(packs[i], index: i),
            packLevels: levelRepo.levelsInPack(packs[i].id),
            completedLevelIds: progress.completedLevelIds,
            unlocked: isPlusActive || progress.unlockedPackIds.contains(packs[i].id),
            palette: palette,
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
    required this.onTap,
  });

  final QuotePack pack;
  final MedreseSpec spec;
  final List<PuzzleLevel> packLevels;
  final Set<int> completedLevelIds;
  final bool unlocked;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = packLevels.length;
    final done =
        packLevels.where((l) => completedLevelIds.contains(l.id)).length;
    final ratio = total == 0 ? 0.0 : done / total;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (!unlocked) ...[
                  Icon(Icons.lock_rounded, size: 15, color: palette.warm),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(spec.name, style: theme.textTheme.titleMedium),
                ),
                Text(
                  unlocked ? '$done / $total' : '${pack.price} puan',
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: unlocked
                        ? (done == total && total > 0
                            ? palette.accent
                            : palette.inkMuted)
                        : palette.warm,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 18,
                  color: palette.inkMuted,
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(pack.subtitle, style: theme.textTheme.bodyMedium),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(999),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: palette.surfaceMuted,
                valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
