import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/localization/app_localizations.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../../core/widgets/quran_style_arabic_text.dart';
import '../../../kuran/providers/kuran_providers.dart';
import '../../../settings/providers/settings_provider.dart';
import '../../providers/dashboard_providers.dart';

/// Seçilebilir zikir dağılım detay satırları listesi.
class ZikirDistributionLegendList extends ConsumerWidget {
  final List<ZikirDistributionItem> items;
  final int? selectedIndex;
  final ValueChanged<int> onItemTap;

  const ZikirDistributionLegendList({
    super.key,
    required this.items,
    required this.selectedIndex,
    required this.onItemTap,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final colors = context.colors;
    final l10n = context.l10n;
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    final isBoldArabic = ref.watch(isBoldArabicProvider);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              l10n.isTurkish ? 'Zikir Detayları' : 'Dhikr Breakdown',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: colors.primaryText,
              ),
            ),
            Text(
              l10n.isTurkish ? 'Dokunarak vurgulayın' : 'Tap to highlight',
              style: TextStyle(fontSize: 11, color: colors.secondaryTextAlt),
            ),
          ],
        ),
        const SizedBox(height: 10),
        for (var i = 0; i < items.length; i++)
          _ZikirDistributionLegendTile(
            index: i,
            item: items[i],
            isSelected: selectedIndex == i,
            arabicFont: arabicFont,
            isBoldArabic: isBoldArabic,
            onTap: () => onItemTap(i),
          ),
      ],
    );
  }
}

class _ZikirDistributionLegendTile extends StatelessWidget {
  final int index;
  final ZikirDistributionItem item;
  final bool isSelected;
  final String arabicFont;
  final bool isBoldArabic;
  final VoidCallback onTap;

  const _ZikirDistributionLegendTile({
    required this.index,
    required this.item,
    required this.isSelected,
    required this.arabicFont,
    required this.isBoldArabic,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            color: isSelected
                ? item.color.withValues(alpha: 0.12)
                : colors.cardBackground,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected
                  ? item.color.withValues(alpha: 0.6)
                  : colors.borderStroke,
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isSelected ? 0.06 : 0.02),
                blurRadius: 6,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Column(
            children: [
              _LegendTileHeaderRow(
                index: index,
                item: item,
                arabicFont: arabicFont,
                isBoldArabic: isBoldArabic,
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(3),
                child: LinearProgressIndicator(
                  value: item.ratio.clamp(0.0, 1.0),
                  backgroundColor: colors.headerBackground,
                  valueColor: AlwaysStoppedAnimation<Color>(item.color),
                  minHeight: 4,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LegendTileHeaderRow extends StatelessWidget {
  final int index;
  final ZikirDistributionItem item;
  final String arabicFont;
  final bool isBoldArabic;

  const _LegendTileHeaderRow({
    required this.index,
    required this.item,
    required this.arabicFont,
    required this.isBoldArabic,
  });

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Row(
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: item.color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
          ),
          child: Text(
            '${index + 1}',
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.bold,
              color: item.color,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(color: item.color, shape: BoxShape.circle),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                item.name,
                style: TextStyle(
                  fontSize: 13.5,
                  fontWeight: FontWeight.bold,
                  color: colors.primaryText,
                ),
              ),
              if (item.arabic != null && item.arabic!.isNotEmpty)
                QuranStyleArabicText(
                  text: item.arabic!,
                  fontSize: 15,
                  height: 1.65,
                  fontFamilyOverride: arabicFont,
                  boldOverride: isBoldArabic,
                  color: colors.secondaryTextAlt,
                  textAlign: TextAlign.right,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
            ],
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text(
              item.formattedTotal,
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.w800,
                color: item.color,
              ),
            ),
            Container(
              margin: const EdgeInsets.only(top: 2),
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1.5),
              decoration: BoxDecoration(
                color: item.color.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '%${item.percentage.toStringAsFixed(1)}',
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.bold,
                  color: item.color,
                ),
              ),
            ),
          ],
        ),
      ],
    );
  }
}
