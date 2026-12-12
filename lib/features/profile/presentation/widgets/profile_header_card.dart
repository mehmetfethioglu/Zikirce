import 'dart:io';
import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/user_profile_service.dart';
import 'profile_google_sync_section.dart';

/// User profile card displaying avatar, display name, level XP progress, and Google sync.
class ProfileHeaderCard extends StatelessWidget {
  final UserProfile profile;
  final UserLevelInfo levelInfo;
  final VoidCallback onTapAvatar;
  final VoidCallback onTapEditName;

  const ProfileHeaderCard({
    super.key,
    required this.profile,
    required this.levelInfo,
    required this.onTapAvatar,
    required this.onTapEditName,
  });

  @override
  Widget build(BuildContext context) {
    final surfaceColor = context.surfaceColor;
    final borderColor = context.cardBorderColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final preset = UserProfileService.presetAvatars.firstWhere(
      (p) => p.id == profile.presetAvatarId,
      orElse: () => UserProfileService.presetAvatars.first,
    );

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: surfaceColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: isDark ? 0.4 : 0.25)),
        boxShadow: [
          BoxShadow(color: AppColors.primaryEmerald.withValues(alpha: 0.08), blurRadius: 16, offset: const Offset(0, 4)),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              _AvatarCircleButton(
                profile: profile,
                fallbackEmoji: preset.emoji,
                surfaceColor: surfaceColor,
                onTap: onTapAvatar,
              ),
              const SizedBox(width: 16),
              Expanded(
                child: _IdentityAndRankColumn(
                  profile: profile,
                  levelInfo: levelInfo,
                  onTapEditName: onTapEditName,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          _XpProgressSection(profile: profile, levelInfo: levelInfo),
          const SizedBox(height: 16),
          Divider(color: borderColor.withValues(alpha: 0.6), height: 1),
          const SizedBox(height: 12),
          ProfileGoogleSyncSection(profile: profile, isDark: isDark),
        ],
      ),
    );
  }
}

class _AvatarCircleButton extends StatelessWidget {
  final UserProfile profile;
  final String fallbackEmoji;
  final Color surfaceColor;
  final VoidCallback onTap;

  const _AvatarCircleButton({
    required this.profile,
    required this.fallbackEmoji,
    required this.surfaceColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasFile = profile.avatarPath != null && File(profile.avatarPath!).existsSync();
    final hasNet = profile.googlePhotoUrl != null && profile.googlePhotoUrl!.isNotEmpty;

    return GestureDetector(
      onTap: onTap,
      child: Stack(
        children: [
          Container(
            width: 76,
            height: 76,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.primaryMint, width: 2.5),
              gradient: LinearGradient(
                colors: [
                  AppColors.primaryEmerald.withValues(alpha: 0.2),
                  AppColors.primaryMint.withValues(alpha: 0.1),
                ],
              ),
            ),
            child: ClipOval(
              child: hasFile
                  ? Image.file(
                      File(profile.avatarPath!),
                      fit: BoxFit.cover,
                      errorBuilder: (_, _, _) => Center(child: Text(fallbackEmoji, style: const TextStyle(fontSize: 36))),
                    )
                  : (hasNet
                      ? Image.network(
                          profile.googlePhotoUrl!,
                          fit: BoxFit.cover,
                          errorBuilder: (_, _, _) => Center(child: Text(fallbackEmoji, style: const TextStyle(fontSize: 36))),
                        )
                      : Center(child: Text(fallbackEmoji, style: const TextStyle(fontSize: 40)))),
            ),
          ),
          Positioned(
            bottom: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: AppColors.primaryEmerald,
                shape: BoxShape.circle,
                border: Border.all(color: surfaceColor, width: 2),
              ),
              child: const Icon(Icons.camera_alt_rounded, size: 14, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }
}

class _IdentityAndRankColumn extends StatelessWidget {
  final UserProfile profile;
  final UserLevelInfo levelInfo;
  final VoidCallback onTapEditName;

  const _IdentityAndRankColumn({
    required this.profile,
    required this.levelInfo,
    required this.onTapEditName,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                profile.displayName,
                style: TextStyle(color: context.textPrimaryColor, fontSize: 18, fontWeight: FontWeight.bold),
                overflow: TextOverflow.ellipsis,
              ),
            ),
            IconButton(
              icon: const Icon(Icons.edit_rounded, size: 16, color: AppColors.primaryMint),
              visualDensity: VisualDensity.compact,
              padding: EdgeInsets.zero,
              constraints: const BoxConstraints(),
              onPressed: onTapEditName,
            ),
          ],
        ),
        const SizedBox(height: 4),
        Wrap(
          spacing: 6,
          runSpacing: 4,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.primaryMint.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '${levelInfo.title} (Seviye ${levelInfo.level})',
                style: const TextStyle(color: AppColors.primaryMint, fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ),
            if (profile.isGoogleConnected)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.primaryEmerald.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.primaryEmerald.withValues(alpha: 0.3)),
                ),
                child: const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.cloud_done_rounded, size: 12, color: AppColors.primaryMint),
                    SizedBox(width: 4),
                    Text(
                      'Google Bağlı',
                      style: TextStyle(color: AppColors.primaryMint, fontSize: 11, fontWeight: FontWeight.bold),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ],
    );
  }
}

class _XpProgressSection extends StatelessWidget {
  final UserProfile profile;
  final UserLevelInfo levelInfo;

  const _XpProgressSection({required this.profile, required this.levelInfo});

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Text(
              '${profile.xp} Toplam XP',
              style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.bold, fontSize: 13),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                levelInfo.level < 5
                    ? 'Sonraki Seviye: ${levelInfo.nextLevelXp - levelInfo.currentXp} XP kaldı'
                    : 'Maksimum Seviyeye Ulaşıldı! 🏆',
                textAlign: TextAlign.end,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: textSecondary, fontSize: 11),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        ClipRRect(
          borderRadius: BorderRadius.circular(6),
          child: LinearProgressIndicator(
            value: levelInfo.progress,
            minHeight: 8,
            backgroundColor: textSecondary.withValues(alpha: 0.15),
            valueColor: const AlwaysStoppedAnimation<Color>(AppColors.primaryMint),
          ),
        ),
      ],
    );
  }
}
