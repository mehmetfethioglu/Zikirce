import 'package:flutter/material.dart';

import '../../../../data/models/player_progress.dart';
import '../../../lobby/world_25d/town_twilight_palette.dart';
import '../../../runner/domain/runner_economy_controller.dart';
import '../../state/profile_achievements.dart';
import 'player_avatar_widget.dart';

/// Compact floating petroleum-glass top bar matching the Home & Medrese chrome.
class ProfileTwilightTopBar extends StatelessWidget {
  const ProfileTwilightTopBar({
    super.key,
    required this.onBack,
    required this.onOpenSettings,
  });

  final VoidCallback? onBack;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
      child: Row(
        children: [
          if (onBack != null)
            _TopGlassButton(
              icon: Icons.arrow_back_rounded,
              tooltip: 'Geri dön',
              onTap: onBack!,
            )
          else
            const SizedBox(width: 40),
          const Expanded(
            child: Center(
              child: Text(
                'Profil',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                  color: TownTwilightPalette.hudText,
                  letterSpacing: 0.3,
                ),
              ),
            ),
          ),
          _TopGlassButton(
            icon: Icons.settings_outlined,
            tooltip: 'Ayarlar',
            onTap: onOpenSettings,
          ),
        ],
      ),
    );
  }
}

class _TopGlassButton extends StatelessWidget {
  const _TopGlassButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: TownTwilightPalette.hudBorder, width: 1.2),
      ),
      child: IconButton(
        onPressed: onTap,
        tooltip: tooltip,
        padding: EdgeInsets.zero,
        constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
        icon: Icon(icon, size: 20, color: TownTwilightPalette.hudText),
      ),
    );
  }
}

/// Twilight petroleum-glass & gold identity header unifying academic rank
/// progress with the player's runner milestone.
class ProfileIdentityCard extends StatelessWidget {
  const ProfileIdentityCard({
    super.key,
    required this.nickname,
    required this.progress,
    required this.rank,
    required this.economy,
    required this.isPlusActive,
    required this.onAvatarTap,
  });

  final String nickname;
  final PlayerProgress progress;
  final PlayerRankSummary rank;
  final RunnerEconomyState economy;
  final bool isPlusActive;
  final VoidCallback onAvatarTap;

  @override
  Widget build(BuildContext context) {
    final rankSubtitle =
        '${rank.rankTitle} • Sv. ${rank.levelNumber} • '
        '${rank.nextRankTitle == null ? "Zirve!" : "${rank.starsNeeded} ★ sonra ${rank.nextRankTitle}"}';

    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: TownTwilightPalette.hudBg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: TownTwilightPalette.gold.withValues(alpha: 0.55),
          width: 1.4,
        ),
        boxShadow: const [
          BoxShadow(
            color: Color(0x66061114),
            offset: Offset(0, 6),
            blurRadius: 16,
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                            style: const TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                              color: TownTwilightPalette.hudText,
                            ),
                          ),
                        ),
                        if (isPlusActive) ...[
                          const SizedBox(width: 6),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 7,
                              vertical: 2,
                            ),
                            decoration: BoxDecoration(
                              color: TownTwilightPalette.coral,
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
                    const SizedBox(height: 3),
                    Text(
                      rankSubtitle,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: TownTwilightPalette.goldSoft,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: rank.progressRatio,
              minHeight: 7,
              backgroundColor: TownTwilightPalette.courtyardTop,
              valueColor: const AlwaysStoppedAnimation<Color>(
                TownTwilightPalette.gold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _TwilightSummaryTile(
                label: 'Yıldız',
                value: '${progress.totalStarsEarned} ★',
                color: TownTwilightPalette.emeraldGlow,
              ),
              const SizedBox(width: 6),
              _TwilightSummaryTile(
                label: 'Rekor',
                value: '${economy.bestRunMeters}m',
                color: TownTwilightPalette.goldSoft,
              ),
              const SizedBox(width: 6),
              _TwilightSummaryTile(
                label: 'Seri',
                value: '${progress.streakDays}g',
                color: TownTwilightPalette.coral,
              ),
              const SizedBox(width: 6),
              _TwilightSummaryTile(
                label: 'Akçe',
                value: '${progress.coins}',
                color: TownTwilightPalette.gold,
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _TwilightSummaryTile extends StatelessWidget {
  const _TwilightSummaryTile({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        decoration: BoxDecoration(
          color: TownTwilightPalette.hudSurface,
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: TownTwilightPalette.hudBorder.withValues(alpha: 0.7),
          ),
        ),
        child: Column(
          children: [
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w900,
                color: color,
              ),
            ),
            const SizedBox(height: 2),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: TownTwilightPalette.hudTextMuted,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
