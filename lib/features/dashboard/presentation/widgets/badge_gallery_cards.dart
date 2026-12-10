import 'package:flutter/material.dart' hide Badge;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../gamification/models/badge_models.dart';
import '../../../gamification/providers/gamification_providers.dart';
import '../../../kuran/presentation/widgets/add_custom_quran_badge_sheet.dart';
import 'badge_detail_modal.dart';
import 'badge_gallery_add_card.dart';
import 'badge_gallery_item_cards.dart';
import 'custom_quran_badge_dialog.dart';

class BadgeGalleryCards extends ConsumerWidget {
  final VoidCallback? onAddQuranBadge;

  const BadgeGalleryCards({
    super.key,
    this.onAddQuranBadge,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final badgesAsync = ref.watch(allBadgesProvider);
    final customBadgesAsync = ref.watch(customBadgesProvider);
    void triggerAddQuranBadge() => onAddQuranBadge != null
        ? onAddQuranBadge!()
        : AddCustomQuranBadgeSheet.show(context);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _BadgeSectionHeader(
          icon: Icons.star_rounded,
          title: 'Zikir Başarı Rozetleri',
          colors: colors,
        ),
        const SizedBox(height: 12),
        _StandardBadgeCarousel(
          badgesAsync: badgesAsync,
          category: 'Zikir',
          colors: colors,
        ),
        const SizedBox(height: 24),
        _BadgeSectionHeader(
          icon: Icons.menu_book_rounded,
          title: 'Kuran Okuma Rozetleri',
          colors: colors,
          trailingAction: _AddBadgeHeaderButton(
            colors: colors,
            onTap: triggerAddQuranBadge,
          ),
        ),
        const SizedBox(height: 12),
        _QuranBadgeCarousel(
          badgesAsync: badgesAsync,
          customBadgesAsync: customBadgesAsync,
          colors: colors,
          onAddQuranBadge: triggerAddQuranBadge,
        ),
        const SizedBox(height: 24),
        _BadgeSectionHeader(
          icon: Icons.auto_awesome_rounded,
          title: 'İrfan Meydanı Rozetleri',
          colors: colors,
        ),
        const SizedBox(height: 12),
        _StandardBadgeCarousel(
          badgesAsync: badgesAsync,
          category: 'Irfan',
          colors: colors,
          emptyMessage:
              'İrfan halkalarında ustalaştıkça rozetleriniz burada açılır.',
        ),
        const SizedBox(height: 24),
        _BadgeSectionHeader(
          icon: Icons.school_rounded,
          title: 'Hafızlık & Ezber Rozetleri',
          colors: colors,
        ),
        const SizedBox(height: 12),
        _StandardBadgeCarousel(
          badgesAsync: badgesAsync,
          category: 'Hafizlik',
          colors: colors,
          emptyMessage:
              'Hafızlık çalışmalarınız ilerledikçe rozetleriniz burada açılır.',
        ),
      ],
    );
  }
}

class _BadgeSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final AppThemeColors colors;
  final Widget? trailingAction;

  const _BadgeSectionHeader({
    required this.icon,
    required this.title,
    required this.colors,
    this.trailingAction,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                color: colors.accent.withValues(alpha: 0.15),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: 16, color: colors.accent),
            ),
            const SizedBox(width: 8),
            Text(
              title,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
          ],
        ),
        if (trailingAction != null) trailingAction!,
      ],
    );
  }
}

class _AddBadgeHeaderButton extends StatelessWidget {
  final AppThemeColors colors;
  final VoidCallback onTap;

  const _AddBadgeHeaderButton({required this.colors, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
        decoration: BoxDecoration(
          color: colors.accent,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: colors.accent.withValues(alpha: 0.3),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: const Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.add, size: 13, color: Colors.white),
            SizedBox(width: 3),
            Text(
              'Rozet Ekle',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StandardBadgeCarousel extends StatelessWidget {
  final AsyncValue<List<Badge>> badgesAsync;
  final String category;
  final AppThemeColors colors;
  final String? emptyMessage;

  const _StandardBadgeCarousel({
    required this.badgesAsync,
    required this.category,
    required this.colors,
    this.emptyMessage,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 156,
      child: badgesAsync.when(
        data: (badges) {
          final filtered = badges.where((b) => b.category == category).toList();
          if (filtered.isEmpty && emptyMessage != null) {
            return Center(
              child: Text(
                emptyMessage!,
                style: TextStyle(fontSize: 12, color: colors.secondaryTextAlt),
              ),
            );
          }
          return ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            itemCount: filtered.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              final badge = filtered[index];
              return ZikirOrIrfanBadgeCard(
                badge: badge,
                colors: colors,
                onTap: () => BadgeDetailModal.show(context, badge),
              );
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const SizedBox.shrink(),
      ),
    );
  }
}

class _QuranBadgeCarousel extends ConsumerWidget {
  final AsyncValue<List<Badge>> badgesAsync;
  final AsyncValue<List<CustomQuranBadge>> customBadgesAsync;
  final AppThemeColors colors;
  final VoidCallback onAddQuranBadge;

  const _QuranBadgeCarousel({
    required this.badgesAsync,
    required this.customBadgesAsync,
    required this.colors,
    required this.onAddQuranBadge,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return SizedBox(
      height: 156,
      child: badgesAsync.when(
        data: (badges) {
          final defaultQuranBadges =
              badges.where((b) => b.category == 'Kuran').toList();
          final customBadges = customBadgesAsync.valueOrNull ?? [];
          final totalItems =
              defaultQuranBadges.length + customBadges.length + 1;

          return ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
            itemCount: totalItems,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, index) {
              if (index < defaultQuranBadges.length) {
                final badge = defaultQuranBadges[index];
                return QuranBadgeCard(
                  badge: badge,
                  colors: colors,
                  onTap: () => BadgeDetailModal.show(context, badge),
                );
              }
              final customIndex = index - defaultQuranBadges.length;
              if (customIndex < customBadges.length) {
                final customBadge = customBadges[customIndex];
                return CustomQuranBadgeCard(
                  badge: customBadge,
                  colors: colors,
                  onTap: () => showCustomQuranBadgeDialog(
                    context: context,
                    ref: ref,
                    badge: customBadge,
                  ),
                );
              }
              return AddCustomBadgeCard(colors: colors, onTap: onAddQuranBadge);
            },
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (_, __) => const SizedBox.shrink(),
      ),
    );
  }
}
