import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_theme_colors.dart';
import '../../../kuran/providers/kuran_typography_providers.dart';
import '../../domain/user_guide_models.dart';

class UserGuideShowcaseCarousel extends StatelessWidget {
  final List<ShowcaseCardItem> items;
  final AppThemeColors colors;
  final bool isTr;
  final bool isDark;
  final ValueChanged<String> onOpenRoute;

  const UserGuideShowcaseCarousel({
    super.key,
    required this.items,
    required this.colors,
    required this.isTr,
    required this.isDark,
    required this.onOpenRoute,
  });

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 256,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        itemCount: items.length,
        separatorBuilder: (_, __) => const SizedBox(width: 12),
        itemBuilder: (context, index) => _ShowcaseCardTile(
          item: items[index],
          index: index,
          totalCount: items.length,
          colors: colors,
          isTr: isTr,
          isDark: isDark,
          onOpenRoute: onOpenRoute,
        ),
      ),
    );
  }
}

class _ShowcaseCardTile extends StatelessWidget {
  final ShowcaseCardItem item;
  final int index;
  final int totalCount;
  final AppThemeColors colors;
  final bool isTr;
  final bool isDark;
  final ValueChanged<String> onOpenRoute;

  const _ShowcaseCardTile({
    required this.item,
    required this.index,
    required this.totalCount,
    required this.colors,
    required this.isTr,
    required this.isDark,
    required this.onOpenRoute,
  });

  @override
  Widget build(BuildContext context) {
    final pills = isTr ? item.pillsTr : item.pillsEn;
    return Container(
      width: 308,
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: item.accentTint.withValues(alpha: 0.35),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _ShowcaseHeaderRow(
            item: item,
            index: index,
            totalCount: totalCount,
            colors: colors,
            isTr: isTr,
          ),
          const SizedBox(height: 8),
          Text(
            isTr ? item.titleTr : item.titleEn,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w800,
              color: colors.primaryText,
            ),
          ),
          const SizedBox(height: 5),
          Expanded(
            child: Text(
              isTr ? item.descTr : item.descEn,
              maxLines: item.showTrackingPreview ? 2 : 3,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                height: 1.35,
                color: colors.secondaryTextAlt,
              ),
            ),
          ),
          if (item.showTrackingPreview) ...[
            const SizedBox(height: 6),
            GuideTrackingMiniSimulation(
              colors: colors,
              tint: item.accentTint,
              isTr: isTr,
            ),
          ],
          const SizedBox(height: 8),
          _ShowcasePillsRow(pills: pills, tint: item.accentTint),
          const SizedBox(height: 10),
          SizedBox(
            width: double.infinity,
            height: 34,
            child: ElevatedButton(
              onPressed: () => onOpenRoute(item.route),
              style: ElevatedButton.styleFrom(
                backgroundColor: item.accentTint,
                foregroundColor: Colors.white,
                elevation: 0,
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(11),
                ),
              ),
              child: Text(
                isTr ? item.buttonTr : item.buttonEn,
                style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShowcaseHeaderRow extends StatelessWidget {
  final ShowcaseCardItem item;
  final int index;
  final int totalCount;
  final AppThemeColors colors;
  final bool isTr;

  const _ShowcaseHeaderRow({
    required this.item,
    required this.index,
    required this.totalCount,
    required this.colors,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          padding: const EdgeInsets.all(7),
          decoration: BoxDecoration(
            color: item.accentTint.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(10),
          ),
          child: Icon(item.icon, size: 18, color: item.accentTint),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            isTr ? item.badgeTr : item.badgeEn,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w800,
              letterSpacing: 0.5,
              color: item.accentTint,
            ),
          ),
        ),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
          decoration: BoxDecoration(
            color: colors.cardBackgroundAlt,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(
            '${index + 1}/$totalCount',
            style: TextStyle(
              fontSize: 10,
              fontWeight: FontWeight.w700,
              color: colors.secondaryTextAlt,
            ),
          ),
        ),
      ],
    );
  }
}

class _ShowcasePillsRow extends StatelessWidget {
  final List<String> pills;
  final Color tint;

  const _ShowcasePillsRow({required this.pills, required this.tint});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      physics: const BouncingScrollPhysics(),
      child: Row(
        children: pills.map((pill) {
          return Container(
            margin: const EdgeInsets.only(right: 5),
            padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
            decoration: BoxDecoration(
              color: tint.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(7),
            ),
            child: Text(
              pill,
              style: TextStyle(
                fontSize: 9.8,
                fontWeight: FontWeight.w700,
                color: tint,
              ),
            ),
          );
        }).toList(),
      ),
    );
  }
}

class GuideTrackingMiniSimulation extends ConsumerWidget {
  final AppThemeColors colors;
  final Color tint;
  final bool isTr;

  const GuideTrackingMiniSimulation({
    super.key,
    required this.colors,
    required this.tint,
    required this.isTr,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final arabicFont = ref.watch(arabicFontFamilyProvider);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: colors.cardBackgroundAlt,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: tint.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              isTr ? '🏹 Ok ile Takip:' : '🏹 Arrow Pointer:',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.w700,
                color: colors.secondaryTextAlt,
              ),
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Directionality(
                textDirection: TextDirection.rtl,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'بِسْمِ ',
                      style: TextStyle(
                        fontFamily: arabicFont,
                        fontSize: 13.5,
                        color: colors.primaryText.withValues(alpha: 0.7),
                      ),
                    ),
                    Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                          decoration: BoxDecoration(
                            color: tint.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(4),
                          ),
                          child: Text(
                            'اللّٰهِ',
                            style: TextStyle(
                              fontFamily: arabicFont,
                              fontSize: 13.5,
                              fontWeight: FontWeight.bold,
                              color: tint,
                            ),
                          ),
                        ),
                        Icon(Icons.navigation_rounded, size: 10, color: tint),
                      ],
                    ),
                    Text(
                      ' الرَّحْمٰنِ',
                      style: TextStyle(
                        fontFamily: arabicFont,
                        fontSize: 13.5,
                        color: colors.primaryText.withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
