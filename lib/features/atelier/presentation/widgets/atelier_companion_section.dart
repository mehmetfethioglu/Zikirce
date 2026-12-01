import 'package:flutter/material.dart';

import '../../../../data/models/player_progress.dart';
import '../../../../data/models/shop_item.dart';
import 'atelier_list_tile.dart';

typedef CompanionShopActionCb = Future<void> Function(
  String itemId,
  String title,
  int price,
  bool owned,
);

/// Atelier shop section for equipping and unlocking 2.5D companion accessories.
class AtelierCompanionSection extends StatelessWidget {
  const AtelierCompanionSection({
    super.key,
    required this.progress,
    required this.onAction,
  });

  final PlayerProgress progress;
  final CompanionShopActionCb onAction;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 18),
        Text('Yoldaş Aksesuarları', style: theme.textTheme.titleLarge),
        const SizedBox(height: 10),
        for (final acc in ShopCatalog.companionAccessories) ...[
          AtelierListTile(
            title: acc.title,
            subtitle: acc.subtitle,
            price: acc.price,
            owned: progress.ownedShopItemIds.contains(acc.id),
            equipped: progress.selectedCompanionAccessoryId == acc.id,
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: acc.color.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(acc.icon, color: acc.color, size: 22),
            ),
            onTap: () => onAction(
              acc.id,
              acc.title,
              acc.price,
              progress.ownedShopItemIds.contains(acc.id),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ],
    );
  }
}
