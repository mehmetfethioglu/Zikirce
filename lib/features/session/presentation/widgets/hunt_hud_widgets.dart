import 'package:flutter/material.dart';

import '../../../../core/theme/app_palette.dart';
import '../../../../core/widgets/game_ui_primitives.dart';
import '../../../../core/widgets/tactile_game_button.dart';

class HuntHudBar extends StatelessWidget {
  const HuntHudBar({
    super.key,
    required this.packTitle,
    required this.comboCount,
    required this.comboSecondsLeft,
    required this.foundCount,
    required this.totalCount,
    required this.isPaused,
    required this.onTogglePause,
    required this.onExit,
  });

  final String packTitle;
  final int comboCount;
  final int comboSecondsLeft;
  final int foundCount;
  final int totalCount;
  final bool isPaused;
  final VoidCallback onTogglePause;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;

    return Row(
      children: [
        GameKeycapButton(
          onPressed: onExit,
          icon: Icons.arrow_back_rounded,
          tooltip: 'Oturumdan çık',
          size: 40,
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                packTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.w900,
                  color: palette.inkOutline,
                ),
              ),
              Text(
                '$foundCount / $totalCount kelime açıldı',
                style: TextStyle(
                  fontSize: 11.5,
                  color: palette.inkOutline.withValues(alpha: 0.78),
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
        if (comboCount >= 2 && comboSecondsLeft > 0)
          Container(
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: palette.coral,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: palette.inkOutline, width: 1.3),
            ),
            child: Text(
              'x$comboCount',
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w900,
                color: Colors.white,
              ),
            ),
          ),
        GameKeycapButton(
          onPressed: onTogglePause,
          icon: isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
          tooltip: isPaused ? 'Devam et' : 'Duraklat',
          size: 40,
        ),
      ],
    );
  }
}

class HuntActionDock extends StatelessWidget {
  const HuntActionDock({
    super.key,
    required this.quoteCount,
    required this.onHint,
    required this.onTimeBoost,
    required this.onFinishEarly,
  });

  final int quoteCount;
  final VoidCallback onHint;
  final VoidCallback onTimeBoost;
  final VoidCallback onFinishEarly;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: palette.canvas,
        border: Border(top: BorderSide(color: palette.border, width: 1.2)),
      ),
      child: Row(
        children: [
          GameKeycapButton(
            onPressed: onHint,
            icon: Icons.lightbulb_outline_rounded,
            label: '15',
            tooltip: 'İpucu (15 Akçe)',
            size: 46,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TactileGameButton(
              expanded: true,
              compact: true,
              color: palette.accent,
              icon: Icons.auto_awesome_rounded,
              label: '$quoteCount Vecizeyi Aç',
              onPressed: onFinishEarly,
            ),
          ),
          const SizedBox(width: 10),
          GameKeycapButton(
            onPressed: onTimeBoost,
            icon: Icons.more_time_rounded,
            label: '+20s',
            tooltip: '+20s Süre (25 Akçe)',
            backgroundColor: palette.surface,
            foregroundColor: palette.coral,
            size: 46,
          ),
        ],
      ),
    );
  }
}
