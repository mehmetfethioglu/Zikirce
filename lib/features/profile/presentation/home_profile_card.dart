import 'dart:io';
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import '../../family_profiles/domain/family_profile_engine.dart';
import '../domain/badge_definitions.dart';
import '../domain/user_profile_service.dart';
import 'profile_screen.dart';
import 'widgets/home_profile_card_parts.dart';

class HomeProfileCard extends StatelessWidget {
  final FamilyProfile? activeProfile;
  final VoidCallback? onActiveProfileTap;
  final VoidCallback? onCardTap;

  const HomeProfileCard({
    super.key,
    this.activeProfile,
    this.onActiveProfileTap,
    this.onCardTap,
  });

  @override
  Widget build(BuildContext context) {
    final borderColor = context.cardBorderColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ListenableBuilder(
      listenable: UserProfileService.instance,
      builder: (context, _) {
        final profile = UserProfileService.instance.profile;
        final levelInfo = UserProfileService.instance.levelInfo;
        final unlockedBadges = profile.unlockedBadgeIds
            .map(BadgeDefinitions.findById)
            .whereType<BadgeItem>()
            .toList();
        final preset = UserProfileService.presetAvatars.firstWhere(
          (p) => p.id == profile.presetAvatarId,
          orElse: () => UserProfileService.presetAvatars.first,
        );

        return GestureDetector(
          onTap: onCardTap ??
              () => Navigator.push(
                    context,
                    MaterialPageRoute<void>(builder: (_) => const ProfileScreen()),
                  ),
          child: Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: context.surfaceColor,
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: AppColors.primaryEmerald.withValues(alpha: isDark ? 0.35 : 0.25),
                width: 1.2,
              ),
              boxShadow: [
                BoxShadow(
                  color: AppColors.primaryEmerald.withValues(alpha: isDark ? 0.12 : 0.06),
                  blurRadius: 16,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _HomeCardIdentityRow(
                  profile: profile,
                  levelInfo: levelInfo,
                  fallbackEmoji: preset.emoji,
                  activeProfile: activeProfile,
                  isDark: isDark,
                  onActiveProfileTap: onActiveProfileTap,
                ),
                const SizedBox(height: 14),
                Divider(height: 1, color: borderColor.withValues(alpha: isDark ? 0.3 : 0.6)),
                const SizedBox(height: 12),
                _HomeCardStatsRow(profile: profile, unlockedCount: unlockedBadges.length),
                if (unlockedBadges.isNotEmpty) ...[
                  const SizedBox(height: 10),
                  HomeUnlockedBadgesStrip(unlockedBadges: unlockedBadges),
                ],
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HomeCardIdentityRow extends StatelessWidget {
  final UserProfile profile;
  final UserLevelInfo levelInfo;
  final String fallbackEmoji;
  final FamilyProfile? activeProfile;
  final bool isDark;
  final VoidCallback? onActiveProfileTap;

  const _HomeCardIdentityRow({
    required this.profile,
    required this.levelInfo,
    required this.fallbackEmoji,
    required this.activeProfile,
    required this.isDark,
    required this.onActiveProfileTap,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceColor = context.surfaceColor;
    final textSecondary = context.textSecondaryColor;

    return Row(
      children: [
        Stack(
          clipBehavior: Clip.none,
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [AppColors.primaryEmerald.withValues(alpha: 0.25), AppColors.primaryMint.withValues(alpha: 0.15)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                border: Border.all(color: AppColors.primaryMint, width: 2),
              ),
              child: ClipOval(
                child: _HomeCardAvatarVisual(
                  avatarPath: profile.avatarPath,
                  googlePhotoUrl: profile.googlePhotoUrl,
                  fallbackEmoji: fallbackEmoji,
                ),
              ),
            ),
            Positioned(
              bottom: -4,
              right: -4,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: AppColors.primaryEmerald,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: surfaceColor, width: 1.5),
                ),
                child: Text('Lvl ${levelInfo.level}', style: const TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
              ),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      profile.displayName,
                      style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.bold, fontSize: 16, letterSpacing: -0.2),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  const SizedBox(width: 8),
                  HomeActiveProfileBadge(activeProfile: activeProfile, isDark: isDark, onTap: onActiveProfileTap),
                ],
              ),
              const SizedBox(height: 7),
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2.5),
                    decoration: BoxDecoration(
                      color: AppColors.primaryMint.withValues(alpha: 0.15),
                      borderRadius: BorderRadius.circular(6),
                      border: Border.all(color: AppColors.primaryMint.withValues(alpha: 0.3), width: 0.8),
                    ),
                    child: Text(levelInfo.title, style: const TextStyle(color: AppColors.primaryMint, fontSize: 10, fontWeight: FontWeight.w600)),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: levelInfo.progress,
                        minHeight: 5,
                        backgroundColor: textSecondary.withValues(alpha: 0.15),
                        valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryMint),
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text('${profile.xp} XP', style: TextStyle(color: textSecondary, fontSize: 10.5, fontWeight: FontWeight.w600)),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _HomeCardAvatarVisual extends StatelessWidget {
  final String? avatarPath;
  final String? googlePhotoUrl;
  final String fallbackEmoji;

  const _HomeCardAvatarVisual({
    required this.avatarPath,
    required this.googlePhotoUrl,
    required this.fallbackEmoji,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = avatarPath != null && File(avatarPath!).existsSync();
    if (hasFile) {
      return Image.file(
        File(avatarPath!),
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Center(child: Text(fallbackEmoji, style: const TextStyle(fontSize: 24))),
      );
    }
    if (googlePhotoUrl != null && googlePhotoUrl!.isNotEmpty) {
      return Image.network(
        googlePhotoUrl!,
        fit: BoxFit.cover,
        errorBuilder: (_, _, _) => Center(child: Text(fallbackEmoji, style: const TextStyle(fontSize: 24))),
      );
    }
    return Center(child: Text(fallbackEmoji, style: const TextStyle(fontSize: 26)));
  }
}

class _HomeCardStatsRow extends StatelessWidget {
  final UserProfile profile;
  final int unlockedCount;

  const _HomeCardStatsRow({required this.profile, required this.unlockedCount});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: HomeProfileStatPill(
            icon: Icons.qr_code_scanner_rounded,
            label: 'Tarama',
            value: '${profile.totalScans}',
            color: AppColors.primaryMint,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: HomeProfileStatPill(
            icon: Icons.volunteer_activism_rounded,
            label: 'Katkı',
            value: '${profile.totalContributions + profile.totalBoycottReports}',
            color: AppColors.cautionGold,
          ),
        ),
        const SizedBox(width: 6),
        Flexible(
          child: HomeProfileStatPill(
            icon: Icons.emoji_events_rounded,
            label: 'Rozet',
            value: '$unlockedCount / ${BadgeDefinitions.allBadges.length}',
            color: const Color(0xFFFFD700),
          ),
        ),
      ],
    );
  }
}
