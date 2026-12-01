import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/repositories/level_repository.dart';

class DailyChallengeHeroCard extends StatelessWidget {
  const DailyChallengeHeroCard({
    super.key,
    required this.todayDone,
    required this.todayScore,
    required this.streakDays,
    required this.onStart,
  });

  final bool todayDone;
  final int? todayScore;
  final int streakDays;
  final VoidCallback onStart;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return GameTactileCard(
      padding: const EdgeInsets.all(18),
      color: palette.surface,
      borderColor: palette.inkOutline,
      borderRadius: 22,
      elevationDepth: 3.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _HeroHeaderRow(streakDays: streakDays, palette: palette),
          const SizedBox(height: 10),
          Text(
            todayDone && todayScore != null
                ? 'Bugünkü Skor: $todayScore / 27'
                : '27 Harf, 27 Soru: Kaçını Bileceksin?',
            style: TextStyle(
              fontSize: 18.5,
              fontWeight: FontWeight.w900,
              color: palette.ink,
              height: 1.2,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            todayDone
                ? 'Günlük serini korudun. Skorunu yükseltmek için yeniden yarışabilirsin.'
                : 'Her harfte süreli bir lügat sorusu — pas geç, 2. turda yakala!',
            style: TextStyle(
              fontSize: 12.5,
              color: palette.inkMuted,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),
          TactileGameButton(
            color: palette.coral,
            foregroundColor: Colors.white,
            compact: true,
            icon: todayDone ? Icons.replay_rounded : Icons.play_arrow_rounded,
            label: todayDone ? 'Yeniden Yarış' : '27 Soruya Başla',
            onPressed: onStart,
          ),
        ],
      ),
    );
  }
}

class _HeroHeaderRow extends StatelessWidget {
  const _HeroHeaderRow({required this.streakDays, required this.palette});

  final int streakDays;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Flexible(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: palette.accentSoft,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.accent.withValues(alpha: 0.45)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.donut_large_rounded, size: 13, color: palette.accent),
                const SizedBox(width: 5),
                Flexible(
                  child: Text(
                    'GÜNÜN MEYDAN OKUMASI • 27 SORU',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.5,
                      color: palette.accent,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if (streakDays > 0) ...[
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: palette.warmSoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              children: [
                Icon(
                  Icons.local_fire_department_rounded,
                  size: 14,
                  color: palette.coral,
                ),
                const SizedBox(width: 3),
                Text(
                  '$streakDays gün',
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                    color: palette.ink,
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class ActiveBookSessionCard extends StatelessWidget {
  const ActiveBookSessionCard({
    super.key,
    required this.pack,
    required this.doneCount,
    required this.totalCount,
    required this.quoteCount,
    required this.onQuoteCountChanged,
    required this.onStartSession,
  });

  final QuotePack pack;
  final int doneCount;
  final int totalCount;
  final int quoteCount;
  final void Function(int count) onQuoteCountChanged;
  final VoidCallback onStartSession;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);

    return GameTactileCard(
      padding: const EdgeInsets.all(18),
      borderColor: palette.inkOutline,
      borderRadius: 22,
      elevationDepth: 3.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Flexible(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                  decoration: BoxDecoration(
                    color: palette.warmSoft,
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'AKTİF RİSALE ESERİ',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.6,
                      color: palette.coral,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Text(
                '$doneCount / $totalCount vecize',
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w800,
                  color: palette.accent,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Text(pack.title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 3),
          Text(
            pack.subtitle,
            style: theme.textTheme.bodyMedium?.copyWith(fontSize: 13),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: totalCount == 0 ? 0 : doneCount / totalCount,
              minHeight: 7,
              backgroundColor: palette.surfaceMuted,
              valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
            ),
          ),
          const SizedBox(height: 14),
          _QuoteCountSelectorRow(
            quoteCount: quoteCount,
            onQuoteCountChanged: onQuoteCountChanged,
          ),
          const SizedBox(height: 14),
          TactileGameButton(
            expanded: true,
            color: palette.accent,
            icon: Icons.play_arrow_rounded,
            label: 'Oturumu Başlat ($quoteCount Vecize)',
            onPressed: onStartSession,
          ),
        ],
      ),
    );
  }
}

class _QuoteCountSelectorRow extends StatelessWidget {
  const _QuoteCountSelectorRow({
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
