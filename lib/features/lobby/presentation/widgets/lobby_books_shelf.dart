import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/repositories/level_repository.dart';

class QuoteCountSelectorRow extends StatelessWidget {
  const QuoteCountSelectorRow({
    super.key,
    required this.quoteCount,
    required this.onQuoteCountChanged,
  });

  final int quoteCount;
  final void Function(int count) onQuoteCountChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Wrap(
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 6,
      runSpacing: 6,
      children: [
        Text(
          'Oturum:',
          style: TextStyle(
            fontSize: 12.5,
            fontWeight: FontWeight.w800,
            color: palette.inkMuted,
          ),
        ),
        for (final count in const [3, 4, 5, 6])
          _QuoteCountTile(
            count: count,
            selected: quoteCount == count,
            palette: palette,
            onTap: () => onQuoteCountChanged(count),
          ),
        Text(
          'vecize',
          style: TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w600,
            color: palette.inkMuted,
          ),
        ),
      ],
    );
  }
}

class _QuoteCountTile extends StatelessWidget {
  const _QuoteCountTile({
    required this.count,
    required this.selected,
    required this.palette,
    required this.onTap,
  });

  final int count;
  final bool selected;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 120),
        width: 34,
        height: 34,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? palette.arenaGold : palette.surfaceMuted,
          borderRadius: BorderRadius.circular(11),
          border: Border.all(
            color: selected ? palette.inkOutline : palette.border,
            width: 1.5,
          ),
          boxShadow: selected
              ? [
                  BoxShadow(
                    color: palette.inkOutline,
                    offset: const Offset(0, 2),
                    blurRadius: 0,
                  ),
                ]
              : null,
        ),
        child: Text(
          '$count',
          style: TextStyle(
            fontSize: 13.5,
            fontWeight: FontWeight.w900,
            color: selected ? palette.inkOutline : palette.inkMuted,
          ),
        ),
      ),
    );
  }
}

class KulliyatBooksShelf extends StatelessWidget {
  const KulliyatBooksShelf({
    super.key,
    required this.packs,
    required this.progress,
    required this.levelRepo,
    required this.onSelectPack,
    required this.onOpenAtelier,
  });

  final List<QuotePack> packs;
  final PlayerProgress progress;
  final LevelRepository levelRepo;
  final void Function(String packId) onSelectPack;
  final VoidCallback onOpenAtelier;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text('Risale-i Nur Külliyatı', style: theme.textTheme.titleLarge),
            const Spacer(),
            TextButton(onPressed: onOpenAtelier, child: const Text('Mağaza')),
          ],
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: 132,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: packs.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final pack = packs[index];
              final unlocked = progress.unlockedPackIds.contains(pack.id);
              final isSelected = progress.selectedPackId == pack.id;
              final lvls = levelRepo.levelsInPack(pack.id);
              final done = lvls
                  .where((l) => progress.completedLevelIds.contains(l.id))
                  .length;
              return _BookPackTile(
                pack: pack,
                unlocked: unlocked,
                selected: isSelected,
                doneCount: done,
                totalCount: lvls.length,
                palette: palette,
                onTap: unlocked ? () => onSelectPack(pack.id) : onOpenAtelier,
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BookPackTile extends StatelessWidget {
  const _BookPackTile({
    required this.pack,
    required this.unlocked,
    required this.selected,
    required this.doneCount,
    required this.totalCount,
    required this.palette,
    required this.onTap,
  });

  final QuotePack pack;
  final bool unlocked;
  final bool selected;
  final int doneCount;
  final int totalCount;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final borderColor = selected ? palette.inkOutline : palette.border;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        width: 168,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? palette.accentSoft : palette.surface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: borderColor,
            width: selected ? 1.7 : 1.3,
          ),
          boxShadow: [
            BoxShadow(
              color: borderColor.withValues(alpha: 0.65),
              offset: const Offset(0, 2.5),
              blurRadius: 0,
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  unlocked ? Icons.auto_stories_rounded : Icons.lock_rounded,
                  size: 16,
                  color: unlocked
                      ? (selected ? palette.accent : palette.ink)
                      : palette.coral,
                ),
                const Spacer(),
                Text(
                  unlocked ? '$doneCount/$totalCount' : '${pack.price} puan',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    color: unlocked ? palette.accent : palette.coral,
                  ),
                ),
              ],
            ),
            const Spacer(),
            Text(
              pack.title,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: palette.ink,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              '$totalCount vecize',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(fontSize: 11.5, color: palette.inkMuted),
            ),
          ],
        ),
      ),
    );
  }
}
