import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/kiler_models.dart';
import '../../domain/kiler_service.dart';

class PantryItemDetailSheet extends StatelessWidget {
  final PantryItem initialItem;

  const PantryItemDetailSheet({super.key, required this.initialItem});

  static Future<void> show(BuildContext context, PantryItem item) {
    return showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.surfaceColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) => PantryItemDetailSheet(initialItem: item),
    );
  }

  Color _statusAccent(BuildContext context, PantryItem item) {
    if (item.isExpired) return context.accentDanger;
    if (item.isExpiringSoon || item.isLongWaiting) return context.accentWarm;
    return context.accentPrimary;
  }

  Color _statusTint(BuildContext context, PantryItem item) {
    if (item.isExpired) return context.pastelBlushTint;
    if (item.isExpiringSoon || item.isLongWaiting) {
      return context.pastelPeachTint;
    }
    return context.pastelSageTint;
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<KilerState>(
      valueListenable: KilerService.instance,
      builder: (context, state, _) {
        final item = state.pantryItems.firstWhere(
          (p) => p.id != null && p.id == initialItem.id,
          orElse: () => initialItem,
        );
        final accent = _statusAccent(context, item);
        final tint = _statusTint(context, item);
        final metaParts = <String>[
          if (item.brand.trim().isNotEmpty) item.brand.trim(),
          if (item.unitLabel.trim().isNotEmpty) item.unitLabel.trim(),
          item.storageZone.label,
        ];

        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    decoration: BoxDecoration(
                      color: context.textSecondaryColor.withValues(alpha: 0.35),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: tint,
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Icon(item.storageZone.icon, size: 21, color: accent),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.name,
                            style: TextStyle(
                              color: context.textPrimaryColor,
                              fontSize: 17,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            metaParts.join(' · '),
                            style: TextStyle(
                              color: context.textSecondaryColor,
                              fontSize: 12.5,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    item.waitingReasonLabel,
                    style: TextStyle(
                      color: accent,
                      fontSize: 12.5,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text(
                  'Kalan Miktar',
                  style: TextStyle(
                    color: context.textSecondaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                Row(
                  children: QuantityLevel.values.map((level) {
                    final selected = item.quantityLevel == level;
                    return Expanded(
                      child: Padding(
                        padding: EdgeInsets.only(
                          right: level == QuantityLevel.low ? 0 : 8,
                        ),
                        child: GestureDetector(
                          onTap: () => KilerService.instance.updateQuantityLevel(
                            item,
                            level,
                          ),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 160),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: selected
                                  ? context.pastelSageTint
                                  : context.subtleSurfaceColor,
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: selected
                                    ? context.accentPrimary
                                    : context.cardBorderColor,
                              ),
                            ),
                            child: Text(
                              level.label,
                              style: TextStyle(
                                color: selected
                                    ? context.accentPrimary
                                    : context.textPrimaryColor,
                                fontSize: 12.5,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),
                SizedBox(
                  width: double.infinity,
                  height: 46,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      Navigator.pop(context);
                      await KilerService.instance.markItemFinished(
                        item,
                        addToShoppingList: true,
                      );
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: context.pastelPeachTint,
                      foregroundColor: context.accentWarm,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    icon: const Icon(Icons.shopping_cart_checkout_rounded, size: 18),
                    label: const Text(
                      'Bitti · Alışveriş Listesine Ekle',
                      style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13.5),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
