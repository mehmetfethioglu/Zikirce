import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../progress/state/retention_engine.dart';
import '../../../puzzle/state/daily_quest_model.dart';
import '../../../stats/presentation/widgets/player_avatar_widget.dart';

/// Floating 3D-world HUD adapted from Reference Image 1 to Cühela's palette.
class IsometricHomeHud extends StatelessWidget {
  const IsometricHomeHud({
    super.key,
    required this.nickname,
    required this.progress,
    required this.todayKey,
    required this.unlockedMedreseCount,
    required this.totalMedreseCount,
    required this.onAvatarTap,
    required this.onOpenQuests,
    required this.onOpenAtelier,
    required this.onOpenDaily27,
    required this.onOpenRituals,
    required this.onOpenSolvedQuotes,
  });

  final String nickname;
  final PlayerProgress progress;
  final String todayKey;
  final int unlockedMedreseCount;
  final int totalMedreseCount;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenQuests;
  final VoidCallback onOpenAtelier;
  final VoidCallback onOpenDaily27;
  final VoidCallback onOpenRituals;
  final VoidCallback onOpenSolvedQuotes;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final quests = DailyQuestItem.fromProgress(progress, todayKey);
    final completedQuests = quests.where((q) => q.isCompleted).length;
    final league = RetentionEngine.leagueFor(progress);
    final chestReady = RetentionEngine.canClaimChestToday(progress, todayKey);

    return Column(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 0),
          child: Column(
            children: [
              _TopStatsStrip(
                nickname: nickname,
                progress: progress,
                completedQuests: completedQuests,
                totalQuests: quests.length,
                palette: palette,
                onAvatarTap: onAvatarTap,
                onOpenQuests: onOpenQuests,
                onOpenAtelier: onOpenAtelier,
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  _StatusBadgePill(
                    label:
                        '${league.leagueName.toUpperCase()} • $unlockedMedreseCount/$totalMedreseCount',
                    bgColor: palette.accent,
                    borderColor: palette.accent,
                  ),
                  GestureDetector(
                    onTap: onOpenDaily27,
                    child: _StatusBadgePill(
                      icon: Icons.bolt_rounded,
                      iconColor: palette.warm,
                      label: progress.completedDailyDates.contains(todayKey)
                          ? '27 SORU ✓'
                          : '27 SORU',
                      bgColor: palette.ink,
                      borderColor: palette.warm,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
          child: Row(
            children: [
              _BottomActionPill(
                icon: Icons.inventory_2_rounded,
                label: 'Sandık',
                highlightDot: chestReady,
                palette: palette,
                onTap: onOpenRituals,
              ),
              const SizedBox(width: 8),
              _BottomActionPill(
                icon: Icons.format_quote_rounded,
                label: '${progress.completedLevelIds.length} Söz',
                palette: palette,
                onTap: onOpenSolvedQuotes,
              ),
              const Spacer(),
              _BottomActionPill(
                icon: Icons.storefront_rounded,
                label: 'Atölye',
                palette: palette,
                onTap: onOpenAtelier,
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _TopStatsStrip extends StatelessWidget {
  const _TopStatsStrip({
    required this.nickname,
    required this.progress,
    required this.completedQuests,
    required this.totalQuests,
    required this.palette,
    required this.onAvatarTap,
    required this.onOpenQuests,
    required this.onOpenAtelier,
  });

  final String nickname;
  final PlayerProgress progress;
  final int completedQuests;
  final int totalQuests;
  final AppPalette palette;
  final VoidCallback onAvatarTap;
  final VoidCallback onOpenQuests;
  final VoidCallback onOpenAtelier;

  @override
  Widget build(BuildContext context) {
    final allDone = completedQuests == totalQuests;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: palette.surface.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: palette.border, width: 1.4),
        boxShadow: [
          BoxShadow(
            color: palette.ink.withValues(alpha: 0.12),
            offset: const Offset(0, 4),
            blurRadius: 10,
          ),
        ],
      ),
      child: Row(
        children: [
          GestureDetector(
            onTap: onAvatarTap,
            child: PlayerAvatarWidget(nickname: nickname, progress: progress, size: 32),
          ),
          const SizedBox(width: 8),
          _Metric(Icons.star_rounded, palette.accent, '${progress.totalStarsEarned}', palette),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: onOpenAtelier,
            child: _Metric(Icons.toll_rounded, palette.warm, '${progress.coins}', palette),
          ),
          if (progress.streakDays > 0) ...[
            const SizedBox(width: 10),
            _Metric(Icons.local_fire_department_rounded, palette.coral, '${progress.streakDays}', palette),
          ],
          const Spacer(),
          InkWell(
            onTap: onOpenQuests,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: allDone ? palette.accent : palette.accentSoft,
                borderRadius: BorderRadius.circular(999),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(Icons.flag_rounded, size: 13, color: allDone ? Colors.white : palette.accent),
                  const SizedBox(width: 4),
                  Text(
                    '$completedQuests/$totalQuests',
                    style: TextStyle(
                      fontSize: 11.5,
                      fontWeight: FontWeight.w900,
                      color: allDone ? Colors.white : palette.accent,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric(this.icon, this.iconColor, this.text, this.palette);
  final IconData icon;
  final Color iconColor;
  final String text;
  final AppPalette palette;

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 17, color: iconColor),
          const SizedBox(width: 3),
          Text(text, style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w900, color: palette.ink)),
        ],
      );
}

class _StatusBadgePill extends StatelessWidget {
  const _StatusBadgePill({
    required this.label,
    required this.bgColor,
    required this.borderColor,
    this.icon,
    this.iconColor,
  });

  final String label;
  final Color bgColor;
  final Color borderColor;
  final IconData? icon;
  final Color? iconColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: borderColor, width: 1.2),
        boxShadow: [BoxShadow(color: bgColor.withValues(alpha: 0.28), offset: const Offset(0, 3), blurRadius: 8)],
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: 15, color: iconColor ?? Colors.white),
            const SizedBox(width: 4),
          ],
          Text(label, style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w900, letterSpacing: 0.4, color: Colors.white)),
        ],
      ),
    );
  }
}

class _BottomActionPill extends StatelessWidget {
  const _BottomActionPill({
    required this.icon,
    required this.label,
    required this.palette,
    required this.onTap,
    this.highlightDot = false,
  });

  final IconData icon;
  final String label;
  final AppPalette palette;
  final VoidCallback onTap;
  final bool highlightDot;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          color: palette.surface.withValues(alpha: 0.94),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(color: palette.inkOutline, width: 1.3),
          boxShadow: [BoxShadow(color: palette.ink.withValues(alpha: 0.14), offset: const Offset(0, 3), blurRadius: 6)],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Stack(
              clipBehavior: Clip.none,
              children: [
                Icon(icon, size: 16, color: palette.accent),
                if (highlightDot)
                  Positioned(
                    right: -2,
                    top: -2,
                    child: Container(width: 7, height: 7, decoration: BoxDecoration(color: palette.coral, shape: BoxShape.circle)),
                  ),
              ],
            ),
            const SizedBox(width: 5),
            Text(label, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w800, color: palette.ink)),
          ],
        ),
      ),
    );
  }
}
