import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../../core/providers/core_providers.dart';
import '../../../../core/theme/app_palette.dart';
import '../../../../data/models/player_progress.dart';
import '../../../../data/models/puzzle_level.dart';
import '../../../../data/models/shop_item.dart';
import '../../../monetization/presentation/widgets/cuhela_plus_sheet.dart';
import '../../../monetization/presentation/widgets/rewarded_gift_card.dart';
import '../../../monetization/state/monetization_controller.dart';
import '../../../progress/state/progress_controller.dart';
import '../widgets/atelier_companion_section.dart';
import '../widgets/atelier_list_tile.dart';
import '../widgets/atelier_shop_tiles.dart';

class AtelierScreen extends ConsumerWidget {
  const AtelierScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final progress =
        ref.watch(progressControllerProvider.select((s) => s.progress));
    final controller = ref.read(progressControllerProvider.notifier);
    final levelRepo = ref.watch(levelRepositoryProvider);
    final packs = levelRepo.packs;
    final isPlusActive = ref.watch(
      monetizationControllerProvider.select((s) => s.entitlement.isPlusActive),
    );
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Atölye & Mağaza')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 28),
          children: [
          _AtelierHeader(coins: progress.coins),
          const SizedBox(height: 14),
          AtelierPlusBanner(
            isPlusActive: isPlusActive,
            onOpenPlus: () => showCuhelaPlusSheet(context),
          ),
          const SizedBox(height: 12),
          const RewardedGiftCard(),
          if (packs.isNotEmpty) ...[
            const SizedBox(height: 20),
            Text(
              'Risale-i Nur Külliyatı (23 Eser)',
              style: theme.textTheme.titleLarge,
            ),
            const SizedBox(height: 3),
            Text(
              'Tüm eserler Akçe ile açılabilir; Cühela Plus ile anında tümüne ve çevrimdışı sese erişirsin.',
              style: theme.textTheme.bodySmall,
            ),
            const SizedBox(height: 10),
            for (final pack in packs) ...[
              PackShopTile(
                pack: pack,
                totalQuotes: levelRepo.levelsInPack(pack.id).length,
                unlocked: isPlusActive || progress.unlockedPackIds.contains(pack.id),
                selected: progress.selectedPackId == pack.id,
                onTap: () => _handlePackTap(
                  context,
                  controller,
                  pack,
                  isPlusActive || progress.unlockedPackIds.contains(pack.id),
                  isPlusActive,
                ),
              ),
              const SizedBox(height: 8),
            ],
          ],
          const SizedBox(height: 20),
          Text('Seri Koruması', style: theme.textTheme.titleLarge),
          const SizedBox(height: 10),
          StreakFreezeCard(
            freezeCount: progress.streakFreezeCount,
            onTap: () => _buyStreakFreeze(context, controller),
          ),
          _ShareThemesCarousel(
            progress: progress,
            isPlusActive: isPlusActive,
            onAction: (id, title, price, owned) => _handleAction(
              context: context,
              controller: controller,
              itemId: id,
              title: title,
              price: price,
              owned: owned,
              isPlusActive: isPlusActive,
            ),
          ),
          _BoardThemesSection(
            progress: progress,
            onAction: (id, title, price, owned) => _handleAction(
              context: context,
              controller: controller,
              itemId: id,
              title: title,
              price: price,
              owned: owned,
            ),
          ),
          _SealBadgesSection(
            progress: progress,
            onAction: (id, title, price, owned) => _handleAction(
              context: context,
              controller: controller,
              itemId: id,
              title: title,
              price: price,
              owned: owned,
            ),
          ),
          AtelierCompanionSection(
            progress: progress,
            onAction: (id, title, price, owned) => _handleAction(
              context: context,
              controller: controller,
              itemId: id,
              title: title,
              price: price,
              owned: owned,
            ),
          ),
        ],
        ),
      ),
    );
  }

  Future<void> _buyStreakFreeze(
    BuildContext context,
    ProgressController controller,
  ) async {
    final ok = await controller.purchaseStreakFreeze();
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Buz Kalkanı eklendi!'
              : 'Buz Kalkanı için ${ShopCatalog.streakFreezePrice} puan gerekli.',
        ),
      ),
    );
  }

  Future<void> _handlePackTap(
    BuildContext context,
    ProgressController controller,
    QuotePack pack,
    bool unlocked,
    bool isPlusActive,
  ) async {
    if (unlocked) {
      await controller.selectPack(pack.id, bypassLock: isPlusActive);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('${pack.title} paketi seçildi')),
      );
      return;
    }

    final ok = await controller.purchasePack(pack.id);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '${pack.title} paketi açıldı ve seçildi!'
              : '${pack.title} için ${pack.price} puan gerekli.',
        ),
      ),
    );
  }

  Future<void> _handleAction({
    required BuildContext context,
    required ProgressController controller,
    required String itemId,
    required String title,
    required int price,
    required bool owned,
    bool isPlusActive = false,
  }) async {
    if (owned) {
      await controller.equipShopItem(itemId, bypassLock: isPlusActive);
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('$title seçildi')),
      );
      return;
    }

    final ok = await controller.purchaseShopItem(itemId);
    if (!context.mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? '$title açıldı ve seçildi!'
              : '$title için $price puan gerekli.',
        ),
      ),
    );
  }
}

class _AtelierHeader extends StatelessWidget {
  const _AtelierHeader({required this.coins});

  final int coins;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final theme = Theme.of(context);
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Atölye', style: theme.textTheme.headlineMedium),
              const SizedBox(height: 2),
              Text(
                'Puanlarınla yeni eserler, seri koruması ve temalar aç.',
                style: theme.textTheme.bodyMedium,
              ),
            ],
          ),
        ),
        const SizedBox(width: 10),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: palette.warmSoft,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: palette.warm.withValues(alpha: 0.3)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.toll_rounded, size: 16, color: palette.warm),
              const SizedBox(width: 4),
              Text(
                '$coins',
                style: TextStyle(
                  fontSize: 13,
                  fontWeight: FontWeight.w700,
                  color: palette.warm,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

typedef _ShopActionCb = void Function(
  String itemId,
  String title,
  int price,
  bool owned,
);

class _ShareThemesCarousel extends StatelessWidget {
  const _ShareThemesCarousel({
    required this.progress,
    required this.isPlusActive,
    required this.onAction,
  });

  final PlayerProgress progress;
  final bool isPlusActive;
  final _ShopActionCb onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 22),
        Text('Paylaşım Kartı Temaları', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        SizedBox(
          height: 176,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            itemCount: ShopCatalog.shareThemes.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, index) {
              final spec = ShopCatalog.shareThemes[index];
              final owned = isPlusActive || progress.ownedShopItemIds.contains(spec.id);
              return ShareThemeShopCard(
                spec: spec,
                owned: owned,
                equipped: progress.selectedShareThemeId == spec.id,
                onTap: () => onAction(spec.id, spec.title, spec.price, owned),
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BoardThemesSection extends StatelessWidget {
  const _BoardThemesSection({
    required this.progress,
    required this.onAction,
  });

  final PlayerProgress progress;
  final _ShopActionCb onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 24),
        Text('Oyun Masası Atmosferi', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        for (final board in ShopCatalog.boardThemes) ...[
          AtelierListTile(
            title: board.title,
            subtitle: board.subtitle,
            price: board.price,
            owned: progress.ownedShopItemIds.contains(board.id),
            equipped: progress.selectedBoardThemeId == board.id,
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: dark ? board.tintDark : board.tintLight,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color: dark ? board.accentDark : board.accentLight,
                  width: 2,
                ),
              ),
              child: Center(
                child: Container(
                  width: 14,
                  height: 14,
                  decoration: BoxDecoration(
                    color: dark ? board.accentDark : board.accentLight,
                    shape: BoxShape.circle,
                  ),
                ),
              ),
            ),
            onTap: () => onAction(
              board.id,
              board.title,
              board.price,
              progress.ownedShopItemIds.contains(board.id),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}

class _SealBadgesSection extends StatelessWidget {
  const _SealBadgesSection({
    required this.progress,
    required this.onAction,
  });

  final PlayerProgress progress;
  final _ShopActionCb onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Text('Mühür & Rütbeler', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        for (final seal in ShopCatalog.sealBadges) ...[
          AtelierListTile(
            title: seal.title,
            subtitle: seal.subtitle,
            price: seal.price,
            owned: progress.ownedShopItemIds.contains(seal.id),
            equipped: progress.selectedSealId == seal.id,
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: seal.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(seal.icon, color: seal.color, size: 22),
            ),
            onTap: () => onAction(
              seal.id,
              seal.title,
              seal.price,
              progress.ownedShopItemIds.contains(seal.id),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
