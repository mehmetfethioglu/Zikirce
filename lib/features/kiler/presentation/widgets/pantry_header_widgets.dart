import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import '../../../../core/theme/app_theme.dart';
import 'receipt_ocr_review_sheet.dart';

/// Shows the modal bottom sheet for scanning or picking a market receipt photo.
void showReceiptSourcePickerSheet(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: context.surfaceColor,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
    ),
    builder: (ctx) {
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: context.textSecondaryColor.withValues(alpha: 0.35),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
              const SizedBox(height: 14),
              Text(
                'Market Fişi Tara',
                style: TextStyle(
                  color: context.textPrimaryColor,
                  fontSize: 16.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Fiş üzerindeki gıda ürünleri otomatik ayrıştırılıp kilere eklenir.',
                style: TextStyle(color: context.textSecondaryColor, fontSize: 12.5),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                leading: CircleAvatar(
                  backgroundColor: context.pastelSageTint,
                  child: Icon(Icons.camera_alt_rounded, color: context.accentPrimary, size: 20),
                ),
                title: Text(
                  'Kamerayla Fişi Çek',
                  style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.w700, fontSize: 14),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  ReceiptOcrReviewSheet.scanAndShow(context, source: ImageSource.camera);
                },
              ),
              const SizedBox(height: 6),
              ListTile(
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                leading: CircleAvatar(
                  backgroundColor: context.pastelLavenderTint,
                  child: Icon(Icons.photo_library_rounded, color: context.accentLavender, size: 20),
                ),
                title: Text(
                  'Galeriden Fiş Seç',
                  style: TextStyle(color: context.textPrimaryColor, fontWeight: FontWeight.w700, fontSize: 14),
                ),
                onTap: () {
                  Navigator.pop(ctx);
                  ReceiptOcrReviewSheet.scanAndShow(context, source: ImageSource.gallery);
                },
              ),
            ],
          ),
        ),
      );
    },
  );
}

class PantryHeaderCard extends StatelessWidget {
  final int totalCount;
  final int avgHealthScore;
  final int expiringCount;
  final VoidCallback onOpenRecipes;

  const PantryHeaderCard({
    super.key,
    required this.totalCount,
    required this.avgHealthScore,
    required this.expiringCount,
    required this.onOpenRecipes,
  });

  @override
  Widget build(BuildContext context) {
    final String subtitle = expiringCount > 0
        ? '$totalCount malzeme · $expiringCount öncelikli'
        : '$totalCount malzeme · Skor $avgHealthScore';

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      decoration: BoxDecoration(
        color: context.pastelSageTint,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kilerim',
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.3,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textSecondaryColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          SizedBox(
            height: 38,
            child: ElevatedButton.icon(
              onPressed: onOpenRecipes,
              style: ElevatedButton.styleFrom(
                backgroundColor: context.accentPrimary,
                foregroundColor: context.onAccentPrimary,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
              ),
              icon: const Icon(Icons.restaurant_menu_rounded, size: 16),
              label: const Text(
                'Ne Pişirsem?',
                style: TextStyle(fontWeight: FontWeight.w700, fontSize: 12.5),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class PantryQuickEntryPill extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color bgColor;
  final Color fgColor;
  final VoidCallback onTap;

  const PantryQuickEntryPill({
    super.key,
    required this.icon,
    required this.label,
    required this.bgColor,
    required this.fgColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: bgColor,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          height: 44,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: fgColor.withValues(alpha: 0.22)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: fgColor, size: 17),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: context.textPrimaryColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StorageZoneFilterPill extends StatelessWidget {
  final String label;
  final bool selected;
  final VoidCallback onTap;

  const StorageZoneFilterPill({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: selected ? context.pastelSageTint : context.surfaceColor,
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? context.accentPrimary : context.textSecondaryColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }
}

class EmptyPantryCard extends StatelessWidget {
  final VoidCallback onAddTap;

  const EmptyPantryCard({super.key, required this.onAddTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
      decoration: BioMinimalUi.cardDecoration(context, radius: 20),
      child: Column(
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(color: context.pastelSageTint, shape: BoxShape.circle),
            child: Icon(Icons.kitchen_outlined, size: 28, color: context.accentPrimary),
          ),
          const SizedBox(height: 12),
          Text(
            'Bu alanda henüz malzeme yok',
            style: TextStyle(color: context.textPrimaryColor, fontSize: 15.5, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            'Pazar alışverişi, barkod veya fiş ile hızlıca ekleyin.',
            style: TextStyle(color: context.textSecondaryColor, fontSize: 12.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 14),
          ElevatedButton.icon(
            onPressed: onAddTap,
            style: ElevatedButton.styleFrom(
              backgroundColor: context.accentPrimary,
              foregroundColor: context.onAccentPrimary,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
            ),
            icon: const Icon(Icons.add_rounded, size: 18),
            label: const Text('Malzeme Ekle', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 13)),
          ),
        ],
      ),
    );
  }
}
