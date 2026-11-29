import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/shop_item.dart';
import '../../../puzzle/presentation/widgets/daily_quests_sheet.dart';
import '../../../puzzle/state/daily_quest_model.dart';
import '../../../stats/presentation/widgets/player_avatar_widget.dart';

class LobbyTopBar extends StatelessWidget {
  const LobbyTopBar({
    super.key,
    required this.progress,
    required this.todayKey,
    required this.onOpenAtelier,
  });

  final PlayerProgress progress;
  final String todayKey;
  final VoidCallback onOpenAtelier;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final quests = DailyQuestItem.fromProgress(progress, todayKey);
    final completedQuests = quests.where((q) => q.isCompleted).length;

    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: palette.inkOutline, width: 1.4),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset('assets/icon/app_icon.png', fit: BoxFit.cover),
        ),
        const SizedBox(width: 8),
        const CuhelaTileLogo(tileSize: 23, compact: true),
        const Spacer(),
        if (progress.streakFreezeCount > 0) ...[
          _FreezeBadge(count: progress.streakFreezeCount, palette: palette),
          const SizedBox(width: 6),
        ],
        _QuestsChip(
          completed: completedQuests,
          total: quests.length,
          palette: palette,
          onTap: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            backgroundColor: Colors.transparent,
            builder: (_) => DailyQuestsSheet(quests: quests),
          ),
        ),
        const SizedBox(width: 6),
        _StoreCoinsChip(
          coins: progress.coins,
          palette: palette,
          onTap: onOpenAtelier,
        ),
      ],
    );
  }
}

class LobbyPlayerGreetingRow extends StatelessWidget {
  const LobbyPlayerGreetingRow({
    super.key,
    required this.nickname,
    required this.progress,
    required this.seal,
  });

  final String nickname;
  final PlayerProgress progress;
  final SealBadgeSpec seal;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        PlayerAvatarWidget(
          nickname: nickname,
          progress: progress,
          size: 28,
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            'Hoş geldin, $nickname',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 13.5,
              fontWeight: FontWeight.w800,
              color: palette.inkOutline,
            ),
          ),
        ),
        const SizedBox(width: 8),
        _SealChip(seal: seal, palette: palette),
      ],
    );
  }
}

class LobbyQuickShortcutTile extends StatelessWidget {
  const LobbyQuickShortcutTile({
    super.key,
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
    final palette = context.palette;
    final theme = Theme.of(context);
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(18),
      child: GameTactileCard(
        padding: const EdgeInsets.all(14),
        borderRadius: 18,
        elevationDepth: 2.5,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: palette.accentSoft,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 20, color: palette.accent),
            ),
            const SizedBox(height: 10),
            Text(title, style: theme.textTheme.titleMedium),
            const SizedBox(height: 2),
            Text(
              subtitle,
              style: theme.textTheme.bodyMedium?.copyWith(fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

class _SealChip extends StatelessWidget {
  const _SealChip({required this.seal, required this.palette});

  final SealBadgeSpec seal;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 3),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.inkOutline, width: 1.2),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(seal.icon, size: 13, color: seal.color),
          const SizedBox(width: 4),
          Text(
            seal.title,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _FreezeBadge extends StatelessWidget {
  const _FreezeBadge({required this.count, required this.palette});

  final int count;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.inkOutline, width: 1.3),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.ac_unit_rounded, size: 14, color: Color(0xFF3E89C4)),
          const SizedBox(width: 3),
          Text(
            '$count',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: palette.ink,
            ),
          ),
        ],
      ),
    );
  }
}

class _QuestsChip extends StatelessWidget {
  const _QuestsChip({
    required this.completed,
    required this.total,
    required this.palette,
    required this.onTap,
  });

  final int completed;
  final int total;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final allDone = completed == total;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: allDone ? palette.accent : palette.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.inkOutline, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.flag_rounded,
              size: 13,
              color: allDone ? Colors.white : palette.accent,
            ),
            const SizedBox(width: 4),
            Text(
              '$completed/$total',
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w800,
                color: allDone ? Colors.white : palette.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StoreCoinsChip extends StatelessWidget {
  const _StoreCoinsChip({
    required this.coins,
    required this.palette,
    required this.onTap,
  });

  final int coins;
  final AppPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(999),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
        decoration: BoxDecoration(
          color: palette.surface,
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.inkOutline, width: 1.3),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.toll_rounded, size: 15, color: palette.warm),
            const SizedBox(width: 4),
            Text(
              '$coins',
              style: TextStyle(
                fontSize: 12.5,
                fontWeight: FontWeight.w900,
                color: palette.ink,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
