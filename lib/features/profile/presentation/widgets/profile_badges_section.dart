import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/badge_definitions.dart';
import '../../domain/user_profile_service.dart';

/// Filterable list of contribution badges and achievements for [ProfileScreen].
class ProfileBadgesSection extends StatelessWidget {
  final UserProfile profile;
  final BadgeCategory? selectedCategory;
  final ValueChanged<BadgeCategory?> onCategorySelected;

  const ProfileBadgesSection({
    super.key,
    required this.profile,
    required this.selectedCategory,
    required this.onCategorySelected,
  });

  @override
  Widget build(BuildContext context) {
    final filteredBadges = selectedCategory == null
        ? BadgeDefinitions.allBadges
        : BadgeDefinitions.allBadges.where((b) => b.category == selectedCategory).toList();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                'Kazanılan Rozetler',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: context.textPrimaryColor, fontSize: 16, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(width: 8),
            Text(
              '${profile.unlockedBadgeIds.length} / ${BadgeDefinitions.allBadges.length}',
              style: const TextStyle(color: AppColors.primaryMint, fontWeight: FontWeight.bold, fontSize: 13),
            ),
          ],
        ),
        const SizedBox(height: 10),
        _CategoryFilterRow(selectedCategory: selectedCategory, onSelected: onCategorySelected),
        const SizedBox(height: 12),
        ListView.separated(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          itemCount: filteredBadges.length,
          separatorBuilder: (_, _) => const SizedBox(height: 10),
          itemBuilder: (context, index) {
            final badge = filteredBadges[index];
            return _BadgeCardTile(
              badge: badge,
              isUnlocked: profile.unlockedBadgeIds.contains(badge.id),
              profile: profile,
            );
          },
        ),
      ],
    );
  }
}

class _CategoryFilterRow extends StatelessWidget {
  final BadgeCategory? selectedCategory;
  final ValueChanged<BadgeCategory?> onSelected;

  const _CategoryFilterRow({required this.selectedCategory, required this.onSelected});

  @override
  Widget build(BuildContext context) {
    const items = <(String, BadgeCategory?)>[
      ('Tümü', null),
      ('Tarama', BadgeCategory.scanner),
      ('Topluluk', BadgeCategory.crowdsource),
      ('Etik & Boykot', BadgeCategory.boycott),
      ('Temiz Gıda', BadgeCategory.health),
    ];

    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: items
            .map(
              (item) => GestureDetector(
                onTap: () => onSelected(item.$2),
                child: Container(
                  margin: const EdgeInsets.only(right: 8),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: selectedCategory == item.$2 ? AppColors.primaryEmerald : context.surfaceColor,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: selectedCategory == item.$2
                          ? AppColors.primaryEmerald
                          : context.textSecondaryColor.withValues(alpha: 0.2),
                    ),
                  ),
                  child: Text(
                    item.$1,
                    style: TextStyle(
                      color: selectedCategory == item.$2 ? Colors.white : context.textPrimaryColor,
                      fontSize: 12,
                      fontWeight: selectedCategory == item.$2 ? FontWeight.bold : FontWeight.w500,
                    ),
                  ),
                ),
              ),
            )
            .toList(),
      ),
    );
  }
}

class _BadgeCardTile extends StatelessWidget {
  final BadgeItem badge;
  final bool isUnlocked;
  final UserProfile profile;

  const _BadgeCardTile({
    required this.badge,
    required this.isUnlocked,
    required this.profile,
  });

  int _metricForCategory() {
    switch (badge.category) {
      case BadgeCategory.scanner:
        return profile.totalScans;
      case BadgeCategory.crowdsource:
        return profile.totalContributions;
      case BadgeCategory.boycott:
        return profile.totalBoycottReports;
      case BadgeCategory.health:
        return profile.healthyChoices;
    }
  }

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentCount = _metricForCategory();
    final progress = (currentCount / badge.targetCount).clamp(0.0, 1.0);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: context.surfaceColor,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isUnlocked ? badge.tierColor.withValues(alpha: isDark ? 0.7 : 0.5) : context.cardBorderColor,
          width: isUnlocked ? 1.5 : 1.0,
        ),
        boxShadow: isUnlocked
            ? [BoxShadow(color: badge.tierColor.withValues(alpha: 0.1), blurRadius: 10, offset: const Offset(0, 2))]
            : null,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: isUnlocked ? badge.tierColor.withValues(alpha: 0.15) : textSecondary.withValues(alpha: 0.08),
              border: Border.all(
                color: isUnlocked ? badge.tierColor : textSecondary.withValues(alpha: 0.3),
                width: 1.5,
              ),
            ),
            child: Center(
              child: isUnlocked
                  ? Text(badge.iconEmoji, style: const TextStyle(fontSize: 22))
                  : Icon(Icons.lock_outline_rounded, color: textSecondary, size: 20),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Flexible(
                      child: Text(
                        badge.title,
                        style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.bold, fontSize: 14),
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: badge.tierColor.withValues(alpha: 0.15),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        badge.tierName,
                        style: TextStyle(
                          color: isUnlocked ? badge.tierColor : textSecondary,
                          fontWeight: FontWeight.bold,
                          fontSize: 10,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 3),
                Text(badge.description, style: TextStyle(color: textSecondary, fontSize: 11)),
                const SizedBox(height: 8),
                _BadgeProgressRow(
                  isUnlocked: isUnlocked,
                  progress: progress,
                  tierColor: badge.tierColor,
                  xpReward: badge.xpReward,
                  currentCount: currentCount,
                  targetCount: badge.targetCount,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _BadgeProgressRow extends StatelessWidget {
  final bool isUnlocked;
  final double progress;
  final Color tierColor;
  final int xpReward;
  final int currentCount;
  final int targetCount;

  const _BadgeProgressRow({
    required this.isUnlocked,
    required this.progress,
    required this.tierColor,
    required this.xpReward,
    required this.currentCount,
    required this.targetCount,
  });

  @override
  Widget build(BuildContext context) {
    final textSecondary = context.textSecondaryColor;
    return Row(
      children: [
        Expanded(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: isUnlocked ? 1.0 : progress,
              minHeight: 5,
              backgroundColor: textSecondary.withValues(alpha: 0.15),
              valueColor: AlwaysStoppedAnimation<Color>(isUnlocked ? AppColors.primaryEmerald : tierColor),
            ),
          ),
        ),
        const SizedBox(width: 10),
        Text(
          isUnlocked ? '+$xpReward XP' : '$currentCount / $targetCount',
          style: TextStyle(
            color: isUnlocked ? AppColors.primaryMint : textSecondary,
            fontSize: 11,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
