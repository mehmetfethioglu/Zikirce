import 'package:flutter/material.dart' hide Badge;
import 'package:lottie/lottie.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/models/badge_models.dart';

class ZikirOrIrfanBadgeCard extends StatelessWidget {
  final Badge badge;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const ZikirOrIrfanBadgeCard({
    super.key,
    required this.badge,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isUnlocked = badge.isUnlocked;
    return _BadgeCardShell(
      colors: colors,
      borderColor: isUnlocked ? badge.glowColor : colors.borderStroke,
      glowColor: badge.glowColor,
      isUnlocked: isUnlocked,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _BadgeIconCircle(
            size: 54,
            fillColor: isUnlocked
                ? badge.glowColor.withValues(alpha: 0.14)
                : colors.cardBackgroundAlt.withValues(alpha: 0.5),
            glowColor: badge.glowColor,
            isUnlocked: isUnlocked,
            child: Opacity(
              opacity: isUnlocked ? 1.0 : 0.4,
              child: badge.iconPath.endsWith('.json')
                  ? Lottie.asset(badge.iconPath, width: 36, height: 36, repeat: true)
                  : Text(badge.emoji, style: const TextStyle(fontSize: 24)),
            ),
          ),
          Text(
            badge.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.bold,
              color: isUnlocked ? colors.primaryText : colors.secondaryTextAlt,
            ),
          ),
          Text(
            badge.criteria,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: isUnlocked ? FontWeight.bold : FontWeight.w500,
              color: isUnlocked ? badge.glowColor : colors.secondaryTextAlt,
            ),
          ),
        ],
      ),
    );
  }
}

class QuranBadgeCard extends StatelessWidget {
  final Badge badge;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const QuranBadgeCard({
    super.key,
    required this.badge,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isUnlocked = badge.isUnlocked;
    return _BadgeCardShell(
      colors: colors,
      borderColor: isUnlocked ? badge.glowColor : colors.borderStroke,
      glowColor: badge.glowColor,
      isUnlocked: isUnlocked,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _BadgeIconCircle(
            size: 54,
            fillColor: isUnlocked
                ? badge.glowColor.withValues(alpha: 0.14)
                : colors.cardBackgroundAlt.withValues(alpha: 0.5),
            glowColor: badge.glowColor,
            isUnlocked: isUnlocked,
            child: Opacity(
              opacity: isUnlocked ? 1.0 : 0.4,
              child: Text(badge.emoji, style: const TextStyle(fontSize: 26)),
            ),
          ),
          Text(
            badge.name,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: isUnlocked ? colors.primaryText : colors.secondaryTextAlt,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                badge.criteria,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: isUnlocked ? FontWeight.bold : FontWeight.w500,
                  color: isUnlocked ? badge.glowColor : colors.secondaryTextAlt,
                ),
              ),
              if (badge.hasStreakProgress) ...[
                const SizedBox(height: 1),
                Text(
                  badge.progressText,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.bold,
                    color: badge.glowColor,
                  ),
                ),
              ],
            ],
          ),
        ],
      ),
    );
  }
}

class CustomQuranBadgeCard extends StatelessWidget {
  final CustomQuranBadge badge;
  final AppThemeColors colors;
  final VoidCallback onTap;

  const CustomQuranBadgeCard({
    super.key,
    required this.badge,
    required this.colors,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return _BadgeCardShell(
      colors: colors,
      borderColor: badge.glowColor,
      glowColor: badge.glowColor,
      isUnlocked: true,
      onTap: onTap,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _BadgeIconCircle(
            size: 50,
            fillColor: badge.glowColor.withValues(alpha: 0.12),
            glowColor: badge.glowColor,
            isUnlocked: badge.isUnlocked,
            child: Text(badge.iconEmoji, style: const TextStyle(fontSize: 24)),
          ),
          Text(
            badge.title,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.bold,
              color: colors.primaryText,
            ),
          ),
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                badge.scopeDisplayName,
                textAlign: TextAlign.center,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 9.5, color: colors.secondaryTextAlt),
              ),
              const SizedBox(height: 1),
              Text(
                badge.progressText,
                textAlign: TextAlign.center,
                maxLines: 1,
                style: TextStyle(
                  fontSize: 9.5,
                  fontWeight: FontWeight.bold,
                  color: badge.glowColor,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadgeCardShell extends StatelessWidget {
  final AppThemeColors colors;
  final Color borderColor;
  final Color glowColor;
  final bool isUnlocked;
  final VoidCallback onTap;
  final Widget child;

  const _BadgeCardShell({
    required this.colors,
    required this.borderColor,
    required this.glowColor,
    required this.isUnlocked,
    required this.onTap,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 116,
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: borderColor,
            width: isUnlocked ? 1.5 : 1,
          ),
          boxShadow: [
            BoxShadow(
              color: isUnlocked
                  ? glowColor.withValues(alpha: 0.15)
                  : Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _BadgeIconCircle extends StatelessWidget {
  final double size;
  final Color fillColor;
  final Color glowColor;
  final bool isUnlocked;
  final Widget child;

  const _BadgeIconCircle({
    required this.size,
    required this.fillColor,
    required this.glowColor,
    required this.isUnlocked,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      clipBehavior: Clip.none,
      children: [
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(shape: BoxShape.circle, color: fillColor),
          alignment: Alignment.center,
          child: child,
        ),
        if (isUnlocked)
          Positioned(
            right: -2,
            top: -2,
            child: Container(
              width: 18,
              height: 18,
              decoration: BoxDecoration(
                color: glowColor,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.white, width: 1.5),
              ),
              alignment: Alignment.center,
              child: const Text(
                '✓',
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
      ],
    );
  }
}
