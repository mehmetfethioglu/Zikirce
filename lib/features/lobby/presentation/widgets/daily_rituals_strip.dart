import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import '../../../../data/models/player_progress.dart';
import '../../../progress/state/retention_engine.dart';

/// Unified lobby daily rituals card combining the 2-minute Daily Single Quote
/// and the 7-day 3D Wisdom Chest calendar in Cuhela's warm cream/gold/teal palette.
class DailyRitualsStrip extends StatelessWidget {
  const DailyRitualsStrip({
    super.key,
    required this.progress,
    required this.todayKey,
    required this.onPlayDailyQuote,
    required this.onClaimChest,
  });

  final PlayerProgress progress;
  final String todayKey;
  final VoidCallback onPlayDailyQuote;
  final VoidCallback onClaimChest;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final quoteDone = progress.completedDailyQuoteDates.contains(todayKey);
    final canClaim = RetentionEngine.canClaimChestToday(progress, todayKey);
    final activeDay = RetentionEngine.nextChestDay(progress, todayKey);
    final nextCoins =
        RetentionEngine.chestCoinsByDay[(activeDay - 1).clamp(0, 6)];

    return GameTactileCard(
      padding: const EdgeInsets.all(16),
      color: palette.surface,
      borderColor: palette.inkOutline,
      borderRadius: 22,
      elevationDepth: 3.5,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _DailyQuoteCompactRow(
            doneToday: quoteDone,
            streakDays: progress.streakDays,
            freezeCount: progress.streakFreezeCount,
            onTap: onPlayDailyQuote,
          ),
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
              height: 1,
              color: palette.border.withValues(alpha: 0.9),
            ),
          ),
          _WisdomChestHeaderRow(activeDay: activeDay),
          const SizedBox(height: 10),
          Row(
            children: [
              for (var d = 1; d <= 7; d++) ...[
                Expanded(
                  child: _ChestDayTile(
                    day: d,
                    coins: RetentionEngine.chestCoinsByDay[d - 1],
                    isPast: d < activeDay || (d == activeDay && claimedToday(canClaim)),
                    isReadyToday: d == activeDay && canClaim,
                  ),
                ),
                if (d < 7) const SizedBox(width: 4),
              ],
            ],
          ),
          const SizedBox(height: 10),
          TactileGameButton(
            expanded: true,
            compact: true,
            color: canClaim ? palette.coral : palette.inkMuted,
            icon: canClaim
                ? Icons.lock_open_rounded
                : Icons.check_circle_outline_rounded,
            label: canClaim
                ? 'Günün Sandığını Aç (+$nextCoins Akçe)'
                : 'Bugünün Sandığı Açıldı ✓',
            onPressed: canClaim ? onClaimChest : null,
          ),
        ],
      ),
    );
  }

  bool claimedToday(bool canClaim) => !canClaim;
}

class _DailyQuoteCompactRow extends StatelessWidget {
  const _DailyQuoteCompactRow({
    required this.doneToday,
    required this.streakDays,
    required this.freezeCount,
    required this.onTap,
  });

  final bool doneToday;
  final int streakDays;
  final int freezeCount;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: doneToday ? palette.accent : palette.warm,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.inkOutline, width: 1.3),
          ),
          child: Icon(
            doneToday ? Icons.verified_rounded : Icons.bolt_rounded,
            color: doneToday ? Colors.white : palette.ink,
            size: 24,
          ),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                doneToday
                    ? 'Günün Vecizesi Tamamlandı ✓'
                    : '2 Dk • Günün Tek Vecizesi',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w900,
                  color: palette.ink,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                '🔥 $streakDays gün seri • 🛡️ $freezeCount mühür',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11.5,
                  fontWeight: FontWeight.w700,
                  color: palette.inkMuted,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        TactileGameButton(
          compact: true,
          color: doneToday ? palette.inkOutline : palette.accent,
          label: doneToday ? 'Paylaş' : 'Çöz',
          onPressed: onTap,
        ),
      ],
    );
  }
}

class _WisdomChestHeaderRow extends StatelessWidget {
  const _WisdomChestHeaderRow({required this.activeDay});

  final int activeDay;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Container(
          width: 34,
          height: 34,
          decoration: BoxDecoration(
            color: palette.inkOutline,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: palette.warm, width: 1.2),
          ),
          clipBehavior: Clip.antiAlias,
          child: Image.asset(
            'assets/images/wisdom_chest_3d.png',
            fit: BoxFit.cover,
            errorBuilder: (_, _, _) => Icon(
              Icons.card_giftcard_rounded,
              size: 18,
              color: palette.warm,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            '7 Günlük Hikmet Sandığı',
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w900,
              color: palette.ink,
            ),
          ),
        ),
        Text(
          'Gün $activeDay/7',
          style: TextStyle(
            fontSize: 11.5,
            fontWeight: FontWeight.w800,
            color: palette.accent,
          ),
        ),
      ],
    );
  }
}

class _ChestDayTile extends StatelessWidget {
  const _ChestDayTile({
    required this.day,
    required this.coins,
    required this.isPast,
    required this.isReadyToday,
  });

  final int day;
  final int coins;
  final bool isPast;
  final bool isReadyToday;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final bg = isReadyToday
        ? palette.warmSoft
        : (isPast ? palette.accentSoft : palette.surfaceMuted.withValues(alpha: 0.45));
    final border = isReadyToday
        ? palette.coral
        : (isPast ? palette.accent : palette.border);

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 6),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: border, width: isReadyToday ? 1.6 : 1.0),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            day == 7 ? '🛡️' : 'G$day',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w900,
              color: isPast ? palette.accent : palette.ink,
            ),
          ),
          const SizedBox(height: 2),
          Text(
            isPast ? '✓' : '+$coins',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              color: isReadyToday ? palette.coral : palette.inkMuted,
            ),
          ),
        ],
      ),
    );
  }
}
