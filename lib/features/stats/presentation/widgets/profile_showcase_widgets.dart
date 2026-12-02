import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../data/models/player_progress.dart';
import '../../state/profile_achievements.dart';
import 'player_avatar_widget.dart';

class ProfileRankHeroCard extends StatelessWidget {
  const ProfileRankHeroCard({
    super.key,
    required this.nickname,
    required this.progress,
    required this.rank,
    required this.isPlusActive,
    required this.onAvatarTap,
    required this.onOpenSettings,
    this.onBack,
  });

  final String nickname;
  final PlayerProgress progress;
  final PlayerRankSummary rank;
  final bool isPlusActive;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenSettings;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return CurvedArenaHeader(
      padding: const EdgeInsets.fromLTRB(18, 14, 18, 28),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (onBack != null) ...[
            IconButton(
              onPressed: onBack,
              tooltip: 'Geri dön',
              icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
              style: IconButton.styleFrom(
                backgroundColor: Colors.black.withValues(alpha: 0.16),
                padding: const EdgeInsets.all(8),
              ),
            ),
            const SizedBox(height: 8),
          ],
          GameTactileCard(
            padding: const EdgeInsets.all(16),
            borderColor: palette.inkOutline,
            borderRadius: 22,
            elevationDepth: 3.5,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _RankProfileHeaderRow(
                  nickname: nickname,
                  progress: progress,
                  rank: rank,
                  isPlusActive: isPlusActive,
                  onAvatarTap: onAvatarTap,
                  onOpenSettings: onOpenSettings,
                ),
                const SizedBox(height: 14),
                ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: rank.progressRatio,
                    minHeight: 7,
                    backgroundColor: palette.surfaceMuted,
                    valueColor: AlwaysStoppedAnimation<Color>(palette.accent),
                  ),
                ),
                const SizedBox(height: 14),
                _RankMetricsRow(progress: progress, rank: rank),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RankProfileHeaderRow extends StatelessWidget {
  const _RankProfileHeaderRow({
    required this.nickname,
    required this.progress,
    required this.rank,
    required this.isPlusActive,
    required this.onAvatarTap,
    required this.onOpenSettings,
  });

  final String nickname;
  final PlayerProgress progress;
  final PlayerRankSummary rank;
  final bool isPlusActive;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        PlayerAvatarWidget(
          nickname: nickname,
          progress: progress,
          size: 60,
          editable: true,
          isPlusActive: isPlusActive,
          onTap: onAvatarTap,
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Flexible(
                    child: Text(
                      nickname,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                        color: palette.ink,
                      ),
                    ),
                  ),
                  if (isPlusActive) ...[
                    const SizedBox(width: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                      decoration: BoxDecoration(
                        color: palette.coral,
                        borderRadius: BorderRadius.circular(999),
                      ),
                      child: const Text(
                        'PLUS',
                        style: TextStyle(
                          fontSize: 9.5,
                          fontWeight: FontWeight.w900,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 2),
              Text(
                '${rank.rankTitle} • Sv. ${rank.levelNumber} • ${rank.nextRankTitle == null ? "Zirve!" : "${rank.starsNeeded} ★ sonra ${rank.nextRankTitle}"}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
        ),
        GameKeycapButton(
          onPressed: onOpenSettings,
          icon: Icons.settings_outlined,
          tooltip: 'Ayarlar',
          size: 40,
        ),
      ],
    );
  }
}

class _RankMetricsRow extends StatelessWidget {
  const _RankMetricsRow({required this.progress, required this.rank});

  final PlayerProgress progress;
  final PlayerRankSummary rank;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        _MiniMetricPill(label: 'Yıldız', value: '${progress.totalStarsEarned} ★'),
        const SizedBox(width: 6),
        _MiniMetricPill(label: 'Seri', value: '${progress.streakDays}g'),
        const SizedBox(width: 6),
        _MiniMetricPill(label: 'En İyi 27', value: '${rank.bestDailyScore}/27'),
        const SizedBox(width: 6),
        _MiniMetricPill(label: 'Vecize', value: '${progress.completedLevelIds.length}'),
      ],
    );
  }
}

class _MiniMetricPill extends StatelessWidget {
  const _MiniMetricPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: palette.surfaceMuted,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13.5,
                fontWeight: FontWeight.w900,
                color: palette.ink,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w600,
                color: palette.inkMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class ProfileCollectionRow extends StatelessWidget {
  const ProfileCollectionRow({
    super.key,
    required this.solvedCount,
    required this.discoveredWordsCount,
    required this.isPlusActive,
    required this.onOpenQuotes,
    required this.onOpenWordChest,
    required this.onOpenAtelier,
    required this.onOpenPlus,
  });

  final int solvedCount;
  final int discoveredWordsCount;
  final bool isPlusActive;
  final VoidCallback onOpenQuotes;
  final VoidCallback onOpenWordChest;
  final VoidCallback onOpenAtelier;
  final VoidCallback onOpenPlus;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _CollectionActionCard(
                icon: Icons.format_quote_rounded,
                title: 'Açılan Vecizeler',
                subtitle: '$solvedCount söz',
                onTap: onOpenQuotes,
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _CollectionActionCard(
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
                icon: const Icon(Icons.storefront_outlined, size: 18),
                label: const Text('Atölye & Mağaza'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: OutlinedButton.icon(
                onPressed: onOpenPlus,
                style: OutlinedButton.styleFrom(
                  foregroundColor: palette.coral,
                  side: BorderSide(color: palette.coral, width: 1.4),
                ),
                icon: const Icon(Icons.workspace_premium_rounded, size: 18),
                label: Text(isPlusActive ? 'Plus Aktif' : 'Cühela Plus'),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _CollectionActionCard extends StatelessWidget {
  const _CollectionActionCard({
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
            Icon(icon, size: 20, color: palette.accent),
            const SizedBox(height: 8),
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
