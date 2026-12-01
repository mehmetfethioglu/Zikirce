import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';
import '../../services/celebration_service.dart';
import '../../theme/app_theme_colors.dart';

/// Ambient Non-Blocking Dhikr Milestone Badge.
class AmbientZikirBadgeCard extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final CelebrationEvent event;

  const AmbientZikirBadgeCard({
    super.key,
    required this.colors,
    required this.isDark,
    required this.event,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      margin: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xFF1E2622).withValues(alpha: 0.94)
            : Colors.white.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: const Color(0xFFEAB308).withValues(alpha: 0.6),
          width: 1.5,
        ),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEAB308).withValues(alpha: 0.25),
            blurRadius: 20,
            spreadRadius: 2,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Text('✨', style: TextStyle(fontSize: 18)),
              const SizedBox(width: 8),
              Flexible(
                child: Text(
                  event.title,
                  textAlign: TextAlign.center,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFFCA8A04),
                    letterSpacing: 0.3,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              const Text('✨', style: TextStyle(fontSize: 18)),
            ],
          ),
          if (event.subtitle.isNotEmpty && event.subtitle != event.title) ...[
            const SizedBox(height: 4),
            Text(
              event.subtitle,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white70 : const Color(0xFF334155),
              ),
            ),
          ],
          if (event.hadithOrVirtue != null) ...[
            const SizedBox(height: 6),
            Text(
              event.hadithOrVirtue!,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontStyle: FontStyle.italic,
                color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF475569),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// Interactive Milestone Celebration Card for Daily Goals & Achievements.
class MilestoneCelebrationCard extends StatelessWidget {
  final AppThemeColors colors;
  final bool isDark;
  final CelebrationEvent event;

  const MilestoneCelebrationCard({
    super.key,
    required this.colors,
    required this.isDark,
    required this.event,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 320),
      padding: const EdgeInsets.all(20),
      margin: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1B2421) : Colors.white,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(color: const Color(0xFFEAB308), width: 2),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFEAB308).withValues(alpha: 0.35),
            blurRadius: 32,
            spreadRadius: 4,
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (event.birdAsset != null &&
              event.birdAsset!.isNotEmpty &&
              !event.birdAsset!.contains('bird')) ...[
            SizedBox(
              width: 120,
              height: 120,
              child: Lottie.asset(
                event.birdAsset!,
                fit: BoxFit.contain,
                repeat: false,
              ),
            ),
            const SizedBox(height: 12),
          ],
          Text(
            event.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: Color(0xFFB45309),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            event.subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: colors.primaryText,
            ),
          ),
          if (event.hadithOrVirtue != null) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                event.hadithOrVirtue!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 11.5,
                  fontStyle: FontStyle.italic,
                  color: colors.secondaryText,
                ),
              ),
            ),
          ],
          const SizedBox(height: 14),
          _MilestoneXpBadge(xpGained: event.xpGained),
          const SizedBox(height: 10),
          Text(
            'Kapatmak için dokunun',
            style: TextStyle(
              fontSize: 11,
              color: colors.secondaryTextAlt.withValues(alpha: 0.7),
            ),
          ),
        ],
      ),
    );
  }
}

class _MilestoneXpBadge extends StatelessWidget {
  final int xpGained;

  const _MilestoneXpBadge({required this.xpGained});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFF59E0B), Color(0xFFD97706)],
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.star, color: Colors.white, size: 16),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              '+$xpGained Manevi Derece',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
