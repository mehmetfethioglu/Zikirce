import 'package:flutter/material.dart';
import '../../../../core/theme/app_theme.dart';
import '../../domain/kiler_models.dart';
import '../../domain/kiler_service.dart';
import 'pantry_item_detail_sheet.dart';

class PantryItemCard extends StatelessWidget {
  final PantryItem item;
  final bool showZoneLabel;

  const PantryItemCard({
    super.key,
    required this.item,
    required this.showZoneLabel,
  });

  Color _statusAccent(BuildContext context) {
    if (item.isExpired) return context.accentDanger;
    if (item.isExpiringSoon || item.isLongWaiting) return context.accentWarm;
    return context.accentPrimary;
  }

  Color _statusTint(BuildContext context) {
    if (item.isExpired) return context.pastelBlushTint;
    if (item.isExpiringSoon || item.isLongWaiting) {
      return context.pastelPeachTint;
    }
    return context.pastelSageTint;
  }

  String _shortFreshnessLabel() {
    final days = item.daysRemaining;
    if (item.isExpired) return 'Süresi geçti';
    if (days == 0) return 'Bugün son';
    if (days <= 3) return 'Son ${days}g';
    if (item.isLongWaiting) return '${item.daysInPantry}g bekliyor';
    if (days > 45) return '${(days / 30).round()} ay';
    return '${days}g taze';
  }

  String _shortZoneLabel(StorageZone zone) {
    switch (zone) {
      case StorageZone.fridge:
        return 'Buzdolabı';
      case StorageZone.pantry:
        return 'Kiler';
      case StorageZone.freezer:
        return 'Dondurucu';
    }
  }

  QuantityLevel _nextCycleLevel(QuantityLevel current) {
    switch (current) {
      case QuantityLevel.full:
        return QuantityLevel.half;
      case QuantityLevel.half:
        return QuantityLevel.low;
      case QuantityLevel.low:
        return QuantityLevel.full;
    }
  }

  @override
  Widget build(BuildContext context) {
    final accent = _statusAccent(context);
    final tint = _statusTint(context);
    final String metaText = showZoneLabel
        ? '${_shortFreshnessLabel()} · ${_shortZoneLabel(item.storageZone)}'
        : _shortFreshnessLabel();

    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BioMinimalUi.cardDecoration(
        context,
        accentBorder:
            item.needsWasteRescue ? accent.withValues(alpha: 0.4) : null,
        radius: 16,
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () => PantryItemDetailSheet.show(context, item),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 11),
            child: Row(
              children: [
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: tint,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(item.storageZone.icon, size: 18, color: accent),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        item.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: context.textPrimaryColor,
                          fontSize: 14.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Row(
                        children: [
                          Container(
                            width: 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: accent,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              metaText,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: item.needsWasteRescue
                                    ? accent
                                    : context.textSecondaryColor,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                _QuantityCyclePill(
                  level: item.quantityLevel,
                  onTap: () => KilerService.instance.updateQuantityLevel(
                    item,
                    _nextCycleLevel(item.quantityLevel),
                  ),
                ),
                const SizedBox(width: 6),
                Tooltip(
                  message: 'Bitti — Alışverişe ekle',
                  child: Material(
                    color: context.pastelPeachTint,
                    shape: const CircleBorder(),
                    child: InkWell(
                      customBorder: const CircleBorder(),
                      onTap: () async {
                        await KilerService.instance.markItemFinished(
                          item,
                          addToShoppingList: true,
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(
                            content: Text(
                              '"${item.name}" alışveriş listesine eklendi.',
                            ),
                            backgroundColor: context.accentSecondary,
                            duration: const Duration(seconds: 2),
                          ),
                        );
                      },
                      child: SizedBox(
                        width: 34,
                        height: 34,
                        child: Icon(
                          Icons.shopping_cart_checkout_rounded,
                          size: 16,
                          color: context.accentWarm,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _QuantityCyclePill extends StatelessWidget {
  final QuantityLevel level;
  final VoidCallback onTap;

  const _QuantityCyclePill({required this.level, required this.onTap});

  String _shortLabel() {
    switch (level) {
      case QuantityLevel.full:
        return 'Tam';
      case QuantityLevel.half:
        return 'Yarım';
      case QuantityLevel.low:
        return 'Az';
    }
  }

  int _filledBars() {
    switch (level) {
      case QuantityLevel.full:
        return 3;
      case QuantityLevel.half:
        return 2;
      case QuantityLevel.low:
        return 1;
    }
  }

  @override
  Widget build(BuildContext context) {
    final activeBars = _filledBars();
    final activeColor = level == QuantityLevel.low
        ? context.accentWarm
        : context.accentPrimary;

    return Tooltip(
      message: 'Miktarı değiştir: ${level.label}',
      child: Material(
        color: context.subtleSurfaceColor,
        borderRadius: BorderRadius.circular(10),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(10),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: List.generate(3, (idx) {
                    final filled = idx < activeBars;
                    return Container(
                      width: 3,
                      height: 6.0 + (idx * 2.5),
                      margin: const EdgeInsets.only(right: 2),
                      decoration: BoxDecoration(
                        color: filled
                            ? activeColor
                            : context.textSecondaryColor.withValues(alpha: 0.25),
                        borderRadius: BorderRadius.circular(1.5),
                      ),
                    );
                  }),
                ),
                const SizedBox(width: 4),
                Text(
                  _shortLabel(),
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
