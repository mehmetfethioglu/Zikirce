import 'package:flutter/material.dart';

import '../../../../core/widgets/session_audio_controls.dart';
import '../../../../core/widgets/tactile_game_button.dart';
import 'session_power_orb.dart';

/// Top arena HUD bar with frosted 3D orbs, centered book title & glowing timer pill.
class HuntHudBar extends StatelessWidget {
  const HuntHudBar({
    super.key,
    required this.packTitle,
    required this.comboCount,
    required this.comboSecondsLeft,
    required this.foundCount,
    required this.totalCount,
    required this.remainingSeconds,
    required this.isUrgent,
    required this.isPaused,
    this.isUnlimitedTime = false,
    required this.onTogglePause,
    required this.onExit,
  });

  final String packTitle;
  final int comboCount;
  final int comboSecondsLeft;
  final int foundCount;
  final int totalCount;
  final int remainingSeconds;
  final bool isUrgent;
  final bool isPaused;
  final bool isUnlimitedTime;
  final VoidCallback onTogglePause;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final mins = (remainingSeconds ~/ 60).toString().padLeft(2, '0');
    final secs = (remainingSeconds % 60).toString().padLeft(2, '0');
    final hasCombo = comboCount >= 2 && comboSecondsLeft > 0;

    return Row(
      children: [
        SessionHeaderOrb(
          onPressed: onExit,
          icon: Icons.arrow_back_rounded,
          tooltip: 'Oturumdan çık',
          size: 36,
        ),
        const SizedBox(width: 6),
        Expanded(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                packTitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFFFFFDF8),
                  shadows: [
                    Shadow(
                      color: Color(0x660E1F24),
                      offset: Offset(0, 2),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 1),
              FittedBox(
                fit: BoxFit.scaleDown,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      '$foundCount / $totalCount kelime',
                      style: const TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                        color: Color(0xFFF6E2B3),
                      ),
                    ),
                    if (hasCombo) ...[
                      const SizedBox(width: 6),
                      _ComboFlameBadge(comboCount: comboCount),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 5),
        _TimerGlassPill(
          label: isUnlimitedTime ? '∞ Süresiz' : '$mins:$secs',
          isUrgent: !isUnlimitedTime && isUrgent,
        ),
        const SizedBox(width: 5),
        const SessionAudioButton.arenaOrb(size: 36),
        const SizedBox(width: 5),
        SessionHeaderOrb(
          onPressed: onTogglePause,
          icon: isPaused ? Icons.play_arrow_rounded : Icons.pause_rounded,
          tooltip: isPaused ? 'Devam et' : 'Duraklat',
          size: 36,
        ),
      ],
    );
  }
}

class _ComboFlameBadge extends StatelessWidget {
  const _ComboFlameBadge({required this.comboCount});

  final int comboCount;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFE7A84E), Color(0xFFD96C2C)],
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: Colors.white, width: 1.1),
      ),
      child: Text(
        'x$comboCount',
        style: const TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w900,
          color: Colors.white,
          height: 1.1,
        ),
      ),
    );
  }
}

class _TimerGlassPill extends StatelessWidget {
  const _TimerGlassPill({required this.label, required this.isUrgent});

  final String label;
  final bool isUrgent;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: isUrgent
            ? const Color(0xFFD96C2C).withValues(alpha: 0.92)
            : const Color(0xFF1B363E).withValues(alpha: 0.86),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isUrgent
              ? const Color(0xFFF6E2B3)
              : const Color(0xFFF6E2B3).withValues(alpha: 0.36),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0xFF0E1F24),
            offset: Offset(0, 2.5),
            blurRadius: 0,
          ),
        ],
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w900,
          color: isUrgent ? const Color(0xFFFFFDF8) : const Color(0xFFF6E2B3),
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}

/// Floating bottom dock with glossy 3D power orbs and vibrant primary action.
class HuntActionDock extends StatelessWidget {
  const HuntActionDock({
    super.key,
    required this.quoteCount,
    this.isUnlimitedTime = false,
    required this.onHint,
    required this.onTimeBoost,
    required this.onFinishEarly,
  });

  final int quoteCount;
  final bool isUnlimitedTime;
  final VoidCallback onHint;
  final VoidCallback onTimeBoost;
  final VoidCallback onFinishEarly;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 4, 14, 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          SessionPowerOrb(
            onPressed: onHint,
            icon: Icons.lightbulb_rounded,
            badgeText: '15',
            tooltip: 'İpucu (15 Akçe)',
            gradientColors: const [Color(0xFFF6E2B3), Color(0xFFE7A84E)],
            bevelColor: const Color(0xFF9A5804),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: TactileGameButton(
              expanded: true,
              compact: true,
              color: const Color(0xFF3E8E7E),
              icon: Icons.auto_awesome_rounded,
              label: '$quoteCount Vecizeyi Aç',
              onPressed: onFinishEarly,
            ),
          ),
          if (!isUnlimitedTime) ...[
            const SizedBox(width: 10),
            SessionPowerOrb(
              onPressed: onTimeBoost,
              icon: Icons.more_time_rounded,
              badgeText: '+20s',
              tooltip: '+20s Süre (25 Akçe)',
              gradientColors: const [Color(0xFFE7A84E), Color(0xFFD96C2C)],
              bevelColor: const Color(0xFF8C3B10),
            ),
          ],
        ],
      ),
    );
  }
}
