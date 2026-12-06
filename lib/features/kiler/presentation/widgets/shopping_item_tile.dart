import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/kiler_models.dart';
import '../../domain/kiler_service.dart';

/// Borderless shopping list item card with single-tap transfer to pantry.
class ShoppingItemTile extends StatelessWidget {
  final ShoppingListItem item;

  const ShoppingItemTile({super.key, required this.item});

  @override
  Widget build(BuildContext context) {
    final textPrimary = context.textPrimaryColor;
    final textSecondary = context.textSecondaryColor;
    final resolved = IngredientNormalizer.resolveMetadata(item.name);

    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BioMinimalUi.cardDecoration(context, radius: 16),
      child: Row(
        children: [
          Text(resolved.emoji, style: const TextStyle(fontSize: 24)),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: TextStyle(
                    color: textPrimary,
                    fontSize: 14.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.sourceNote} • ${resolved.defaultZone.emoji} ${resolved.defaultZone.label}',
                  style: TextStyle(color: textSecondary, fontSize: 11.5),
                ),
              ],
            ),
          ),
          ElevatedButton.icon(
            onPressed: () async {
              await KilerService.instance.moveShoppingItemToPantry(item);
              if (!context.mounted) return;
              ScaffoldMessenger.of(context).showSnackBar(
                SnackBar(
                  content: Text(
                    '✅ "${item.name}" alındı ve ${resolved.defaultZone.label}na aktarıldı!',
                  ),
                  backgroundColor: AppColors.primaryEmerald,
                  duration: const Duration(seconds: 2),
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primaryEmerald,
              foregroundColor: Colors.white,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              minimumSize: Size.zero,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(10),
              ),
            ),
            icon: const Icon(Icons.kitchen_rounded, size: 15),
            label: const Text(
              'Aldım -> Kilere',
              style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(width: 4),
          IconButton(
            onPressed: () {
              if (item.id != null) {
                KilerService.instance.deleteShoppingItem(item.id!);
              }
            },
            icon: Icon(
              Icons.delete_outline_rounded,
              color: textSecondary,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
