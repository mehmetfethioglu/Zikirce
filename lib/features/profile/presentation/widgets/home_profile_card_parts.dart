import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../family_profiles/domain/family_profile_engine.dart';
import '../../../family_profiles/presentation/family_profiles_screen.dart';
import '../../domain/badge_definitions.dart';

/// Compact metric pill displayed in the bottom summary row of [HomeProfileCard].
class HomeProfileStatPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;

  const HomeProfileStatPill({
    super.key,
    required this.icon,
    required this.label,
    required this.value,
    required this.color,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: color),
          const SizedBox(width: 6),
          Flexible(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.bold, fontSize: 12),
                ),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: context.textSecondaryColor, fontSize: 10),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Interactive active-family-profile pill in [HomeProfileCard].
class HomeActiveProfileBadge extends StatelessWidget {
  final FamilyProfile? activeProfile;
  final bool isDark;
  final VoidCallback? onTap;

  const HomeActiveProfileBadge({
    super.key,
    required this.activeProfile,
    required this.isDark,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final String label = activeProfile != null ? activeProfile!.profileName : 'Varsayılan';
    final bool hasCustomProfile = activeProfile != null;

    return Tooltip(
      message: hasCustomProfile ? 'Aktif Profil: $label (Değiştirmek için dokunun)' : 'Profil Seç (Aile Profilleri)',
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap ??
              () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const FamilyProfilesScreen()),
                  ),
          borderRadius: BorderRadius.circular(20),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryEmerald.withValues(alpha: isDark ? 0.25 : 0.14),
                  AppColors.primaryMint.withValues(alpha: isDark ? 0.15 : 0.08),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primaryMint.withValues(alpha: isDark ? 0.5 : 0.35),
                width: 1,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryEmerald.withValues(alpha: isDark ? 0.15 : 0.08),
                  blurRadius: 8,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(hasCustomProfile ? Icons.shield_rounded : Icons.shield_outlined, size: 13, color: AppColors.primaryMint),
                const SizedBox(width: 4),
                ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 80),
                  child: Text(
                    label,
                    style: const TextStyle(color: AppColors.primaryMint, fontSize: 11, fontWeight: FontWeight.bold, letterSpacing: -0.2),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.expand_more_rounded, size: 14, color: AppColors.primaryMint.withValues(alpha: 0.8)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Horizontal badge preview strip displayed when the user has unlocked achievements.
class HomeUnlockedBadgesStrip extends StatelessWidget {
  final List<BadgeItem> unlockedBadges;

  const HomeUnlockedBadgesStrip({super.key, required this.unlockedBadges});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text('Kazanılan Rozetler: ', style: TextStyle(color: context.textSecondaryColor, fontSize: 11)),
        const SizedBox(width: 4),
        Expanded(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: unlockedBadges.take(4).map((badge) {
                return Container(
                  margin: const EdgeInsets.only(right: 6),
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: badge.tierColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: badge.tierColor.withValues(alpha: 0.5), width: 0.8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(badge.iconEmoji, style: const TextStyle(fontSize: 12)),
                      const SizedBox(width: 4),
                      Text(badge.title, style: TextStyle(color: context.textPrimaryColor, fontSize: 10, fontWeight: FontWeight.bold)),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ),
      ],
    );
  }
}
